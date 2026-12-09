; ============================================================================
; src/runtime/http_server.asm — Native Multi-Worker epoll HTTP/1.1 Keep-Alive
; Server with Zero-Alloc Shared-Memory Turbo Cache Fast Path (Zero libc)
;
; Enabled when WP_HTTP_PORT > 0 (e.g., WP_HTTP_PORT=80).
; Each preforked worker binds SO_REUSEPORT on WP_HTTP_PORT and runs an
; epoll_wait loop over up to 512 simultaneous keep-alive connections.
;
; Fast path (WP_TURBO=1 GET hit):
;   epoll_wait -> read -> inline parse GET/Host/Cookie -> turbo_lookup_http
;   -> single sys_write_all(prebuilt HTTP/1.1 wire response)
;   (Zero arena alloc, zero MySQL, zero regex, zero Nginx/FastCGI hop!)
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern g_arena_req, g_resp_body, g_turbo_shm
extern g_abspath
extern arena_reset, req_alloc
extern rt_memcpy, rt_memmove, rt_memset, rt_memcmp, rt_strlen
extern sys_socket, sys_setsockopt, sys_bind, sys_listen, sys_accept, sys_close
extern sys_read, sys_read_exact, sys_write_all, sys_writev_all, sys_ignore_sigpipe
extern sys_time_mono, g_shutdown_flag
extern sys_fcntl, sys_epoll_create1, sys_epoll_ctl, sys_epoll_wait
extern sys_mmap, sys_munmap, sys_io_uring_setup, sys_io_uring_enter
extern sys_open, sys_fstat
extern wp_request_guard
extern buf_init, buf_append, buf_append_cstr, buf_append_u64, buf_to_str
extern str_new, str_empty, str_from_cstr
extern arr_new, arr_set_str, zval_str
extern http_init_request, http_build_http11_headers, http_cleanup_uploads
extern turbo_lookup_http, turbo_store, turbo_is_cacheable_uri, turbo_hash, rt_gzip_compress

%define CONN_MAX            512
%define CONN_IDLE_SECS      60
%define CONN_BUF_CAP        32752
%define CONN_SIZE           32768
%define CONN_IN_LEN         0
%define CONN_ACTIVE         8
%define CONN_BUF            16
%define BATCH_IOV_MAX       128

; Per-worker lockless L1 raw-request cache (256 direct-mapped slots = 144 KiB in .bss)
; Maps exact raw HTTP/1.1 GET request bytes -> (wire_ptr, wire_len) in g_turbo_shm.
; Validated on every lookup by g_turbo_shm->db_gen + exact rt_memcmp (100% sound).
%define L1_SLOTS            256
%define L1_SLOT_MASK        255
%define L1_SLOT_SIZE        576
%define L1_MAX_REQ          512
%define L1_GEN              0
%define L1_HASH             8
%define L1_WIRE_PTR         16
%define L1_WIRE_LEN         24
%define L1_REQ_LEN          32
%define L1_REQ_BYTES        64

; io_uring ring parameters & user_data tags
%define URING_ENTRIES       256
%define UD_TAG_MASK         0xFF
%define UD_ACCEPT           1
%define UD_RECV             2
%define UD_WRITEV           3

; x86-64 Linux struct epoll_event is 12 bytes (packed: +0 uint32 events, +4 uint64 data)
%define EPOLL_EV_SIZE       12
%define EPOLL_MAX_EVENTS    64

section .rodata
s_k_method:         db "REQUEST_METHOD", 0
s_k_uri:            db "REQUEST_URI", 0
s_k_qs:             db "QUERY_STRING", 0
s_k_script_name:    db "SCRIPT_NAME", 0
s_k_script_file:    db "SCRIPT_FILENAME", 0
s_k_doc_root:       db "DOCUMENT_ROOT", 0
s_k_proto:          db "SERVER_PROTOCOL", 0
s_k_gw:             db "GATEWAY_INTERFACE", 0
s_k_sname:          db "SERVER_NAME", 0
s_k_sport:          db "SERVER_PORT", 0
s_k_raddr:          db "REMOTE_ADDR", 0
s_k_https:          db "HTTPS", 0
s_v_on:             db "on", 0
s_k_http_host:      db "HTTP_HOST", 0
s_k_http_cookie:    db "HTTP_COOKIE", 0
s_k_http_ua:        db "HTTP_USER_AGENT", 0
s_k_http_referer:   db "HTTP_REFERER", 0
s_k_http_ifmod:     db "HTTP_IF_MODIFIED_SINCE", 0
s_k_http_ifnone:    db "HTTP_IF_NONE_MATCH", 0
s_k_http_accept:    db "HTTP_ACCEPT", 0
s_k_ctype:          db "CONTENT_TYPE", 0
s_k_clen:           db "CONTENT_LENGTH", 0
s_v_http11:         db "HTTP/1.1", 0
s_v_cgi11:          db "CGI/1.1", 0
s_v_127:            db "127.0.0.1", 0
s_v_index_php:      db "/index.php", 0
s_v_index_tail:     db "index.php", 0
s_404_resp:         db "HTTP/1.1 404 Not Found", 13, 10, "Content-Type: text/plain", 13, 10, "Content-Length: 9", 13, 10, "Connection: keep-alive", 13, 10, 13, 10, "Not Found"
s_404_resp_len      equ $ - s_404_resp
s_400_resp:         db "HTTP/1.1 400 Bad Request", 13, 10, "Content-Length: 11", 13, 10, "Connection: close", 13, 10, 13, 10, "Bad Request"
s_400_resp_len      equ $ - s_400_resp
s_healthz_resp:     db "HTTP/1.1 200 OK", 13, 10, "Content-Type: text/plain", 13, 10, "Content-Length: 2", 13, 10, "Connection: keep-alive", 13, 10, 13, 10, "ok"
s_healthz_resp_len  equ $ - s_healthz_resp

; Static MIME types
s_ct_css:           db "text/css", 0
s_ct_js:            db "application/javascript", 0
s_ct_png:           db "image/png", 0
s_ct_jpg:           db "image/jpeg", 0
s_ct_gif:           db "image/gif", 0
s_ct_ico:           db "image/x-icon", 0
s_ct_html:          db "text/html", 0
s_ct_txt:           db "text/plain", 0
s_ct_bin:           db "application/octet-stream", 0
s_static_hdr1:      db "HTTP/1.1 200 OK", 13, 10, "Content-Type: ", 0
s_static_hdr2:      db 13, 10, "Cache-Control: public, max-age=3600", 13, 10, "ETag: ", 0
s_static_hdr_gz:    db 13, 10, "Content-Encoding: gzip", 13, 10, "Vary: Accept-Encoding", 0
s_static_hdr_cl:    db 13, 10, "Content-Length: ", 0
s_static_hdr3:      db 13, 10, "Connection: keep-alive", 13, 10, 13, 10, 0
s_etag_prefix:      db "ETag: ", 0
s_304_pre:          db "HTTP/1.1 304 Not Modified", 13, 10, "ETag: ", 0
s_304_suf:          db 13, 10, "Vary: Accept-Encoding", 13, 10, "Connection: keep-alive", 13, 10, 13, 10, 0
s_hex_digits:       db "0123456789abcdef"
align 16
splat_0a:           times 16 db 0x0A

section .bss
alignb 16
g_http_conns:       resb (CONN_MAX * CONN_SIZE)
g_http_events:      resb (EPOLL_MAX_EVENTS * EPOLL_EV_SIZE)
g_batch_iov:        resb (BATCH_IOV_MAX * 16)
g_batch_cnt:        resq 1
g_http_port_num:    resq 1
g_http_port_str:    resb 16
g_conn_last_seen:   resq CONN_MAX
g_now_mono:         resq 1
g_last_reap_mono:   resq 1
alignb 64
g_l1_cache:         resb (L1_SLOTS * L1_SLOT_SIZE)
g_l1_last_slot:     resq 1
; Per-connection async iovec storage for io_uring IORING_OP_WRITEV (512 * 128 * 16 = 1 MiB demand-paged)
alignb 16
g_uring_iov:        resb (CONN_MAX * BATCH_IOV_MAX * 16)
g_uring_iov_cnt:    resq CONN_MAX
g_uring_iov_idx:    resq CONN_MAX
g_uring_close:      resb CONN_MAX
alignb 8
; io_uring ring descriptors
g_ur_fd:            resq 1
g_ur_sq_ring:       resq 1
g_ur_cq_ring:       resq 1
g_ur_sqes:          resq 1
g_ur_sq_head:       resq 1
g_ur_sq_tail:       resq 1
g_ur_sq_mask:       resq 1
g_ur_sq_array:      resq 1
g_ur_cq_head:       resq 1
g_ur_cq_tail:       resq 1
g_ur_cq_mask:       resq 1
g_ur_cqes:          resq 1
g_ur_pending:       resq 1

section .text

; ============================================================================
; Helper: _http_flush_batch(int64_t fd) -> 0 ok, -1 err
; Flushes all queued pipelined turbo cache-hit responses in ONE writev(2)!
; ============================================================================
_http_flush_batch:
    mov rdx, [g_batch_cnt]
    test rdx, rdx
    jz .ok
    mov qword [g_batch_cnt], 0
    lea rsi, [g_batch_iov]
    jmp sys_writev_all
.ok:
    xor eax, eax
    ret

; Helper: _contains_gzip(const uint8_t *p, uint64_t len) -> 1 if "gzip" substring found (CI), else 0
_contains_gzip:
    cmp rsi, 4
    jb .no
    sub rsi, 3
    xor ecx, ecx
.l:
    cmp rcx, rsi
    jae .no
    mov eax, dword [rdi + rcx]
    or eax, 0x20202020
    cmp eax, 0x70697A67         ; "gzip" little-endian
    je .yes
    inc rcx
    jmp .l
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ============================================================================
; Helper: _find_crlfcrlf(const uint8_t *buf, uint64_t len) -> offset AFTER \r\n\r\n, or -1
; SSE2 16-byte SIMD scanner: searches for 0x0A ('\n') 16 bytes at a time,
; then validates dword [buf + pos - 3] == 0x0A0D0A0D ("\r\n\r\n").
; ============================================================================
_find_crlfcrlf:
    cmp rsi, 4
    jb .nf
    movdqa xmm1, [splat_0a]
    xor ecx, ecx
    mov r9, rsi
    sub r9, 16
    jb .scalar_prep             ; len < 16 -> scalar tail
.simd_loop:
    movdqu xmm0, [rdi + rcx]
    pcmpeqb xmm0, xmm1
    pmovmskb eax, xmm0
    test eax, eax
    jz .simd_next
.bit_loop:
    bsf edx, eax
    lea r10, [rcx + rdx]        ; index of '\n'
    cmp r10, 3
    jb .bit_next
    cmp dword [rdi + r10 - 3], 0x0A0D0A0D
    je .found_r10
.bit_next:
    lea r8d, [eax - 1]
    and eax, r8d
    jnz .bit_loop
.simd_next:
    add rcx, 16
    cmp rcx, r9
    jbe .simd_loop
.scalar_prep:
    ; Rewind 3 bytes if rcx >= 3 so a boundary-spanning \r\n\r\n is never missed
    cmp rcx, 3
    jb .scalar_go
    sub rcx, 3
.scalar_go:
    sub rsi, 3
.loop:
    cmp rcx, rsi
    jae .nf
    cmp dword [rdi + rcx], 0x0A0D0A0D
    je .found
    inc rcx
    jmp .loop
.found_r10:
    lea rax, [r10 + 1]
    ret
.found:
    lea rax, [rcx + 4]
    ret
.nf:
    mov rax, -1
    ret

; ============================================================================
; Helper: _l1_store(req_ptr, req_len, wire_ptr, wire_len, gen)
; Populates per-worker direct-mapped L1 raw-request cache slot and sets g_l1_last_slot.
; ============================================================================
_l1_store:
    cmp rsi, L1_MAX_REQ
    ja .ret_skip
    test rsi, rsi
    jz .ret_skip
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; req_ptr
    mov r13, rsi                ; req_len
    mov r14, rdx                ; wire_ptr
    mov r15, rcx                ; wire_len
    mov rbx, r8                 ; gen
    call turbo_hash             ; rax = hash(req_ptr, req_len)
    mov r8, rax                 ; save hash
    and rax, L1_SLOT_MASK
    imul rax, L1_SLOT_SIZE
    lea r9, [g_l1_cache + rax]  ; slot*
    mov qword [r9 + L1_GEN], 0  ; mark invalid during copy
    mov [r9 + L1_HASH], r8
    mov [r9 + L1_WIRE_PTR], r14
    mov [r9 + L1_WIRE_LEN], r15
    mov [r9 + L1_REQ_LEN], r13
    push r9
    sub rsp, 8
    lea rdi, [r9 + L1_REQ_BYTES]
    mov rsi, r12
    mov rdx, r13
    call rt_memcpy
    add rsp, 8
    pop r9
    ; Verify db_gen has not bumped since lookup before publishing
    mov rax, [g_turbo_shm]
    test rax, rax
    jz .done_pop
    cmp [rax], rbx
    jne .done_pop
    mov [r9 + L1_GEN], rbx
    mov [g_l1_last_slot], r9
.done_pop:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_skip:
    ret

; ============================================================================
; Helper: _hdr_ci_eq(const uint8_t *a, const uint8_t *lit_lower, uint64_t len) -> 1 eq, 0 ne
; ============================================================================
_hdr_ci_eq:
    xor ecx, ecx
.l:
    cmp rcx, rdx
    jae .yes
    mov al, [rdi + rcx]
    cmp al, 'A'
    jb .c
    cmp al, 'Z'
    ja .c
    or al, 0x20
.c:
    cmp al, [rsi + rcx]
    jne .no
    inc rcx
    jmp .l
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ============================================================================
; Helper: _parse_u64_ascii(const uint8_t *p, uint64_t len) -> uint64_t
; ============================================================================
_parse_u64_ascii:
    xor eax, eax
    xor ecx, ecx
.l:
    cmp rcx, rsi
    jae .done
    movzx edx, byte [rdi + rcx]
    cmp dl, '0'
    jb .done
    cmp dl, '9'
    ja .done
    sub edx, '0'
    imul rax, 10
    add rax, rdx
    inc rcx
    jmp .l
.done:
    ret

; ============================================================================
; Helper: _fmt_hex_u64(char *dst, uint64_t val) -> len (1..16 lowercase hex chars)
; ============================================================================
_fmt_hex_u64:
    test rsi, rsi
    jnz .nz
    mov byte [rdi], '0'
    mov eax, 1
    ret
.nz:
    sub rsp, 24
    xor ecx, ecx
    lea r8, [s_hex_digits]
.loop:
    test rsi, rsi
    jz .rev
    mov rax, rsi
    and eax, 15
    mov dl, [r8 + rax]
    mov [rsp + rcx], dl
    inc rcx
    shr rsi, 4
    jmp .loop
.rev:
    mov rax, rcx                ; return len
    xor edx, edx
.rl:
    dec rcx
    mov r9b, [rsp + rcx]
    mov [rdi + rdx], r9b
    inc rdx
    test rcx, rcx
    jnz .rl
    add rsp, 24
    ret

; ============================================================================
; Helper: _fmt_etag(char *dst, uint64_t hi, uint64_t lo) -> len
; Formats weak HTTP/1.1 ETag: W/"<hex_hi>-<hex_lo>"
; ============================================================================
_fmt_etag:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; dst
    mov r12, rsi                ; hi
    mov r13, rdx                ; lo
    mov byte [rbx + 0], 'W'
    mov byte [rbx + 1], '/'
    mov byte [rbx + 2], '"'
    lea rdi, [rbx + 3]
    mov rsi, r12
    call _fmt_hex_u64
    lea r12, [rax + 3]          ; cur len
    mov byte [rbx + r12], '-'
    inc r12
    lea rdi, [rbx + r12]
    mov rsi, r13
    call _fmt_hex_u64
    add r12, rax
    mov byte [rbx + r12], '"'
    inc r12
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Helper: _extract_existing_etag(hdr_ptr, hdr_len, out_buf) -> len (0 if none)
; Checks if WP already emitted an "ETag:" header (e.g. wp-rss2.php) so we reuse
; it verbatim instead of emitting a duplicate ETag header!
; ============================================================================
_extract_existing_etag:
    cmp rsi, 8
    jb .none
    xor ecx, ecx
    lea r8, [rsi - 6]
.scan:
    cmp rcx, r8
    jae .none
    cmp byte [rdi + rcx], 10    ; '\n'
    jne .next
    mov eax, dword [rdi + rcx + 1]
    or eax, 0x20202020
    cmp eax, 0x67617465         ; "etag" little-endian
    jne .next
    cmp byte [rdi + rcx + 5], ':'
    jne .next
    add rcx, 6
.trim:
    cmp rcx, rsi
    jae .none
    mov al, [rdi + rcx]
    cmp al, ' '
    je .t_i
    cmp al, 9
    je .t_i
    jmp .copy
.t_i:
    inc rcx
    jmp .trim
.copy:
    xor r9d, r9d
.cloop:
    cmp rcx, rsi
    jae .cdone
    mov al, [rdi + rcx]
    cmp al, 13
    je .cdone
    cmp al, 10
    je .cdone
    cmp r9d, 48
    jae .none                   ; too long
    mov [rdx + r9], al
    inc r9d
    inc rcx
    jmp .cloop
.cdone:
    mov rax, r9
    ret
.next:
    inc rcx
    jmp .scan
.none:
    xor eax, eax
    ret

; ============================================================================
; Helper: _inject_etag(hdr_ptr, hdr_len, etag_ptr, etag_len, &out_len) -> new_hdr_ptr
; Inserts "ETag: <etag>\r\n" right before the final "\r\n" of HTTP/1.1 headers.
; ============================================================================
_inject_etag:
    cmp rsi, 4
    jb .fail
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; hdr_ptr
    mov r12, rsi                ; hdr_len
    mov r13, rdx                ; etag_ptr
    mov r14, rcx                ; etag_len
    mov r15, r8                 ; &out_len
    lea rdi, [r12 + r14 + 8]    ; + "ETag: " (6) + "\r\n" (2)
    call req_alloc
    test rax, rax
    jz .fail_pop
    push rax
    sub rsp, 8
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [r12 - 2]          ; up to (excluding) final \r\n
    call rt_memcpy
    mov rdi, [rsp + 8]
    lea rdi, [rdi + r12 - 2]
    lea rsi, [s_etag_prefix]
    mov edx, 6
    call rt_memcpy
    mov rdi, [rsp + 8]
    lea rdi, [rdi + r12 + 4]
    mov rsi, r13
    mov rdx, r14
    call rt_memcpy
    mov rax, [rsp + 8]
    lea rcx, [r12 + r14 + 4]
    mov dword [rax + rcx], 0x0A0D0A0D ; "\r\n\r\n"
    lea rcx, [r12 + r14 + 8]
    mov [r15], rcx
    add rsp, 8
    pop rax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail_pop:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.fail:
    xor eax, eax
    ret

; ============================================================================
; Helper: _build_304_resp(char *dst, const char *etag, uint64_t etag_len) -> len
; ============================================================================
_build_304_resp:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, rbx
    lea rsi, [s_304_pre]
    mov edx, 33                 ; "HTTP/1.1 304 Not Modified\r\nETag: "
    call rt_memcpy
    lea rdi, [rbx + 33]
    mov rsi, r12
    mov rdx, r13
    call rt_memcpy
    lea rdi, [rbx + 33]
    add rdi, r13
    lea rsi, [s_304_suf]
    mov edx, 51                 ; "\r\nVary: Accept-Encoding\r\nConnection: keep-alive\r\n\r\n"
    call rt_memcpy
    lea rax, [r13 + 84]
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Helper: _turbo_store_bundle(BundleArgs *b)
; Stores 200 OK (raw+gzip), HEAD (raw+gzip headers), and 304 Not Modified in g_turbo_shm.
; BundleArgs (96 bytes):
;   +0  key_buf (1024B writable)  +8  base_klen (<=900)
;   +16 etag_ptr                  +24 etag_len  (<=48)
;   +32 raw_hdr_ptr               +40 raw_hdr_len
;   +48 raw_body_ptr              +56 raw_body_len
;   +64 gz_hdr_ptr (or 0)         +72 gz_hdr_len
;   +80 gz_body_ptr               +88 gz_body_len
; ============================================================================
_turbo_store_bundle:
    cmp qword [g_turbo_shm], 0
    je .ret_fast
    cmp qword [rdi + 8], 900
    ja .ret_fast
    cmp qword [rdi + 8], 0
    je .ret_fast
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Entry%16==8, 5 pushes(40) -> %16==0; sub 256 -> %16==0!
    ; [rsp+0..79]   = TurboStoreArgs (80B)
    ; [rsp+80..239] = resp_304_buf (160B)
    sub rsp, 256
    mov rbx, rdi                ; BundleArgs*

    ; 1. Assemble raw_wire = raw_hdr + raw_body
    mov r12, [rbx + 40]         ; raw_hdr_len
    add r12, [rbx + 56]         ; raw_wire_len
    mov rdi, r12
    call req_alloc
    test rax, rax
    jz .done
    mov r13, rax                ; raw_wire_ptr
    mov rdi, r13
    mov rsi, [rbx + 32]
    mov rdx, [rbx + 40]
    call rt_memcpy
    mov rdx, [rbx + 56]
    test rdx, rdx
    jz .build_gz
    mov rdi, r13
    add rdi, [rbx + 40]
    mov rsi, [rbx + 48]
    call rt_memcpy

.build_gz:
    xor r14d, r14d              ; gz_wire_ptr
    xor r15d, r15d              ; gz_wire_len
    cmp qword [rbx + 64], 0
    je .store_200
    mov r15, [rbx + 72]
    add r15, [rbx + 88]
    mov rdi, r15
    call req_alloc
    test rax, rax
    jz .store_200_nogz
    mov r14, rax
    mov rdi, r14
    mov rsi, [rbx + 64]
    mov rdx, [rbx + 72]
    call rt_memcpy
    mov rdx, [rbx + 88]
    test rdx, rdx
    jz .store_200
    mov rdi, r14
    add rdi, [rbx + 72]
    mov rsi, [rbx + 80]
    call rt_memcpy
    jmp .store_200
.store_200_nogz:
    xor r15d, r15d

.store_200:
    mov rax, [rbx + 0]
    mov [rsp + 0], rax
    mov rax, [rbx + 8]
    mov [rsp + 8], rax
    mov qword [rsp + 16], 0
    mov qword [rsp + 24], 0
    mov qword [rsp + 32], 0
    mov qword [rsp + 40], 0
    mov [rsp + 48], r13         ; raw_wire_ptr
    mov [rsp + 56], r12         ; raw_wire_len
    mov [rsp + 64], r14         ; gz_wire_ptr
    mov [rsp + 72], r15         ; gz_wire_len
    mov rdi, rsp
    call turbo_store

    ; 2. Store HEAD (headers only, 0-byte body) under key + 0x03
    mov rcx, [rbx + 0]
    mov rdx, [rbx + 8]
    mov byte [rcx + rdx], 3
    mov [rsp + 0], rcx
    lea rax, [rdx + 1]
    mov [rsp + 8], rax
    mov rax, [rbx + 32]         ; raw_hdr_ptr
    mov [rsp + 48], rax
    mov rax, [rbx + 40]         ; raw_hdr_len
    mov [rsp + 56], rax
    mov rax, [rbx + 64]         ; gz_hdr_ptr
    mov [rsp + 64], rax
    mov rax, [rbx + 72]         ; gz_hdr_len
    mov [rsp + 72], rax
    mov rdi, rsp
    call turbo_store

    ; 3. Store 304 Not Modified under key + 0x02 + etag
    mov rdx, [rbx + 24]         ; etag_len
    test rdx, rdx
    jz .done
    cmp rdx, 48
    ja .done
    lea rdi, [rsp + 80]
    mov rsi, [rbx + 16]
    call _build_304_resp        ; rax = len_304
    mov r12, rax
    mov rcx, [rbx + 0]
    mov rdx, [rbx + 8]
    mov byte [rcx + rdx], 2
    lea rdi, [rcx + rdx + 1]
    mov rsi, [rbx + 16]
    mov rdx, [rbx + 24]
    call rt_memcpy
    mov rax, [rbx + 0]
    mov [rsp + 0], rax
    mov rax, [rbx + 8]
    add rax, [rbx + 24]
    inc rax
    mov [rsp + 8], rax
    lea rax, [rsp + 80]
    mov [rsp + 48], rax
    mov [rsp + 56], r12
    mov qword [rsp + 64], 0
    mov qword [rsp + 72], 0
    mov rdi, rsp
    call turbo_store

.done:
    add rsp, 256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_fast:
    ret

; ============================================================================
; Helper: _set_param_cstr_raw(PhpArray *arr, const char *k_cstr, const uint8_t *v_ptr, uint64_t v_len)
; ============================================================================
_set_param_cstr_raw:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; arr
    mov r12, rsi                ; k_cstr
    mov r13, rdx                ; v_ptr
    mov r14, rcx                ; v_len
    mov rdi, r12
    call str_from_cstr
    mov r12, rax                ; key Str*
    mov rdi, r13
    mov rsi, r14
    call str_new
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _set_param_cstr_cstr(PhpArray *arr, const char *k_cstr, const char *v_cstr)
_set_param_cstr_cstr:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, r13
    call rt_strlen
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    mov rcx, rax
    call _set_param_cstr_raw
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; http_listen_tcp(uint64_t port) -> non-blocking listen_fd or -1
; Binds SO_REUSEADDR + SO_REUSEPORT so every worker has its own kernel queue!
; ============================================================================
global http_listen_tcp
http_listen_tcp:
    push rbx
    push r12
    sub rsp, 24                 ; [rsp+0..15]=sockaddr_in, [rsp+16]=optval(4)
    mov r12, rdi                ; port

    mov edi, AF_INET
    mov esi, SOCK_STREAM
    xor edx, edx
    call sys_socket
    test rax, rax
    js .fail
    mov rbx, rax                ; fd

    mov dword [rsp + 16], 1
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_REUSEADDR
    lea rcx, [rsp + 16]
    mov r8d, 4
    call sys_setsockopt

    mov dword [rsp + 16], 1
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_REUSEPORT
    lea rcx, [rsp + 16]
    mov r8d, 4
    call sys_setsockopt

    mov dword [rsp + 16], 1
    mov rdi, rbx
    mov esi, IPPROTO_TCP
    mov edx, TCP_NODELAY
    lea rcx, [rsp + 16]
    mov r8d, 4
    call sys_setsockopt

    ; struct sockaddr_in (16 bytes): family=AF_INET, port=htons(r12), addr=INADDR_ANY(0)
    mov qword [rsp + 0], 0
    mov qword [rsp + 8], 0
    mov word [rsp + 0], AF_INET
    mov eax, r12d
    xchg al, ah
    mov word [rsp + 2], ax

    mov rdi, rbx
    mov rsi, rsp
    mov edx, 16
    call sys_bind
    test rax, rax
    js .fail_close

    mov rdi, rbx
    mov esi, 1024
    call sys_listen
    test rax, rax
    js .fail_close

    ; Set listen socket non-blocking for accept drain loop
    mov rdi, rbx
    mov esi, F_GETFL
    xor edx, edx
    call sys_fcntl
    test rax, rax
    js .ok_ret
    or rax, O_NONBLOCK
    mov rdi, rbx
    mov esi, F_SETFL
    mov rdx, rax
    call sys_fcntl
.ok_ret:
    mov rax, rbx
    add rsp, 24
    pop r12
    pop rbx
    ret
.fail_close:
    mov rdi, rbx
    call sys_close
.fail:
    mov rax, -1
    add rsp, 24
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _http_close_conn(int64_t epfd, int64_t fd)
; ============================================================================
_http_close_conn:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; epfd
    mov r12, rsi                ; fd
    cmp r12, CONN_MAX
    jae .do_close
    mov rax, r12
    shl rax, 15                 ; * 32768 (CONN_SIZE)
    lea rcx, [g_http_conns + rax]
    mov qword [rcx + CONN_IN_LEN], 0
    mov qword [rcx + CONN_ACTIVE], 0
.do_close:
    mov rdi, rbx
    mov esi, EPOLL_CTL_DEL
    mov rdx, r12
    xor ecx, ecx
    call sys_epoll_ctl
    mov rdi, r12
    call sys_close
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _http_handle_req(int64_t fd, uint8_t *buf, uint64_t hdr_end,
;                            uint64_t total_avail, void (*handler)(void),
;                            uint64_t *out_consumed, uint64_t *out_keep_alive) -> 0 ok, -1 close
; ============================================================================
section .rodata
h_host:         db "host", 0
h_cookie:       db "cookie", 0
h_connection:   db "connection", 0
h_clen:         db "content-length", 0
h_ctype:        db "content-type", 0
h_ua:           db "user-agent", 0
h_referer:      db "referer", 0
h_ifmod:        db "if-modified-since", 0
h_ifnone:       db "if-none-match", 0
h_accept:       db "accept", 0
h_accept_enc:   db "accept-encoding", 0
h_xff:          db "x-forwarded-for", 0
h_xfp:          db "x-forwarded-proto", 0
h_https_val:    db "https", 0
h_close_val:    db "close", 0
section .text

_http_handle_req:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    ; Stack layout (1704 bytes; entry%16==8, 6 pushes(48) -> %16==8, sub 1704 -> %16==0!)
    ;   [rsp + 0..279]     = request state & header pointers
    ;   [rsp + 280..311]   = iov[2] (32B)
    ;   [rsp + 312..391]   = scratch StrBuf / 304 buf (80B)
    ;   [rsp + 392]        = want_gzip (0 or 1)
    ;   [rsp + 400..1423]  = key_buf[1024]
    ;   [rsp + 1424..1519] = BundleArgs (96B)
    ;   [rsp + 1520..1583] = etag_buf[64]
    ;   [rsp + 1584]       = etag_len
    ;   [rsp + 1592]       = st_mtime / is_head
    ;   [rsp + 1600..1647] = raw_hdr_ptr/len, gz_hdr_ptr/len, gz_body_ptr/len
    ;   [rsp + 1648]       = is_compressible (static)
    sub rsp, 1704
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov [rsp + 16], rdx
    mov [rsp + 24], rcx
    mov [rsp + 32], r8
    mov [rsp + 40], r9
    ; 7th arg (out_keep_alive*) at [rsp + 1704 + 48 + 8] = [rsp + 1760]
    mov rax, [rsp + 1760]
    mov [rsp + 48], rax

    ; Zero header pointers & want_gzip; set default keep_alive = 1
    lea rdi, [rsp + 56]
    xor esi, esi
    mov edx, 224
    call rt_memset
    mov qword [rsp + 392], 0    ; want_gzip = 0
    mov qword [rsp + 1656], 0   ; xff_ptr = 0
    mov qword [rsp + 1664], 0   ; xff_len = 0
    mov qword [rsp + 1672], 0   ; xfp_https = 0
    mov qword [rsp + 144], 1

    ; --- 1. Parse request line: METHOD SP URI SP HTTP/1.x \r\n ---
    mov rbx, [rsp + 8]          ; buf
    mov r12, [rsp + 16]         ; hdr_end
    xor ecx, ecx
    ; Find first space (method end)
.m_scan:
    cmp rcx, r12
    jae .bad_req
    cmp byte [rbx + rcx], ' '
    je .got_m
    inc rcx
    jmp .m_scan
.got_m:
    test rcx, rcx
    jz .bad_req
    mov [rsp + 56], rbx
    mov [rsp + 64], rcx
    inc rcx
    mov r13, rcx                ; uri start
.u_scan:
    cmp rcx, r12
    jae .bad_req
    cmp byte [rbx + rcx], ' '
    je .got_u
    cmp byte [rbx + rcx], 13
    je .bad_req
    inc rcx
    jmp .u_scan
.got_u:
    lea rax, [rbx + r13]
    mov [rsp + 72], rax         ; uri_ptr
    mov rax, rcx
    sub rax, r13
    mov [rsp + 80], rax         ; uri_len
    ; Check HTTP/1.0 -> default keep_alive = 0
    lea rax, [rcx + 9]
    cmp rax, r12
    ja .skip_reqline
    cmp byte [rbx + rcx + 8], '0'
    jne .skip_reqline
    mov qword [rsp + 144], 0
.skip_reqline:
    cmp rcx, r12
    jae .hdrs_done
    cmp byte [rbx + rcx], 10
    je .reqline_end
    inc rcx
    jmp .skip_reqline
.reqline_end:
    inc rcx                     ; first header line start

    ; --- 2. Scan HTTP headers (zero allocation!) ---
.hdr_loop:
    cmp rcx, r12
    jae .hdrs_done
    cmp byte [rbx + rcx], 13
    je .hdrs_done
    cmp byte [rbx + rcx], 10
    je .hdrs_done
    mov r13, rcx                ; name_start
.colon_scan:
    cmp rcx, r12
    jae .hdrs_done
    mov al, [rbx + rcx]
    cmp al, ':'
    je .got_colon
    cmp al, 10
    je .hdr_next_line
    inc rcx
    jmp .colon_scan
.got_colon:
    mov r14, rcx
    sub r14, r13                ; name_len
    inc rcx
    ; Skip leading spaces/tabs on value
.v_ltrim:
    cmp rcx, r12
    jae .hdrs_done
    mov al, [rbx + rcx]
    cmp al, ' '
    je .v_lt_i
    cmp al, 9
    je .v_lt_i
    jmp .v_start
.v_lt_i:
    inc rcx
    jmp .v_ltrim
.v_start:
    mov r15, rcx                ; val_start
.v_end_scan:
    cmp rcx, r12
    jae .v_got_end
    mov al, [rbx + rcx]
    cmp al, 13
    je .v_got_end
    cmp al, 10
    je .v_got_end
    inc rcx
    jmp .v_end_scan
.v_got_end:
    mov rbp, rcx
    sub rbp, r15                ; val_len
    ; Advance rcx past \r\n
    cmp rcx, r12
    jae .match_hdr
    cmp byte [rbx + rcx], 13
    jne .chk_lf
    inc rcx
.chk_lf:
    cmp rcx, r12
    jae .match_hdr
    cmp byte [rbx + rcx], 10
    jne .match_hdr
    inc rcx

.match_hdr:
    push rcx                    ; save next-line offset
    sub rsp, 8                  ; 16-align!
    lea rdi, [rbx + r13]        ; name ptr
    ; Quick length dispatch
    cmp r14, 4
    je .m_len4
    cmp r14, 6
    je .m_len6
    cmp r14, 7
    je .m_len7
    cmp r14, 10
    je .m_len10
    cmp r14, 12
    je .m_len12
    cmp r14, 13
    je .m_len13
    cmp r14, 14
    je .m_len14
    cmp r14, 15
    je .m_len15
    cmp r14, 17
    je .m_len17
    jmp .m_done

.m_len4:
    lea rsi, [h_host]
    mov edx, 4
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 88], rax
    mov [rsp + 16 + 96], rbp
    jmp .m_done

.m_len6:
    lea rsi, [h_cookie]
    mov edx, 6
    call _hdr_ci_eq
    test eax, eax
    jz .m_l6_acc
    lea rax, [rbx + r15]
    mov [rsp + 16 + 104], rax
    mov [rsp + 16 + 112], rbp
    jmp .m_done
.m_l6_acc:
    lea rdi, [rbx + r13]
    lea rsi, [h_accept]
    mov edx, 6
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 216], rax
    mov [rsp + 16 + 224], rbp
    jmp .m_done

.m_len7:
    lea rsi, [h_referer]
    mov edx, 7
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 168], rax
    mov [rsp + 16 + 176], rbp
    jmp .m_done

.m_len10:
    lea rsi, [h_connection]
    mov edx, 10
    call _hdr_ci_eq
    test eax, eax
    jz .m_l10_ua
    ; Check "close" (5 bytes)
    cmp rbp, 5
    jb .m_done
    lea rdi, [rbx + r15]
    lea rsi, [h_close_val]
    mov edx, 5
    call _hdr_ci_eq
    test eax, eax
    jz .m_ka_set
    mov qword [rsp + 16 + 144], 0
    jmp .m_done
.m_ka_set:
    mov qword [rsp + 16 + 144], 1
    jmp .m_done
.m_l10_ua:
    lea rdi, [rbx + r13]
    lea rsi, [h_ua]
    mov edx, 10
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 152], rax
    mov [rsp + 16 + 160], rbp
    jmp .m_done

.m_len12:
    lea rsi, [h_ctype]
    mov edx, 12
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 120], rax
    mov [rsp + 16 + 128], rbp
    jmp .m_done

.m_len13:
    lea rsi, [h_ifnone]
    mov edx, 13
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 200], rax
    mov [rsp + 16 + 208], rbp
    jmp .m_done

.m_len14:
    lea rsi, [h_clen]
    mov edx, 14
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 232], rax
    mov [rsp + 16 + 240], rbp
    mov rdi, rax
    mov rsi, rbp
    call _parse_u64_ascii
    mov [rsp + 16 + 136], rax
    jmp .m_done

.m_len15:
    lea rsi, [h_accept_enc]
    mov edx, 15
    call _hdr_ci_eq
    test eax, eax
    jz .m_l15_xff
    lea rdi, [rbx + r15]
    mov rsi, rbp
    call _contains_gzip
    test eax, eax
    jz .m_done
    mov qword [rsp + 16 + 392], 1
    jmp .m_done
.m_l15_xff:
    lea rdi, [rbx + r13]
    lea rsi, [h_xff]
    mov edx, 15
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    lea rax, [rbx + r15]
    mov [rsp + 16 + 1656], rax
    mov [rsp + 16 + 1664], rbp
    jmp .m_done

.m_len17:
    lea rsi, [h_ifmod]
    mov edx, 17
    call _hdr_ci_eq
    test eax, eax
    jz .m_l17_xfp
    lea rax, [rbx + r15]
    mov [rsp + 16 + 184], rax
    mov [rsp + 16 + 192], rbp
    jmp .m_done
.m_l17_xfp:
    lea rdi, [rbx + r13]
    lea rsi, [h_xfp]
    mov edx, 17
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    cmp rbp, 5
    jb .m_done
    lea rdi, [rbx + r15]
    lea rsi, [h_https_val]
    mov edx, 5
    call _hdr_ci_eq
    test eax, eax
    jz .m_done
    mov qword [rsp + 16 + 1672], 1

.m_done:
    add rsp, 8
    pop rcx
    jmp .hdr_loop

.hdr_next_line:
    inc rcx
    jmp .hdr_loop

.hdrs_done:
    ; Check Content-Length vs total_avail:
    ; If body fits in CONN_BUF_CAP but hasn't all arrived yet, return +1 (need more data)
    mov rax, [rsp + 16]         ; hdr_end
    add rax, [rsp + 136]        ; total_req_len = hdr_end + clen
    cmp rax, [rsp + 24]         ; <= total_avail?
    jbe .have_full_req
    cmp rax, CONN_BUF_CAP
    jbe .need_more              ; wait for next epoll_wait read!
    ; Body > CONN_BUF_CAP -> we'll read the remainder below into g_arena_req!

.have_full_req:
    ; Record default consumed bytes (hdr_end + clen, clamped to total_avail if large body read separately)
    mov rax, [rsp + 16]
    add rax, [rsp + 136]
    cmp rax, [rsp + 24]
    jbe .set_cons
    mov rax, [rsp + 24]
.set_cons:
    mov rcx, [rsp + 40]
    mov [rcx], rax
    mov rax, [rsp + 144]
    mov rcx, [rsp + 48]
    mov [rcx], rax

    ; Built-in zero-DB liveness check: GET/HEAD /healthz
    cmp qword [rsp + 80], 8
    jne .chk_turbo_path
    mov rax, [rsp + 72]
    cmp dword [rax], 0x6165682F ; "/hea"
    jne .chk_turbo_path
    cmp dword [rax + 4], 0x7A68746C ; "lthz"
    jne .chk_turbo_path
    mov rdi, [rsp + 0]
    call _http_flush_batch
    test rax, rax
    js .err_close
    mov rdi, [rsp + 0]
    lea rsi, [s_healthz_resp]
    mov edx, s_healthz_resp_len
    call sys_write_all
    test rax, rax
    js .err_close
    jmp .hit_done

.chk_turbo_path:
    ; ========================================================================
    ; 3. ULTRA-FAST ZERO-ALLOCATION TURBO CACHE HIT PATH (GET / HEAD / 304!)
    ; ========================================================================
    mov qword [rsp + 272], 0    ; base_klen = 0
    cmp qword [g_turbo_shm], 0
    je .dynamic_path
    ; Accept GET (len 3) or HEAD (len 4)
    mov rax, [rsp + 56]
    cmp qword [rsp + 64], 3
    je .chk_get
    cmp qword [rsp + 64], 4
    jne .dynamic_path
    cmp dword [rax], 0x44414548 ; "HEAD"
    jne .dynamic_path
    jmp .build_base_key
.chk_get:
    cmp word [rax], 'GE'
    jne .dynamic_path
    cmp byte [rax + 2], 'T'
    jne .dynamic_path

.build_base_key:
    ; Build base_key in [rsp + 400]: Host + 0x01 + URI + 0x01 + Cookie (<= 900B)
    mov rdx, [rsp + 96]         ; host_len
    add rdx, [rsp + 80]         ; uri_len
    add rdx, [rsp + 112]        ; cookie_len
    add rdx, 2
    cmp rdx, 900
    ja .dynamic_path
    mov [rsp + 272], rdx        ; save base_klen

    lea r12, [rsp + 400]        ; dst cursor
    mov rdx, [rsp + 96]
    test rdx, rdx
    jz .k_sep1
    mov rdi, r12
    mov rsi, [rsp + 88]
    call rt_memcpy
    add r12, [rsp + 96]
.k_sep1:
    mov byte [r12], 1
    inc r12
    mov rdx, [rsp + 80]
    test rdx, rdx
    jz .k_sep2
    mov rdi, r12
    mov rsi, [rsp + 72]
    call rt_memcpy
    add r12, [rsp + 80]
.k_sep2:
    mov byte [r12], 1
    inc r12
    mov rdx, [rsp + 112]
    test rdx, rdx
    jz .k_dispatch
    mov rdi, r12
    mov rsi, [rsp + 104]
    call rt_memcpy

.k_dispatch:
    ; Bypass cache lookup if If-Modified-Since is present (let WP feed logic handle it)
    cmp qword [rsp + 192], 0
    jne .dynamic_path

    ; Capture db_gen BEFORE turbo_lookup_http so L1 store cannot tag stale pointer with new gen
    mov rax, [g_turbo_shm]
    mov r12, [rax]              ; cur_gen

    ; Case A: If-None-Match present -> look up 304 Not Modified under base_key + 0x02 + ETag!
    mov rdx, [rsp + 208]        ; inm_len
    test rdx, rdx
    jz .k_chk_head
    cmp rdx, 60
    ja .dynamic_path
    mov rcx, [rsp + 272]        ; base_klen
    lea r13, [rsp + 400]
    mov byte [r13 + rcx], 2
    push rcx
    push rdx
    lea rdi, [r13 + rcx + 1]
    mov rsi, [rsp + 16 + 200]   ; inm_ptr
    call rt_memcpy
    pop rdx
    pop rcx
    lea rsi, [rcx + rdx + 1]    ; tmp_klen
    mov rdi, r13
    xor edx, edx                ; want_gzip = 0 (304 has no body)
    lea rcx, [rsp + 248]
    lea r8,  [rsp + 256]
    call turbo_lookup_http
    test eax, eax
    jnz .k_hit_ok
    jmp .dynamic_path

.k_chk_head:
    ; Case B: HEAD request -> look up headers-only entry under base_key + 0x03!
    cmp qword [rsp + 64], 4
    jne .k_lookup_get
    mov rcx, [rsp + 272]
    lea rdi, [rsp + 400]
    mov byte [rdi + rcx], 3
    lea rsi, [rcx + 1]
    mov rdx, [rsp + 392]        ; want_gzip
    lea rcx, [rsp + 248]
    lea r8,  [rsp + 256]
    call turbo_lookup_http
    test eax, eax
    jnz .k_hit_ok
    jmp .dynamic_path

.k_lookup_get:
    ; Case C: Standard GET request -> look up 200 OK (raw or Dynamic Huffman gzip)
    lea rdi, [rsp + 400]
    mov rsi, [rsp + 272]
    mov rdx, [rsp + 392]        ; want_gzip
    lea rcx, [rsp + 248]        ; &wire_ptr
    lea r8,  [rsp + 256]        ; &wire_len
    call turbo_lookup_http
    test eax, eax
    jz .dynamic_path

.k_hit_ok:
    ; Populate per-worker L1 raw-request cache if keep_alive == 1 && clen == 0 && hdr_end <= 512
    cmp qword [rsp + 144], 1
    jne .queue_hit
    cmp qword [rsp + 136], 0
    jne .queue_hit
    mov rsi, [rsp + 16]         ; hdr_end
    cmp rsi, L1_MAX_REQ
    ja .queue_hit
    mov rdi, [rsp + 8]          ; raw request buf
    mov rdx, [rsp + 248]        ; wire_ptr
    mov rcx, [rsp + 256]        ; wire_len
    mov r8, r12                 ; cur_gen captured before lookup
    call _l1_store

.queue_hit:
    ; === TURBO CACHE HIT!! Queue into batched writev iovec (ZERO syscalls until drain completes!) ===
    mov rcx, [g_batch_cnt]
    mov rax, rcx
    shl rax, 4                  ; * 16
    lea r8, [g_batch_iov + rax]
    mov r9, [rsp + 248]         ; wire_ptr
    mov r10, [rsp + 256]        ; wire_len
    mov [r8 + 0], r9
    mov [r8 + 8], r10
    inc rcx
    mov [g_batch_cnt], rcx
    cmp rcx, BATCH_IOV_MAX
    jae .flush_hit
    cmp qword [rsp + 144], 0    ; Connection: close -> flush now
    jne .hit_done
.flush_hit:
    mov rdi, [rsp + 0]
    call _http_flush_batch
    test rax, rax
    js .err_close
.hit_done:
    xor eax, eax
    add rsp, 1704
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

    ; ========================================================================
    ; 4. FULL DYNAMIC / STATIC / POST / CACHE-MISS PATH
    ; ========================================================================
.dynamic_path:
    ; Flush any queued pipelined hits first so responses stay strictly FIFO
    mov rdi, [rsp + 0]
    call _http_flush_batch
    test rax, rax
    js .err_close

    lea rdi, [g_arena_req]
    call arena_reset

    ; Prepare request body Str* in r15
    mov r13, [rsp + 136]        ; clen
    test r13, r13
    jnz .read_body
    call str_empty
    mov r15, rax
    jmp .body_ready

.read_body:
    mov rdi, r13
    inc rdi
    call req_alloc
    test rax, rax
    jz .err_close
    mov r14, rax                ; body_buf
    ; Copy bytes already in conn->in_buf after hdr_end
    mov rcx, [rsp + 24]
    sub rcx, [rsp + 16]         ; already_have
    cmp rcx, r13
    jbe .cp_part
    mov rcx, r13
.cp_part:
    push rcx
    sub rsp, 8
    test rcx, rcx
    jz .after_part
    mov rdi, r14
    mov rsi, [rsp + 16 + 8]
    add rsi, [rsp + 16 + 16]    ; buf + hdr_end
    mov rdx, rcx
    call rt_memcpy
.after_part:
    add rsp, 8
    pop rcx
    ; If more body bytes remain on socket, read them synchronously
    mov rdx, r13
    sub rdx, rcx
    jle .make_body_str
    mov rdi, [rsp + 0]
    lea rsi, [r14 + rcx]
    call sys_read_exact
    test rax, rax
    js .err_close
.make_body_str:
    mov byte [r14 + r13], 0
    mov rdi, r14
    mov rsi, r13
    call str_new
    mov r15, rax                ; body Str*

.body_ready:
    ; Split URI into path (r12, r13) and query_string (r14, rbp) at '?'
    mov r12, [rsp + 72]         ; uri_ptr
    mov rcx, [rsp + 80]         ; uri_len
    xor edx, edx
.q_scan:
    cmp rdx, rcx
    jae .no_qs
    cmp byte [r12 + rdx], '?'
    je .found_qs
    inc rdx
    jmp .q_scan
.no_qs:
    mov r13, rcx                ; path_len = uri_len
    lea r14, [r12 + rcx]        ; qs_ptr = ""
    xor ebp, ebp                ; qs_len = 0
    jmp .resolve_script
.found_qs:
    mov r13, rdx                ; path_len
    lea r14, [r12 + rdx + 1]    ; qs_ptr
    mov rbp, rcx
    sub rbp, rdx
    dec rbp                     ; qs_len

.resolve_script:
    ; Build SCRIPT_NAME Str* in rbx:
    ;   if path ends with '/' -> path + "index.php"
    ;   elif path ends with ".php" -> path
    ;   else -> try static file under g_abspath (if exists, serve directly!), else 404
    test r13, r13
    jz .use_root_idx
    cmp byte [r12 + r13 - 1], '/'
    je .append_idx
    cmp r13, 4
    jb .try_static
    cmp dword [r12 + r13 - 4], 0x7068702E   ; ".php" little-endian
    je .use_path_php
    jmp .try_static

.use_root_idx:
    lea rdi, [s_v_index_php]
    call str_from_cstr
    mov rbx, rax
    jmp .build_params

.append_idx:
    lea rdi, [rsp + 280]        ; reuse scratch buf area? Allocate temp StrBuf on stack? Better: use req_alloc!
    lea rdi, [r13 + 10]
    call req_alloc
    test rax, rax
    jz .err_close
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call rt_memcpy
    lea rdi, [rbx + r13]
    lea rsi, [s_v_index_tail]
    mov edx, 9
    call rt_memcpy
    mov rdi, rbx
    lea rsi, [r13 + 9]
    call str_new
    mov rbx, rax                ; SCRIPT_NAME Str*
    jmp .build_params

.use_path_php:
    mov rdi, r12
    mov rsi, r13
    call str_new
    mov rbx, rax
    jmp .build_params

.try_static:
    ; Reject ".." traversal
    xor ecx, ecx
.dd_scan:
    lea rax, [rcx + 1]
    cmp rax, r13
    jae .dd_ok
    cmp word [r12 + rcx], '..'
    je .send_404
    inc rcx
    jmp .dd_scan
.dd_ok:
    ; Build full filesystem path: g_abspath + path (skip leading '/')
    mov rax, [g_abspath]
    mov r8, [rax + STR_PTR]
    mov r9, [rax + STR_LEN]
    mov r10, r12
    mov r11, r13
    test r11, r11
    jz .send_404
    cmp byte [r10], '/'
    jne .st_cat
    inc r10
    dec r11
.st_cat:
    lea rdi, [r9 + r11 + 2]
    push r8
    push r9
    push r10
    push r11
    call req_alloc
    pop r11
    pop r10
    pop r9
    pop r8
    test rax, rax
    jz .send_404
    mov rbx, rax
    push r9
    push r10
    push r11
    sub rsp, 8
    mov rdi, rbx
    mov rsi, r8
    mov rdx, r9
    call rt_memcpy
    add rsp, 8
    pop r11
    pop r10
    pop r9
    push r9
    push r11
    lea rdi, [rbx + r9]
    mov rsi, r10
    mov rdx, r11
    call rt_memcpy
    pop r11
    pop r9
    lea rax, [r9 + r11]
    mov byte [rbx + rax], 0

    mov rdi, rbx
    xor esi, esi                ; O_RDONLY
    xor edx, edx
    call sys_open
    test rax, rax
    jns .st_opened
    ; Missing file on disk: if path has no '.' (extensionless route like /<custom_login_slug>
    ; or /login), forward to WPASM index.php so WPASM Security & permalinks handle it
    ; even on the very first cold-boot request!
    xor ecx, ecx
.chk_dot:
    cmp rcx, r13
    jae .use_root_idx
    cmp byte [r12 + rcx], '.'
    je .send_404
    inc rcx
    jmp .chk_dot
.st_opened:
    mov rbx, rax                ; file_fd
    ; fstat into scratch area on req_alloc (144 bytes)
    mov rdi, STAT_SIZE
    call req_alloc
    test rax, rax
    jz .st_close_404
    mov r14, rax
    mov rdi, rbx
    mov rsi, r14
    call sys_fstat
    test rax, rax
    js .st_close_404
    mov eax, dword [r14 + STAT_ST_MODE]
    and eax, S_IFMT
    cmp eax, S_IFREG
    jne .st_close_404
    mov rax, [r14 + STAT_ST_MTIME]
    mov [rsp + 1592], rax       ; save st_mtime for ETag
    mov r14, [r14 + STAT_ST_SIZE]
    cmp r14, 2 * 1024 * 1024
    ja .st_close_404
    mov rdi, r14
    inc rdi
    call req_alloc
    test rax, rax
    jz .st_close_404
    mov r15, rax                ; file_data
    mov rdi, rbx
    mov rsi, r15
    mov rdx, r14
    call sys_read_exact
    push rax
    sub rsp, 8
    mov rdi, rbx
    call sys_close
    add rsp, 8
    pop rax
    test rax, rax
    js .send_404

    ; Pick MIME type & compressibility from extension
    lea rbx, [s_ct_bin]
    mov qword [rsp + 1648], 0   ; is_compressible = 0
    cmp r13, 4
    jb .st_hdr
    mov eax, dword [r12 + r13 - 4]
    cmp eax, 0x7373632E         ; ".css"
    je .m_css
    cmp eax, 0x676E702E         ; ".png"
    je .m_png
    cmp eax, 0x67706A2E         ; ".jpg"
    je .m_jpg
    cmp eax, 0x6669672E         ; ".gif"
    je .m_gif
    cmp eax, 0x6F63692E         ; ".ico"
    je .m_ico
    cmp eax, 0x7478742E         ; ".txt"
    je .m_txt
    cmp word [r12 + r13 - 3], '.j'
    jne .chk_html
    cmp byte [r12 + r13 - 1], 's'
    je .m_js
.chk_html:
    cmp eax, 0x6C6D7468         ; "html"
    je .m_html
    jmp .st_hdr
.m_css:  lea rbx, [s_ct_css]
    mov qword [rsp + 1648], 1
    jmp .st_hdr
.m_js:   lea rbx, [s_ct_js]
    mov qword [rsp + 1648], 1
    jmp .st_hdr
.m_png:  lea rbx, [s_ct_png]
    jmp .st_hdr
.m_jpg:  lea rbx, [s_ct_jpg]
    jmp .st_hdr
.m_gif:  lea rbx, [s_ct_gif]
    jmp .st_hdr
.m_ico:  lea rbx, [s_ct_ico]
    jmp .st_hdr
.m_txt:  lea rbx, [s_ct_txt]
    mov qword [rsp + 1648], 1
    jmp .st_hdr
.m_html: lea rbx, [s_ct_html]
    mov qword [rsp + 1648], 1
.st_hdr:
    ; Format static ETag: W/"<mtime_hex>-<size_hex>"
    lea rdi, [rsp + 1520]
    mov rsi, [rsp + 1592]       ; st_mtime
    mov rdx, r14                ; st_size
    call _fmt_etag
    mov [rsp + 1584], rax       ; etag_len

    ; Build raw static HTTP/1.1 header (with Cache-Control + ETag) in StrBuf [rsp + 312]
    lea rdi, [rsp + 312]
    mov esi, 320
    call buf_init
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr1]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    mov rsi, rbx
    call buf_append_cstr
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr2]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    lea rsi, [rsp + 1520]
    mov rdx, [rsp + 1584]
    call buf_append
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr_cl]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    mov rsi, r14
    call buf_append_u64
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr3]
    call buf_append_cstr
    mov rax, [rsp + 312 + BUF_PTR]
    mov [rsp + 1600], rax       ; raw_hdr_ptr
    mov rax, [rsp + 312 + BUF_LEN]
    mov [rsp + 1608], rax       ; raw_hdr_len

    ; Pre-compress compressible static assets (.css/.js/.html/.txt) with Dynamic Huffman gzip!
    mov qword [rsp + 1616], 0   ; gz_hdr_ptr = 0
    mov qword [rsp + 1624], 0
    mov qword [rsp + 1632], 0   ; gz_body_ptr = 0
    mov qword [rsp + 1640], 0
    cmp qword [rsp + 1648], 0
    je .st_send
    cmp r14, 256
    jb .st_send
    cmp r14, 256 * 1024
    ja .st_send
    lea rdi, [r14 + 256]
    call req_alloc
    test rax, rax
    jz .st_send
    mov [rsp + 1632], rax       ; gz_body_ptr
    mov rdi, r15                ; file_data
    mov rsi, r14                ; file_len
    mov rdx, rax
    lea rcx, [r14 + 256]
    call rt_gzip_compress
    test rax, rax
    jle .st_no_gz
    cmp rax, r14
    jae .st_no_gz
    mov [rsp + 1640], rax       ; gz_body_len

    ; Build gzipped static HTTP/1.1 header
    lea rdi, [rsp + 312]
    mov esi, 384
    call buf_init
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr1]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    mov rsi, rbx
    call buf_append_cstr
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr2]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    lea rsi, [rsp + 1520]
    mov rdx, [rsp + 1584]
    call buf_append
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr_gz]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr_cl]
    call buf_append_cstr
    lea rdi, [rsp + 312]
    mov rsi, [rsp + 1640]
    call buf_append_u64
    lea rdi, [rsp + 312]
    lea rsi, [s_static_hdr3]
    call buf_append_cstr
    mov rax, [rsp + 312 + BUF_PTR]
    mov [rsp + 1616], rax       ; gz_hdr_ptr
    mov rax, [rsp + 312 + BUF_LEN]
    mov [rsp + 1624], rax       ; gz_hdr_len
    jmp .st_send
.st_no_gz:
    mov qword [rsp + 1632], 0
    mov qword [rsp + 1640], 0

.st_send:
    ; Check cold If-None-Match -> 304 Not Modified!
    mov rdx, [rsp + 208]
    test rdx, rdx
    jz .st_chk_head
    cmp rdx, [rsp + 1584]
    jne .st_chk_head
    mov rdi, [rsp + 200]
    lea rsi, [rsp + 1520]
    call rt_memcmp
    test eax, eax
    jnz .st_chk_head
    lea rdi, [rsp + 312]
    lea rsi, [rsp + 1520]
    mov rdx, [rsp + 1584]
    call _build_304_resp
    mov rdi, [rsp + 0]
    lea rsi, [rsp + 312]
    mov rdx, rax
    call sys_write_all
    mov rbx, rax
    jmp .st_store

.st_chk_head:
    cmp qword [rsp + 64], 4     ; HEAD?
    jne .st_send_body
    cmp qword [rsp + 392], 0
    je .st_head_raw
    cmp qword [rsp + 1616], 0
    je .st_head_raw
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 1616]
    mov rdx, [rsp + 1624]
    call sys_write_all
    mov rbx, rax
    jmp .st_store
.st_head_raw:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 1600]
    mov rdx, [rsp + 1608]
    call sys_write_all
    mov rbx, rax
    jmp .st_store

.st_send_body:
    cmp qword [rsp + 392], 0
    je .st_send_raw
    cmp qword [rsp + 1616], 0
    je .st_send_raw
    mov rax, [rsp + 1616]
    mov [rsp + 280 + 0], rax
    mov rax, [rsp + 1624]
    mov [rsp + 280 + 8], rax
    mov rax, [rsp + 1632]
    mov [rsp + 280 + 16], rax
    mov rax, [rsp + 1640]
    mov [rsp + 280 + 24], rax
    mov rdi, [rsp + 0]
    lea rsi, [rsp + 280]
    mov edx, 2
    call sys_writev_all
    mov rbx, rax
    jmp .st_store

.st_send_raw:
    mov rax, [rsp + 1600]
    mov [rsp + 280 + 0], rax
    mov rax, [rsp + 1608]
    mov [rsp + 280 + 8], rax
    mov [rsp + 280 + 16], r15
    mov [rsp + 280 + 24], r14
    mov rdi, [rsp + 0]
    lea rsi, [rsp + 280]
    mov edx, 2
    call sys_writev_all
    mov rbx, rax

.st_store:
    ; Cache static asset (raw + pre-gzip + HEAD + 304) in g_turbo_shm for zero-disk hits!
    cmp qword [g_turbo_shm], 0
    je .st_done
    cmp qword [rsp + 272], 0
    je .st_done
    cmp qword [rsp + 144], 0
    je .st_done
    cmp r14, 256 * 1024
    ja .st_done
    lea rax, [rsp + 400]
    mov [rsp + 1424 + 0], rax
    mov rax, [rsp + 272]
    mov [rsp + 1424 + 8], rax
    lea rax, [rsp + 1520]
    mov [rsp + 1424 + 16], rax
    mov rax, [rsp + 1584]
    mov [rsp + 1424 + 24], rax
    mov rax, [rsp + 1600]
    mov [rsp + 1424 + 32], rax
    mov rax, [rsp + 1608]
    mov [rsp + 1424 + 40], rax
    mov [rsp + 1424 + 48], r15
    mov [rsp + 1424 + 56], r14
    mov rax, [rsp + 1616]
    mov [rsp + 1424 + 64], rax
    mov rax, [rsp + 1624]
    mov [rsp + 1424 + 72], rax
    mov rax, [rsp + 1632]
    mov [rsp + 1424 + 80], rax
    mov rax, [rsp + 1640]
    mov [rsp + 1424 + 88], rax
    lea rdi, [rsp + 1424]
    call _turbo_store_bundle

.st_done:
    lea rdi, [g_arena_req]
    call arena_reset
    test rbx, rbx
    js .err_close
    xor eax, eax
    jmp .ret_clean

.st_close_404:
    mov rdi, rbx
    call sys_close
.send_404:
    mov rdi, [rsp + 0]
    lea rsi, [s_404_resp]
    mov edx, s_404_resp_len
    call sys_write_all
    lea rdi, [g_arena_req]
    call arena_reset
    test rax, rax
    js .err_close
    xor eax, eax
    jmp .ret_clean

    ; --- 5. Populate server_params PhpArray & dispatch WPASM! ---
.build_params:
    ; rbx = SCRIPT_NAME Str*, r14/rbp = qs ptr/len, r15 = body Str*
    call arr_new
    test rax, rax
    jz .err_close
    mov r12, rax                ; server_params PhpArray*

    mov rdi, r12
    lea rsi, [s_k_method]
    mov rdx, [rsp + 56]
    mov rcx, [rsp + 64]
    call _set_param_cstr_raw

    mov rdi, r12
    lea rsi, [s_k_uri]
    mov rdx, [rsp + 72]
    mov rcx, [rsp + 80]
    call _set_param_cstr_raw

    mov rdi, r12
    lea rsi, [s_k_qs]
    mov rdx, r14
    mov rcx, rbp
    call _set_param_cstr_raw

    mov rdi, r12
    lea rsi, [s_k_script_name]
    mov rdx, [rbx + STR_PTR]
    mov rcx, [rbx + STR_LEN]
    call _set_param_cstr_raw

    ; Build SCRIPT_FILENAME = g_abspath (without trailing '/') + SCRIPT_NAME
    mov rax, [g_abspath]
    mov r8, [rax + STR_PTR]
    mov r9, [rax + STR_LEN]
    test r9, r9
    jz .sf_cat
    cmp byte [r8 + r9 - 1], '/'
    jne .sf_cat
    dec r9
.sf_cat:
    mov r10, [rbx + STR_PTR]
    mov r11, [rbx + STR_LEN]
    push r8
    push r9
    push r10
    push r11
    lea rdi, [r9 + r11 + 2]
    call req_alloc
    pop r11
    pop r10
    pop r9
    pop r8
    test rax, rax
    jz .err_close
    mov r13, rax
    push r9
    push r10
    push r11
    sub rsp, 8
    mov rdi, r13
    mov rsi, r8
    mov rdx, r9
    call rt_memcpy
    add rsp, 8
    pop r11
    pop r10
    pop r9
    push r9
    push r11
    lea rdi, [r13 + r9]
    mov rsi, r10
    mov rdx, r11
    call rt_memcpy
    pop r11
    pop r9
    mov rdi, r12
    lea rsi, [s_k_script_file]
    mov rdx, r13
    lea rcx, [r9 + r11]
    call _set_param_cstr_raw

    mov rax, [g_abspath]
    mov rdi, r12
    lea rsi, [s_k_doc_root]
    mov rdx, [rax + STR_PTR]
    mov rcx, [rax + STR_LEN]
    call _set_param_cstr_raw

    mov rdi, r12
    lea rsi, [s_k_proto]
    lea rdx, [s_v_http11]
    call _set_param_cstr_cstr

    mov rdi, r12
    lea rsi, [s_k_gw]
    lea rdx, [s_v_cgi11]
    call _set_param_cstr_cstr

    mov rdi, r12
    lea rsi, [s_k_sname]
    lea rdx, [s_v_127]
    call _set_param_cstr_cstr

    mov rdi, r12
    lea rsi, [s_k_sport]
    lea rdx, [g_http_port_str]
    call _set_param_cstr_cstr

    ; REMOTE_ADDR: first IP from X-Forwarded-For (behind Caddy/Cloudflare/ALB), else 127.0.0.1
    mov rcx, [rsp + 1664]
    test rcx, rcx
    jz .use_default_raddr
    mov rdx, [rsp + 1656]
    xor eax, eax
.xff_trim:
    cmp rax, rcx
    jae .xff_set
    mov r8b, [rdx + rax]
    cmp r8b, ','
    je .xff_set
    cmp r8b, ' '
    je .xff_set
    inc rax
    jmp .xff_trim
.xff_set:
    test rax, rax
    jz .use_default_raddr
    mov rdi, r12
    lea rsi, [s_k_raddr]
    mov rcx, rax
    call _set_param_cstr_raw
    jmp .chk_https_param
.use_default_raddr:
    mov rdi, r12
    lea rsi, [s_k_raddr]
    lea rdx, [s_v_127]
    call _set_param_cstr_cstr
.chk_https_param:
    cmp qword [rsp + 1672], 0
    je .p_after_https
    mov rdi, r12
    lea rsi, [s_k_https]
    lea rdx, [s_v_on]
    call _set_param_cstr_cstr
.p_after_https:

    ; Optional headers
    cmp qword [rsp + 96], 0
    je .p_no_host
    mov rdi, r12
    lea rsi, [s_k_http_host]
    mov rdx, [rsp + 88]
    mov rcx, [rsp + 96]
    call _set_param_cstr_raw
.p_no_host:
    cmp qword [rsp + 112], 0
    je .p_no_cookie
    mov rdi, r12
    lea rsi, [s_k_http_cookie]
    mov rdx, [rsp + 104]
    mov rcx, [rsp + 112]
    call _set_param_cstr_raw
.p_no_cookie:
    cmp qword [rsp + 128], 0
    je .p_no_ctype
    mov rdi, r12
    lea rsi, [s_k_ctype]
    mov rdx, [rsp + 120]
    mov rcx, [rsp + 128]
    call _set_param_cstr_raw
.p_no_ctype:
    cmp qword [rsp + 240], 0
    je .p_no_clen
    mov rdi, r12
    lea rsi, [s_k_clen]
    mov rdx, [rsp + 232]
    mov rcx, [rsp + 240]
    call _set_param_cstr_raw
.p_no_clen:
    cmp qword [rsp + 160], 0
    je .p_no_ua
    mov rdi, r12
    lea rsi, [s_k_http_ua]
    mov rdx, [rsp + 152]
    mov rcx, [rsp + 160]
    call _set_param_cstr_raw
.p_no_ua:
    cmp qword [rsp + 176], 0
    je .p_no_ref
    mov rdi, r12
    lea rsi, [s_k_http_referer]
    mov rdx, [rsp + 168]
    mov rcx, [rsp + 176]
    call _set_param_cstr_raw
.p_no_ref:
    cmp qword [rsp + 192], 0
    je .p_no_ifmod
    mov rdi, r12
    lea rsi, [s_k_http_ifmod]
    mov rdx, [rsp + 184]
    mov rcx, [rsp + 192]
    call _set_param_cstr_raw
.p_no_ifmod:
    cmp qword [rsp + 208], 0
    je .p_no_ifnone
    mov rdi, r12
    lea rsi, [s_k_http_ifnone]
    mov rdx, [rsp + 200]
    mov rcx, [rsp + 208]
    call _set_param_cstr_raw
.p_no_ifnone:
    cmp qword [rsp + 224], 0
    je .p_no_acc
    mov rdi, r12
    lea rsi, [s_k_http_accept]
    mov rdx, [rsp + 216]
    mov rcx, [rsp + 224]
    call _set_param_cstr_raw
.p_no_acc:

    ; Execute full WPASM 1.5.2 request!
    mov rdi, r12
    mov rsi, r15
    call http_init_request

    mov rdi, [rsp + 32]         ; wp_dispatch_request
    xor esi, esi
    call wp_request_guard

    ; Build HTTP/1.1 headers (uncompressed)
    mov rdi, -1                 ; use g_resp_body.len after OB flush
    mov rsi, [rsp + 144]        ; keep_alive
    lea rdx, [rsp + 264]        ; &cacheable
    call http_build_http11_headers
    test rax, rax
    jz .err_cleanup
    mov rbx, rax                ; raw hdr Str*
    mov rax, [rbx + STR_PTR]
    mov [rsp + 1600], rax       ; raw_hdr_ptr
    mov rax, [rbx + STR_LEN]
    mov [rsp + 1608], rax       ; raw_hdr_len
    mov qword [rsp + 1616], 0   ; gz_hdr_ptr = 0
    mov qword [rsp + 1624], 0   ; gz_hdr_len = 0
    mov qword [rsp + 1632], 0   ; gz_body_ptr = 0
    mov qword [rsp + 1640], 0   ; gz_body_len = 0
    mov qword [rsp + 1584], 0   ; etag_len = 0

    ; Determine if this dynamic response is Turbo-cacheable (and compute atomic ETag!)
    cmp qword [g_turbo_shm], 0
    je .chk_dyn_gzip
    cmp qword [rsp + 264], 0
    je .chk_dyn_gzip
    cmp qword [rsp + 272], 0
    je .chk_dyn_gzip
    cmp qword [rsp + 144], 0
    je .chk_dyn_gzip
    mov rdi, [rsp + 72]
    mov rsi, [rsp + 80]
    call turbo_is_cacheable_uri
    test eax, eax
    jz .chk_dyn_gzip
    ; Reuse WP's own ETag if already present (e.g. feeds), else emit atomic W/"<gen>-<hash32>"
    mov qword [rsp + 1648], 0   ; need_inject_etag = 0
    mov rdi, [rsp + 1600]
    mov rsi, [rsp + 1608]
    lea rdx, [rsp + 1520]
    call _extract_existing_etag
    test rax, rax
    jz .gen_atomic_etag
    mov [rsp + 1584], rax       ; reuse WP's own ETag (no duplicate header!)
    jmp .chk_dyn_gzip
.gen_atomic_etag:
    mov qword [rsp + 1648], 1   ; need_inject_etag = 1
    lea rdi, [rsp + 400]
    mov rsi, [rsp + 272]
    call turbo_hash
    mov edx, eax                ; key_hash low 32 bits
    mov rcx, [g_turbo_shm]
    mov rsi, [rcx]              ; db_gen
    lea rdi, [rsp + 1520]
    call _fmt_etag
    mov [rsp + 1584], rax       ; etag_len (> 0 marks Turbo-cacheable!)
    ; Inject ETag into raw headers
    mov rdi, [rsp + 1600]
    mov rsi, [rsp + 1608]
    lea rdx, [rsp + 1520]
    mov rcx, [rsp + 1584]
    lea r8, [rsp + 1608]
    call _inject_etag
    test rax, rax
    jz .chk_dyn_gzip
    mov [rsp + 1600], rax

.chk_dyn_gzip:
    ; Compress with Dynamic Huffman gzip if Turbo-cacheable OR client wants gzip
    mov r14, [g_resp_body + BUF_LEN]
    cmp r14, 256
    jb .send_resp
    cmp qword [rsp + 392], 0
    jne .do_gzip
    cmp qword [rsp + 1584], 0
    je .send_resp
.do_gzip:
    lea rdi, [r14 + 256]
    call req_alloc
    test rax, rax
    jz .send_resp
    mov r15, rax                ; gz_body_buf
    mov rdi, [g_resp_body + BUF_PTR]
    mov rsi, r14
    mov rdx, r15
    lea rcx, [r14 + 256]
    call rt_gzip_compress
    test rax, rax
    jle .send_resp
    cmp rax, r14
    jae .send_resp              ; skip gzip if not actually smaller!
    mov [rsp + 1632], r15       ; gz_body_ptr
    mov [rsp + 1640], rax       ; gz_body_len

    ; Build gzipped HTTP/1.1 headers (keep_alive | 2 -> adds Content-Encoding: gzip + Vary)
    mov rdi, rax
    mov rsi, [rsp + 144]
    or rsi, 2
    xor edx, edx
    call http_build_http11_headers
    test rax, rax
    jz .gz_abort
    mov r8, [rax + STR_PTR]
    mov r9, [rax + STR_LEN]
    mov [rsp + 1616], r8
    mov [rsp + 1624], r9
    ; Inject ETag into gzipped headers only if we generated one (not when WP already emitted ETag)
    cmp qword [rsp + 1648], 0
    je .send_resp
    mov rdi, r8
    mov rsi, r9
    lea rdx, [rsp + 1520]
    mov rcx, [rsp + 1584]
    lea r8, [rsp + 1624]
    call _inject_etag
    test rax, rax
    jz .send_resp
    mov [rsp + 1616], rax
    jmp .send_resp
.gz_abort:
    mov qword [rsp + 1632], 0
    mov qword [rsp + 1640], 0

.send_resp:
    ; Check cold If-None-Match match -> 304 Not Modified!
    cmp qword [rsp + 1584], 0
    je .chk_dyn_head
    mov rdx, [rsp + 208]
    cmp rdx, [rsp + 1584]
    jne .chk_dyn_head
    mov rdi, [rsp + 200]
    lea rsi, [rsp + 1520]
    call rt_memcmp
    test eax, eax
    jnz .chk_dyn_head
    lea rdi, [rsp + 312]
    lea rsi, [rsp + 1520]
    mov rdx, [rsp + 1584]
    call _build_304_resp
    mov rdi, [rsp + 0]
    lea rsi, [rsp + 312]
    mov rdx, rax
    call sys_write_all
    mov r14, rax
    jmp .maybe_store

.chk_dyn_head:
    ; HEAD request -> send headers only (0-byte body)!
    cmp qword [rsp + 64], 4
    jne .send_dyn_body
    mov rax, [rsp + 56]
    cmp dword [rax], 0x44414548 ; "HEAD"
    jne .send_dyn_body
    cmp qword [rsp + 392], 0
    je .dyn_head_raw
    cmp qword [rsp + 1616], 0
    je .dyn_head_raw
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 1616]
    mov rdx, [rsp + 1624]
    call sys_write_all
    mov r14, rax
    jmp .maybe_store
.dyn_head_raw:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 1600]
    mov rdx, [rsp + 1608]
    call sys_write_all
    mov r14, rax
    jmp .maybe_store

.send_dyn_body:
    ; Send gzipped hdr+body via writev if client wants gzip & we have it, else raw hdr+body
    cmp qword [rsp + 392], 0
    je .send_raw
    cmp qword [rsp + 1616], 0
    je .send_raw
    mov rax, [rsp + 1616]
    mov [rsp + 280 + 0], rax
    mov rax, [rsp + 1624]
    mov [rsp + 280 + 8], rax
    mov rax, [rsp + 1632]
    mov [rsp + 280 + 16], rax
    mov rax, [rsp + 1640]
    mov [rsp + 280 + 24], rax
    mov rdi, [rsp + 0]
    lea rsi, [rsp + 280]
    mov edx, 2
    call sys_writev_all
    mov r14, rax
    jmp .maybe_store

.send_raw:
    mov rax, [rsp + 1600]
    mov [rsp + 280 + 0], rax
    mov rax, [rsp + 1608]
    mov [rsp + 280 + 8], rax
    mov rax, [g_resp_body + BUF_PTR]
    mov [rsp + 280 + 16], rax
    mov rax, [g_resp_body + BUF_LEN]
    mov [rsp + 280 + 24], rax
    mov rdi, [rsp + 0]
    lea rsi, [rsp + 280]
    mov edx, 2
    call sys_writev_all
    mov r14, rax

.maybe_store:
    ; Store 200 (raw + Dynamic Huffman gzip), HEAD (raw + gzip headers), and 304 in g_turbo_shm!
    cmp qword [rsp + 1584], 0
    je .after_store
    lea rax, [rsp + 400]
    mov [rsp + 1424 + 0], rax
    mov rax, [rsp + 272]
    mov [rsp + 1424 + 8], rax
    lea rax, [rsp + 1520]
    mov [rsp + 1424 + 16], rax
    mov rax, [rsp + 1584]
    mov [rsp + 1424 + 24], rax
    mov rax, [rsp + 1600]
    mov [rsp + 1424 + 32], rax
    mov rax, [rsp + 1608]
    mov [rsp + 1424 + 40], rax
    mov rax, [g_resp_body + BUF_PTR]
    mov [rsp + 1424 + 48], rax
    mov rax, [g_resp_body + BUF_LEN]
    mov [rsp + 1424 + 56], rax
    mov rax, [rsp + 1616]
    mov [rsp + 1424 + 64], rax
    mov rax, [rsp + 1624]
    mov [rsp + 1424 + 72], rax
    mov rax, [rsp + 1632]
    mov [rsp + 1424 + 80], rax
    mov rax, [rsp + 1640]
    mov [rsp + 1424 + 88], rax
    lea rdi, [rsp + 1424]
    call _turbo_store_bundle

.after_store:
    call http_cleanup_uploads
    lea rdi, [g_arena_req]
    call arena_reset
    test r14, r14
    js .err_close
    xor eax, eax
    jmp .ret_clean

.need_more:
    mov eax, 1
    jmp .ret_clean
.bad_req:
    mov rdi, [rsp + 0]
    call _http_flush_batch
    mov rdi, [rsp + 0]
    lea rsi, [s_400_resp]
    mov edx, s_400_resp_len
    call sys_write_all
    jmp .err_close
.err_cleanup:
    call http_cleanup_uploads
    lea rdi, [g_arena_req]
    call arena_reset
.err_close:
    mov eax, -1
.ret_clean:
    add rsp, 1704
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Helper: _http_tune_client(int64_t fd)
; Sets TCP_NODELAY=1, SO_SNDBUF=1MiB, SO_RCVBUF=1MiB, SO_RCVTIMEO/SNDTIMEO=5s.
; ============================================================================
_http_tune_client:
    push rbx
    sub rsp, 32                 ; [rsp+0]=optval(16B); entry%16==8, push(8)+32 -> %16==0!
    mov rbx, rdi

    mov dword [rsp + 0], 1
    mov rdi, rbx
    mov esi, IPPROTO_TCP
    mov edx, TCP_NODELAY
    lea rcx, [rsp + 0]
    mov r8d, 4
    call sys_setsockopt

    mov dword [rsp + 0], 1048576
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_SNDBUF
    lea rcx, [rsp + 0]
    mov r8d, 4
    call sys_setsockopt

    mov dword [rsp + 0], 1048576
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_RCVBUF
    lea rcx, [rsp + 0]
    mov r8d, 4
    call sys_setsockopt

    mov qword [rsp + 0], 5
    mov qword [rsp + 8], 0
    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_RCVTIMEO
    lea rcx, [rsp + 0]
    mov r8d, 16
    call sys_setsockopt

    mov rdi, rbx
    mov esi, SOL_SOCKET
    mov edx, SO_SNDTIMEO
    lea rcx, [rsp + 0]
    mov r8d, 16
    call sys_setsockopt

    add rsp, 32
    pop rbx
    ret

; ============================================================================
; Helper: _http_drain_conn(int64_t fd, uint8_t *conn, void (*handler)(void),
;                          uint64_t defer_flush)
; -> 0 ok (keep-alive), 1 close_after_flush (Connection: close), -1 error
;
; Zero-copy O(1) cursor drain over conn->in_buf:
;   1. prev_slot fast path (~10ns/req, skips delimiter scan & hashing on burst)
;   2. SSE2 _find_crlfcrlf + direct-mapped per-worker L1 raw-request cache
;   3. Full _http_handle_req fallback (shared-memory Turbo / dynamic / POST / static)
;   Compacts conn->in_buf AT MOST ONCE at the end if trailing partial bytes remain!
; ============================================================================
_http_drain_conn:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    ; Entry%16==8, 6 pushes (48) -> %16==8; sub 72 -> %16==0!
    ; Stack:
    ;   [rsp+0]  = fd
    ;   [rsp+8]  = conn*
    ;   [rsp+16] = handler
    ;   [rsp+24] = defer_flush
    ;   [rsp+32] = consumed
    ;   [rsp+40] = keep_alive
    ;   [rsp+48] = cur_hdr_end
    ;   [rsp+56] = close_flag (0 or 1)
    sub rsp, 72
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov [rsp + 16], rdx
    mov [rsp + 24], rcx
    mov qword [rsp + 56], 0

    mov rbx, rsi                ; conn*
    xor r14d, r14d              ; pos = 0 (O(1) read cursor!)
    mov r15, [rbx + CONN_IN_LEN] ; rem = in_len
    mov qword [g_batch_cnt], 0

.loop:
    test r15, r15
    jz .compact_done
    lea r12, [rbx + CONN_BUF + r14] ; cur_ptr = &conn->buf[pos]

    ; --- Fast Path 1: prev_slot exact raw-request match (zero scan, zero hash!) ---
    mov rax, [g_turbo_shm]
    test rax, rax
    jz .scan_hdr
    mov rbp, [rax]              ; cur_gen = g_turbo_shm->db_gen
    mov r13, [g_l1_last_slot]
    test r13, r13
    jz .scan_hdr
    cmp [r13 + L1_GEN], rbp
    jne .scan_hdr
    mov rdx, [r13 + L1_REQ_LEN]
    cmp r15, rdx
    jb .scan_hdr
    ; Exact byte match against prev_slot raw HTTP request
    mov rdi, r12
    lea rsi, [r13 + L1_REQ_BYTES]
    call rt_memcmp
    test eax, eax
    jnz .scan_hdr
    ; HIT! Queue (wire_ptr, wire_len) into g_batch_iov!
    mov r8, [r13 + L1_WIRE_PTR]
    mov r9, [r13 + L1_WIRE_LEN]
    mov r10, [r13 + L1_REQ_LEN]
    jmp .queue_l1_hit

    ; --- Fast Path 2: SSE2 \r\n\r\n scan + direct-mapped L1 raw-request cache ---
.scan_hdr:
    mov rdi, r12
    mov rsi, r15
    call _find_crlfcrlf
    test rax, rax
    js .compact_done            ; incomplete header, wait for next read
    mov [rsp + 48], rax         ; hdr_end

    mov rcx, [g_turbo_shm]
    test rcx, rcx
    jz .call_full
    cmp rax, L1_MAX_REQ
    ja .call_full
    cmp dword [r12], 0x20544547 ; "GET " (4 bytes)?
    je .l1_try_hash
    cmp dword [r12], 0x44414548 ; "HEAD" (4 bytes)?
    jne .call_full
    cmp byte [r12 + 4], ' '
    jne .call_full
.l1_try_hash:
    mov rbp, [rcx]              ; cur_gen
    mov rdi, r12
    mov rsi, rax
    call turbo_hash             ; rax = hash
    mov r13, rax
    and r13, L1_SLOT_MASK
    imul r13, L1_SLOT_SIZE
    lea r13, [g_l1_cache + r13] ; slot*
    cmp [r13 + L1_GEN], rbp
    jne .call_full
    cmp [r13 + L1_HASH], rax
    jne .call_full
    mov rdx, [rsp + 48]         ; hdr_end
    cmp [r13 + L1_REQ_LEN], rdx
    jne .call_full
    mov rdi, r12
    lea rsi, [r13 + L1_REQ_BYTES]
    call rt_memcmp
    test eax, eax
    jnz .call_full
    ; L1 HIT!! Remember slot for next pipelined request!
    mov [g_l1_last_slot], r13
    mov r8, [r13 + L1_WIRE_PTR]
    mov r9, [r13 + L1_WIRE_LEN]
    mov r10, [rsp + 48]         ; hdr_end

.queue_l1_hit:
    mov rcx, [g_batch_cnt]
    mov rax, rcx
    shl rax, 4
    lea rdi, [g_batch_iov + rax]
    mov [rdi + 0], r8
    mov [rdi + 8], r9
    inc rcx
    mov [g_batch_cnt], rcx
    add r14, r10                ; pos += req_len
    sub r15, r10                ; rem -= req_len
    cmp rcx, BATCH_IOV_MAX
    jb .loop
    ; Batch full (128 responses): flush synchronously so we can keep draining!
    mov rdi, [rsp + 0]
    call _http_flush_batch
    test rax, rax
    js .err_ret
    jmp .loop

    ; --- Full HTTP parser + shared-memory Turbo / dynamic / POST / static ---
.call_full:
    mov rdi, [rsp + 0]          ; fd
    mov rsi, r12                ; cur_ptr
    mov rdx, [rsp + 48]         ; hdr_end
    mov rcx, r15                ; rem
    mov r8, [rsp + 16]          ; handler
    lea r9, [rsp + 32]          ; &consumed
    lea rax, [rsp + 40]         ; &keep_alive
    sub rsp, 8                  ; keep rsp % 16 == 0 after push!
    push rax
    call _http_handle_req
    add rsp, 16
    cmp eax, 1
    je .compact_done            ; incomplete body -> wait for next read
    test eax, eax
    js .err_ret
    mov rcx, [rsp + 32]         ; consumed
    add r14, rcx
    sub r15, rcx
    cmp qword [rsp + 40], 0     ; keep_alive == 0?
    jne .loop
    mov qword [rsp + 56], 1     ; mark close after flush

.compact_done:
    ; Compact conn->in_buf AT MOST ONCE per read(2) — ZERO copy when rem == 0!
    mov [rbx + CONN_IN_LEN], r15
    test r15, r15
    jz .maybe_flush
    test r14, r14
    jz .maybe_flush
    lea rdi, [rbx + CONN_BUF]
    lea rsi, [rbx + CONN_BUF + r14]
    mov rdx, r15
    call rt_memmove

.maybe_flush:
    cmp qword [rsp + 24], 0     ; defer_flush (io_uring async WRITEV)?
    jne .ret_ok
    mov rdi, [rsp + 0]
    call _http_flush_batch
    test rax, rax
    js .err_ret
.ret_ok:
    mov rax, [rsp + 56]         ; 0 = keep-alive, 1 = close_after_flush
    add rsp, 72
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err_ret:
    mov qword [g_batch_cnt], 0
    mov rax, -1
    add rsp, 72
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Pure-NASM Linux io_uring Helper: _ur_get_sqe() -> sqe* (zeroed 64B) or NULL
; ============================================================================
_ur_get_sqe:
    mov rcx, [g_ur_sq_tail]
    mov eax, dword [rcx]        ; tail
    mov rdx, [g_ur_sq_head]
    mov r8d, dword [rdx]        ; head
    mov r9d, eax
    sub r9d, r8d
    mov r10, [g_ur_sq_mask]
    mov r11d, dword [r10]       ; mask (entries - 1)
    cmp r9d, r11d
    ja .full
    mov r8d, eax
    and r8d, r11d               ; idx = tail & mask
    mov r9, [g_ur_sq_array]
    mov dword [r9 + r8 * 4], r8d
    inc eax
    mov dword [rcx], eax        ; advance sq_tail (caller issues sfence before enter)
    inc qword [g_ur_pending]
    shl r8, 6                   ; idx * 64
    mov rdi, [g_ur_sqes]
    add rdi, r8
    ; Zero 64-byte SQE (4 SSE2 stores)
    pxor xmm0, xmm0
    movdqu [rdi + 0], xmm0
    movdqu [rdi + 16], xmm0
    movdqu [rdi + 32], xmm0
    movdqu [rdi + 48], xmm0
    mov rax, rdi
    ret
.full:
    xor eax, eax
    ret

; Helper: _ur_queue_accept(int64_t listen_fd)
_ur_queue_accept:
    push rbx
    mov rbx, rdi
    call _ur_get_sqe
    test rax, rax
    jz .done
    mov byte [rax + 0], IORING_OP_ACCEPT
    mov dword [rax + 4], ebx
    mov qword [rax + 32], UD_ACCEPT
.done:
    pop rbx
    ret

; Helper: _ur_queue_recv(int64_t fd)
_ur_queue_recv:
    push rbx
    mov rbx, rdi
    call _ur_get_sqe
    test rax, rax
    jz .done
    mov rcx, rbx
    shl rcx, 15                 ; * CONN_SIZE (32768)
    lea rdx, [g_http_conns + rcx]
    mov r8, [rdx + CONN_IN_LEN]
    mov r9, CONN_BUF_CAP
    sub r9, r8
    jle .done
    lea r10, [rdx + CONN_BUF + r8]
    mov byte [rax + 0], IORING_OP_RECV
    mov dword [rax + 4], ebx
    mov qword [rax + 16], r10   ; addr
    mov dword [rax + 24], r9d   ; len
    mov r11, rbx
    shl r11, 8
    or r11, UD_RECV
    mov qword [rax + 32], r11   ; user_data = (fd << 8) | UD_RECV
.done:
    pop rbx
    ret

; Helper: _ur_queue_writev(int64_t fd)
; Queues IORING_OP_WRITEV from per-conn g_uring_iov[fd] starting at g_uring_iov_idx[fd].
_ur_queue_writev:
    push rbx
    mov rbx, rdi
    call _ur_get_sqe
    test rax, rax
    jz .done
    mov r8, [g_uring_iov_idx + rbx * 8]
    mov r9, [g_uring_iov_cnt + rbx * 8]
    sub r9, r8                  ; remaining iovs
    jle .done
    mov rcx, rbx
    shl rcx, 11                 ; fd * 128 * 16 = fd * 2048
    mov rdx, r8
    shl rdx, 4                  ; idx * 16
    lea r10, [g_uring_iov + rcx + rdx]
    mov byte [rax + 0], IORING_OP_WRITEV
    mov dword [rax + 4], ebx
    mov qword [rax + 16], r10   ; addr = &iov[idx]
    mov dword [rax + 24], r9d   ; len = remaining iov count
    mov r11, rbx
    shl r11, 8
    or r11, UD_WRITEV
    mov qword [rax + 32], r11
.done:
    pop rbx
    ret

; ============================================================================
; Pure-NASM Linux io_uring HTTP/1.1 Server Loop
; _http_serve_uring(int64_t listen_fd, void (*handler)(void)) -> -1 if unavailable
; Batches ACCEPT + RECV + pipelined WRITEV across all active sockets into ONE
; sys_io_uring_enter(426) syscall per loop tick. Automatically returns -1 on
; Rosetta 2 / restricted seccomp so http_serve_loop falls back to epoll cleanly.
; ============================================================================
_http_serve_uring:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    ; Entry%16==8, 6 pushes(48) -> %16==8; sub 152 -> %16==0!
    ; [rsp+0..119] = struct io_uring_params (120B)
    ; [rsp+120]    = listen_fd
    ; [rsp+128]    = handler
    sub rsp, 152
    mov [rsp + 120], rdi
    mov [rsp + 128], rsi

    ; Try io_uring_setup(256, SINGLE_ISSUER | DEFER_TASKRUN), fallback to flags=0
    mov rdi, rsp
    xor esi, esi
    mov edx, 120
    call rt_memset
    mov dword [rsp + 8], (IORING_SETUP_SINGLE_ISSUER | IORING_SETUP_DEFER_TASKRUN)
    mov edi, URING_ENTRIES
    mov rsi, rsp
    call sys_io_uring_setup
    test rax, rax
    jns .ur_ok
    mov rdi, rsp
    xor esi, esi
    mov edx, 120
    call rt_memset
    mov edi, URING_ENTRIES
    mov rsi, rsp
    call sys_io_uring_setup
    test rax, rax
    js .ur_unavail
.ur_ok:
    mov [g_ur_fd], rax
    mov r12, rax                ; ring_fd

    ; Map SQ ring: sq_off.array (offset 40+24=64) + sq_entries (offset 0) * 4
    mov eax, dword [rsp + 0]    ; sq_entries
    shl eax, 2
    add eax, dword [rsp + 64]   ; sq_off.array
    mov rsi, rax
    xor edi, edi
    mov edx, (PROT_READ | PROT_WRITE)
    mov ecx, MAP_SHARED
    mov r8, r12
    mov r9d, IORING_OFF_SQ_RING
    call sys_mmap
    test rax, rax
    js .ur_fail_close
    mov [g_ur_sq_ring], rax

    ; Map CQ ring: cq_off.cqes (offset 80+20=100) + cq_entries (offset 4) * 16
    mov eax, dword [rsp + 4]    ; cq_entries
    shl eax, 4
    add eax, dword [rsp + 100]  ; cq_off.cqes
    mov rsi, rax
    xor edi, edi
    mov edx, (PROT_READ | PROT_WRITE)
    mov ecx, MAP_SHARED
    mov r8, r12
    mov r9d, IORING_OFF_CQ_RING
    call sys_mmap
    test rax, rax
    js .ur_fail_close
    mov [g_ur_cq_ring], rax

    ; Map SQE array: sq_entries * 64
    mov eax, dword [rsp + 0]
    shl rax, 6
    mov rsi, rax
    xor edi, edi
    mov edx, (PROT_READ | PROT_WRITE)
    mov ecx, MAP_SHARED
    mov r8, r12
    mov r9d, IORING_OFF_SQES
    call sys_mmap
    test rax, rax
    js .ur_fail_close
    mov [g_ur_sqes], rax

    ; Cache ring pointers (params: sq_off=+40, cq_off=+80)
    mov rbx, [g_ur_sq_ring]
    mov eax, dword [rsp + 40]   ; sq_off.head
    lea rcx, [rbx + rax]
    mov [g_ur_sq_head], rcx
    mov eax, dword [rsp + 44]   ; sq_off.tail
    lea rcx, [rbx + rax]
    mov [g_ur_sq_tail], rcx
    mov eax, dword [rsp + 48]   ; sq_off.ring_mask
    lea rcx, [rbx + rax]
    mov [g_ur_sq_mask], rcx
    mov eax, dword [rsp + 64]   ; sq_off.array
    lea rcx, [rbx + rax]
    mov [g_ur_sq_array], rcx

    mov rbx, [g_ur_cq_ring]
    mov eax, dword [rsp + 80]   ; cq_off.head
    lea rcx, [rbx + rax]
    mov [g_ur_cq_head], rcx
    mov eax, dword [rsp + 84]   ; cq_off.tail
    lea rcx, [rbx + rax]
    mov [g_ur_cq_tail], rcx
    mov eax, dword [rsp + 88]   ; cq_off.ring_mask
    lea rcx, [rbx + rax]
    mov [g_ur_cq_mask], rcx
    mov eax, dword [rsp + 100]  ; cq_off.cqes
    lea rcx, [rbx + rax]
    mov [g_ur_cqes], rcx

    mov qword [g_ur_pending], 0

    ; Clear O_NONBLOCK on listen_fd for blocking io_uring ACCEPT
    mov rdi, [rsp + 120]
    call _ur_queue_accept

.ur_loop:
    cmp qword [g_shutdown_flag], 0
    jne .ur_shutdown
    sfence                      ; publish sq_tail writes to kernel
    mov rsi, [g_ur_pending]
    mov qword [g_ur_pending], 0
    mov rdi, [g_ur_fd]
    mov edx, 1                  ; min_complete = 1
    mov ecx, IORING_ENTER_GETEVENTS
    xor r8d, r8d
    call sys_io_uring_enter
    cmp qword [g_shutdown_flag], 0
    jne .ur_shutdown
    cmp rax, -4                 ; EINTR
    je .ur_loop

    ; Drain all ready CQEs in userspace (ZERO syscalls!)
    mov r14, [g_ur_cq_head]
    mov r15, [g_ur_cq_tail]
    mov rbp, [g_ur_cq_mask]
    mov r13d, dword [r14]       ; head
.cqe_loop:
    lfence
    cmp r13d, dword [r15]       ; head == tail?
    je .cqe_done
    mov eax, r13d
    and eax, dword [rbp]        ; idx = head & mask
    shl rax, 4                  ; * 16
    mov rcx, [g_ur_cqes]
    mov rbx, [rcx + rax + 0]    ; user_data
    movsxd r12, dword [rcx + rax + 8] ; res
    inc r13d
    mov dword [r14], r13d       ; advance cq_head

    mov rax, rbx
    and eax, UD_TAG_MASK
    cmp eax, UD_ACCEPT
    je .on_accept
    cmp eax, UD_RECV
    je .on_recv
    cmp eax, UD_WRITEV
    je .on_writev
    jmp .cqe_loop

.on_accept:
    ; Re-arm ACCEPT on listen_fd immediately
    mov rdi, [rsp + 120]
    call _ur_queue_accept
    test r12, r12
    js .cqe_loop
    cmp r12, CONN_MAX
    jae .acc_drop_ur
    mov rdi, r12
    call _http_tune_client
    mov rax, r12
    shl rax, 15
    lea rcx, [g_http_conns + rax]
    mov qword [rcx + CONN_IN_LEN], 0
    mov qword [rcx + CONN_ACTIVE], 1
    mov byte [g_uring_close + r12], 0
    mov rdi, r12
    call _ur_queue_recv
    jmp .cqe_loop
.acc_drop_ur:
    mov rdi, r12
    call sys_close
    jmp .cqe_loop

.on_recv:
    shr rbx, 8                  ; client_fd
    cmp r12, 0
    jle .close_ur_fd
    mov rax, rbx
    shl rax, 15
    lea rsi, [g_http_conns + rax] ; conn*
    add [rsi + CONN_IN_LEN], r12
    mov rdi, rbx                ; fd
    mov rdx, [rsp + 128]        ; handler
    mov ecx, 1                  ; defer_flush = 1 (async IORING_OP_WRITEV!)
    call _http_drain_conn
    test rax, rax
    js .close_ur_fd
    mov byte [g_uring_close + rbx], al ; 0 = keep-alive, 1 = close after writev
    mov rcx, [g_batch_cnt]
    test rcx, rcx
    jz .recv_no_batch
    ; Copy g_batch_iov[0..rcx] to per-conn g_uring_iov[fd] and queue async WRITEV!
    mov qword [g_batch_cnt], 0
    mov [g_uring_iov_cnt + rbx * 8], rcx
    mov qword [g_uring_iov_idx + rbx * 8], 0
    mov rdx, rcx
    shl rdx, 4                  ; bytes = cnt * 16
    mov rax, rbx
    shl rax, 11                 ; fd * 2048
    lea rdi, [g_uring_iov + rax]
    lea rsi, [g_batch_iov]
    call rt_memcpy
    mov rdi, rbx
    call _ur_queue_writev
    jmp .cqe_loop
.recv_no_batch:
    cmp byte [g_uring_close + rbx], 0
    jne .close_ur_fd
    mov rdi, rbx
    call _ur_queue_recv
    jmp .cqe_loop

.on_writev:
    shr rbx, 8                  ; client_fd
    cmp r12, 0
    jle .close_ur_fd
    ; Advance per-conn iov cursor by bytes written (r12)
    mov r8, [g_uring_iov_idx + rbx * 8]
    mov r9, [g_uring_iov_cnt + rbx * 8]
    mov rax, rbx
    shl rax, 11
    lea r10, [g_uring_iov + rax]
.adv_iov:
    cmp r8, r9
    jae .wv_done
    mov rax, r8
    shl rax, 4
    mov rcx, [r10 + rax + 8]    ; iov_len
    cmp r12, rcx
    jb .wv_partial
    sub r12, rcx
    inc r8
    jmp .adv_iov
.wv_partial:
    add [r10 + rax + 0], r12
    sub [r10 + rax + 8], r12
    mov [g_uring_iov_idx + rbx * 8], r8
    mov rdi, rbx
    call _ur_queue_writev
    jmp .cqe_loop
.wv_done:
    cmp byte [g_uring_close + rbx], 0
    jne .close_ur_fd
    mov rdi, rbx
    call _ur_queue_recv
    jmp .cqe_loop

.close_ur_fd:
    mov rax, rbx
    shl rax, 15
    lea rcx, [g_http_conns + rax]
    mov qword [rcx + CONN_IN_LEN], 0
    mov qword [rcx + CONN_ACTIVE], 0
    mov rdi, rbx
    call sys_close
    jmp .cqe_loop

.cqe_done:
    jmp .ur_loop

.ur_shutdown:
    ; Graceful SIGTERM drain: close listen_fd, ring_fd, and all open connections, return 0!
    mov rdi, [rsp + 120]
    call sys_close
    mov rdi, [g_ur_fd]
    call sys_close
    xor ebx, ebx
.ur_close_all:
    cmp ebx, CONN_MAX
    jae .ur_ret_zero
    mov rax, rbx
    shl rax, 15
    lea rcx, [g_http_conns + rax]
    cmp qword [rcx + CONN_ACTIVE], 0
    je .ur_ca_next
    mov qword [rcx + CONN_ACTIVE], 0
    mov rdi, rbx
    call sys_close
.ur_ca_next:
    inc ebx
    jmp .ur_close_all
.ur_ret_zero:
    xor eax, eax
    add rsp, 152
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.ur_fail_close:
    mov rdi, [g_ur_fd]
    call sys_close
.ur_unavail:
    mov rax, -1
    add rsp, 152
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; http_serve_loop(uint64_t port, void (*handler)(void))
; Tries pure-NASM Linux io_uring first (zero-syscall batched async I/O);
; seamlessly falls back to SO_REUSEPORT + epoll if io_uring is unavailable
; (e.g. Rosetta 2 or restricted container seccomp).
; ============================================================================
global http_serve_loop
http_serve_loop:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [rsp+0]=epfd, [rsp+8]=listen_fd, [rsp+16]=handler, [rsp+24]=ev_tmp(16B)
    sub rsp, 48                 ; 5 pushes (40) + 48 = 88 (+8=96, 16-aligned!)
    mov [g_http_port_num], rdi
    mov [rsp + 16], rsi
    mov qword [g_l1_last_slot], 0

    ; Format port number into g_http_port_str
    mov rax, rdi
    lea r8, [g_http_port_str + 15]
    mov byte [r8], 0
    mov ecx, 10
.p_fmt:
    dec r8
    xor edx, edx
    div rcx
    add dl, '0'
    mov [r8], dl
    test rax, rax
    jnz .p_fmt
    lea rdi, [g_http_port_str]
.p_cp:
    mov al, [r8]
    mov [rdi], al
    inc r8
    inc rdi
    test al, al
    jnz .p_cp

    call sys_ignore_sigpipe

    mov rdi, [g_http_port_num]
    call http_listen_tcp
    test rax, rax
    js .fatal_ret
    mov [rsp + 8], rax          ; listen_fd

    ; Try native Linux io_uring loop first (returns 0 on graceful shutdown, -1 on ENOSYS/EPERM)
    mov rdi, rax
    mov rsi, [rsp + 16]
    call _http_serve_uring
    test rax, rax
    jns .fatal_ret

    ; Seamless fallback to epoll_wait loop (with 60s idle/slowloris reaper + graceful SIGTERM!)
    xor edi, edi
    call sys_epoll_create1
    test rax, rax
    js .fatal_ret
    mov [rsp + 0], rax          ; epfd

    call sys_time_mono
    mov [g_now_mono], rax
    mov [g_last_reap_mono], rax

    ; Add listen_fd to epoll
    mov dword [rsp + 24 + 0], EPOLLIN
    mov rax, [rsp + 8]
    mov qword [rsp + 24 + 4], rax
    mov rdi, [rsp + 0]
    mov esi, EPOLL_CTL_ADD
    mov rdx, rax
    lea rcx, [rsp + 24]
    call sys_epoll_ctl

.ev_loop:
    cmp qword [g_shutdown_flag], 0
    jne .graceful_exit

    mov rdi, [rsp + 0]          ; epfd
    lea rsi, [g_http_events]
    mov edx, EPOLL_MAX_EVENTS
    mov ecx, 5000               ; 5s wake interval for idle/slowloris reaper
    call sys_epoll_wait
    cmp qword [g_shutdown_flag], 0
    jne .graceful_exit
    mov r12, rax                ; nevents (or 0 timeout / -EINTR)

    ; Refresh monotonic clock once per epoll_wait tick & reap idle sockets (>60s) every >=5s
    call sys_time_mono
    mov [g_now_mono], rax
    mov rcx, rax
    sub rcx, [g_last_reap_mono]
    cmp rcx, 5
    jb .after_reap
    mov [g_last_reap_mono], rax
    mov r14, rax                ; now
    xor ebx, ebx
.reap_loop:
    cmp ebx, CONN_MAX
    jae .after_reap
    mov rax, rbx
    shl rax, 15
    lea rcx, [g_http_conns + rax]
    cmp qword [rcx + CONN_ACTIVE], 0
    je .reap_next
    mov rax, r14
    sub rax, [g_conn_last_seen + rbx * 8]
    cmp rax, CONN_IDLE_SECS
    jb .reap_next
    mov rdi, [rsp + 0]
    mov rsi, rbx
    call _http_close_conn
.reap_next:
    inc ebx
    jmp .reap_loop
.after_reap:
    cmp r12, 0
    jle .ev_loop
    xor r13d, r13d              ; i = 0

.ev_each:
    cmp r13, r12
    jae .ev_loop
    imul rax, r13, EPOLL_EV_SIZE
    lea rcx, [g_http_events + rax]
    mov r14d, dword [rcx + 0]   ; events mask
    mov r15, qword [rcx + 4]    ; fd

    cmp r15, [rsp + 8]          ; listen_fd?
    jne .client_ev

    ; --- Accept all pending connections ---
.acc_loop:
    mov rdi, [rsp + 8]
    xor esi, esi
    xor edx, edx
    call sys_accept
    test rax, rax
    js .ev_next
    mov rbx, rax                ; client_fd
    cmp rbx, CONN_MAX
    jae .acc_drop

    mov rdi, rbx
    call _http_tune_client

    ; Reset conn slot, record last_seen timestamp, and register with epoll
    mov rax, rbx
    shl rax, 15                 ; * 32768 (CONN_SIZE)
    lea rcx, [g_http_conns + rax]
    mov qword [rcx + CONN_IN_LEN], 0
    mov qword [rcx + CONN_ACTIVE], 1
    mov rax, [g_now_mono]
    mov [g_conn_last_seen + rbx * 8], rax

    mov dword [rsp + 24 + 0], EPOLLIN | EPOLLRDHUP
    mov qword [rsp + 24 + 4], rbx
    mov rdi, [rsp + 0]
    mov esi, EPOLL_CTL_ADD
    mov rdx, rbx
    lea rcx, [rsp + 24]
    call sys_epoll_ctl
    test rax, rax
    jns .acc_loop
.acc_drop:
    mov rdi, rbx
    call sys_close
    jmp .acc_loop

    ; --- Handle readable client_fd ---
.client_ev:
    test r14d, EPOLLERR | EPOLLHUP
    jnz .close_c
    mov rax, r15
    shl rax, 15                 ; * 32768 (CONN_SIZE)
    lea rbx, [g_http_conns + rax]   ; conn*
    mov rcx, [rbx + CONN_IN_LEN]
    mov rdx, CONN_BUF_CAP
    sub rdx, rcx
    jle .close_c

    mov rdi, r15
    lea rsi, [rbx + CONN_BUF + rcx]
    call sys_read
    cmp rax, -4                 ; EINTR
    je .ev_next
    cmp rax, 0
    jle .close_c
    add [rbx + CONN_IN_LEN], rax
    mov rax, [g_now_mono]
    mov [g_conn_last_seen + r15 * 8], rax

    ; Drain all complete requests in O(1) zero-copy cursor mode (SSE2 + L1 cache + writev batch)
    mov rdi, r15                ; fd
    mov rsi, rbx                ; conn*
    mov rdx, [rsp + 16]         ; handler
    xor ecx, ecx                ; defer_flush = 0 (flush via single writev!)
    call _http_drain_conn
    test rax, rax
    js .close_c
    jnz .close_c                ; Connection: close (already flushed)
    test r14d, EPOLLRDHUP
    jz .ev_next
.close_c:
    mov qword [g_batch_cnt], 0
    mov rdi, [rsp + 0]
    mov rsi, r15
    call _http_close_conn

.ev_next:
    inc r13
    jmp .ev_each

.graceful_exit:
    ; Close listen_fd, all active client sockets, and epfd cleanly
    mov rdi, [rsp + 8]
    call sys_close
    xor ebx, ebx
.g_close_all:
    cmp ebx, CONN_MAX
    jae .g_done
    mov rax, rbx
    shl rax, 15
    lea rcx, [g_http_conns + rax]
    cmp qword [rcx + CONN_ACTIVE], 0
    je .g_next
    mov rdi, [rsp + 0]
    mov rsi, rbx
    call _http_close_conn
.g_next:
    inc ebx
    jmp .g_close_all
.g_done:
    mov rdi, [rsp + 0]
    call sys_close

.fatal_ret:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
