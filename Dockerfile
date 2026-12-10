# One-click Cloud Dockerfile for Vercel Containers, Cloudflare Containers, Fly.io, Railway & Docker.
#
# - Builds our zero-libc x86-64 NASM WPASM 1.5.2 binary (/usr/local/bin/wp-fcgi)
# - Pre-seeds an embedded MariaDB database at image build time so the container works
#   out of the box with ZERO external DB configuration (instant cold boot!).
# - Automatically switches to an external MySQL/MariaDB (with optional TLS via stunnel)
#   whenever WP_DB_HOST is set.
# - Listens on $PORT (injected by Vercel / Cloud Run / Railway) or 8080 by default.
#
# For the ultra-minimal 3 MB FROM scratch image (external MySQL only), see deploy/Dockerfile.prod.

FROM alpine:3.21 AS builder
RUN apk add --no-cache nasm binutils bash
WORKDIR /src
COPY build.sh ./
COPY src ./src
RUN ./build.sh build && \
    readelf -d build/wp-fcgi | grep -q "There is no dynamic section"

FROM alpine:3.21
RUN apk add --no-cache mariadb mariadb-client stunnel rclone && \
    sed -i 's/^[[:space:]]*skip-networking/#skip-networking/' /etc/my.cnf.d/mariadb-server.cnf && \
    mkdir -p /run/mysqld /var/www/wordpress /opt/wp-asm && \
    chown -R mysql:mysql /run/mysqld /var/lib/mysql

COPY --from=builder /src/build/wp-fcgi /usr/local/bin/wp-fcgi
COPY static/ /var/www/wordpress/
COPY deploy/seed.sql /opt/wp-asm/seed.sql
COPY deploy/shop/shop-demo.sql /opt/wp-asm/shop-demo.sql
COPY deploy/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Pre-initialize and seed MariaDB at build time so cold starts take < 0.5s!
RUN mariadb-install-db --user=mysql --datadir=/var/lib/mysql --skip-test-db >/dev/null && \
    mariadbd --user=mysql --datadir=/var/lib/mysql --socket=/run/mysqld/mysqld.sock \
      --skip-networking --sql-mode="" --innodb-use-native-aio=0 & \
    PID=$! && \
    for i in $(seq 1 100); do \
      mariadb-admin --socket=/run/mysqld/mysqld.sock ping --silent >/dev/null 2>&1 && break; \
      sleep 0.1; \
    done && \
    mariadb --socket=/run/mysqld/mysqld.sock -e " \
      CREATE DATABASE IF NOT EXISTS wordpress; \
      CREATE USER 'wp'@'127.0.0.1' IDENTIFIED VIA mysql_native_password USING PASSWORD('wppass'); \
      CREATE USER 'wp'@'localhost' IDENTIFIED VIA mysql_native_password USING PASSWORD('wppass'); \
      GRANT ALL PRIVILEGES ON wordpress.* TO 'wp'@'127.0.0.1'; \
      GRANT ALL PRIVILEGES ON wordpress.* TO 'wp'@'localhost'; \
      FLUSH PRIVILEGES;" && \
    mariadb --socket=/run/mysqld/mysqld.sock --force wordpress < /opt/wp-asm/seed.sql && \
    mariadb --socket=/run/mysqld/mysqld.sock wordpress -e " \
      UPDATE wp_options SET option_value='' WHERE option_name IN ('siteurl','home');" && \
    mariadb-admin --socket=/run/mysqld/mysqld.sock shutdown && \
    wait "$PID"

WORKDIR /var/www/wordpress
ENV TZ=UTC \
    WP_HTTP_PORT=8080 \
    WP_TURBO=1 \
    WP_FCGI_CHILDREN=4 \
    WP_ABSPATH=/var/www/wordpress/
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
