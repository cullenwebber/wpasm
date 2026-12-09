#define _GNU_SOURCE
#include <arpa/inet.h>
#include <netdb.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

#define HIST_US 200000

typedef struct {
    struct in_addr addr;
    int port;
    const char *req;
    size_t req_len;
    int pipeline;
    double duration_sec;
    uint64_t ok;
    uint64_t err;
    uint64_t bytes;
    uint64_t *hist;
    uint64_t hist_over;
    uint64_t hist_total;
} Worker;

static inline uint64_t now_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static int connect_sock(struct in_addr addr, int port) {
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    int one = 1, buf_sz = 1048576;
    setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof(one));
    setsockopt(fd, SOL_SOCKET, SO_RCVBUF, &buf_sz, sizeof(buf_sz));
    setsockopt(fd, SOL_SOCKET, SO_SNDBUF, &buf_sz, sizeof(buf_sz));
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof(sa));
    sa.sin_family = AF_INET;
    sa.sin_port = htons((uint16_t)port);
    sa.sin_addr = addr;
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
    for (int i = 0; i < w->pipeline; i++) memcpy(burst + i * w->req_len, w->req, w->req_len);

    uint64_t end_ns = now_ns() + (uint64_t)(w->duration_sec * 1e9);
    int fd = -1;
    size_t got = 0, pos = 0;
    while (now_ns() < end_ns) {
        if (fd < 0) {
            fd = connect_sock(w->addr, w->port);
            got = 0; pos = 0;
            if (fd < 0) { w->err++; usleep(1000); continue; }
        }
        uint64_t req_t0 = now_ns();
        size_t sent = 0;
        while (sent < burst_len) {
            ssize_t n = send(fd, burst + sent, burst_len - sent, 0);
            if (n <= 0) { close(fd); fd = -1; break; }
            sent += (size_t)n;
        }
        if (fd < 0) { w->err += (uint64_t)w->pipeline; continue; }

        int parsed = 0, close_after = 0;
        while (parsed < w->pipeline) {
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
                int is_304 = (memcmp(cur, "HTTP/1.1 304", 12) == 0);
                if (is_304) total = hlen;
                else if (clen >= 0) {
                    if (rem < hlen + (size_t)clen) break;
                    total = hlen + (size_t)clen;
                } else if (chunked) {
                    char *ce = memmem(cur + hlen, rem - hlen, "\r\n0\r\n\r\n", 7);
                    if (!ce) break;
                    total = (size_t)(ce - cur) + 7;
                } else break;

                if (memcmp(cur, "HTTP/1.1 200", 12) == 0 || memcmp(cur, "HTTP/1.0 200", 12) == 0 || is_304) {
                    w->ok++;
                    w->bytes += total;
                } else {
                    w->err++;
                }
                parsed++;
                pos += total;
            }
            if (pos == got) { pos = 0; got = 0; }
            else if (pos > 0) { size_t rem = got - pos; memmove(buf, buf + pos, rem); pos = 0; got = rem; }
            if (parsed >= w->pipeline) break;
            if (got >= buf_cap - 1) { close(fd); fd = -1; w->err++; break; }
            ssize_t n = recv(fd, buf + got, buf_cap - 1 - got, 0);
            if (n <= 0) { close(fd); fd = -1; w->err += (uint64_t)(w->pipeline - parsed); break; }
            got += (size_t)n;
        }
        uint64_t us = (now_ns() - req_t0) / 1000ULL;
        if (us < HIST_US) w->hist[us]++;
        else w->hist_over++;
        w->hist_total++;
        if (close_after && fd >= 0) { close(fd); fd = -1; got = 0; pos = 0; }
    }
    if (fd >= 0) close(fd);
    free(burst); free(buf);
    return NULL;
}

static uint64_t pct_us(const uint64_t *h, uint64_t total, double p) {
    if (total == 0) return 0;
    uint64_t target = (uint64_t)(total * p);
    uint64_t acc = 0;
    for (uint64_t i = 0; i < HIST_US; i++) {
        acc += h[i];
        if (acc >= target) return i;
    }
    return HIST_US;
}

int main(int argc, char **argv) {
    if (argc < 6) return 2;
    const char *host = argv[1];
    int port = atoi(argv[2]);
    const char *path = argv[3];
    int nthr = atoi(argv[4]);
    double secs = atof(argv[5]);
    int use_gzip = argc >= 7 ? atoi(argv[6]) : 1;
    int pipeline = argc >= 8 ? atoi(argv[7]) : 1;

    struct hostent *he = gethostbyname(host);
    if (!he) { perror("gethostbyname"); return 1; }
    struct in_addr addr;
    memcpy(&addr, he->h_addr_list[0], sizeof(addr));

    char req[1024];
    int n = snprintf(req, sizeof(req), "GET %s HTTP/1.1\r\nHost: %s:%d\r\n", path, host, port);
    if (use_gzip) n += snprintf(req + n, sizeof(req) - (size_t)n, "Accept-Encoding: gzip\r\n");
    n += snprintf(req + n, sizeof(req) - (size_t)n, "Connection: keep-alive\r\n\r\n");

    pthread_t *th = calloc((size_t)nthr, sizeof(pthread_t));
    Worker *ws = calloc((size_t)nthr, sizeof(Worker));
    uint64_t t0 = now_ns();
    for (int i = 0; i < nthr; i++) {
        ws[i].addr = addr; ws[i].port = port; ws[i].req = req; ws[i].req_len = (size_t)n;
        ws[i].pipeline = pipeline; ws[i].duration_sec = secs;
        ws[i].hist = calloc(HIST_US, sizeof(uint64_t));
        pthread_create(&th[i], NULL, run_worker, &ws[i]);
    }
    uint64_t ok = 0, err = 0, bytes = 0, htot = 0;
    uint64_t *agg = calloc(HIST_US, sizeof(uint64_t));
    for (int i = 0; i < nthr; i++) {
        pthread_join(th[i], NULL);
        ok += ws[i].ok; err += ws[i].err; bytes += ws[i].bytes; htot += ws[i].hist_total;
        for (int j = 0; j < HIST_US; j++) agg[j] += ws[i].hist[j];
        free(ws[i].hist);
    }
    double dt = (now_ns() - t0) / 1e9;
    printf("c=%d p=%d rps=%.1f ok=%llu err=%llu mbs=%.1f p50_us=%llu p95_us=%llu p99_us=%llu\n",
           nthr, pipeline, ok / dt, (unsigned long long)ok, (unsigned long long)err,
           (bytes / (1024.0 * 1024.0)) / dt,
           (unsigned long long)pct_us(agg, htot, 0.50),
           (unsigned long long)pct_us(agg, htot, 0.95),
           (unsigned long long)pct_us(agg, htot, 0.99));
    free(agg); free(th); free(ws);
    return 0;
}
