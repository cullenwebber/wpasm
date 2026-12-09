; ============================================================================
; fcgi.asm — FastCGI 1.0 Responder Server & Wire Frame Codec
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern g_arena_req
extern arena_reset, req_alloc
extern rt_memcpy, rt_memset
extern sys_socket, sys_setsockopt, sys_bind, sys_listen, sys_accept, sys_close
extern sys_unlink, sys_chmod, sys_read_exact, sys_write_all, sys_ignore_sigpipe, g_shutdown_flag
extern wp_request_guard
extern buf_init, buf_append, buf_append_byte, buf_to_str
extern str_new, str_from_cstr
extern arr_new, arr_set_str, arr_get_str, zval_str, zval_to_str
extern http_init_request, http_build_cgi_headers, http_cleanup_uploads, http_resp_is_cacheable
extern g_resp_body, g_turbo_shm
extern turbo_lookup_fcgi, turbo_store, turbo_is_cacheable_uri
extern arena_alloc, sys_writev_all

%ifdef RE_PROF
extern re_prof_dump
%endif
section .rodata
%ifdef RE_PROF
re_prof_path: db "/tmp/re_prof.tsv", 0
%endif
zero_pad8:          db 0, 0, 0, 0, 0, 0, 0, 0
fcgi_gv_reply:
    ; Name-value pairs: FCGI_MAX_CONNS=1, FCGI_MAX_REQS=1, FCGI_MPXS_CONNS=0
    db 14, 1, "FCGI_MAX_CONNS1"
    db 13, 1, "FCGI_MAX_REQS1"
    db 15, 1, "FCGI_MPXS_CONNS0"
fcgi_gv_reply_len   equ $ - fcgi_gv_reply
fcgi_k_method:      db "REQUEST_METHOD", 0
fcgi_k_host:        db "HTTP_HOST", 0
fcgi_k_uri:         db "REQUEST_URI", 0
fcgi_k_cookie:      db "HTTP_COOKIE", 0
fcgi_k_ifmod:       db "HTTP_IF_MODIFIED_SINCE", 0
fcgi_k_ifnone:      db "HTTP_IF_NONE_MATCH", 0

section .text

; ============================================================================
; fcgi_parse_nvpairs(const uint8_t *buf, uint64_t len, PhpArray *target) -> 0 ok, -1 err
; Decodes FastCGI Name-Value pairs (1-byte & 4-byte lengths) into PhpArray.
; ============================================================================
global fcgi_parse_nvpairs
fcgi_parse_nvpairs:
    test rdi, rdi
    jz .ok_zero
    test rdx, rdx
    jz .ok_zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov r12, rdi                ; ptr
    mov r13, rdi
    add r13, rsi                ; end
    mov rbx, rdx                ; target PhpArray*

.loop:
    cmp r12, r13
    jae .ok
    ; Read name_len
    movzx r14d, byte [r12]
    test r14d, 0x80
    jnz .nlen4
    inc r12
    jmp .vlen
.nlen4:
    lea rax, [r12 + 4]
    cmp rax, r13
    ja .err
    mov r14d, dword [r12]
    bswap r14d
    and r14d, 0x7FFFFFFF
    add r12, 4

.vlen:
    cmp r12, r13
    jae .err
    movzx r15d, byte [r12]
    test r15d, 0x80
    jnz .vlen4
    inc r12
    jmp .extract
.vlen4:
    lea rax, [r12 + 4]
    cmp rax, r13
    ja .err
    mov r15d, dword [r12]
    bswap r15d
    and r15d, 0x7FFFFFFF
    add r12, 4

.extract:
    lea rax, [r12 + r14]
    add rax, r15
    cmp rax, r13
    ja .err

    mov rdi, r12
    mov rsi, r14
    call str_new
    mov [rsp], rax              ; name Str*
    lea rdi, [r12 + r14]
    mov rsi, r15
    call str_new
    mov rdi, rax
    call zval_str
    mov rsi, [rsp]              ; name Str*
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str

    add r12, r14
    add r12, r15
    jmp .loop

.ok:
    xor eax, eax
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov rax, -1
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ok_zero:
    xor eax, eax
    ret

; ============================================================================
; fcgi_encode_record(StrBuf *out, uint8_t type, uint16_t req_id,
;                    const uint8_t *payload, uint64_t len)
; Automatically splits payloads > 65528 bytes into multiple FastCGI records.
; If len == 0, emits a single empty terminator record.
; ============================================================================
global fcgi_encode_record
fcgi_encode_record:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [0]=8-byte FCGI header
    mov rbx, rdi                ; out StrBuf*
    mov r12d, esi               ; type
    mov r13d, edx               ; req_id
    mov r14, rcx                ; payload ptr
    mov r15, r8                 ; remaining len

    test r15, r15
    jz .emit_chunk

.loop:
    test r15, r15
    jz .done
.emit_chunk:
    mov r8, r15
    cmp r8, 65528
    jbe .len_ok
    mov r8, 65528
.len_ok:
    ; pad = (8 - (r8 & 7)) & 7
    mov r9, r8
    neg r9
    and r9, 7

    mov byte [rsp + 0], FCGI_VERSION_1
    mov byte [rsp + 1], r12b
    mov eax, r13d
    xchg al, ah
    mov word [rsp + 2], ax      ; req_id BE
    mov eax, r8d
    xchg al, ah
    mov word [rsp + 4], ax      ; content_len BE
    mov byte [rsp + 6], r9b     ; padding_len
    mov byte [rsp + 7], 0       ; reserved

    push r8
    push r9
    mov rdi, rbx
    lea rsi, [rsp + 16]
    mov rdx, 8
    call buf_append
    pop r9
    pop r8

    test r8, r8
    jz .pad
    push r8
    push r9
    mov rdi, rbx
    mov rsi, r14
    mov rdx, r8
    call buf_append
    pop r9
    pop r8
.pad:
    test r9, r9
    jz .adv
    mov [rsp + 8], r8
    mov rdi, rbx
    lea rsi, [zero_pad8]
    mov rdx, r9
    call buf_append
    mov r8, [rsp + 8]
.adv:
    add r14, r8
    sub r15, r8
    test r15, r15
    jnz .loop

.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global fcgi_encode_end_request
; fcgi_encode_end_request(StrBuf *out, uint16_t req_id, uint32_t app_status, uint8_t proto_status)
fcgi_encode_end_request:
    sub rsp, 24
    mov eax, edx
    bswap eax
    mov dword [rsp + 0], eax    ; appStatus BE
    mov byte  [rsp + 4], cl     ; protocolStatus
    mov byte  [rsp + 5], 0
    mov word  [rsp + 6], 0
    mov edx, esi                ; req_id
    mov esi, FCGI_END_REQUEST
    mov rcx, rsp
    mov r8, 8
    call fcgi_encode_record
    add rsp, 24
    ret

; ============================================================================
; fcgi_send_response(fd, req_id, hdr_ptr, hdr_len, body_ptr, body_len) -> 0 / -1
; Emits FCGI_STDOUT records for headers then body, the empty STDOUT terminator
; and FCGI_END_REQUEST in one gathered writev(2) stream. Record framing
; (65528-byte max content, 8-byte padding) matches fcgi_encode_record; payload
; bytes are referenced in place, never copied.
; ============================================================================
global fcgi_send_response
fcgi_send_response:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56                 ; 6 pushes + ret + 56 = 112 (16-aligned)
    mov [rsp + 0], rdi          ; fd
    mov [rsp + 8], rsi          ; req_id
    mov [rsp + 32], rdx         ; hdr_ptr
    mov [rsp + 40], rcx         ; hdr_len
    mov [rsp + 16], r8          ; body_ptr
    mov [rsp + 24], r9          ; body_len

    ; max_records = hdr_len/65528 + body_len/65528 + 4
    mov rax, rcx
    xor edx, edx
    mov ecx, 65528
    div rcx
    mov rbx, rax
    mov rax, [rsp + 24]
    xor edx, edx
    div rcx
    add rbx, rax
    add rbx, 4
    mov [rsp + 48], rbx

    ; iov array: max_records * 3 iovecs * 16 bytes
    lea rdi, [g_arena_req]
    lea rsi, [rbx + rbx*2]
    shl rsi, 4
    call arena_alloc
    test rax, rax
    jz .fail
    mov r12, rax                ; iov cursor
    mov [rsp + 48], rax         ; iov base (record count no longer needed)

    ; record header slots: max_records * 16 bytes
    lea rdi, [g_arena_req]
    mov rsi, rbx
    shl rsi, 4
    call arena_alloc
    test rax, rax
    jz .fail
    mov rbp, rax                ; header slot cursor
    xor r13d, r13d              ; iov count

    mov rax, [rsp + 8]
    xchg al, ah
    movzx ebx, ax               ; req_id big-endian (16-bit)

    mov r14, [rsp + 32]
    mov r15, [rsp + 40]
    call .emit_stream
    mov r14, [rsp + 16]
    mov r15, [rsp + 24]
    call .emit_stream

    ; Empty FCGI_STDOUT terminator
    mov byte [rbp + 0], FCGI_VERSION_1
    mov byte [rbp + 1], FCGI_STDOUT
    mov word [rbp + 2], bx
    mov dword [rbp + 4], 0
    mov [r12], rbp
    mov qword [r12 + 8], 8
    add r12, 16
    inc r13
    add rbp, 16

    ; FCGI_END_REQUEST (header + 8-byte body, contiguous)
    mov byte [rbp + 0], FCGI_VERSION_1
    mov byte [rbp + 1], FCGI_END_REQUEST
    mov word [rbp + 2], bx
    mov word [rbp + 4], 0x0800  ; content_len = 8 (BE)
    mov word [rbp + 6], 0
    mov dword [rbp + 8], 0      ; appStatus = 0
    mov byte [rbp + 12], FCGI_REQUEST_COMPLETE
    mov byte [rbp + 13], 0
    mov word [rbp + 14], 0
    mov [r12], rbp
    mov qword [r12 + 8], 16
    inc r13

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 48]
    mov rdx, r13
    call sys_writev_all
    jmp .out

.fail:
    mov rax, -1
.out:
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; Local: emit STDOUT records for (r14 ptr, r15 len). Uses rbx (BE req_id),
; rbp (header slot cursor), r12 (iov cursor), r13 (iov count). No calls.
.emit_stream:
    test r15, r15
    jz .es_done
    mov r8, r15
    cmp r8, 65528
    jbe .es_len_ok
    mov r8, 65528
.es_len_ok:
    mov r9, r8
    neg r9
    and r9, 7                   ; pad = (8 - (len & 7)) & 7
    mov byte [rbp + 0], FCGI_VERSION_1
    mov byte [rbp + 1], FCGI_STDOUT
    mov word [rbp + 2], bx
    mov eax, r8d
    xchg al, ah
    mov word [rbp + 4], ax
    mov byte [rbp + 6], r9b
    mov byte [rbp + 7], 0
    mov [r12], rbp
    mov qword [r12 + 8], 8
    mov [r12 + 16], r14
    mov [r12 + 24], r8
    add r12, 32
    add r13, 2
    test r9, r9
    jz .es_nopad
    lea rax, [zero_pad8]
    mov [r12], rax
    mov [r12 + 8], r9
    add r12, 16
    inc r13
.es_nopad:
    add rbp, 16
    add r14, r8
    sub r15, r8
    jmp .emit_stream
.es_done:
    ret

; ============================================================================
; Listen Socket Setup (TCP & Unix Domain Socket)
; ============================================================================
global fcgi_listen_tcp
; fcgi_listen_tcp(uint16_t port) -> listen_fd or -1
fcgi_listen_tcp:
    push rbx
    push r12
    sub rsp, 24                 ; [0]=sockaddr_in(16), [16]=optval(4) (2 pushes + 24 = 40, +8=48, 16-aligned)
    mov r12d, edi               ; port

    mov rdi, AF_INET
    mov rsi, SOCK_STREAM
    xor edx, edx
    call sys_socket
    test rax, rax
    js .fail
    mov rbx, rax

    mov dword [rsp + 16], 1
    mov rdi, rbx
    mov rsi, SOL_SOCKET
    mov rdx, SO_REUSEADDR
    lea rcx, [rsp + 16]
    mov r8, 4
    call sys_setsockopt

    mov qword [rsp + 0], 0
    mov qword [rsp + 8], 0
    mov word [rsp + 0], AF_INET
    mov eax, r12d
    xchg al, ah
    mov word [rsp + 2], ax
    ; INADDR_ANY = 0.0.0.0

    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 16
    call sys_bind
    test rax, rax
    js .fail_close

    mov rdi, rbx
    mov rsi, 128
    call sys_listen
    test rax, rax
    js .fail_close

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

global fcgi_listen_unix
; fcgi_listen_unix(const char *path) -> listen_fd or -1
fcgi_listen_unix:
    push rbx
    push r12
    sub rsp, 120                ; sockaddr_un(110)
    mov r12, rdi

    call sys_unlink             ; remove stale socket if any

    mov rdi, AF_UNIX
    mov rsi, SOCK_STREAM
    xor edx, edx
    call sys_socket
    test rax, rax
    js .fail
    mov rbx, rax

    mov rdi, rsp
    xor esi, esi
    mov rdx, 112
    call rt_memset
    mov word [rsp], AF_UNIX
    lea rdi, [rsp + 2]
    mov rsi, r12
    mov rcx, 107
.cp:
    lodsb
    stosb
    test al, al
    jz .cp_d
    dec rcx
    jnz .cp
    mov byte [rdi], 0
.cp_d:
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 110
    call sys_bind
    test rax, rax
    js .fail_close

    mov rdi, r12
    mov rsi, 0o666
    call sys_chmod

    mov rdi, rbx
    mov rsi, 128
    call sys_listen
    test rax, rax
    js .fail_close

    mov rax, rbx
    add rsp, 120
    pop r12
    pop rbx
    ret
.fail_close:
    mov rdi, rbx
    call sys_close
.fail:
    mov rax, -1
    add rsp, 120
    pop r12
    pop rbx
    ret

; ============================================================================
; FastCGI Responder Event Loop
; fcgi_serve_loop(int64_t listen_fd, void (*handler)(void *ctx))
; ============================================================================
global fcgi_serve_loop
fcgi_serve_loop:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack frame (160 bytes):
    ;   [0]   = hdr[8]
    ;   [8]   = req_id (8)
    ;   [16]  = keep_conn (8)
    ;   [24]  = params StrBuf (32B: 24..55)
    ;   [56]  = stdin  StrBuf (32B: 56..87)
    ;   [88]  = out    StrBuf (32B: 88..119)
    ;   [120] = pad_discard[256] (120..375)
    ;   [384] = reusable 64 KiB read buffer ptr
    sub rsp, 400                ; 5 pushes (40) + 400 = 440 (+8=448, 16-aligned!)
    mov r12, rdi                ; listen_fd
    mov r13, rsi                ; handler fn

    call sys_ignore_sigpipe

.accept_loop:
    cmp qword [g_shutdown_flag], 0
    jne .fcgi_shutdown
    mov rdi, r12
    xor esi, esi
    xor edx, edx
    call sys_accept
    cmp qword [g_shutdown_flag], 0
    jne .fcgi_shutdown
    cmp rax, -4                 ; EINTR
    je .accept_loop
    test rax, rax
    js .accept_loop
    mov rbx, rax                ; client_fd

.req_loop:
    lea rdi, [g_arena_req]
    call arena_reset

    mov qword [rsp + 8], 0      ; req_id
    mov qword [rsp + 16], 0     ; keep_conn
    lea rdi, [rsp + 24]
    mov rsi, 2048
    call buf_init
    test rax, rax
    js .close_client
    lea rdi, [rsp + 56]
    mov rsi, 1024
    call buf_init
    test rax, rax
    js .close_client
    mov rdi, 65536
    call req_alloc
    test rax, rax
    jz .close_client
    mov [rsp + 384], rax        ; reusable 64 KiB payload read buffer

.rec_loop:
    ; Read 8-byte FastCGI record header
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 8
    call sys_read_exact
    test rax, rax
    js .close_client

    ; Validate FastCGI protocol version == 1
    cmp byte [rsp + 0], FCGI_VERSION_1
    jne .close_client

    movzx r14d, byte [rsp + 1]  ; type
    movzx eax, word [rsp + 2]
    xchg al, ah
    mov r15d, eax               ; rec_req_id
    movzx eax, word [rsp + 4]
    xchg al, ah
    mov r8d, eax                ; content_len
    movzx r9d, byte [rsp + 6]   ; padding_len

    ; Read content_len bytes into reusable 64 KiB buffer
    mov r10, [rsp + 384]        ; payload ptr
    test r8, r8
    jz .read_pad
    push r8
    push r9
    mov rdi, rbx
    mov rsi, r10
    mov rdx, r8
    call sys_read_exact
    pop r9
    pop r8
    test rax, rax
    js .close_client
    mov r10, [rsp + 384]

.read_pad:
    test r9, r9
    jz .dispatch_rec
    push r8
    push r10
    mov rdi, rbx
    lea rsi, [rsp + 16 + 120]
    mov rdx, r9
    call sys_read_exact
    pop r10
    pop r8
    test rax, rax
    js .close_client

.dispatch_rec:
    cmp r14d, FCGI_BEGIN_REQUEST
    je .on_begin
    cmp r14d, FCGI_PARAMS
    je .on_params
    cmp r14d, FCGI_STDIN
    je .on_stdin
    cmp r14d, FCGI_GET_VALUES
    je .on_get_values
    cmp r14d, FCGI_ABORT_REQUEST
    je .close_client
    ; Unknown FastCGI record type -> reply FCGI_UNKNOWN_TYPE and close cleanly
    lea rdi, [rsp + 88]
    mov rsi, 64
    call buf_init
    test rax, rax
    js .close_client
    mov qword [rsp + 120], 0
    mov byte [rsp + 120], r14b
    lea rdi, [rsp + 88]
    mov esi, FCGI_UNKNOWN_TYPE
    xor edx, edx
    lea rcx, [rsp + 120]
    mov r8, 8
    call fcgi_encode_record
    mov rdi, rbx
    mov rsi, [rsp + 88 + BUF_PTR]
    mov rdx, [rsp + 88 + BUF_LEN]
    call sys_write_all
    jmp .close_client

.on_begin:
    mov [rsp + 8], r15          ; req_id
    cmp r8, 8
    jb .close_client
    ; Validate role == FCGI_RESPONDER (big-endian uint16 at payload[0..1])
    movzx eax, word [r10]
    xchg al, ah
    cmp eax, FCGI_RESPONDER
    jne .unknown_role
    movzx eax, byte [r10 + 2]   ; flags
    and eax, FCGI_KEEP_CONN
    mov [rsp + 16], rax
    jmp .rec_loop

.unknown_role:
    lea rdi, [rsp + 88]
    mov rsi, 64
    call buf_init
    test rax, rax
    js .close_client
    lea rdi, [rsp + 88]
    mov esi, r15d
    xor edx, edx
    mov ecx, FCGI_UNKNOWN_ROLE
    call fcgi_encode_end_request
    mov rdi, rbx
    mov rsi, [rsp + 88 + BUF_PTR]
    mov rdx, [rsp + 88 + BUF_LEN]
    call sys_write_all
    jmp .close_client

.on_params:
    test r8, r8
    jz .rec_loop                ; empty PARAMS ends params stream
    lea rdi, [rsp + 24]
    mov rsi, r10
    mov rdx, r8
    call buf_append
    test rax, rax
    js .close_client
    jmp .rec_loop

.on_stdin:
    test r8, r8
    jz .execute_req             ; empty STDIN -> ready to execute!
    lea rdi, [rsp + 56]
    mov rsi, r10
    mov rdx, r8
    call buf_append
    test rax, rax
    js .close_client
    jmp .rec_loop

.on_get_values:
    lea rdi, [rsp + 88]
    mov rsi, 128
    call buf_init
    test rax, rax
    js .close_client
    lea rdi, [rsp + 88]
    mov esi, FCGI_GET_VALUES_RES
    xor edx, edx
    lea rcx, [fcgi_gv_reply]
    mov r8, fcgi_gv_reply_len
    call fcgi_encode_record
    mov rdi, rbx
    mov rsi, [rsp + 88 + BUF_PTR]
    mov rdx, [rsp + 88 + BUF_LEN]
    call sys_write_all
    jmp .rec_loop

.execute_req:
    ; Parse params -> PhpArray
    call arr_new
    test rax, rax
    jz .close_client
    mov r14, rax
    mov rdi, [rsp + 24 + BUF_PTR]
    mov rsi, [rsp + 24 + BUF_LEN]
    mov rdx, r14
    call fcgi_parse_nvpairs

    ; === FastCGI WP_TURBO=1 Shared-Memory Cache Check (zero cost when g_turbo_shm == NULL) ===
    cmp qword [g_turbo_shm], 0
    je .exec_normal
    ; Check REQUEST_METHOD == "GET" and no conditional-GET headers
    lea rdi, [fcgi_k_method]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .exec_normal
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 3
    jne .exec_normal
    mov rcx, [rax + STR_PTR]
    cmp word [rcx], 'GE'
    jne .exec_normal
    cmp byte [rcx + 2], 'T'
    jne .exec_normal

    lea rdi, [fcgi_k_ifmod]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jnz .exec_normal
    lea rdi, [fcgi_k_ifnone]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jnz .exec_normal

    ; Build cache key in [rsp + 88] StrBuf: HOST + \x01 + URI + \x01 + COOKIE
    lea rdi, [rsp + 88]
    mov esi, 256
    call buf_init
    test rax, rax
    js .exec_normal

    lea rdi, [fcgi_k_host]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .ft_s1
    mov rdi, rax
    call zval_to_str
    lea rdi, [rsp + 88]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call buf_append
.ft_s1:
    lea rdi, [rsp + 88]
    mov esi, 1
    call buf_append_byte

    lea rdi, [fcgi_k_uri]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .exec_normal
    mov rdi, rax
    call zval_to_str
    mov r15, rax                ; save URI Str* in r15
    lea rdi, [rsp + 88]
    mov rsi, [r15 + STR_PTR]
    mov rdx, [r15 + STR_LEN]
    call buf_append
    lea rdi, [rsp + 88]
    mov esi, 1
    call buf_append_byte

    lea rdi, [fcgi_k_cookie]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .ft_lookup
    mov rdi, rax
    call zval_to_str
    lea rdi, [rsp + 88]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call buf_append

.ft_lookup:
    mov rdi, [rsp + 88 + BUF_PTR]
    mov rsi, [rsp + 88 + BUF_LEN]
    lea rdx, [rsp + 120]        ; reuse pad_discard[256] for 4-qword out + TurboStoreArgs!
    call turbo_lookup_fcgi
    test eax, eax
    jz .exec_turbo_miss

    ; === FASTCGI TURBO CACHE HIT! ===
    mov rdi, rbx
    mov esi, [rsp + 8]
    mov rdx, [rsp + 120 + 0]    ; cgi_hdr_ptr
    mov rcx, [rsp + 120 + 8]    ; cgi_hdr_len
    mov r8,  [rsp + 120 + 16]   ; body_ptr
    mov r9,  [rsp + 120 + 24]   ; body_len
    call fcgi_send_response
    lea rdi, [g_arena_req]
    call arena_reset
    cmp qword [rsp + 16], 0
    jne .req_loop
    jmp .close_client

.exec_turbo_miss:
    ; Execute request normally, then store into g_turbo_shm if cacheable
    lea rdi, [rsp + 56]
    call buf_to_str
    test rax, rax
    jz .close_client
    mov rdi, r14
    mov rsi, rax
    call http_init_request

    mov rdi, r13
    xor esi, esi
    call wp_request_guard

    call http_build_cgi_headers
    test rax, rax
    jz .close_client
    mov r14, rax                ; cgi hdr Str*

    mov rdi, rbx
    mov esi, [rsp + 8]
    mov rdx, [r14 + STR_PTR]
    mov rcx, [r14 + STR_LEN]
    mov r8, [g_resp_body + BUF_PTR]
    mov r9, [g_resp_body + BUF_LEN]
    call fcgi_send_response

    ; Check response & URI cacheability before storing
    call http_resp_is_cacheable
    test eax, eax
    jz .after_fcgi_send
    mov rdi, [r15 + STR_PTR]
    mov rsi, [r15 + STR_LEN]
    call turbo_is_cacheable_uri
    test eax, eax
    jz .after_fcgi_send

    mov rax, [rsp + 88 + BUF_PTR]
    mov [rsp + 120 + 0], rax
    mov rax, [rsp + 88 + BUF_LEN]
    mov [rsp + 120 + 8], rax
    mov rax, [r14 + STR_PTR]
    mov [rsp + 120 + 16], rax
    mov rax, [r14 + STR_LEN]
    mov [rsp + 120 + 24], rax
    mov rax, [g_resp_body + BUF_PTR]
    mov [rsp + 120 + 32], rax
    mov rax, [g_resp_body + BUF_LEN]
    mov [rsp + 120 + 40], rax
    mov qword [rsp + 120 + 48], 0
    mov qword [rsp + 120 + 56], 0
    mov qword [rsp + 120 + 64], 0
    mov qword [rsp + 120 + 72], 0
    lea rdi, [rsp + 120]
    call turbo_store
    jmp .after_fcgi_send

.exec_normal:
    lea rdi, [rsp + 56]
    call buf_to_str
    test rax, rax
    jz .close_client
    mov rdi, r14
    mov rsi, rax
    call http_init_request

    ; Run handler inside wp_request_guard so wp_die_abort cleanly unwinds!
    mov rdi, r13
    xor esi, esi
    call wp_request_guard

    ; Build CGI headers; gather headers + body + framing into one writev
    call http_build_cgi_headers
    test rax, rax
    jz .close_client
    mov rdi, rbx
    mov esi, [rsp + 8]
    mov rdx, [rax + STR_PTR]
    mov rcx, [rax + STR_LEN]
    mov r8, [g_resp_body + BUF_PTR]
    mov r9, [g_resp_body + BUF_LEN]
    call fcgi_send_response

.after_fcgi_send:

%ifdef RE_PROF
    lea rdi, [re_prof_path]
    call re_prof_dump
%endif
    ; Clean up any uploaded temp files and reset per-request arena!
    call http_cleanup_uploads
    lea rdi, [g_arena_req]
    call arena_reset

    cmp qword [rsp + 16], 0     ; FCGI_KEEP_CONN?
    jne .req_loop

.close_client:
    call http_cleanup_uploads
    lea rdi, [g_arena_req]
    call arena_reset
    mov rdi, rbx
    call sys_close
    jmp .accept_loop

.fcgi_shutdown:
    mov rdi, r12
    call sys_close
    add rsp, 400
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
