#define _GNU_SOURCE
#include <arpa/inet.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

typedef struct {
    const char *host;
    int port;
    const char *req;
    size_t req_len;
    int pipeline;
    int expect_304;
    double duration_sec;
    uint64_t ok;
    uint64_t err;
    uint64_t bytes;
} Worker;

static double now_sec(void) {
    struct timeval tv;
    gettimeofday(&tv, NULL);
    return tv.tv_sec + tv.tv_usec * 1e-6;
}

static int connect_sock(const char *ip, int port) {
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    int one = 1;
    int buf_sz = 1048576;
    setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof(one));
    setsockopt(fd, SOL_SOCKET, SO_RCVBUF, &buf_sz, sizeof(buf_sz));
    setsockopt(fd, SOL_SOCKET, SO_SNDBUF, &buf_sz, sizeof(buf_sz));
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    sa.sin_port = htons((uint16_t)port);
    inet_pton(AF_INET, ip, &sa.sin_addr);
    if (connect(fd, (struct sockaddr *)&sa, sizeof(sa)) < 0) {
        close(fd);
        return -1;
    }
    return fd;
}

static void *run_worker(void *arg) {
    Worker *w = (Worker *)arg;
    size_t buf_cap = 2 * 1024 * 1024;
    char *buf = malloc(buf_cap);
    size_t burst_len = w->req_len * (size_t)w->pipeline;
    char *burst = malloc(burst_len);
    for (int i = 0; i < w->pipeline; i++) {
        memcpy(burst + i * w->req_len, w->req, w->req_len);
    }

    double end_t = now_sec() + w->duration_sec;
    int fd = -1;
    size_t got = 0;
    size_t pos = 0;
    while (now_sec() < end_t) {
        if (fd < 0) {
            fd = connect_sock(w->host, w->port);
            got = 0;
            pos = 0;
            if (fd < 0) { w->err++; usleep(1000); continue; }
        }
        size_t sent = 0;
        while (sent < burst_len) {
            ssize_t n = send(fd, burst + sent, burst_len - sent, 0);
            if (n <= 0) { close(fd); fd = -1; break; }
            sent += (size_t)n;
        }
        if (fd < 0) { w->err += (uint64_t)w->pipeline; continue; }

        int parsed = 0;
        int close_after = 0;
        while (parsed < w->pipeline) {
            // O(1) zero-copy cursor over buffered responses
            while (parsed < w->pipeline && (got - pos) >= 4) {
                char *cur = buf + pos;
                size_t rem = got - pos;
                size_t scan_lim = rem < 2048 ? rem : 2048;
                char *hdr_end = memmem(cur, scan_lim, "\r\n\r\n", 4);
                if (!hdr_end) break;
                size_t hlen = (size_t)(hdr_end - cur) + 4;
                long clen = -1;
                int chunked = 0;
                char saved = hdr_end[0];
                hdr_end[0] = 0;
                char *cl = strcasestr(cur, "\r\nContent-Length:");
                if (cl) clen = strtol(cl + 17, NULL, 10);
                if (strcasestr(cur, "\r\nTransfer-Encoding: chunked")) chunked = 1;
                if (strcasestr(cur, "\r\nConnection: close")) close_after = 1;
                hdr_end[0] = saved;

                size_t total = 0;
                int is_304 = (memcmp(cur, "HTTP/1.1 304", 12) == 0 || memcmp(cur, "HTTP/1.0 304", 12) == 0);
                if (is_304) {
                    total = hlen;
                } else if (clen >= 0) {
                    if (rem < hlen + (size_t)clen) break;
                    total = hlen + (size_t)clen;
                } else if (chunked) {
                    char *ce = memmem(cur + hlen, rem - hlen, "\r\n0\r\n\r\n", 7);
                    if (!ce) break;
                    total = (size_t)(ce - cur) + 7;
                } else {
                    break;
                }

                if ((w->expect_304 && is_304) ||
                    (!w->expect_304 && (memcmp(cur, "HTTP/1.1 200", 12) == 0 || memcmp(cur, "HTTP/1.0 200", 12) == 0))) {
                    w->ok++;
                    w->bytes += total;
                } else {
                    w->err++;
                }
                parsed++;
                pos += total;
            }
            if (pos == got) {
                pos = 0;
                got = 0;
            } else if (pos > 0) {
                size_t rem = got - pos;
                memmove(buf, buf + pos, rem);
                pos = 0;
                got = rem;
            }
            if (parsed >= w->pipeline) break;
            if (got >= buf_cap - 1) { close(fd); fd = -1; w->err++; break; }
            ssize_t n = recv(fd, buf + got, buf_cap - 1 - got, 0);
            if (n <= 0) { close(fd); fd = -1; w->err += (uint64_t)(w->pipeline - parsed); break; }
            got += (size_t)n;
        }
        if (close_after && fd >= 0) { close(fd); fd = -1; got = 0; pos = 0; }
    }
    if (fd >= 0) close(fd);
    free(burst);
    free(buf);
    return NULL;
}

int main(int argc, char **argv) {
    if (argc < 6) {
        fprintf(stderr, "Usage: %s <ip> <port> <path> <threads> <seconds> [cookie] [gzip:0|1] [pipeline:1..128]\n", argv[0]);
        return 2;
    }
    const char *ip = argv[1];
    int port = atoi(argv[2]);
    const char *path = argv[3];
    int nthr = atoi(argv[4]);
    double secs = atof(argv[5]);
    const char *cookie = argc >= 7 ? argv[6] : "";
    int use_gzip = argc >= 8 ? atoi(argv[7]) : 0;
    int pipeline = argc >= 9 ? atoi(argv[8]) : 1;
    const char *if_none_match = argc >= 10 ? argv[9] : "";
    if (pipeline < 1) pipeline = 1;
    if (pipeline > 128) pipeline = 128;

    char req[2048];
    int n = snprintf(req, sizeof(req), "GET %s HTTP/1.1\r\nHost: %s:%d\r\n", path, ip, port);
    if (cookie[0]) n += snprintf(req + n, sizeof(req) - (size_t)n, "Cookie: %s\r\n", cookie);
    if (use_gzip)  n += snprintf(req + n, sizeof(req) - (size_t)n, "Accept-Encoding: gzip\r\n");
    if (if_none_match[0]) n += snprintf(req + n, sizeof(req) - (size_t)n, "If-None-Match: %s\r\n", if_none_match);
    n += snprintf(req + n, sizeof(req) - (size_t)n, "Connection: keep-alive\r\n\r\n");

    size_t rlen = (size_t)n;
    pthread_t *th = calloc((size_t)nthr, sizeof(pthread_t));
    Worker *ws = calloc((size_t)nthr, sizeof(Worker));
    double t0 = now_sec();
    for (int i = 0; i < nthr; i++) {
        ws[i].host = ip; ws[i].port = port; ws[i].req = req; ws[i].req_len = rlen;
        ws[i].pipeline = pipeline; ws[i].expect_304 = if_none_match[0] ? 1 : 0;
        ws[i].duration_sec = secs;
        pthread_create(&th[i], NULL, run_worker, &ws[i]);
    }
    uint64_t ok = 0, err = 0, bytes = 0;
    for (int i = 0; i < nthr; i++) {
        pthread_join(th[i], NULL);
        ok += ws[i].ok; err += ws[i].err; bytes += ws[i].bytes;
    }
    double dt = now_sec() - t0;
    printf("%.1f req/s (%llu ok, %llu err, %.1f MB/s, %.2fs)\n",
           ok / dt, (unsigned long long)ok, (unsigned long long)err,
           (bytes / (1024.0 * 1024.0)) / dt, dt);
    free(th); free(ws);
    return 0;
}
