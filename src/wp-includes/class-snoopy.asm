; ============================================================================
; src/wp-includes/class-snoopy.asm — WPASM 1.5.2 Snoopy HTTP Client (v1.0)
; Ported from reference/wp-patched/wp-includes/class-snoopy.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_SNOOPY
%include "admin_internal.inc"

section .rodata
DEFSTR s_sn_def_host,   "www.php.net"
DEFSTR s_sn_def_agent,  "Snoopy v1.0"
DEFSTR s_sn_def_accept, "image/gif, image/x-xbitmap, image/jpeg, image/pjpeg, */*"
DEFSTR s_sn_get,        "GET"
DEFSTR s_sn_http10,     "HTTP/1.0"
DEFSTR s_sn_urlenc,     "application/x-www-form-urlencoded"
DEFSTR s_sn_multipart,  "multipart/form-data"
DEFSTR s_sn_http,       "http"
DEFSTR s_sn_https,      "https"
DEFSTR s_sn_slash,      "/"
DEFSTR s_sn_qmark,      "?"
DEFSTR s_sn_colon,      ":"
DEFSTR s_sn_colsp,      ": "
DEFSTR s_sn_crlf,       "\r\n"
DEFSTR s_sn_lf,         10
DEFSTR s_sn_sp,         " "
DEFSTR s_sn_eq,         "="
DEFSTR s_sn_amp,        "&"
DEFSTR s_sn_semi_sp,    "; "
DEFSTR s_sn_arr_br,     "[]="
DEFSTR s_sn_scheme_sep, "://"
DEFSTR s_sn_localhost,  "localhost"
DEFSTR s_sn_etc_hosts,  "/etc/hosts"

DEFSTR s_sn_h_ua,       "User-Agent: "
DEFSTR s_sn_h_host,     "Host: "
DEFSTR s_sn_h_accept,   "Accept: "
DEFSTR s_sn_h_gzip,     "Accept-encoding: gzip", 13, 10
DEFSTR s_sn_h_ref,      "Referer: "
DEFSTR s_sn_h_cookie,   "Cookie: "
DEFSTR s_sn_h_ct,       "Content-type: "
DEFSTR s_sn_h_bound,    "; boundary="
DEFSTR s_sn_h_clen,     "Content-length: "
DEFSTR s_sn_h_auth,     "Authorization: BASIC "
DEFSTR s_sn_h_host_key, "Host"
DEFSTR s_sn_h_loc,      "Location:"
DEFSTR s_sn_h_uri,      "URI:"
DEFSTR s_sn_h_http_pfx, "HTTP/"
DEFSTR s_sn_h_ce_gzip,  "Content-Encoding: gzip"
DEFSTR s_sn_h_setcook,  "/^set-cookie:[\s]+([^=]+)=([^;]+)/i"

DEFSTR s_sn_err_proto,  'Invalid protocol "', 0
DEFSTR s_sn_err_proto2, '"', 10
DEFSTR s_sn_err_https,  "Bad curl (/usr/bin/curl), can't fetch HTTPS ", 10
DEFSTR s_sn_err_dns,    "dns lookup failure (-4)"
DEFSTR s_sn_err_conn,   "connection refused or timed out (-5)"

DEFSTR s_sn_k_scheme,   "scheme"
DEFSTR s_sn_k_host,     "host"
DEFSTR s_sn_k_port,     "port"
DEFSTR s_sn_k_user,     "user"
DEFSTR s_sn_k_pass,     "pass"
DEFSTR s_sn_k_path,     "path"
DEFSTR s_sn_k_query,    "query"

; Regexes from class-snoopy.php
DEFSTR s_sn_re_links,   `'<\\s*a\\s+.*href\\s*=\\s*([\\"\\'])?(?(1)(.*?)\\1|([^\\s\\>]+))'isx`
DEFSTR s_sn_re_form,    `'<\\/?(FORM|INPUT|SELECT|TEXTAREA|(OPTION))[^<>]*>(?(2)(.*(?=<\\/?(option|select)[^<>]*>[\\r\\n]*)|(?=[\\r\\n]*))|(?=[\\r\\n]*))'Usi`
DEFSTR s_sn_re_meta,    `'<meta[\\s]*http-equiv[^>]*?content[\\s]*=[\\s]*[\\"\\']?\\d+;[\\s]+URL[\\s]*=[\\s]*([^\\"\\']*?)[\\"\\']>'i`
DEFSTR s_sn_re_noq,     "/^[^\?]+/"
DEFSTR s_sn_re_file,    "|/[^\/\.]+\.[^\/\.]+$|"
DEFSTR s_sn_re_dot,     "|/\./|"
DEFSTR s_sn_re_dotdot,  "|/[^\/]+/\.\./|"
DEFSTR s_sn_re_rel,     "|^(?!http://)(/)?(?!mailto:)|i"
DEFSTR s_sn_re_http_pfx,"|^http://"

; _striptext search/replace tables (12 entries)
DEFSTR s_sn_st_0,       "'<script[^>]*?>.*?</script>'si"
DEFSTR s_sn_st_1,       "'<[\/\!]*?[^<>]*?>'si"
DEFSTR s_sn_st_2,       "'([\r\n])[\s]+'"
DEFSTR s_sn_st_3,       "'&(quote|#34);'i"
DEFSTR s_sn_st_4,       "'&(amp|#38);'i"
DEFSTR s_sn_st_5,       "'&(lt|#60);'i"
DEFSTR s_sn_st_6,       "'&(gt|#62);'i"
DEFSTR s_sn_st_7,       "'&(nbsp|#160);'i"
DEFSTR s_sn_st_8,       "'&(iexcl|#161);'i"
DEFSTR s_sn_st_9,       "'&(cent|#162);'i"
DEFSTR s_sn_st_10,      "'&(pound|#163);'i"
DEFSTR s_sn_st_11,      "'&(copy|#169);'i"

DEFSTR s_sn_rp_empty,   ""
DEFSTR s_sn_rp_b1,      "\1"
DEFSTR s_sn_rp_dq,      '"'
DEFSTR s_sn_rp_amp,     "&"
DEFSTR s_sn_rp_lt,      "<"
DEFSTR s_sn_rp_gt,      ">"
DEFSTR s_sn_rp_sp,      " "
DEFSTR s_sn_rp_161,     161
DEFSTR s_sn_rp_162,     162
DEFSTR s_sn_rp_163,     163
DEFSTR s_sn_rp_169,     169

DEFSTR s_sn_dash2,      "--"
DEFSTR s_sn_cd1,        'Content-Disposition: form-data; name="'
DEFSTR s_sn_cd_arr,     '[]"', 13, 10, 13, 10
DEFSTR s_sn_cd_end,     '"', 13, 10, 13, 10
DEFSTR s_sn_cd_fn,      '"; filename="'
DEFSTR s_sn_b_pfx,      "Snoopy"
DEFSTR s_sn_re_i,       "|i"

align 8
st_search_tbl:
    dq s_sn_st_0, s_sn_st_1, s_sn_st_2, s_sn_st_3
    dq s_sn_st_4, s_sn_st_5, s_sn_st_6, s_sn_st_7
    dq s_sn_st_8, s_sn_st_9, s_sn_st_10, s_sn_st_11
st_replace_tbl:
    dq s_sn_rp_empty, s_sn_rp_empty, s_sn_rp_b1, s_sn_rp_dq
    dq s_sn_rp_amp, s_sn_rp_lt, s_sn_rp_gt, s_sn_rp_sp
    dq s_sn_rp_161, s_sn_rp_162, s_sn_rp_163, s_sn_rp_169

section .text

; ----------------------------------------------------------------------------
; Internal helper: parse dotted-quad IPv4 string to network-byte-order uint32
; rdi = char* ptr, rsi = len -> rax = uint32_t netorder (0 if invalid)
; ----------------------------------------------------------------------------
_sn_parse_ipv4:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; ptr
    mov r12, rsi                ; len
    xor r13d, r13d              ; result bytes
    xor ecx, ecx                ; idx
    xor r8d, r8d                ; octet count 0..3
.octet_loop:
    cmp r8d, 4
    jge .fail
    cmp rcx, r12
    jge .fail
    xor eax, eax                ; octet val
    xor edx, edx                ; digit count
.dig_loop:
    cmp rcx, r12
    jge .dig_done
    movzx r9d, byte [rbx + rcx]
    cmp r9d, '0'
    jb .dig_done
    cmp r9d, '9'
    ja .dig_done
    sub r9d, '0'
    imul eax, eax, 10
    add eax, r9d
    cmp eax, 255
    ja .fail
    inc edx
    inc rcx
    jmp .dig_loop
.dig_done:
    test edx, edx
    jz .fail
    ; place byte at shift (r8 * 8) — little-endian memory == network byte order
    mov r9d, r8d
    shl r9d, 3
    mov r10d, eax
    push rcx
    mov cl, r9b
    shl r10d, cl
    pop rcx
    or r13d, r10d
    inc r8d
    cmp r8d, 4
    je .check_end
    cmp rcx, r12
    jge .fail
    cmp byte [rbx + rcx], '.'
    jne .fail
    inc rcx
    jmp .octet_loop
.check_end:
    cmp rcx, r12
    jne .fail
    mov eax, r13d
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: resolve hostname to IPv4 netorder via dotted-quad / /etc/hosts
; rdi = Str* host -> rax = uint32_t ipv4 netorder (0 on failure)
; ----------------------------------------------------------------------------
_sn_resolve_host:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    test rbx, rbx
    jz .fail
    mov rdi, [rbx + STR_PTR]
    mov rsi, [rbx + STR_LEN]
    call _sn_parse_ipv4
    test eax, eax
    jnz .done
    ; Check "localhost"
    mov rdi, rbx
    lea rsi, [s_sn_localhost]
    call str_ieq
    test rax, rax
    jz .check_hosts
    mov eax, 0x0100007F         ; 127.0.0.1 in network byte order
    jmp .done
.check_hosts:
    lea rdi, [s_sn_etc_hosts_bytes]
    call sys_read_file_all
    test rax, rax
    jz .fail
    mov r12, rax
    lea rdi, [s_sn_lf]
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov r13, rax                ; lines PhpArray*
    mov rdi, r13
    call arr_iter_reset
.line_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .fail
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r14, rax
    cmp qword [r14 + STR_LEN], 0
    je .line_loop
    mov rdx, [r14 + STR_PTR]
    cmp byte [rdx], '#'
    je .line_loop
    ; Split line on whitespace manually: first token = IP, remaining tokens = hostnames
    mov r15, [r14 + STR_PTR]
    mov rcx, [r14 + STR_LEN]
    xor edx, edx
.ip_scan:
    cmp rdx, rcx
    jge .line_loop
    movzx eax, byte [r15 + rdx]
    cmp al, ' '
    je .ip_end
    cmp al, 9
    je .ip_end
    inc rdx
    jmp .ip_scan
.ip_end:
    push rcx
    push rdx
    mov rdi, r15
    mov rsi, rdx
    call _sn_parse_ipv4
    pop rdx
    pop rcx
    test eax, eax
    jz .line_loop
    mov r12d, eax               ; candidate IPv4
.tok_loop:
    cmp rdx, rcx
    jge .line_loop
    movzx eax, byte [r15 + rdx]
    cmp al, ' '
    je .tok_skip
    cmp al, 9
    je .tok_skip
    cmp al, '#'
    je .line_loop
    mov r8, rdx                 ; token start
.tok_end:
    cmp rdx, rcx
    jge .tok_cmp
    movzx eax, byte [r15 + rdx]
    cmp al, ' '
    je .tok_cmp
    cmp al, 9
    je .tok_cmp
    cmp al, '#'
    je .tok_cmp
    inc rdx
    jmp .tok_end
.tok_cmp:
    mov r9, rdx
    sub r9, r8                  ; token len
    cmp r9, [rbx + STR_LEN]
    jne .tok_loop
    push rcx
    push rdx
    lea rdi, [r15 + r8]
    mov rsi, r9
    call str_new
    mov rdi, rax
    mov rsi, rbx
    call str_ieq
    pop rdx
    pop rcx
    test rax, rax
    jz .tok_loop
    mov eax, r12d
    jmp .done
.tok_skip:
    inc rdx
    jmp .tok_loop
.fail:
    xor eax, eax
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:39
; Snoopy* snoopy_new(void)
; ============================================================================
global snoopy_new
snoopy_new:
    push rbx
    mov rdi, SNOOPY_SIZE
    call req_calloc
    mov rbx, rax

    lea rax, [s_sn_def_host]
    mov [rbx + SNOOPY_HOST], rax
    mov qword [rbx + SNOOPY_PORT], 80
    call str_empty
    mov [rbx + SNOOPY_PROXY_HOST], rax
    lea rax, [s_sn_def_agent]
    mov [rbx + SNOOPY_AGENT], rax
    call str_empty
    mov [rbx + SNOOPY_REFERER], rax
    call arr_new
    mov [rbx + SNOOPY_COOKIES], rax
    call arr_new
    mov [rbx + SNOOPY_RAWHEADERS], rax
    mov qword [rbx + SNOOPY_MAXREDIRS], 5
    call str_empty
    mov [rbx + SNOOPY_LASTREDIRECT], rax
    mov qword [rbx + SNOOPY_OFFSITEOK], 1
    mov qword [rbx + SNOOPY_MAXFRAMES], 0
    mov qword [rbx + SNOOPY_EXPANDLINKS], 1
    mov qword [rbx + SNOOPY_PASSCOOKIES], 1
    call str_empty
    mov [rbx + SNOOPY_USER], rax
    call str_empty
    mov [rbx + SNOOPY_PASS], rax
    lea rax, [s_sn_def_accept]
    mov [rbx + SNOOPY_ACCEPT], rax
    call str_empty
    mov [rbx + SNOOPY_RESULTS], rax
    call str_empty
    mov [rbx + SNOOPY_ERROR], rax
    call str_empty
    mov [rbx + SNOOPY_RESPONSE_CODE], rax
    call arr_new
    mov [rbx + SNOOPY_HEADERS], rax
    mov qword [rbx + SNOOPY_MAXLENGTH], 500000
    mov qword [rbx + SNOOPY_READ_TIMEOUT], 0
    mov qword [rbx + SNOOPY_TIMED_OUT], 0
    mov qword [rbx + SNOOPY_STATUS], 0
    mov qword [rbx + SNOOPY_USE_GZIP], 1
    lea rax, [s_sn_get]
    mov [rbx + SNOOPY_HTTPMETHOD], rax
    lea rax, [s_sn_http10]
    mov [rbx + SNOOPY_HTTPVERSION], rax
    lea rax, [s_sn_urlenc]
    mov [rbx + SNOOPY_SUBMIT_TYPE], rax
    call str_empty
    mov [rbx + SNOOPY_MIME_BOUNDARY], rax
    mov qword [rbx + SNOOPY_REDIRECTADDR], 0
    mov qword [rbx + SNOOPY_REDIRECTDEPTH], 0
    mov qword [rbx + SNOOPY_ISPROXY], 0
    mov qword [rbx + SNOOPY_FP_TIMEOUT], 30

    mov rax, rbx
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:771
; int64_t snoopy_connect(Snoopy* s) -> fd or -1
; ============================================================================
global snoopy_connect
snoopy_connect:
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rbx, rdi

    mov r12, [rbx + SNOOPY_HOST]
    mov r13, [rbx + SNOOPY_PORT]
    mov rax, [rbx + SNOOPY_PROXY_HOST]
    test rax, rax
    jz .no_proxy
    cmp qword [rax + STR_LEN], 0
    je .no_proxy
    cmp qword [rbx + SNOOPY_PROXY_PORT], 0
    je .no_proxy
    mov qword [rbx + SNOOPY_ISPROXY], 1
    mov r12, rax
    mov r13, [rbx + SNOOPY_PROXY_PORT]
.no_proxy:
    mov qword [rbx + SNOOPY_STATUS], 0
    mov rdi, r12
    call _sn_resolve_host
    test eax, eax
    jz .dns_fail

    mov edi, eax
    mov rsi, r13
    call tcp_connect_ipv4
    test rax, rax
    js .conn_fail
    mov r12, rax                ; fd

    ; Set socket receive/send timeout if read_timeout > 0 (or fp_timeout)
    mov rax, [rbx + SNOOPY_READ_TIMEOUT]
    test rax, rax
    jnz .set_to
    mov rax, [rbx + SNOOPY_FP_TIMEOUT]
.set_to:
    test rax, rax
    jle .ret_fd
    mov [rsp], rax              ; tv_sec
    mov qword [rsp + 8], 0      ; tv_usec
    mov rdi, r12
    mov rsi, SOL_SOCKET
    mov rdx, SO_RCVTIMEO
    mov rcx, rsp
    mov r8, 16
    call sys_setsockopt
    mov rdi, r12
    mov rsi, SOL_SOCKET
    mov rdx, SO_SNDTIMEO
    mov rcx, rsp
    mov r8, 16
    call sys_setsockopt
.ret_fd:
    mov rax, r12
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

.dns_fail:
    mov qword [rbx + SNOOPY_STATUS], -4
    lea rax, [s_sn_err_dns]
    mov [rbx + SNOOPY_ERROR], rax
    mov rax, -1
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

.conn_fail:
    mov qword [rbx + SNOOPY_STATUS], -5
    lea rax, [s_sn_err_conn]
    mov [rbx + SNOOPY_ERROR], rax
    mov rax, -1
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:823
; void snoopy_disconnect(int64_t fd)
; ============================================================================
global snoopy_disconnect
snoopy_disconnect:
    cmp rdi, 0
    jl .skip
    jmp sys_close
.skip:
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:737
; void snoopy_setcookies(Snoopy* s)
; ============================================================================
global snoopy_setcookies
snoopy_setcookies:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [s_sn_h_setcook]
    call regex_compile
    test rax, rax
    jz .done
    mov r12, rax
    mov r13, [rbx + SNOOPY_HEADERS]
    test r13, r13
    jz .done
    mov rdi, r13
    call arr_iter_reset
.loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r14, rax
    call arr_new
    push rax
    mov rdi, r12
    mov rsi, r14
    mov rdx, rax
    call regex_match
    pop rdx                     ; matches array
    test rax, rax
    jz .loop
    mov rdi, rdx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .loop
    mov rdi, rax
    call zval_to_str
    push rax
    mov rdi, rdx
    mov rsi, 2
    call arr_get_int
    pop rsi                     ; key Str*
    test rax, rax
    jz .loop
    mov rdi, [rbx + SNOOPY_COOKIES]
    mov rdx, rax
    call arr_set_str
    jmp .loop
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:408
; int64_t snoopy_httprequest(Snoopy* s, Str* url, int64_t fd, Str* uri, Str* method, Str* ct, Str* body)
; ============================================================================
global snoopy_httprequest
snoopy_httprequest:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88
    ; Stack slots:
    ; [rsp+0]  = s
    ; [rsp+8]  = url
    ; [rsp+16] = fd
    ; [rsp+24] = uri
    ; [rsp+32] = method
    ; [rsp+40] = ct
    ; [rsp+48] = body (passed on stack at [rsp+88+48+8] = [rsp+144])
    ; [rsp+56] = URI_PARTS
    ; [rsp+64] = is_gzipped
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov [rsp + 16], rdx
    mov [rsp + 24], rcx
    mov [rsp + 32], r8
    mov [rsp + 40], r9
    mov rax, [rsp + 144]
    mov [rsp + 48], rax
    mov qword [rsp + 64], 0

    mov rbx, rdi                ; s

    ; if passcookies && _redirectaddr -> setcookies()
    cmp qword [rbx + SNOOPY_PASSCOOKIES], 0
    je .no_sc
    cmp qword [rbx + SNOOPY_REDIRECTADDR], 0
    je .no_sc
    mov rdi, rbx
    call snoopy_setcookies
.no_sc:
    mov rdi, [rsp + 24]
    call parse_url
    mov [rsp + 56], rax

    ; if empty(url) -> url = "/"
    mov rax, [rsp + 8]
    test rax, rax
    jz .use_root
    cmp qword [rax + STR_LEN], 0
    jne .have_url
.use_root:
    lea rax, [s_sn_slash]
    mov [rsp + 8], rax
.have_url:
    mov rdi, 1024
    call adm_new_buf
    mov r12, rax                ; request StrBuf*

    ; Request line: METHOD url HTTP/1.0\r\n
    BUF_STR r12, [rsp + 32]
    BUF_LIT r12, s_sn_sp
    BUF_STR r12, [rsp + 8]
    BUF_LIT r12, s_sn_sp
    BUF_STR r12, [rbx + SNOOPY_HTTPVERSION]
    BUF_LIT r12, s_sn_crlf

    ; User-Agent
    mov rax, [rbx + SNOOPY_AGENT]
    test rax, rax
    jz .no_ua
    cmp qword [rax + STR_LEN], 0
    je .no_ua
    BUF_LIT r12, s_sn_h_ua
    BUF_STR r12, [rbx + SNOOPY_AGENT]
    BUF_LIT r12, s_sn_crlf
.no_ua:
    ; Host (unless rawheaders['Host'] set)
    mov rax, [rbx + SNOOPY_HOST]
    test rax, rax
    jz .no_host
    cmp qword [rax + STR_LEN], 0
    je .no_host
    mov rdi, [rbx + SNOOPY_RAWHEADERS]
    lea rsi, [s_sn_h_host_key]
    call arr_isset_str
    test rax, rax
    jnz .no_host
    BUF_LIT r12, s_sn_h_host
    BUF_STR r12, [rbx + SNOOPY_HOST]
    BUF_LIT r12, s_sn_crlf
.no_host:
    ; Accept
    mov rax, [rbx + SNOOPY_ACCEPT]
    test rax, rax
    jz .no_acc
    cmp qword [rax + STR_LEN], 0
    je .no_acc
    BUF_LIT r12, s_sn_h_accept
    BUF_STR r12, [rbx + SNOOPY_ACCEPT]
    BUF_LIT r12, s_sn_crlf
.no_acc:
    ; Accept-encoding: gzip
    cmp qword [rbx + SNOOPY_USE_GZIP], 0
    je .no_gz
    BUF_LIT r12, s_sn_h_gzip
.no_gz:
    ; Referer
    mov rax, [rbx + SNOOPY_REFERER]
    test rax, rax
    jz .no_ref
    cmp qword [rax + STR_LEN], 0
    je .no_ref
    BUF_LIT r12, s_sn_h_ref
    BUF_STR r12, [rbx + SNOOPY_REFERER]
    BUF_LIT r12, s_sn_crlf
.no_ref:
    ; Cookies
    mov r13, [rbx + SNOOPY_COOKIES]
    test r13, r13
    jz .no_cook
    mov rdi, r13
    call arr_count
    test rax, rax
    jz .no_cook
    BUF_LIT r12, s_sn_h_cookie
    mov rdi, r13
    call arr_iter_reset
    xor r14d, r14d
.cook_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .cook_done
    mov r15, rax
    test r14d, r14d
    jz .cook_first
    BUF_LIT r12, s_sn_semi_sp
.cook_first:
    inc r14d
    cmp qword [r15 + ENTRY_KEY_IS_INT], 0
    jne .cook_kint
    BUF_STR r12, [r15 + ENTRY_KEY_STR]
    jmp .cook_eq
.cook_kint:
    BUF_I64 r12, [r15 + ENTRY_KEY_INT]
.cook_eq:
    BUF_LIT r12, s_sn_eq
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    call urlencode
    BUF_STR r12, rax
    jmp .cook_loop
.cook_done:
    BUF_LIT r12, s_sn_crlf
.no_cook:
    ; rawheaders
    mov r13, [rbx + SNOOPY_RAWHEADERS]
    test r13, r13
    jz .no_raw
    mov rdi, r13
    call arr_iter_reset
.raw_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .no_raw
    mov r15, rax
    cmp qword [r15 + ENTRY_KEY_IS_INT], 0
    jne .raw_kint
    BUF_STR r12, [r15 + ENTRY_KEY_STR]
    jmp .raw_val
.raw_kint:
    BUF_I64 r12, [r15 + ENTRY_KEY_INT]
.raw_val:
    BUF_LIT r12, s_sn_colsp
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    BUF_STR r12, rax
    BUF_LIT r12, s_sn_crlf
    jmp .raw_loop
.no_raw:
    ; Content-type
    mov rax, [rsp + 40]
    test rax, rax
    jz .no_ct
    cmp qword [rax + STR_LEN], 0
    je .no_ct
    BUF_LIT r12, s_sn_h_ct
    BUF_STR r12, [rsp + 40]
    mov rdi, [rsp + 40]
    lea rsi, [s_sn_multipart]
    call str_eq
    test rax, rax
    jz .ct_eol
    BUF_LIT r12, s_sn_h_bound
    BUF_STR r12, [rbx + SNOOPY_MIME_BOUNDARY]
.ct_eol:
    BUF_LIT r12, s_sn_crlf
.no_ct:
    ; Content-length
    mov rax, [rsp + 48]
    test rax, rax
    jz .no_body_hdr
    cmp qword [rax + STR_LEN], 0
    je .no_body_hdr
    BUF_LIT r12, s_sn_h_clen
    mov rax, [rsp + 48]
    BUF_I64 r12, [rax + STR_LEN]
    BUF_LIT r12, s_sn_crlf
.no_body_hdr:
    ; Basic Authorization
    mov rax, [rbx + SNOOPY_USER]
    mov rdx, [rbx + SNOOPY_PASS]
    xor ecx, ecx
    test rax, rax
    jz .chk_p
    add rcx, [rax + STR_LEN]
.chk_p:
    test rdx, rdx
    jz .chk_auth
    add rcx, [rdx + STR_LEN]
.chk_auth:
    test rcx, rcx
    jz .no_auth
    mov rdi, [rbx + SNOOPY_USER]
    lea rsi, [s_sn_colon]
    mov rdx, [rbx + SNOOPY_PASS]
    call adm_str_cat3
    mov rdi, rax
    call base64_encode
    push rax
    BUF_LIT r12, s_sn_h_auth
    pop rax
    BUF_STR r12, rax
    BUF_LIT r12, s_sn_crlf
.no_auth:
    BUF_LIT r12, s_sn_crlf
    mov rax, [rsp + 48]
    test rax, rax
    jz .send_req
    BUF_STR r12, rax
.send_req:
    mov rdi, r12
    call buf_to_str
    mov rdi, [rsp + 16]         ; fd
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all
    test rax, rax
    js .fail

    mov qword [rbx + SNOOPY_REDIRECTADDR], 0
    call arr_new
    mov [rbx + SNOOPY_HEADERS], rax

    ; Read full HTTP response up to maxlength + 16384 headers
    mov rdi, 4096
    call adm_new_buf
    mov r13, rax                ; raw response StrBuf*
    mov rdi, 4096
    call req_alloc
    mov r14, rax                ; temp read chunk
    mov r15, [rbx + SNOOPY_MAXLENGTH]
    add r15, 16384
.read_loop:
    mov rdi, [rsp + 16]
    mov rsi, r14
    mov rdx, 4096
    call sys_read
    test rax, rax
    jle .read_done
    mov rdi, r13
    mov rsi, r14
    mov rdx, rax
    call buf_append
    cmp [r13 + BUF_LEN], r15
    jae .read_done
    jmp .read_loop
.read_done:
    mov rdi, r13
    call buf_to_str
    mov r14, rax                ; full raw response Str*

    ; Split headers and body at \r\n\r\n (or \n\n)
    mov rbp, [r14 + STR_PTR]
    mov r15, [r14 + STR_LEN]
    xor ecx, ecx
    mov r12, -1                 ; header end
    xor r8d, r8d                ; body start
.find_sep:
    cmp rcx, r15
    jge .sep_done
    lea r9, [rcx + 3]
    cmp r9, r15
    jge .chk_lflf
    cmp byte [rbp + rcx], 13
    jne .chk_lflf
    cmp byte [rbp + rcx + 1], 10
    jne .chk_lflf
    cmp byte [rbp + rcx + 2], 13
    jne .chk_lflf
    cmp byte [rbp + rcx + 3], 10
    jne .chk_lflf
    mov r12, rcx
    lea r8, [rcx + 4]
    jmp .sep_done
.chk_lflf:
    lea r9, [rcx + 1]
    cmp r9, r15
    jge .next_sep
    cmp byte [rbp + rcx], 10
    jne .next_sep
    cmp byte [rbp + rcx + 1], 10
    jne .next_sep
    mov r12, rcx
    lea r8, [rcx + 2]
    jmp .sep_done
.next_sep:
    inc rcx
    jmp .find_sep
.sep_done:
    cmp r12, 0
    jl .no_headers
    push r8
    mov rdi, rbp
    mov rsi, r12
    call str_new
    mov rdi, [s_sn_lf + STR_PTR]
    ; explode header block by \n
    lea rdi, [s_sn_lf]
    mov rsi, rax
    xor edx, edx
    call str_explode
    mov r13, rax
    mov rdi, r13
    call arr_iter_reset
.hdr_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .hdr_done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r12, rax                ; header line
    ; Push header line to s->headers
    mov rdi, r12
    call zval_str
    mov rdi, [rbx + SNOOPY_HEADERS]
    mov rsi, rax
    call arr_push

    ; Check HTTP/ status line
    mov rdi, r12
    lea rsi, [s_sn_h_http_pfx]
    xor edx, edx
    call str_pos
    test rax, rax
    jnz .not_status
    mov [rbx + SNOOPY_RESPONSE_CODE], r12
    ; Parse status code after first space
    mov rdi, r12
    lea rsi, [s_sn_sp]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .hdr_loop
    inc rax
    mov rdi, r12
    mov rsi, rax
    mov rdx, 3
    mov rcx, 1
    call str_substr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rbx + SNOOPY_STATUS], rax
    jmp .hdr_loop
.not_status:
    ; Check Content-Encoding: gzip
    mov rdi, r12
    lea rsi, [s_sn_h_ce_gzip]
    xor edx, edx
    call str_ipos
    cmp rax, 0
    jl .not_gz
    mov qword [rsp + 64 + 8], 1 ; account for pushed r8!
.not_gz:
    ; Check Location: or URI:
    mov rdi, r12
    lea rsi, [s_sn_h_loc]
    xor edx, edx
    call str_ipos
    test rax, rax
    jz .is_loc
    mov rdi, r12
    lea rsi, [s_sn_h_uri]
    xor edx, edx
    call str_ipos
    test rax, rax
    jnz .hdr_loop
    mov rdi, r12
    mov rsi, 4
    jmp .extract_loc
.is_loc:
    mov rdi, r12
    mov rsi, 9
.extract_loc:
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_sn_scheme_sep]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .abs_loc
    ; Relative location: prepend scheme://host:port
    mov rdi, 256
    call adm_new_buf
    push rax
    mov rdi, [rsp + 56 + 16]    ; URI_PARTS (accounting for r8 + buf)
    lea rsi, [s_sn_k_scheme_bytes]
    call adm_arr_str
    pop rdi
    push rdi
    BUF_STR rdi, rax
    mov rdi, [rsp]
    BUF_LIT rdi, s_sn_scheme_sep
    mov rdi, [rsp]
    BUF_STR rdi, [rbx + SNOOPY_HOST]
    mov rdi, [rsp]
    BUF_LIT rdi, s_sn_colon
    mov rdi, [rsp]
    BUF_I64 rdi, [rbx + SNOOPY_PORT]
    cmp qword [r12 + STR_LEN], 0
    je .loc_sl
    mov rax, [r12 + STR_PTR]
    cmp byte [rax], '/'
    je .loc_cat
.loc_sl:
    mov rdi, [rsp]
    BUF_LIT rdi, s_sn_slash
.loc_cat:
    mov rdi, [rsp]
    BUF_STR rdi, r12
    pop rdi
    call buf_to_str
    mov r12, rax
.abs_loc:
    mov [rbx + SNOOPY_REDIRECTADDR], r12
    jmp .hdr_loop
.hdr_done:
    pop r8                      ; body start offset
    mov rdx, r15
    sub rdx, r8
    cmp rdx, [rbx + SNOOPY_MAXLENGTH]
    jbe .body_ok
    mov rdx, [rbx + SNOOPY_MAXLENGTH]
.body_ok:
    lea rdi, [rbp + r8]
    mov rsi, rdx
    call str_new
    mov r12, rax
    jmp .check_gunzip
.no_headers:
    mov r12, r14
.check_gunzip:
    cmp qword [rsp + 64], 0
    je .store_res
    cmp qword [r12 + STR_LEN], 10
    jbe .store_res
    mov rdi, r12
    mov rsi, 10
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov rdi, rax
    call rt_gzinflate
    test rax, rax
    jz .store_res
    mov r12, rax
.store_res:
    ; Check meta refresh redirect
    lea rdi, [s_sn_re_meta]
    call regex_compile
    test rax, rax
    jz .no_meta
    push rax
    call arr_new
    mov r13, rax
    pop rdi
    mov rsi, r12
    mov rdx, r13
    call regex_match
    test rax, rax
    jz .no_meta
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .no_meta
    mov rdi, rax
    call zval_to_str
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp + 24]
    call snoopy_expandlinks
    mov [rbx + SNOOPY_REDIRECTADDR], rax
.no_meta:
    mov [rbx + SNOOPY_RESULTS], r12
    mov rax, 1
    add rsp, 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.fail:
    xor eax, eax
    add rsp, 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:126
; int64_t snoopy_fetch(Snoopy* s, Str* uri) -> 1 on success, 0 on failure
; ============================================================================
global snoopy_fetch
snoopy_fetch:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; s
    mov r12, rsi                ; uri

    mov rdi, r12
    call parse_url
    mov r13, rax                ; URI_PARTS

    ; user / pass
    mov rdi, r13
    lea rsi, [s_sn_k_user_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .no_user
    mov [rbx + SNOOPY_USER], rax
.no_user:
    mov rdi, r13
    lea rsi, [s_sn_k_pass_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .no_pass
    mov [rbx + SNOOPY_PASS], rax
.no_pass:
    mov rdi, r13
    lea rsi, [s_sn_k_scheme_bytes]
    call adm_arr_str
    mov r14, rax

    ; scheme == "http"?
    mov rdi, r14
    lea rsi, [s_sn_http]
    call str_ieq
    test rax, rax
    jnz .do_http

    ; scheme == "https"? (no curl binary in zero-libc daemon)
    mov rdi, r14
    lea rsi, [s_sn_https]
    call str_ieq
    test rax, rax
    jz .bad_proto
    lea rax, [s_sn_err_https]
    mov [rbx + SNOOPY_ERROR], rax
    xor eax, eax
    jmp .ret

.bad_proto:
    lea rdi, [s_sn_err_proto]
    mov rsi, r14
    lea rdx, [s_sn_err_proto2]
    call adm_str_cat3
    mov [rbx + SNOOPY_ERROR], rax
    xor eax, eax
    jmp .ret

.do_http:
    mov rdi, r13
    lea rsi, [s_sn_k_host_bytes]
    call adm_arr_str
    mov [rbx + SNOOPY_HOST], rax

    mov rdi, r13
    lea rsi, [s_sn_k_port_bytes]
    call adm_arr_int
    test rax, rax
    jz .def_port
    mov [rbx + SNOOPY_PORT], rax
    jmp .do_conn
.def_port:
    mov qword [rbx + SNOOPY_PORT], 80
.do_conn:
    mov rdi, rbx
    call snoopy_connect
    test rax, rax
    js .conn_fail
    mov r15, rax                ; fd

    ; Build path = path + (?query if present)
    cmp qword [rbx + SNOOPY_ISPROXY], 0
    je .no_prx_path
    mov rsi, r12
    jmp .call_http
.no_prx_path:
    mov rdi, r13
    lea rsi, [s_sn_k_path_bytes]
    call adm_arr_str
    mov r14, rax
    mov rdi, r13
    lea rsi, [s_sn_k_query_bytes]
    call adm_arr_isset
    test rax, rax
    jz .path_ready
    mov rdi, r13
    lea rsi, [s_sn_k_query_bytes]
    call adm_arr_str
    mov rdi, r14
    lea rsi, [s_sn_qmark]
    mov rdx, rax
    call adm_str_cat3
    mov r14, rax
.path_ready:
    mov rsi, r14
.call_http:
    sub rsp, 16
    mov qword [rsp], 0          ; 7th arg: body = NULL
    mov rdi, rbx
    mov rdx, r15                ; fd
    mov rcx, r12                ; URI
    mov r8, [rbx + SNOOPY_HTTPMETHOD]
    xor r9d, r9d                ; ct = NULL
    call snoopy_httprequest
    add rsp, 16

    mov rdi, r15
    call snoopy_disconnect

    ; Follow redirect if needed
    mov r14, [rbx + SNOOPY_REDIRECTADDR]
    test r14, r14
    jz .ok
    mov rax, [rbx + SNOOPY_MAXREDIRS]
    cmp rax, [rbx + SNOOPY_REDIRECTDEPTH]
    jle .ok
    cmp qword [rbx + SNOOPY_OFFSITEOK], 0
    jne .follow
    ; Check same host: |^http://preg_quote(host)|i
    mov rdi, [rbx + SNOOPY_HOST]
    mov esi, '|'
    call regex_quote
    lea rdi, [s_sn_re_http_pfx]
    mov rsi, rax
    lea rdx, [s_sn_re_i]
    call adm_str_cat3
    mov rdi, rax
    mov rsi, r14
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .ok
.follow:
    inc qword [rbx + SNOOPY_REDIRECTDEPTH]
    mov [rbx + SNOOPY_LASTREDIRECT], r14
    mov rdi, rbx
    mov rsi, r14
    call snoopy_fetch
.ok:
    mov rax, 1
    jmp .ret
.conn_fail:
    xor eax, eax
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:274
; PhpArray* snoopy_striplinks(Snoopy* s, Str* document)
; ============================================================================
global snoopy_striplinks
snoopy_striplinks:
    push rbx
    push r12
    push r13
    mov rbx, rsi                ; document
    call arr_new
    mov r12, rax                ; matches
    call arr_new
    mov r13, rax                ; result

    lea rdi, [s_sn_re_links]
    call regex_compile
    test rax, rax
    jz .done
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all

    ; Collect non-empty from group 2 and group 3
    mov rdi, r12
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .grp3
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .grp3
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_iter_reset
.l2:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .grp3
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .l2
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
    jmp .l2
.grp3:
    mov rdi, r12
    mov rsi, 3
    call arr_get_int
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_iter_reset
.l3:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .l3
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
    jmp .l3
.done:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:308
; Str* snoopy_stripform(Snoopy* s, Str* document)
; ============================================================================
global snoopy_stripform
snoopy_stripform:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi
    call arr_new
    mov r12, rax
    lea rdi, [s_sn_re_form]
    call regex_compile
    test rax, rax
    jz .empty
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    mov rdi, r12
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .empty
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .empty
    lea rdi, [s_sn_crlf]
    mov rsi, [rax + ZVAL_VAL]
    call str_implode
    jmp .done
.empty:
    call str_empty
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:328
; Str* snoopy_striptext(Snoopy* s, Str* document)
; ============================================================================
global snoopy_striptext
snoopy_striptext:
    push rbx
    push r12
    push r13
    mov rbx, rsi                ; text
    xor r12d, r12d              ; i = 0..11
.loop:
    cmp r12d, 12
    jge .done
    lea rax, [st_search_tbl]
    mov rdi, [rax + r12 * 8]
    call regex_compile
    test rax, rax
    jz .next
    mov rdi, rax
    lea rdx, [st_replace_tbl]
    mov rsi, [rdx + r12 * 8]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax
.next:
    inc r12d
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:374
; Str* snoopy_expandlinks(Snoopy* s, Str* link, Str* uri)
; ============================================================================
global snoopy_expandlinks
snoopy_expandlinks:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; s
    mov r12, rsi                ; link
    mov r13, rdx                ; uri

    call arr_new
    mov r14, rax
    lea rdi, [s_sn_re_noq]
    mov rsi, r13
    mov rdx, r14
    call regex_match_pat
    test rax, rax
    jz .done_link
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .done_link
    mov rdi, rax
    call zval_to_str
    mov r14, rax

    ; Strip filename from base URI
    lea rdi, [s_sn_re_file]
    call regex_compile
    test rax, rax
    jz .got_base
    mov rdi, rax
    lea rsi, [s_sn_rp_empty]
    mov rdx, r14
    xor ecx, ecx
    call regex_replace
    mov r14, rax
.got_base:
    ; 1) Strip |^http://preg_quote(host)|i
    mov rdi, [rbx + SNOOPY_HOST]
    mov esi, '|'
    call regex_quote
    lea rdi, [s_sn_re_http_pfx]
    mov rsi, rax
    lea rdx, [s_sn_re_i]
    call adm_str_cat3
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .step2
    mov rdi, rax
    lea rsi, [s_sn_rp_empty]
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.step2:
    ; 2) Prepend base + "/" to relative links
    mov rdi, r14
    lea rsi, [s_sn_slash]
    call str_concat
    mov r14, rax
    lea rdi, [s_sn_re_rel]
    call regex_compile
    test rax, rax
    jz .step3
    mov rdi, rax
    mov rsi, r14
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.step3:
    lea rdi, [s_sn_re_dot]
    call regex_compile
    test rax, rax
    jz .step4
    mov rdi, rax
    lea rsi, [s_sn_slash]
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.step4:
    lea rdi, [s_sn_re_dotdot]
    call regex_compile
    test rax, rax
    jz .done_link
    mov rdi, rax
    lea rsi, [s_sn_slash]
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.done_link:
    mov rax, r12
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-snoopy.php:837
; Str* snoopy_prepare_post_body(Snoopy* s, PhpArray* formvars, PhpArray* formfiles)
; ============================================================================
global snoopy_prepare_post_body
snoopy_prepare_post_body:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; s
    mov r12, rsi                ; formvars
    mov r13, rdx                ; formfiles
    mov rdi, 256
    call adm_new_buf
    mov r14, rax

    mov rdi, [rbx + SNOOPY_SUBMIT_TYPE]
    lea rsi, [s_sn_multipart]
    call str_eq
    test rax, rax
    jnz .do_multipart

    ; application/x-www-form-urlencoded
    test r12, r12
    jz .ret_buf
    mov rdi, r12
    call arr_iter_reset
.ue_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .ret_buf
    mov r15, rax
    cmp qword [r15 + ENTRY_KEY_IS_INT], 0
    jne .ue_kint
    mov rdi, [r15 + ENTRY_KEY_STR]
    jmp .ue_kenc
.ue_kint:
    mov rdi, [r15 + ENTRY_KEY_INT]
    call str_from_i64
    mov rdi, rax
.ue_kenc:
    call urlencode
    BUF_STR r14, rax
    BUF_LIT r14, s_sn_eq
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    call urlencode
    BUF_STR r14, rax
    BUF_LIT r14, s_sn_amp
    jmp .ue_loop

.do_multipart:
    call rt_microtime
    mov rdi, rax
    call rt_uniqid
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    lea rdi, [s_sn_b_pfx]
    mov rsi, rax
    call str_concat
    mov [rbx + SNOOPY_MIME_BOUNDARY], rax

    test r12, r12
    jz .mp_end
    mov rdi, r12
    call arr_iter_reset
.mp_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .mp_end
    mov r15, rax
    BUF_LIT r14, s_sn_dash2
    BUF_STR r14, [rbx + SNOOPY_MIME_BOUNDARY]
    BUF_LIT r14, s_sn_crlf
    BUF_LIT r14, s_sn_cd1
    cmp qword [r15 + ENTRY_KEY_IS_INT], 0
    jne .mp_kint
    BUF_STR r14, [r15 + ENTRY_KEY_STR]
    jmp .mp_val
.mp_kint:
    BUF_I64 r14, [r15 + ENTRY_KEY_INT]
.mp_val:
    BUF_LIT r14, s_sn_cd_end
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    BUF_STR r14, rax
    BUF_LIT r14, s_sn_crlf
    jmp .mp_loop
.mp_end:
    BUF_LIT r14, s_sn_dash2
    BUF_STR r14, [rbx + SNOOPY_MIME_BOUNDARY]
    BUF_LIT r14, s_sn_dash2
    BUF_LIT r14, s_sn_crlf
.ret_buf:
    mov rdi, r14
    call buf_to_str
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
