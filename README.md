# WPASM

A standalone CMS written in pure x86-64 Linux NASM assembly — a single **2 MB static binary** with **zero libc**, no PHP runtime, and a built-in Turbo HTTP/1.1 engine that serves full pages at **443k–652k requests/sec**.

- **Publishing & Admin**: full admin dashboard, post/page editor, comments & moderation, categories, links, users, themes, feeds, and XML-RPC.
- **Turbo Mode (`WP_TURBO=1`)**: native `io_uring`/`epoll` HTTP/1.1 server with a 32 MiB shared-memory page & asset cache, per-worker L1 cache, pure-assembly Dynamic Huffman gzip, and instant cache invalidation on writes.
- **Built-in Security**: compiled-in **WPASM Security** plugin with custom login URL hiding, XML-RPC kill-switch, cross-worker brute-force lockouts, author enumeration blocking, and security headers.
- **Built-in Shop**: compiled-in **WP Shop** plugin in the 2005 style: any post with a `price` custom field becomes a product (optional `sku`, `stock`, `image`), with a Shop page grid, product pages, cookie cart, checkout (cheque, PayPal, or a test card gateway), stock tracking, and Shop admin screens for orders, products and settings. Products load in batched queries, so a page full of products costs no more database queries than one.
- **Simple Storage**: works out of the box with embedded MariaDB (synced to Cloudflare R2 / S3), or connects to any external MySQL/MariaDB via `DATABASE_URL`.

## Benchmarks

Same machine, same database, same pages, same load generator for every server. Every number below is a median of 3 × 10 s runs.

| Page (8 connections × 64 pipelined) | WPASM Turbo | WPASM, no cache | PHP 4.4 (FastCGI) | Turbo vs PHP |
| --- | ---: | ---: | ---: | ---: |
| Search | **651,908/s** | 2,905/s | 117/s | **5,558×** |
| Category archive | **637,824/s** | 1,810/s | 104/s | **6,163×** |
| Single post, 52 comments | **634,113/s** | 1,103/s | 96/s | **6,605×** |
| Front page | **604,968/s** | 1,149/s | 96/s | **6,322×** |
| RSS 2.0 feed | **496,726/s** | 1,861/s | 99/s | **5,043×** |
| Admin dashboard (logged in) | **443,244/s** | 2,106/s | 92/s | **4,839×** |
| Front page, `304 Not Modified` | **1,325,159/s** | – | – | PHP sends no ETag |
| Static CSS (RAM cache) | **687,814/s** | – | – | – |

Front-page latency, one request at a time per connection:

| Concurrent connections | WPASM Turbo | WPASM, no cache | PHP 4.4 (best of mod_php / FastCGI) |
| --- | --- | --- | --- |
| 1 | 17,541/s · p50 57 µs · p99 74 µs | 259/s · p50 3.8 ms · p99 4.6 ms | 33/s · p50 30 ms · p99 36 ms |
| 50 | 208,169/s · p50 0.23 ms · p99 0.56 ms | 1,202/s · p50 36 ms · p99 77 ms | 102/s · mean ≈ 0.49 s |
| 200 | 193,826/s · p50 0.99 ms · p99 2.5 ms | 1,193/s · p50 166 ms | 94/s · mean ≈ 2.1 s |

- **Turbo vs no cache:** Turbo serves pages from a shared-memory RAM cache. With the cache off, WPASM renders every page live from MySQL and is still **~12× faster than PHP** under the same load. A separate run on native x86-64 Linux (GitHub Actions, MariaDB 11.4, no cache) measured 8–11× PHP.
- **Footprint:** single **2 MB** static binary, zero libc. The Turbo container peaked at **38 MiB** under load, including the 32 MiB shared-memory cache and 4 workers. 0 errors across every Turbo run.
- **Setup:** Apple M1 Pro, Colima Linux VM with 4 vCPUs and 6 GiB RAM, x86-64 via Rosetta 2. Servers and load generator share those 4 vCPUs. MySQL 4.1, 4 WPASM workers, 4 PHP FastCGI children, gzip requested. PHP latency above 200 ms exceeds the latency tool's histogram, so it is given as a mean from throughput (connections ÷ requests/s).
- **Reproduce:** load generators in [`bench/`](bench/) (`fast_http_bench.c` for throughput and pipelining, `turbo_lat_bench.c` for latency). CPU flame graphs: [single-50-comments.svg](docs/perf/flamegraphs/single-50-comments.svg), [front.svg](docs/perf/flamegraphs/front.svg), [rss2.svg](docs/perf/flamegraphs/rss2.svg).

## Run locally

```bash
docker build --platform linux/amd64 -t wpasm .
docker run --rm -p 8080:8080 wpasm
```

Open `http://127.0.0.1:8080/` or `/wp-admin/` (default login: `admin` / `adminpass`).

## Deploy

### Cloudflare Containers

Runs 100% on Cloudflare with embedded MariaDB synced to R2:

```bash
cd deploy/cloudflare && npm install
npx wrangler r2 bucket create wpasm
# Set secrets: R2_BUCKET, CLOUDFLARE_ACCOUNT_ID, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY
npm run deploy
```

### Vercel

[![Deploy with Vercel](https://vercel.com/button)](https://vercel.com/new/clone?repository-url=https%3A%2F%2Fgithub.com%2Fcullenwebber%2Fwpasm)

Add a `DATABASE_URL` (`mysql://...`) in Vercel Environment Variables for persistent storage (empty databases are auto-seeded on first boot).

### Linux VPS

Runs the `3 MB` `FROM scratch` image with MariaDB 11.4 and automatic HTTPS via Caddy:

```bash
SITE_ADDRESS=example.com WP_DB_PASS=secret \
  docker compose -f deploy/docker-compose.yml up -d --build
```

## Build from source

Requires `nasm` (≥ 2.15) and an x86-64 ELF linker (`ld` on Linux, `x86_64-elf-ld` on macOS):

```bash
./build.sh build
readelf -d build/wp-fcgi   # There is no dynamic section in this file.
```

## License

GPL-2.0-or-later. See [LICENSE](LICENSE). No affiliation with WordPress or Automattic.
