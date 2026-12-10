#!/bin/sh
set -eu

# Unified cloud entrypoint for Cloudflare Containers, Vercel Containers, Fly.io, Railway, Render & Docker.
#
# Persistence modes (automatically selected from env vars):
#   1. External MySQL / MariaDB (when WP_DB_HOST is set to a remote host):
#      - Works on multi-replica Vercel & Cloudflare.
#      - If WP_DB_TLS=1: launches stunnel on 127.0.0.1:3306 -> WP_DB_HOST:WP_DB_PORT over TLS.
#      - Otherwise: resolves DNS hostname to IPv4 for zero-libc mysql.asm.
#      - On multi-replica VERCEL=1, defaults WP_TURBO=0 unless explicitly overridden.
#   2. 100% on Cloudflare with R2 / S3 persistence (when WP_DB_HOST is unset & R2_BUCKET + keys are set):
#      - Restores db.sql.gz from R2 on cold boot into embedded MariaDB 11.4.
#      - Periodically checks table checksums (0 R2 calls when idle) and uploads gzipped dump on change.
#      - Performs a guaranteed final flush to R2 on SIGTERM before container sleep.
#   3. Zero-config standalone demo (default when neither WP_DB_HOST nor R2_BUCKET is set):
#      - Boots pre-seeded embedded MariaDB on 127.0.0.1:3306 in ~1.2s.

export WP_HTTP_PORT="${PORT:-${WP_HTTP_PORT:-8080}}"
export WP_FCGI_CHILDREN="${WP_FCGI_CHILDREN:-4}"
export WP_ABSPATH="${WP_ABSPATH:-/var/www/wordpress/}"
export WP_TABLE_PREFIX="${WP_TABLE_PREFIX:-wp_}"

# Optional single-string DATABASE_URL / MYSQL_URL support (e.g. PlanetScale, Aiven, TiDB, Railway):
#   mysql://user:pass@host:3306/dbname?ssl-mode=REQUIRED
DB_URL="${DATABASE_URL:-${MYSQL_URL:-}}"
if [ -n "$DB_URL" ] && [ -z "${WP_DB_HOST:-}" ]; then
    case "$DB_URL" in
        mysql://*|mysql2://*|mariadb://*)
            urldec() {
                awk -v s="$1" 'BEGIN {
                    hx = "0123456789ABCDEF";
                    out = ""; n = length(s);
                    for (i = 1; i <= n; i++) {
                        c = substr(s, i, 1);
                        if (c == "%" && i + 2 <= n) {
                            a = index(hx, toupper(substr(s, i + 1, 1))) - 1;
                            b = index(hx, toupper(substr(s, i + 2, 1))) - 1;
                            if (a >= 0 && b >= 0) {
                                out = out sprintf("%c", a * 16 + b);
                                i += 2; continue;
                            }
                        }
                        out = out c;
                    }
                    printf "%s", out;
                }'
            }
            rest="${DB_URL#*://}"
            query=""
            case "$rest" in *\?*) query="${rest#*\?}"; rest="${rest%%\?*}" ;; esac
            auth_host="${rest%%/*}"
            db_path=""
            case "$rest" in */*) db_path="${rest#*/}" ;; esac
            auth=""
            hostport="$auth_host"
            case "$auth_host" in *@*) auth="${auth_host%@*}"; hostport="${auth_host##*@}" ;; esac
            if [ -n "$auth" ]; then
                raw_user="${auth%%:*}"
                export WP_DB_USER="${WP_DB_USER:-$(urldec "$raw_user")}"
                case "$auth" in *:*) export WP_DB_PASS="${WP_DB_PASS:-$(urldec "${auth#*:}")}" ;; esac
            fi
            case "$hostport" in
                *:*) export WP_DB_HOST="${hostport%:*}"; export WP_DB_PORT="${WP_DB_PORT:-${hostport##*:}}" ;;
                *)   export WP_DB_HOST="$hostport" ;;
            esac
            [ -n "$db_path" ] && export WP_DB_NAME="${WP_DB_NAME:-$(urldec "$db_path")}"
            if [ -z "${WP_DB_TLS:-}" ] && [ -n "$query" ]; then
                case "$query" in
                    *ssl-mode=DISABLED*|*ssl=false*|*ssl=0*|*tls=false*) ;;
                    *ssl*|*tls*) export WP_DB_TLS=1 ;;
                esac
            fi
            ;;
    esac
fi

export WP_DB_NAME="${WP_DB_NAME:-wordpress}"
export WP_DB_USER="${WP_DB_USER:-wp}"
export WP_DB_PASS="${WP_DB_PASS:-wppass}"
export WP_DB_PORT="${WP_DB_PORT:-3306}"

# On multi-replica Vercel serverless with an external DB, default process-local WP_TURBO=0
# so concurrent replicas never serve stale local RAM cache (explicit WP_TURBO=1 still wins).
if [ -n "${VERCEL:-}" ] && [ -n "${WP_DB_HOST:-}" ] && [ "${WP_DB_HOST}" != "127.0.0.1" ] && [ "${WP_DB_HOST}" != "localhost" ]; then
    export WP_TURBO="${WP_TURBO:-0}"
else
    export WP_TURBO="${WP_TURBO:-1}"
fi

DB_PID=""
STUNNEL_PID=""
SYNC_PID=""
WP_PID=""
USE_R2=0
R2_REMOTE_TARGET=""
LAST_HASH_FILE="/tmp/wp_db_last_hash"

# R2 / S3 configuration
R2_BKT="${WP_R2_BUCKET:-${R2_BUCKET:-${S3_BUCKET:-}}}"
R2_AK="${R2_ACCESS_KEY_ID:-${S3_ACCESS_KEY_ID:-${AWS_ACCESS_KEY_ID:-}}}"
R2_SK="${R2_SECRET_ACCESS_KEY:-${S3_SECRET_ACCESS_KEY:-${AWS_SECRET_ACCESS_KEY:-}}}"
R2_EP="${R2_ENDPOINT:-${S3_ENDPOINT:-}}"
if [ -z "$R2_EP" ] && [ -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]; then
    R2_EP="https://${CLOUDFLARE_ACCOUNT_ID}.r2.cloudflarestorage.com"
fi
R2_PATH="${WP_R2_PATH:-wpasm/db.sql.gz}"
R2_INTERVAL="${WP_R2_SYNC_INTERVAL:-5}"

db_checksum() {
    # Prints nothing when MariaDB is unreachable, so callers never mistake a dead DB for a change.
    sums=$(mariadb --socket=/run/mysqld/mysqld.sock -N -B "$WP_DB_NAME" -e "
        CHECKSUM TABLE
            ${WP_TABLE_PREFIX}options,
            ${WP_TABLE_PREFIX}posts,
            ${WP_TABLE_PREFIX}comments,
            ${WP_TABLE_PREFIX}users,
            ${WP_TABLE_PREFIX}categories,
            ${WP_TABLE_PREFIX}post2cat,
            ${WP_TABLE_PREFIX}postmeta,
            ${WP_TABLE_PREFIX}links,
            ${WP_TABLE_PREFIX}shop_orders,
            ${WP_TABLE_PREFIX}shop_order_items;
    " 2>/dev/null) || return 0
    [ -z "$sums" ] && return 0
    printf '%s' "$sums" | sha256sum | awk '{print $1}'
}

r2_sync_if_changed() {
    cur_hash=$(db_checksum)
    [ -z "$cur_hash" ] && return 0
    prev_hash=""
    [ -f "$LAST_HASH_FILE" ] && prev_hash=$(cat "$LAST_HASH_FILE" 2>/dev/null || true)
    if [ "$cur_hash" = "$prev_hash" ]; then
        return 0
    fi
    # Dump to a plain file first: a failed or truncated dump (e.g. MariaDB already stopping
    # during shutdown) must never be uploaded over the last good snapshot in R2.
    if mariadb-dump --socket=/run/mysqld/mysqld.sock --single-transaction --quick "$WP_DB_NAME" > /tmp/wp_sync.sql.tmp 2>/dev/null \
        && tail -n 1 /tmp/wp_sync.sql.tmp | grep -q '^-- Dump completed' \
        && grep -q "CREATE TABLE \`${WP_TABLE_PREFIX}options\`" /tmp/wp_sync.sql.tmp \
        && gzip -c /tmp/wp_sync.sql.tmp > /tmp/wp_sync.sql.gz.tmp; then
        rm -f /tmp/wp_sync.sql.tmp
        mv -f /tmp/wp_sync.sql.gz.tmp /tmp/wp_sync.sql.gz
        if rclone copyto /tmp/wp_sync.sql.gz "$R2_REMOTE_TARGET" --s3-no-check-bucket --retries 2 --low-level-retries 2 --contimeout 5s >/dev/null 2>&1; then
            printf '%s' "$cur_hash" > "$LAST_HASH_FILE"
            echo "wpasm: synced MariaDB snapshot to s3://${R2_BKT}/${R2_PATH}" >&2
        fi
        rm -f /tmp/wp_sync.sql.gz
    else
        echo "wpasm: skipped R2 sync (database dump failed or incomplete)" >&2
        rm -f /tmp/wp_sync.sql.tmp /tmp/wp_sync.sql.gz.tmp
    fi
}

cleanup() {
    [ -n "$SYNC_PID" ] && kill -TERM "$SYNC_PID" 2>/dev/null || true
    [ -n "$WP_PID" ] && kill -TERM "$WP_PID" 2>/dev/null || true
    [ -n "$WP_PID" ] && wait "$WP_PID" 2>/dev/null || true
    # Final guaranteed flush to R2/S3 before stopping MariaDB!
    if [ "$USE_R2" = "1" ] && [ -n "$DB_PID" ]; then
        r2_sync_if_changed || true
    fi
    [ -n "$STUNNEL_PID" ] && kill -TERM "$STUNNEL_PID" 2>/dev/null || true
    [ -n "$DB_PID" ] && kill -TERM "$DB_PID" 2>/dev/null || true
    [ -n "$DB_PID" ] && wait "$DB_PID" 2>/dev/null || true
    exit 0
}
trap cleanup TERM INT

if [ -z "${WP_DB_HOST:-}" ] || [ "${WP_DB_HOST:-}" = "127.0.0.1" ] || [ "${WP_DB_HOST:-}" = "localhost" ]; then
    export WP_DB_HOST="127.0.0.1"
    mkdir -p /run/mysqld
    chown -R mysql:mysql /run/mysqld /var/lib/mysql
    mariadbd --user=mysql --datadir=/var/lib/mysql \
        --bind-address=127.0.0.1 --port=3306 \
        --socket=/run/mysqld/mysqld.sock \
        --sql-mode="" \
        --skip-name-resolve \
        --innodb-use-native-aio=0 \
        --innodb-buffer-pool-size=16M \
        --max-connections=32 \
        --performance-schema=OFF \
        --console >/tmp/mariadb.log 2>&1 &
    DB_PID=$!

    i=0
    while [ "$i" -lt 150 ]; do
        if mariadb-admin --socket=/run/mysqld/mysqld.sock ping --silent >/dev/null 2>&1; then
            break
        fi
        i=$((i + 1))
        sleep 0.1
    done

    # Configure R2 / S3 persistence if credentials are present
    if [ -n "$R2_BKT" ] && [ -n "$R2_AK" ] && [ -n "$R2_SK" ] && [ -n "$R2_EP" ]; then
        USE_R2=1
        export RCLONE_CONFIG_R2_TYPE=s3
        export RCLONE_CONFIG_R2_PROVIDER=Cloudflare
        export RCLONE_CONFIG_R2_ACCESS_KEY_ID="$R2_AK"
        export RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="$R2_SK"
        export RCLONE_CONFIG_R2_ENDPOINT="$R2_EP"
        export RCLONE_CONFIG_R2_REGION="${R2_REGION:-auto}"
        export RCLONE_CONFIG_R2_FORCE_PATH_STYLE=true
        R2_REMOTE_TARGET="r2:${R2_BKT}/${R2_PATH}"

        # Restore persisted database from R2 if replica exists!
        if rclone copyto "$R2_REMOTE_TARGET" /tmp/wp_restore.sql.gz --s3-no-check-bucket --retries 2 --low-level-retries 2 --contimeout 5s >/dev/null 2>&1; then
            echo "wpasm: restoring MariaDB from s3://${R2_BKT}/${R2_PATH}..." >&2
            if gunzip -c /tmp/wp_restore.sql.gz 2>/dev/null | grep -q "CREATE TABLE \`${WP_TABLE_PREFIX}options\`"; then
                gunzip -c /tmp/wp_restore.sql.gz | mariadb --socket=/run/mysqld/mysqld.sock --force "$WP_DB_NAME" >/dev/null 2>&1 || true
            else
                echo "wpasm: R2 snapshot is empty or invalid; keeping the seeded database" >&2
            fi
            rm -f /tmp/wp_restore.sql.gz
        else
            echo "wpasm: R2 persistence active (s3://${R2_BKT}/${R2_PATH}, interval=${R2_INTERVAL}s)" >&2
        fi
    fi

    SHOP_SEEDED=0   # set to 1 by any first-boot DB change below, so it is pushed to R2 immediately
    # WPASM_LOGIN_SLUG (a Worker secret, never committed): on a database with no saved
    # WPASM Security settings yet, activate the plugin and set its custom login slug.
    if [ -n "${WPASM_LOGIN_SLUG:-}" ]; then
        HAS_SEC=$(mariadb --socket=/run/mysqld/mysqld.sock -N -B "$WP_DB_NAME" \
            -e "SELECT COUNT(*) FROM ${WP_TABLE_PREFIX}options WHERE option_name='wpasm_security_settings';" 2>/dev/null || echo 1)
        SLUG_SAFE=$(printf '%s' "$WPASM_LOGIN_SLUG" | tr -cd 'A-Za-z0-9_-')
        if [ "$HAS_SEC" = "0" ] && [ -n "$SLUG_SAFE" ]; then
            echo "wpasm: enabling WPASM Security with custom login slug from WPASM_LOGIN_SLUG" >&2
            mariadb --socket=/run/mysqld/mysqld.sock "$WP_DB_NAME" -e "
                INSERT INTO ${WP_TABLE_PREFIX}options (option_name, option_value, autoload)
                    VALUES ('wpasm_security_settings', 'custom_login_slug=${SLUG_SAFE}', 'yes');
                UPDATE ${WP_TABLE_PREFIX}options SET option_value = IF(
                    option_value LIKE 'a:%:{%}',
                    CONCAT('a:', CAST(SUBSTRING_INDEX(SUBSTRING(option_value, 3), ':', 1) AS UNSIGNED) + 1, ':{',
                           SUBSTRING(option_value, LOCATE('{', option_value) + 1, LENGTH(option_value) - LOCATE('{', option_value) - 1),
                           'i:98;s:33:\"wpasm-security/wpasm-security.php\";}'),
                    'a:1:{i:0;s:33:\"wpasm-security/wpasm-security.php\";}')
                  WHERE option_name = 'active_plugins' AND option_value NOT LIKE '%wpasm-security.php%';" \
                >/dev/null 2>&1 && SHOP_SEEDED=1 || echo "wpasm: WPASM_LOGIN_SLUG bootstrap failed" >&2
        fi
    fi

    # One-time WP Shop demo store: runs only when the (seeded or R2-restored) DB has never
    # had the shop installed. IDs are offset past existing posts; active plugins are kept.
    if [ -f /opt/wp-asm/shop-demo.sql ] && [ "${WP_SHOP_DEMO:-1}" = "1" ]; then
        HAS_SHOP=$(mariadb --socket=/run/mysqld/mysqld.sock -N -B "$WP_DB_NAME" \
            -e "SELECT COUNT(*) FROM ${WP_TABLE_PREFIX}options WHERE option_name='shop_db_version';" 2>/dev/null || echo 1)
        if [ "$HAS_SHOP" = "0" ]; then
            echo "wpasm: installing WP Shop demo store..." >&2
            if mariadb --socket=/run/mysqld/mysqld.sock "$WP_DB_NAME" < /opt/wp-asm/shop-demo.sql >/tmp/shop-demo.log 2>&1; then
                SHOP_SEEDED=1
            else
                echo "wpasm: WP Shop demo install failed:" >&2
                cat /tmp/shop-demo.log >&2
            fi
        fi
    fi

    # Optional: sync siteurl/home when WP_SITEURL or VERCEL_URL is set
    SITE_URL="${WP_SITEURL:-}"
    if [ -z "$SITE_URL" ] && [ -n "${VERCEL_PROJECT_PRODUCTION_URL:-}" ]; then
        SITE_URL="https://${VERCEL_PROJECT_PRODUCTION_URL}"
    elif [ -z "$SITE_URL" ] && [ -n "${VERCEL_URL:-}" ]; then
        SITE_URL="https://${VERCEL_URL}"
    fi
    if [ -n "$SITE_URL" ]; then
        ESC_URL=$(printf '%s' "${SITE_URL%/}" | sed "s/'/''/g")
        mariadb --socket=/run/mysqld/mysqld.sock "$WP_DB_NAME" \
            -e "UPDATE ${WP_TABLE_PREFIX}options SET option_value='${ESC_URL}' WHERE option_name IN ('siteurl','home');" \
            >/dev/null 2>&1 || true
    fi

    # Start background R2 sync loop (zero R2 calls when DB checksum is unchanged!)
    if [ "$USE_R2" = "1" ]; then
        if [ "$SHOP_SEEDED" = "1" ]; then
            : > "$LAST_HASH_FILE"   # force first loop to persist the freshly installed shop to R2
        else
            db_checksum > "$LAST_HASH_FILE" || true
        fi
        (
            while true; do
                sleep "$R2_INTERVAL"
                r2_sync_if_changed || true
            done
        ) &
        SYNC_PID=$!
    fi
elif [ "${WP_DB_TLS:-0}" = "1" ]; then
    cat > /tmp/stunnel.conf <<EOF
foreground = yes
pid = /tmp/stunnel.pid
[mysql]
client = yes
accept = 127.0.0.1:3306
connect = ${WP_DB_HOST}:${WP_DB_PORT}
EOF
    stunnel /tmp/stunnel.conf >/tmp/stunnel.log 2>&1 &
    STUNNEL_PID=$!
    export WP_DB_HOST="127.0.0.1"
    export WP_DB_PORT="3306"
    sleep 0.2
else
    RESOLVED_IP=$(getent ahostsv4 "$WP_DB_HOST" 2>/dev/null | awk 'NR==1{print $1}')
    if [ -n "$RESOLVED_IP" ]; then
        export WP_DB_HOST="$RESOLVED_IP"
    fi
fi

# Auto-seed an empty external MySQL/MariaDB on first boot (zero manual SQL import!)
if [ -z "$DB_PID" ] && [ -f /opt/wp-asm/seed.sql ]; then
    if MYSQL_PWD="$WP_DB_PASS" mariadb -h "$WP_DB_HOST" -P "$WP_DB_PORT" -u "$WP_DB_USER" \
        --skip-ssl -N -B "$WP_DB_NAME" -e "SELECT 1;" >/dev/null 2>&1; then
        HAS_OPT=$(MYSQL_PWD="$WP_DB_PASS" mariadb -h "$WP_DB_HOST" -P "$WP_DB_PORT" -u "$WP_DB_USER" \
            --skip-ssl -N -B "$WP_DB_NAME" -e "SHOW TABLES LIKE '${WP_TABLE_PREFIX}options';" 2>/dev/null || true)
        if [ -z "$HAS_OPT" ]; then
            echo "wpasm: empty external DB detected, auto-seeding initial WPASM 1.5.2 schema..." >&2
            MYSQL_PWD="$WP_DB_PASS" mariadb -h "$WP_DB_HOST" -P "$WP_DB_PORT" -u "$WP_DB_USER" \
                --skip-ssl --force "$WP_DB_NAME" < /opt/wp-asm/seed.sql >/dev/null 2>&1 || true
            SITE_URL="${WP_SITEURL:-}"
            if [ -z "$SITE_URL" ] && [ -n "${VERCEL_PROJECT_PRODUCTION_URL:-}" ]; then
                SITE_URL="https://${VERCEL_PROJECT_PRODUCTION_URL}"
            elif [ -z "$SITE_URL" ] && [ -n "${VERCEL_URL:-}" ]; then
                SITE_URL="https://${VERCEL_URL}"
            fi
            ESC_URL=$(printf '%s' "${SITE_URL%/}" | sed "s/'/''/g")
            MYSQL_PWD="$WP_DB_PASS" mariadb -h "$WP_DB_HOST" -P "$WP_DB_PORT" -u "$WP_DB_USER" \
                --skip-ssl "$WP_DB_NAME" \
                -e "UPDATE ${WP_TABLE_PREFIX}options SET option_value='${ESC_URL}' WHERE option_name IN ('siteurl','home');" \
                >/dev/null 2>&1 || true
        fi
    fi
fi

/usr/local/bin/wp-fcgi &
WP_PID=$!
wait "$WP_PID"
STATUS=$?
cleanup
exit "$STATUS"
