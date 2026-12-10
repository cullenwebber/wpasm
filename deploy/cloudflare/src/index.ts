import { Container, getContainer } from "@cloudflare/containers";

export interface Env {
  WP_CONTAINER: DurableObjectNamespace<WpAssemblyContainer>;
  // Leave DB vars unset + configure R2_* to run 100% on Cloudflare (embedded MariaDB + R2 sync).
  // Set DATABASE_URL (or WP_DB_HOST + WP_DB_TLS=1) to connect an external managed MySQL/MariaDB.
  DATABASE_URL?: string;
  MYSQL_URL?: string;
  WP_DB_HOST?: string;
  WP_DB_PORT?: string;
  WP_DB_USER?: string;
  WP_DB_PASS?: string;
  WP_DB_NAME?: string;
  WP_DB_TLS?: string;
  WP_SITEURL?: string;
  WP_TURBO?: string;
  CLOUDFLARE_ACCOUNT_ID?: string;
  R2_BUCKET?: string;
  R2_ENDPOINT?: string;
  R2_REGION?: string;
  R2_ACCESS_KEY_ID?: string;
  R2_SECRET_ACCESS_KEY?: string;
  WP_R2_PATH?: string;
  WPASM_LOGIN_SLUG?: string;
  WP_R2_SYNC_INTERVAL?: string;
}

export class WpAssemblyContainer extends Container<Env> {
  defaultPort = 8080;
  sleepAfter = "15m";
  enableInternet = true;

  constructor(ctx: ConstructorParameters<typeof Container<Env>>[0], env: Env) {
    super(ctx, env);
    const r2Endpoint =
      env.R2_ENDPOINT ||
      (env.CLOUDFLARE_ACCOUNT_ID
        ? `https://${env.CLOUDFLARE_ACCOUNT_ID}.r2.cloudflarestorage.com`
        : "");

    this.envVars = {
      PORT: "8080",
      WP_TURBO: env.WP_TURBO ?? "1",
      DATABASE_URL: env.DATABASE_URL ?? "",
      MYSQL_URL: env.MYSQL_URL ?? "",
      WP_DB_HOST: env.WP_DB_HOST ?? "",
      WP_DB_PORT: env.WP_DB_PORT ?? "3306",
      WP_DB_USER: env.WP_DB_USER ?? "wp",
      WP_DB_PASS: env.WP_DB_PASS ?? "wppass",
      WP_DB_NAME: env.WP_DB_NAME ?? "wordpress",
      WP_DB_TLS: env.WP_DB_TLS ?? "0",
      WP_SITEURL: env.WP_SITEURL ?? "",
      R2_BUCKET: env.R2_BUCKET ?? "",
      R2_ENDPOINT: r2Endpoint,
      R2_REGION: env.R2_REGION ?? "auto",
      R2_ACCESS_KEY_ID: env.R2_ACCESS_KEY_ID ?? "",
      R2_SECRET_ACCESS_KEY: env.R2_SECRET_ACCESS_KEY ?? "",
      WP_R2_PATH: env.WP_R2_PATH ?? "wpasm/db.sql.gz",
      WPASM_LOGIN_SLUG: env.WPASM_LOGIN_SLUG ?? "",
      WP_R2_SYNC_INTERVAL: env.WP_R2_SYNC_INTERVAL ?? "5",
    };
  }
}

const EDGE_CACHE_REV = "wpasm1";

const STATIC_PREFIXES = [
  "/wp-content/themes/",
  "/wp-images/",
  "/wp-admin/wp-admin.css",
  "/wp-admin/quicktags.js",
];

const PUBLIC_PATHS = new Set([
  "/",
  "/index.php",
  "/wp-rss2.php",
  "/wp-atom.php",
  "/wp-rdf.php",
  "/wp-rss.php",
  "/wp-commentsrss2.php",
  "/wp-feed.php",
  "/wp-links-opml.php",
]);

function isStaticAsset(pathname: string): boolean {
  return STATIC_PREFIXES.some((p) => pathname.startsWith(p));
}

function isCacheablePublicPage(request: Request, url: URL): boolean {
  if (request.method !== "GET" && request.method !== "HEAD") return false;
  // Whitelist known public paths so custom login slugs (e.g. /secret-portal)
  // always bypass edge cache and hit WPASM Security directly.
  if (!PUBLIC_PATHS.has(url.pathname)) return false;

  // Bypass search, author probes (enforced by WPASM Security), previews & actions.
  if (
    url.searchParams.has("s") ||
    url.searchParams.has("author") ||
    url.searchParams.has("author_name") ||
    url.searchParams.has("preview") ||
    url.searchParams.has("action")
  ) {
    return false;
  }

  const cookie = request.headers.get("cookie") ?? "";
  if (
    cookie.includes("wordpressuser_") ||
    cookie.includes("wordpresspass_") ||
    cookie.includes("comment_author_") ||
    cookie.includes("wp-postpass_")
  ) {
    return false;
  }

  return true;
}

export default {
  async fetch(
    request: Request,
    env: Env,
    ctx: ExecutionContext,
  ): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === "/healthz") {
      return new Response("Not Found", { status: 404 });
    }

    const cache = caches.default;
    const isStatic =
      (request.method === "GET" || request.method === "HEAD") &&
      isStaticAsset(url.pathname);
    const isPublicHtml = !isStatic && isCacheablePublicPage(request, url);

    const cacheUrl = new URL(url.toString());
    cacheUrl.searchParams.set("__wpasm_edge_rev", EDGE_CACHE_REV);
    const cacheKey = new Request(cacheUrl.toString(), { method: "GET" });

    // Serve static assets and anonymous public pages from the nearest Cloudflare PoP.
    if (isStatic || isPublicHtml) {
      const hit = await cache.match(cacheKey);
      if (hit) {
        const h = new Headers(hit.headers);
        h.set("X-WPASM-Edge-Cache", "HIT");
        return new Response(request.method === "HEAD" ? null : hit.body, {
          status: hit.status,
          statusText: hit.statusText,
          headers: h,
        });
      }
    }

    const container = getContainer(env.WP_CONTAINER, "primary");

    const headers = new Headers(request.headers);
    const cfIp = request.headers.get("CF-Connecting-IP");
    if (cfIp) headers.set("X-Forwarded-For", cfIp);
    headers.set("X-Forwarded-Proto", url.protocol.replace(":", ""));

    const forwarded = new Request(request, { headers });
    const response = await container.fetch(forwarded);

    const originCc = (response.headers.get("cache-control") ?? "").toLowerCase();
    const originAllowsEdgeCache =
      !originCc.includes("no-store") &&
      !originCc.includes("private") &&
      !originCc.includes("no-cache");

    if (
      request.method === "GET" &&
      response.status === 200 &&
      !response.headers.has("set-cookie") &&
      originAllowsEdgeCache &&
      (isStatic || isPublicHtml)
    ) {
      const edgeHeaders = new Headers(response.headers);
      const clientHeaders = new Headers(response.headers);
      if (isStatic) {
        const cc = url.searchParams.has("version")
          ? "public, max-age=31536000, immutable"
          : "public, max-age=86400";
        edgeHeaders.set("Cache-Control", cc);
        clientHeaders.set("Cache-Control", cc);
      } else {
        edgeHeaders.set("Cache-Control", "public, max-age=60, s-maxage=60");
        clientHeaders.set(
          "Cache-Control",
          "public, max-age=0, s-maxage=60, stale-while-revalidate=300",
        );
      }
      clientHeaders.set("X-WPASM-Edge-Cache", "MISS");

      const toCache = new Response(response.clone().body, {
        status: response.status,
        statusText: response.statusText,
        headers: edgeHeaders,
      });
      ctx.waitUntil(cache.put(cacheKey, toCache));

      return new Response(response.body, {
        status: response.status,
        statusText: response.statusText,
        headers: clientHeaders,
      });
    }

    const outHeaders = new Headers(response.headers);
    outHeaders.set("X-WPASM-Edge-Cache", "BYPASS");
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers: outHeaders,
    });
  },
};
