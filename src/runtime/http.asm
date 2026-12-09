; ============================================================================
; http.asm — HTTP Superglobals ($_SERVER/$_GET/$_POST/$_COOKIE/$_REQUEST/$_FILES),
;            magic_quotes_gpc=On, Headers, Set-Cookie, & Output Buffering
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern req_alloc, req_calloc
extern rt_memcpy, rt_memset, rt_memcmp, rt_strlen
extern buf_init, buf_append, buf_append_byte, buf_append_str, buf_append_cstr, buf_append_i64, buf_append_u64, buf_to_str
extern str_new, str_from_cstr, str_empty, str_eq, str_ieq, str_pos, str_addslashes, str_intval
extern arr_new, arr_set_int, arr_set_str, arr_set_cstr, arr_get_str, arr_get_cstr, arr_push, arr_key_exists_str
extern zval_str, zval_int, zval_array, zval_to_str
extern urlencode, urldecode
extern rt_gmdate, rt_time
extern sys_write_file_all, sys_getpid, sys_unlink

%define MAX_HEADERS     128
%define MAX_OB_LEVELS   16
%define MAX_UPLOADS     64

section .rodata
k_query_string:     db "QUERY_STRING", 0
k_http_cookie:      db "HTTP_COOKIE", 0
k_request_method:   db "REQUEST_METHOD", 0
k_content_type:     db "CONTENT_TYPE", 0
k_http_raw_post:    db "HTTP_RAW_POST_DATA", 0
s_POST:             db "POST", 0
s_multipart:        db "multipart/form-data", 0
s_boundary:         db "boundary=", 0
s_name_eq:          db 'name="', 0
s_filename_eq:      db 'filename="', 0
s_ct_hdr:           db "Content-Type:", 0
s_status_hdr:       db "Status:", 0
s_location_hdr:     db "Location:", 0
s_ct_default:       db "Content-Type: text/html", 0
s_status_pfx:       db "Status: ", 0
s_location:         db "Location", 0
s_content_type:     db "Content-Type", 0
s_status:           db "Status", 0
s_set_cookie_pfx:   db "Set-Cookie: ", 0
s_deleted:          db "deleted", 0
s_expires:          db "; expires=", 0
s_path_attr:        db "; path=", 0
s_domain_attr:      db "; domain=", 0
s_secure_attr:      db "; secure", 0
s_cookie_date_fmt:  db "D, d-M-Y H:i:s \G\M\T", 0
s_crlf:             db 13, 10
s_status_200:       db "200 OK", 0
s_status_302:       db "302 Found", 0
s_status_304:       db "304 Not Modified", 0
s_status_400:       db "400 Bad Request", 0
s_status_403:       db "403 Forbidden", 0
s_status_404:       db "404 Not Found", 0
s_status_500:       db "500 Internal Server Error", 0
k_f_name:           db "name", 0
k_f_type:           db "type", 0
k_f_tmp:            db "tmp_name", 0
k_f_error:          db "error", 0
k_f_size:           db "size", 0
s_tmp_pfx:          db "/tmp/wp_up_", 0

section .bss
global g_SERVER, g_GET, g_POST, g_COOKIE, g_REQUEST, g_FILES
align 8
g_SERVER:           resq 1
g_GET:              resq 1
g_POST:             resq 1
g_COOKIE:           resq 1
g_REQUEST:          resq 1
g_FILES:            resq 1

g_resp_status:      resq 1
g_resp_status_line: resq 1      ; Str* (e.g. "404 Not Found") or NULL
g_resp_has_ct:      resq 1
g_resp_hdr_cnt:     resq 1
g_resp_hdrs:        resq MAX_HEADERS
global g_resp_body
g_resp_body:        resb BUF_SIZE
g_ob_depth:         resq 1
g_ob_stack:         resb (MAX_OB_LEVELS * BUF_SIZE)
g_upload_seq:       resq 1
g_upload_cnt:       resq 1
g_upload_paths:     resq MAX_UPLOADS

section .text

; ============================================================================
; PHP 4.4 Key Insertion (handles key mangling + nested a[b][c] / a[] syntax)
; ============================================================================
; _php_set_nested(PhpArray *root, const Str *raw_key, const Str *val)
; Mangling on top-level key name (before first '['):
;   - strip leading spaces
;   - replace '.' and ' ' with '_'
; Then parse optional [subkey]... segments.
_php_set_nested:
    test rdi, rdi
    jz .ret_early
    test rsi, rsi
    jz .ret_early
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0]=buf(32), [32]=root
    mov rbx, rdi                ; cur_arr
    mov r12, [rsi + STR_PTR]
    mov r13, [rsi + STR_LEN]
    mov r14, rdx                ; val Str*

    ; Strip leading spaces from raw_key
    xor r15d, r15d              ; pos = 0
.lws:
    cmp r15, r13
    jae .done
    cmp byte [r12 + r15], ' '
    jne .base_key
    inc r15
    jmp .lws

.base_key:
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    test rax, rax
    js .done
.bk_loop:
    cmp r15, r13
    jae .bk_end
    movzx eax, byte [r12 + r15]
    cmp al, '['
    je .bk_lbrack
    cmp al, '.'
    je .bk_und
    cmp al, ' '
    je .bk_und
    jmp .bk_put
.bk_lbrack:
    ; PHP 4.4 php_register_variable_ex parity:
    ; Only treat '[' as array delimiter if a closing ']' exists later in raw_key.
    ; Otherwise replace this first '[' with '_' and keep the remainder literal.
    lea rcx, [r15 + 1]
.bk_chk_rb:
    cmp rcx, r13
    jae .bk_no_rb
    cmp byte [r12 + rcx], ']'
    je .bk_end
    inc rcx
    jmp .bk_chk_rb
.bk_no_rb:
    mov rdi, rsp
    mov esi, '_'
    call buf_append_byte
    inc r15
    cmp r15, r13
    jae .bk_end
    mov rdi, rsp
    lea rsi, [r12 + r15]
    mov rdx, r13
    sub rdx, r15
    call buf_append
    mov r15, r13
    jmp .bk_end
.bk_und:
    mov eax, '_'
.bk_put:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    inc r15
    jmp .bk_loop

.bk_end:
    mov rdi, rsp
    call buf_to_str
    test rax, rax
    jz .done
    cmp qword [rax + STR_LEN], 0
    je .done
    mov [rsp + 32], rax         ; current key Str*

    ; Check if followed by '[' with matching ']'
.chk_br:
    cmp r15, r13
    jae .set_leaf
    cmp byte [r12 + r15], '['
    jne .set_leaf

    ; Find matching ']'
    lea rcx, [r15 + 1]
    mov r8, rcx                 ; sub_start
.find_rb:
    cmp rcx, r13
    jae .set_leaf               ; unclosed '[' -> stop nesting
    cmp byte [r12 + rcx], ']'
    je .got_rb
    inc rcx
    jmp .find_rb

.got_rb:
    ; Ensure cur_arr[cur_key] is a PhpArray!
    push r8
    push rcx
    mov rdi, rbx
    mov rsi, [rsp + 16 + 32]    ; cur_key (NULL means previous was [])
    test rsi, rsi
    jz .new_sub_push
    call arr_get_str
    test rax, rax
    jz .new_sub_key
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .use_sub
.new_sub_key:
    call arr_new
    test rax, rax
    jz .sub_oom
    sub rsp, 8
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, [rsp + 32 + 32]
    mov rdx, rax
    call arr_set_str
    pop rbx                     ; rbx = new sub PhpArray*
    add rsp, 8
    jmp .adv_sub
.new_sub_push:
    call arr_new
    test rax, rax
    jz .sub_oom
    sub rsp, 8
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    pop rbx
    add rsp, 8
    jmp .adv_sub
.sub_oom:
    pop rcx
    pop r8
    jmp .done
.use_sub:
    mov rbx, [rax + ZVAL_VAL]

.adv_sub:
    pop rcx                     ; pos of ']'
    pop r8                      ; sub_start
    mov rsi, rcx
    sub rsi, r8                 ; sub_len
    lea r15, [rcx + 1]          ; advance past ']'
    test rsi, rsi
    jz .empty_br
    mov rdi, r12
    add rdi, r8
    call str_new
    mov [rsp + 32], rax
    jmp .chk_br
.empty_br:
    mov qword [rsp + 32], 0     ; NULL signals arr_push!
    jmp .chk_br

.set_leaf:
    mov rdi, r14
    call zval_str
    mov rdx, rax
    mov rsi, [rsp + 32]
    test rsi, rsi
    jz .leaf_push
    mov rdi, rbx
    call arr_set_str
    jmp .done
.leaf_push:
    mov rdi, rbx
    mov rsi, rdx
    call arr_push

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_early:
    ret

; ============================================================================
; http_parse_str(const Str *query, PhpArray *target, int64_t apply_magic_quotes)
; ============================================================================
global http_parse_str
http_parse_str:
    test rdi, rdi
    jz .ret
    test rsi, rsi
    jz .ret
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [0]=r8, [8]=r10 or key (5 pushes+16+ret=64, 16-aligned!)
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rbx, rsi                ; target
    mov r14, rdx                ; apply_magic_quotes

    ; PHP 4.4 php_default_treat_data uses C strtok() on the raw query/POST string,
    ; so parsing stops at the first literal NUL byte (while %00 is still decoded).
    xor ecx, ecx
.nul_clamp:
    cmp rcx, r13
    jae .nul_clamp_done
    cmp byte [r12 + rcx], 0
    je .nul_clamp_cut
    inc rcx
    jmp .nul_clamp
.nul_clamp_cut:
    mov r13, rcx
.nul_clamp_done:

    xor r15d, r15d              ; pos = 0

.pair_loop:
    cmp r15, r13
    jae .done
    ; Find '&' or end
    mov r8, r15
.find_amp:
    cmp r8, r13
    jae .got_pair
    cmp byte [r12 + r8], '&'
    je .got_pair
    inc r8
    jmp .find_amp

.got_pair:
    mov r9, r8
    sub r9, r15                 ; pair_len
    test r9, r9
    jz .next_pair

    ; Find '=' inside [r15 .. r8)
    mov r10, r15
.find_eq:
    cmp r10, r8
    jae .no_eq
    cmp byte [r12 + r10], '='
    je .has_eq
    inc r10
    jmp .find_eq

.no_eq:
    ; PHP 4.4 PARSE_POST (bit 1 of r14) drops urlencoded POST pairs lacking '='
    test r14, 2
    jnz .next_pair
    mov [rsp + 0], r8
    lea rdi, [r12 + r15]
    mov rsi, r8
    sub rsi, r15
    call str_new
    mov rdi, rax
    call urldecode
    mov [rsp + 8], rax
    call str_empty
    mov rdx, rax
    mov rsi, [rsp + 8]
    mov rdi, rbx
    call _php_set_nested
    mov r8, [rsp + 0]
    jmp .next_pair

.has_eq:
    mov [rsp + 0], r8
    mov [rsp + 8], r10
    ; Decode key [r15 .. r10)
    lea rdi, [r12 + r15]
    mov rsi, r10
    sub rsi, r15
    call str_new
    mov rdi, rax
    call urldecode
    mov r10, [rsp + 8]
    mov r8, [rsp + 0]
    mov [rsp + 8], rax          ; decoded key
    ; Decode value [r10+1 .. r8)
    lea rdi, [r12 + r10 + 1]
    mov rsi, r8
    sub rsi, r10
    dec rsi
    call str_new
    mov rdi, rax
    call urldecode
    test r14, r14
    jz .no_mq
    mov rdi, rax
    call str_addslashes
.no_mq:
    mov rdx, rax                ; val
    mov rsi, [rsp + 8]          ; key
    mov rdi, rbx
    call _php_set_nested
    mov r8, [rsp + 0]

.next_pair:
    lea r15, [r8 + 1]
    jmp .pair_loop

.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret:
    ret

; ============================================================================
; http_parse_cookies(const Str *cookie_hdr, PhpArray *target)
; ============================================================================
global http_parse_cookies
http_parse_cookies:
    test rdi, rdi
    jz .ret
    test rsi, rsi
    jz .ret
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [0]=r8, [8]=r9/key, [16]=val
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rbx, rsi                ; target
    xor r15d, r15d              ; pos

.loop:
    cmp r15, r13
    jae .done
    ; Skip whitespace and ';'
.ws:
    cmp r15, r13
    jae .done
    mov al, [r12 + r15]
    cmp al, ' '
    je .wsi
    cmp al, 9
    je .wsi
    cmp al, ';'
    je .wsi
    jmp .find_semi
.wsi:
    inc r15
    jmp .ws

.find_semi:
    mov r8, r15
.fs:
    cmp r8, r13
    jae .got_c
    cmp byte [r12 + r8], ';'
    je .got_c
    inc r8
    jmp .fs

.got_c:
    ; Find '=' in [r15 .. r8)
    mov r9, r15
.feq:
    cmp r9, r8
    jae .no_eq_c                ; PHP 4.4 registers cookie without '=' as "" (and first wins!)
    cmp byte [r12 + r9], '='
    je .has_eq
    inc r9
    jmp .feq

.no_eq_c:
    ; Trim trailing whitespace from key [r15..r8)
    mov r10, r8
.tk_ne:
    cmp r10, r15
    jbe .tk_ne_d
    cmp byte [r12 + r10 - 1], ' '
    jne .tk_ne_d
    dec r10
    jmp .tk_ne
.tk_ne_d:
    cmp r10, r15
    jbe .next_c
    mov [rsp + 0], r8
    lea rdi, [r12 + r15]
    mov rsi, r10
    sub rsi, r15
    call str_new
    mov rdi, rax
    call urldecode
    mov [rsp + 8], rax
    call str_empty
    mov [rsp + 16], rax
    mov rdi, rbx
    mov rsi, [rsp + 8]
    call arr_key_exists_str
    test eax, eax
    jnz .skip_dup
    mov rdi, rbx
    mov rsi, [rsp + 8]
    mov rdx, [rsp + 16]
    call _php_set_nested
    jmp .skip_dup

.has_eq:
    ; Trim trailing whitespace from key [r15..r9)
    mov r10, r9
.tk:
    cmp r10, r15
    jbe .tk_d
    cmp byte [r12 + r10 - 1], ' '
    jne .tk_d
    dec r10
    jmp .tk
.tk_d:
    mov [rsp + 0], r8
    mov [rsp + 8], r9
    lea rdi, [r12 + r15]
    mov rsi, r10
    sub rsi, r15
    call str_new
    mov rdi, rax
    call urldecode
    mov r9, [rsp + 8]
    mov r8, [rsp + 0]
    mov [rsp + 8], rax          ; key
    ; Value [r9+1 .. r8)
    lea rdi, [r12 + r9 + 1]
    mov rsi, r8
    sub rsi, r9
    dec rsi
    call str_new
    mov rdi, rax
    call urldecode
    mov rdi, rax
    call str_addslashes         ; magic_quotes_gpc = On!
    mov [rsp + 16], rax         ; val
    mov rsi, [rsp + 8]          ; key
    ; PHP 4.4: first cookie with same name wins (unless bracketed)
    mov rdi, rbx
    call arr_key_exists_str
    test eax, eax
    jnz .skip_dup
    mov rdi, rbx
    mov rsi, [rsp + 8]
    mov rdx, [rsp + 16]
    call _php_set_nested
.skip_dup:
    mov r8, [rsp + 0]

.next_c:
    lea r15, [r8 + 1]
    jmp .loop

.done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret:
    ret

; ============================================================================
; http_parse_multipart(const Str *content_type, const Str *body, PhpArray *post, PhpArray *files)
; ============================================================================
global http_parse_multipart
http_parse_multipart:
    test rdi, rdi
    jz .ret
    test rsi, rsi
    jz .ret
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64                 ; [0]=post, [8]=files, [16]=delim Str*, [24]=body Str*, [32]=name, [40]=fname, [48]=ctype
    mov [rsp + 0], rdx
    mov [rsp + 8], rcx
    mov [rsp + 24], rsi

    ; Find "boundary=" in content_type
    mov [rsp + 56], rdi
    lea rdi, [s_boundary]
    call str_from_cstr
    mov rdi, [rsp + 56]
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .done
    add rax, 9
    mov rcx, [rdi + STR_PTR]
    add rcx, rax
    mov rdx, [rdi + STR_LEN]
    sub rdx, rax
    ; Trim optional quotes / trailing ';'
    test rdx, rdx
    jle .done
    cmp byte [rcx], '"'
    jne .b_scan
    inc rcx
    dec rdx
.b_scan:
    xor r8d, r8d
.bs_l:
    cmp r8, rdx
    jae .b_mk
    mov al, [rcx + r8]
    cmp al, '"'
    je .b_mk
    cmp al, ';'
    je .b_mk
    cmp al, ' '
    je .b_mk
    inc r8
    jmp .bs_l
.b_mk:
    ; Build delim = "--" + boundary
    push rcx
    push r8
    lea rdi, [r8 + 2]
    call req_alloc
    test rax, rax
    jz .b_oom
    mov byte [rax], '-'
    mov byte [rax + 1], '-'
    pop r8
    pop rcx
    push rax
    push r8
    lea rdi, [rax + 2]
    mov rsi, rcx
    mov rdx, r8
    call rt_memcpy
    pop r8
    pop rdi
    lea rsi, [r8 + 2]
    call str_new
    test rax, rax
    jz .done
    mov [rsp + 16], rax         ; delim Str*
    jmp .b_delim_ok
.b_oom:
    pop r8
    pop rcx
    jmp .done
.b_delim_ok:

    ; Find first delim in body
    mov rdi, [rsp + 24]
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .done
    mov r12, rax                ; cur_delim_pos

.part_loop:
    mov r9, [rsp + 24]
    mov r10, [r9 + STR_PTR]
    mov r11, [r9 + STR_LEN]
    cmp r12, r11
    jae .done
    mov r8, [rsp + 16]
    add r12, [r8 + STR_LEN]     ; past "--boundary"
    lea rax, [r12 + 2]
    cmp rax, r11
    ja .done
    ; "--" means end of multipart
    cmp byte [r10 + r12], '-'
    jne .skip_crlf
    cmp byte [r10 + r12 + 1], '-'
    je .done
.skip_crlf:
    cmp byte [r10 + r12], 13
    jne .chk_lf
    inc r12
.chk_lf:
    cmp r12, r11
    jae .done
    cmp byte [r10 + r12], 10
    jne .find_hdr_end
    inc r12
    cmp r12, r11
    jae .done

.find_hdr_end:
    ; PHP 4.4 rfc1867.c parity: scan forward to "\r\n\r\n" or EOF (do NOT pre-clip at next boundary)
    mov r15, r12
.fhe:
    lea rax, [r15 + 4]
    cmp rax, r11
    ja .hdr_to_eof
    cmp dword [r10 + r15], 0x0A0D0A0D
    je .got_hdr_sep
    inc r15
    jmp .fhe

.hdr_to_eof:
    ; Reached EOF while reading headers (e.g., broken part with no "\r\n\r\n"):
    ; headers = [r12 .. r11), empty data, loop ends after this part
    mov r15, r11
    mov [rsp + 48], r11         ; data_start = body_len
    mov r14, r11                ; data_end = body_len
    mov r13, r11                ; next_delim_pos = body_len
    jmp .parse_hdrs

.got_hdr_sep:
    ; Headers = [r12 .. r15), Data starts at r15 + 4
    lea rax, [r15 + 4]
    mov [rsp + 48], rax         ; data_start = r15 + 4
    ; Find next delim starting at data_start
    mov rdi, [rsp + 24]
    mov rsi, [rsp + 16]
    mov rdx, rax
    call str_pos
    mov r9, [rsp + 24]
    mov r10, [r9 + STR_PTR]
    mov r11, [r9 + STR_LEN]
    test rax, rax
    js .no_next_delim
    mov r13, rax                ; next_delim_pos
    jmp .trim_data_end
.no_next_delim:
    mov r13, r11                ; no closing boundary -> run to EOF
.trim_data_end:
    ; Trim trailing \r\n (or \n) before r13 -> data_end = r14
    mov r14, r13
    mov rdx, [rsp + 48]         ; data_start
    cmp r14, rdx
    jbe .parse_hdrs
    cmp byte [r10 + r14 - 1], 10
    jne .parse_hdrs
    dec r14
    cmp r14, rdx
    jbe .parse_hdrs
    cmp byte [r10 + r14 - 1], 13
    jne .parse_hdrs
    dec r14

.parse_hdrs:
    ; Headers = [r12 .. r15), Data = [[rsp+48] .. r14)
    lea rdi, [r10 + r12]
    mov rsi, r15
    sub rsi, r12
    call str_new
    test rax, rax
    jz .next_part
    mov rbx, rax                ; headers Str*

    mov qword [rsp + 32], 0     ; name
    mov qword [rsp + 40], 0     ; filename

    ; Extract name="..."
    lea rdi, [s_name_eq]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .next_part
    mov [rsp + 56], rax         ; save offset of name=" in headers
    add rax, 6
    mov r8, [rbx + STR_PTR]
    add r8, rax
    mov r9, [rbx + STR_LEN]
    sub r9, rax
    xor ecx, ecx
.n_end:
    cmp rcx, r9
    jae .n_mk
    cmp byte [r8 + rcx], '"'
    je .n_mk
    inc rcx
    jmp .n_end
.n_mk:
    mov rdi, r8
    mov rsi, rcx
    call str_new
    test rax, rax
    jz .next_part
    mov [rsp + 32], rax

    ; Compute end of the Content-Disposition line containing name="
    mov r8, [rbx + STR_PTR]
    mov r9, [rbx + STR_LEN]
    mov rcx, [rsp + 56]
.cd_eol:
    cmp rcx, r9
    jae .cd_eol_done
    cmp byte [r8 + rcx], 10
    je .cd_eol_done
    inc rcx
    jmp .cd_eol
.cd_eol_done:
    mov [rsp + 56], rcx         ; save line_end offset

    ; Extract optional filename="..." on the SAME Content-Disposition line
    lea rdi, [s_filename_eq]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .regular_field
    cmp rax, [rsp + 56]         ; filename= must belong to this Content-Disposition line
    jae .regular_field
    add rax, 10
    mov r8, [rbx + STR_PTR]
    add r8, rax
    mov r9, [rbx + STR_LEN]
    sub r9, rax
    xor ecx, ecx
.fn_end:
    cmp rcx, r9
    jae .fn_mk
    cmp byte [r8 + rcx], '"'
    je .fn_mk
    inc rcx
    jmp .fn_end
.fn_mk:
    mov rdi, r8
    mov rsi, rcx
    call str_new
    test rax, rax
    jz .next_part
    mov [rsp + 40], rax

    ; Empty filename="" -> UPLOAD_ERR_NO_FILE (error=4, size=0, tmp_name="", no temp file)
    cmp qword [rax + STR_LEN], 0
    jne .upload_nonempty
    call arr_new
    test rax, rax
    jz .next_part
    mov rbx, rax
    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_f_name]
    mov rdx, rax
    call arr_set_cstr
    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_f_type]
    mov rdx, rax
    call arr_set_cstr
    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_f_tmp]
    mov rdx, rax
    call arr_set_cstr
    mov edi, 4                  ; UPLOAD_ERR_NO_FILE
    call zval_int
    mov rdi, rbx
    lea rsi, [k_f_error]
    mov rdx, rax
    call arr_set_cstr
    xor edi, edi
    call zval_int
    mov rdi, rbx
    lea rsi, [k_f_size]
    mov rdx, rax
    call arr_set_cstr
    cmp qword [rsp + 8], 0
    je .next_part
    mov rdi, rbx
    call zval_array
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 32]
    mov rdx, rax
    call arr_set_str
    jmp .next_part

.upload_nonempty:
    ; File upload! Write data [[rsp+48] .. r14) to /tmp/wp_up_<pid>_<seq>
    mov r9, [rsp + 24]
    mov r10, [r9 + STR_PTR]
    mov rax, [rsp + 48]         ; data_start
    lea r8, [r10 + rax]
    mov r9, r14
    sub r9, rax                 ; file size
    jns .up_sz_ok
    xor r9d, r9d
.up_sz_ok:
    push r8
    push r9
    ; Build temp path
    sub rsp, BUF_SIZE
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    test rax, rax
    js .up_oom
    mov rdi, rsp
    lea rsi, [s_tmp_pfx]
    call buf_append_cstr
    call sys_getpid
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    mov rdi, rsp
    mov esi, '_'
    call buf_append_byte
    inc qword [g_upload_seq]
    mov rdi, rsp
    mov rsi, [g_upload_seq]
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r9                      ; size
    pop r8                      ; data ptr
    test rax, rax
    jz .next_part
    ; Track temp upload path for cleanup at request end
    mov rcx, [g_upload_cnt]
    cmp rcx, MAX_UPLOADS
    jae .skip_track
    lea r10, [g_upload_paths]
    mov [r10 + rcx*8], rax
    inc qword [g_upload_cnt]
.skip_track:
    push rax                    ; tmp_name Str*
    push r9                     ; size
    mov rdi, [rax + STR_PTR]
    mov rsi, r8
    mov rdx, r9
    call sys_write_file_all

    ; Build $_FILES[name] array
    call arr_new
    test rax, rax
    jz .up_arr_oom
    mov rbx, rax
    mov rdi, [rsp + 16 + 40]    ; filename
    call zval_str
    mov rdi, rbx
    lea rsi, [k_f_name]
    mov rdx, rax
    call arr_set_cstr

    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_f_type]
    mov rdx, rax
    call arr_set_cstr

    pop r9                      ; size
    pop rdi                     ; tmp_name Str*
    mov [rsp + 56], r9          ; save size in aligned frame slot
    call zval_str
    mov rdi, rbx
    lea rsi, [k_f_tmp]
    mov rdx, rax
    call arr_set_cstr

    xor edi, edi
    call zval_int
    mov rdi, rbx
    lea rsi, [k_f_error]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 56]         ; size
    call zval_int
    mov rdi, rbx
    lea rsi, [k_f_size]
    mov rdx, rax
    call arr_set_cstr

    cmp qword [rsp + 8], 0      ; files_arr NULL?
    je .next_part
    mov rdi, rbx
    call zval_array
    mov rdi, [rsp + 8]          ; files_arr
    mov rsi, [rsp + 32]         ; field name
    mov rdx, rax
    call arr_set_str
    jmp .next_part
.up_oom:
    add rsp, BUF_SIZE
    pop r9
    pop r8
    jmp .next_part
.up_arr_oom:
    pop r9
    pop rdi
    jmp .next_part

.regular_field:
    cmp qword [rsp + 0], 0      ; post_arr NULL?
    je .next_part
    ; PHP 4.4 rfc1867.c parity: skip $_POST entry if name is already in $_FILES
    cmp qword [rsp + 8], 0
    je .rf_val
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 32]
    call arr_key_exists_str
    test eax, eax
    jnz .next_part
.rf_val:
    mov r9, [rsp + 24]
    mov r10, [r9 + STR_PTR]
    mov rax, [rsp + 48]         ; data_start
    lea rdi, [r10 + rax]
    mov rsi, r14
    sub rsi, rax
    jns .rf_nul_scan
    xor esi, esi
.rf_nul_scan:
    ; PHP 4.4 rfc1867.c parity: safe_php_register_variable takes NUL-terminated char*,
    ; so non-file multipart values truncate at the first NUL byte before addslashes
    xor ecx, ecx
.rf_nul_l:
    cmp rcx, rsi
    jae .rf_mk
    cmp byte [rdi + rcx], 0
    je .rf_nul_cut
    inc rcx
    jmp .rf_nul_l
.rf_nul_cut:
    mov rsi, rcx
.rf_mk:
    call str_new
    mov rdi, rax
    call str_addslashes         ; magic_quotes_gpc = On!
    mov rdi, [rsp + 0]          ; post_arr
    mov rsi, [rsp + 32]         ; name
    mov rdx, rax
    call _php_set_nested

.next_part:
    mov r12, r13
    jmp .part_loop

.done:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret:
    ret

; ============================================================================
; http_init_request(PhpArray *server_params, const Str *body)
; Populates g_SERVER, g_GET, g_POST, g_COOKIE, g_REQUEST (GPC), g_FILES
; ============================================================================
; Internal: _copy_into_request(PhpArray *src)
_copy_into_request:
    test rdi, rdi
    jz .done
    push rbx
    mov rbx, [rdi + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .pop_done
    cmp qword [rbx + ENTRY_KEY_IS_INT], 1
    je .ki
    mov rdi, [g_REQUEST]
    mov rsi, [rbx + ENTRY_KEY_STR]
    mov rdx, [rbx + ENTRY_VAL]
    call arr_set_str
    jmp .next
.ki:
    mov rdi, [g_REQUEST]
    mov rsi, [rbx + ENTRY_KEY_INT]
    mov rdx, [rbx + ENTRY_VAL]
    call arr_set_int
.next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.pop_done:
    pop rbx
.done:
    ret

global http_cleanup_uploads
http_cleanup_uploads:
    push rbx
    push r12
    sub rsp, 8
    mov r12, [g_upload_cnt]
    xor ebx, ebx
.loop:
    cmp rbx, r12
    jae .done
    lea rax, [g_upload_paths]
    mov rax, [rax + rbx*8]
    test rax, rax
    jz .next
    mov rdi, [rax + STR_PTR]
    test rdi, rdi
    jz .next
    call sys_unlink
.next:
    inc rbx
    jmp .loop
.done:
    mov qword [g_upload_cnt], 0
    add rsp, 8
    pop r12
    pop rbx
    ret

global http_init_request
http_init_request:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; server_params
    mov r12, rsi                ; body Str*
    mov qword [g_upload_cnt], 0

    test rbx, rbx
    jnz .have_srv
    call arr_new
    mov rbx, rax
.have_srv:
    mov [g_SERVER], rbx
    call arr_new
    mov [g_GET], rax
    call arr_new
    mov [g_POST], rax
    call arr_new
    mov [g_COOKIE], rax
    call arr_new
    mov [g_REQUEST], rax
    call arr_new
    mov [g_FILES], rax

    call http_resp_init

    ; Parse QUERY_STRING -> g_GET (magic_quotes_gpc = On)
    mov rdi, [g_SERVER]
    lea rsi, [k_query_string]
    call arr_get_cstr
    test rax, rax
    jz .do_cookie
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, [g_GET]
    mov rdx, 1
    call http_parse_str

.do_cookie:
    mov rdi, [g_SERVER]
    lea rsi, [k_http_cookie]
    call arr_get_cstr
    test rax, rax
    jz .do_post
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, [g_COOKIE]
    call http_parse_cookies

.do_post:
    test r12, r12
    jz .do_request
    cmp qword [r12 + STR_LEN], 0
    je .do_request
    mov rdi, [g_SERVER]
    lea rsi, [k_request_method]
    call arr_get_cstr
    test rax, rax
    jz .do_request
    mov rdi, rax
    call zval_to_str
    mov [rsp], rax
    lea rdi, [s_POST]
    call str_from_cstr
    mov rdi, [rsp]
    mov rsi, rax
    call str_ieq
    test eax, eax
    jz .do_request

    ; Populate $_SERVER['HTTP_RAW_POST_DATA'] for xmlrpc.php and raw POST consumers
    mov rdi, r12
    call zval_str
    mov rdi, [g_SERVER]
    lea rsi, [k_http_raw_post]
    mov rdx, rax
    call arr_set_cstr

    ; Check CONTENT_TYPE for multipart/form-data
    mov rdi, [g_SERVER]
    lea rsi, [k_content_type]
    call arr_get_cstr
    test rax, rax
    jz .urlenc_post
    mov rdi, rax
    call zval_to_str
    mov [rsp], rax
    lea rdi, [s_multipart]
    call str_from_cstr
    mov rsi, rax
    mov rdi, [rsp]
    xor edx, edx
    call str_pos
    mov rdi, [rsp]              ; content_type Str*
    test rax, rax
    js .urlenc_post
    mov rsi, r12
    mov rdx, [g_POST]
    mov rcx, [g_FILES]
    call http_parse_multipart
    jmp .do_request

.urlenc_post:
    mov rdi, r12
    mov rsi, [g_POST]
    mov rdx, 3                  ; bit 0 = magic_quotes, bit 1 = PARSE_POST (drop pairs without '=')
    call http_parse_str

.do_request:
    ; GPC order: GET, then POST, then COOKIE
    mov rdi, [g_GET]
    call _copy_into_request
    mov rdi, [g_POST]
    call _copy_into_request
    mov rdi, [g_COOKIE]
    call _copy_into_request

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; Response Headers, Set-Cookie & Output Buffering
; ============================================================================
global http_resp_init
http_resp_init:
    mov qword [g_resp_status], 200
    mov qword [g_resp_status_line], 0
    mov qword [g_resp_has_ct], 0
    mov qword [g_resp_hdr_cnt], 0
    mov qword [g_ob_depth], 0
    lea rdi, [g_resp_body]
    mov rsi, 4096
    jmp buf_init

global http_get_status_code
http_get_status_code:
    mov rax, [g_resp_status]
    ret

; Internal: compare header name before ':' case-insensitively
; _hdr_name_ieq(const Str *h1, const Str *h2) -> 1 if same header name, 0 else
_hdr_name_ieq:
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    mov r10, [rsi + STR_PTR]
    mov r11, [rsi + STR_LEN]
    ; Find ':' len in h1 and h2
    xor ecx, ecx
.c1:
    cmp rcx, r9
    jae .no
    cmp byte [r8 + rcx], ':'
    je .c1d
    inc rcx
    jmp .c1
.c1d:
    xor edx, edx
.c2:
    cmp rdx, r11
    jae .no
    cmp byte [r10 + rdx], ':'
    je .c2d
    inc rdx
    jmp .c2
.c2d:
    cmp rcx, rdx
    jne .no
    xor edx, edx
.cmp:
    cmp rdx, rcx
    jae .yes
    mov al, [r8 + rdx]
    mov r9b, [r10 + rdx]
    cmp al, 'A'
    jb .a1
    cmp al, 'Z'
    ja .a1
    add al, 32
.a1:
    cmp r9b, 'A'
    jb .a2
    cmp r9b, 'Z'
    ja .a2
    add r9b, 32
.a2:
    cmp al, r9b
    jne .no
    inc rdx
    jmp .cmp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

global http_header
; http_header(const Str *hdr_str, int64_t replace, int64_t status_code)
http_header:
    test rdi, rdi
    jz .ret
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; hdr_str
    mov r12, rsi                ; replace (1=replace, 0=append)
    mov r13, rdx                ; explicit status_code (0=unchanged)

    test r13, r13
    jz .chk_http
    mov [g_resp_status], r13

.chk_http:
    ; Check "HTTP/" status header: "HTTP/1.1 404 Not Found"
    cmp qword [rbx + STR_LEN], 12
    jb .chk_status_hdr
    mov r8, [rbx + STR_PTR]
    cmp dword [r8], 0x50545448  ; "HTTP"
    jne .chk_status_hdr
    cmp byte [r8 + 4], '/'
    jne .chk_status_hdr
    ; Find first space
    xor ecx, ecx
.fsp:
    cmp rcx, [rbx + STR_LEN]
    jae .done
    cmp byte [r8 + rcx], ' '
    je .got_sp
    inc rcx
    jmp .fsp
.got_sp:
    inc rcx
    lea rdi, [r8 + rcx]
    mov rsi, [rbx + STR_LEN]
    sub rsi, rcx
    call str_new
    mov [g_resp_status_line], rax
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .done
    mov [g_resp_status], rax
    jmp .done

.chk_status_hdr:
    ; Check exact "Status:" header name (case-insensitive)
    lea rdi, [s_status_hdr]
    call str_from_cstr
    test rax, rax
    jz .chk_ct
    mov rdi, rbx
    mov rsi, rax
    call _hdr_name_ieq
    test eax, eax
    jz .chk_ct
    mov r8, [rbx + STR_PTR]
    lea rdi, [r8 + 7]
    mov rsi, [rbx + STR_LEN]
    sub rsi, 7
.st_ws:
    test rsi, rsi
    jz .done
    cmp byte [rdi], ' '
    jne .st_mk
    inc rdi
    dec rsi
    jmp .st_ws
.st_mk:
    call str_new
    mov [g_resp_status_line], rax
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .done
    mov [g_resp_status], rax
    jmp .done

.chk_ct:
    ; Check if Content-Type or Location
    lea rdi, [s_ct_hdr]
    call str_from_cstr
    test rax, rax
    jz .chk_loc
    mov rdi, rbx
    mov rsi, rax
    call _hdr_name_ieq
    test eax, eax
    jz .chk_loc
    mov qword [g_resp_has_ct], 1
    jmp .store_hdr
.chk_loc:
    ; Check exact "Location:" header -> sets status 302 if still 200
    lea rdi, [s_location_hdr]
    call str_from_cstr
    test rax, rax
    jz .store_hdr
    mov rdi, rbx
    mov rsi, rax
    call _hdr_name_ieq
    test eax, eax
    jz .store_hdr
    cmp qword [g_resp_status], 200
    jne .store_hdr
    mov qword [g_resp_status], 302

.store_hdr:
    test r12, r12
    jz .append
    ; Search existing headers for matching name and replace
    xor r14d, r14d
    lea r8, [g_resp_hdrs]
.rloop:
    cmp r14, [g_resp_hdr_cnt]
    jae .append
    mov [rsp], r8
    mov rdi, [r8 + r14*8]
    mov rsi, rbx
    call _hdr_name_ieq
    mov r8, [rsp]
    test eax, eax
    jnz .do_replace
    inc r14
    jmp .rloop
.do_replace:
    mov [r8 + r14*8], rbx
    jmp .done

.append:
    mov rcx, [g_resp_hdr_cnt]
    cmp rcx, MAX_HEADERS
    jae .done
    lea r8, [g_resp_hdrs]
    mov [r8 + rcx*8], rbx
    inc qword [g_resp_hdr_cnt]

.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
.ret:
    ret

global http_setcookie
; http_setcookie(const Str *name, const Str *val, int64_t expire,
;                const Str *path, const Str *domain, int64_t secure)
http_setcookie:
    test rdi, rdi
    jz .ret
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; [0]=buf(32), [32]=path, [40]=domain, [48]=secure
    mov r12, rdi                ; name
    mov r13, rsi                ; val
    mov r14, rdx                ; expire
    mov [rsp + 32], rcx         ; path
    mov [rsp + 40], r8          ; domain
    mov [rsp + 48], r9          ; secure

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    test rax, rax
    js .sc_oom

    mov rdi, rsp
    lea rsi, [s_set_cookie_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov esi, '='
    call buf_append_byte

    test r13, r13
    jz .is_del
    cmp qword [r13 + STR_LEN], 0
    je .is_del

    mov rdi, r13
    call urlencode
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    test r14, r14
    jle .do_path
    jmp .emit_exp

.is_del:
    mov rdi, rsp
    lea rsi, [s_deleted]
    call buf_append_cstr
    call rt_time
    sub rax, 31536001
    mov r14, rax

.emit_exp:
    mov rdi, rsp
    lea rsi, [s_expires]
    call buf_append_cstr
    lea rdi, [s_cookie_date_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    call rt_gmdate
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.do_path:
    mov r8, [rsp + 32]
    test r8, r8
    jz .do_dom
    cmp qword [r8 + STR_LEN], 0
    je .do_dom
    mov rdi, rsp
    lea rsi, [s_path_attr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_str

.do_dom:
    mov r8, [rsp + 40]
    test r8, r8
    jz .do_sec
    cmp qword [r8 + STR_LEN], 0
    je .do_sec
    mov rdi, rsp
    lea rsi, [s_domain_attr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str

.do_sec:
    cmp qword [rsp + 48], 0
    je .add_hdr
    mov rdi, rsp
    lea rsi, [s_secure_attr]
    call buf_append_cstr

.add_hdr:
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi                ; replace = 0 (allow multiple Set-Cookie!)
    xor edx, edx
    call http_header

.sc_oom:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret:
    ret

; --- Output Writing & Output Buffering ---
_active_out_buf:
    mov rax, [g_ob_depth]
    test rax, rax
    jz .main
    dec rax
    imul rax, BUF_SIZE
    lea rcx, [g_ob_stack]
    add rax, rcx
    ret
.main:
    lea rax, [g_resp_body]
    ret

global http_write
; http_write(const uint8_t *ptr, uint64_t len)
http_write:
    mov rdx, rsi
    mov rsi, rdi
    sub rsp, 8
    call _active_out_buf
    add rsp, 8
    mov rdi, rax
    jmp buf_append

global http_echo
; http_echo(const Str *s)
http_echo:
    test rdi, rdi
    jz .ret
    mov rsi, rdi
    sub rsp, 8
    call _active_out_buf
    add rsp, 8
    mov rdi, rax
    jmp buf_append_str
.ret:
    ret

global http_echo_cstr
; http_echo_cstr(const char *cstr)
http_echo_cstr:
    test rdi, rdi
    jz .ret
    mov rsi, rdi
    sub rsp, 8
    call _active_out_buf
    add rsp, 8
    mov rdi, rax
    jmp buf_append_cstr
.ret:
    ret

global ob_start
ob_start:
    mov rax, [g_ob_depth]
    cmp rax, MAX_OB_LEVELS
    jae .fail
    sub rsp, 8
    imul rcx, rax, BUF_SIZE
    lea rdi, [g_ob_stack]
    add rdi, rcx
    mov rsi, 1024
    call buf_init
    add rsp, 8
    test rax, rax
    js .fail
    inc qword [g_ob_depth]
    xor eax, eax
    ret
.fail:
    mov rax, -1
    ret

global ob_get_contents
ob_get_contents:
    cmp qword [g_ob_depth], 0
    je str_empty
    sub rsp, 8
    call _active_out_buf
    add rsp, 8
    mov rdi, rax
    jmp buf_to_str

global ob_end_clean
ob_end_clean:
    cmp qword [g_ob_depth], 0
    je .ret
    dec qword [g_ob_depth]
.ret:
    ret

global ob_end_flush
ob_end_flush:
    cmp qword [g_ob_depth], 0
    je .ret
    push rbx
    call _active_out_buf
    mov rbx, rax
    dec qword [g_ob_depth]
    call _active_out_buf
    mov rdi, rax
    mov rsi, [rbx + BUF_PTR]
    mov rdx, [rbx + BUF_LEN]
    call buf_append
    pop rbx
.ret:
    ret

; ============================================================================
; http_build_cgi_headers() -> Str* (CGI/FastCGI headers + \r\n, no body)
; Body stays in g_resp_body; fcgi gathers both with writev (no body copy).
; ============================================================================
global http_build_cgi_headers
http_build_cgi_headers:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8

    ; Flush all open OB buffers
.flush_ob:
    cmp qword [g_ob_depth], 0
    je .ob_done
    call ob_end_flush
    jmp .flush_ob
.ob_done:
    mov rdi, rsp
    mov rsi, 512
    call buf_init
    test rax, rax
    js .oom

    ; Emit Status: header if status != 200 or explicit status_line set
    mov rax, [g_resp_status]
    cmp rax, 200
    jne .emit_status
    cmp qword [g_resp_status_line], 0
    je .after_status
.emit_status:
    mov rdi, rsp
    lea rsi, [s_status_pfx]
    call buf_append_cstr
    mov rsi, [g_resp_status_line]
    test rsi, rsi
    jz .def_st_line
    mov rdi, rsp
    call buf_append_str
    jmp .st_crlf
.def_st_line:
    mov rax, [g_resp_status]
    lea rsi, [s_status_200]
    cmp rax, 302
    je .st_302
    cmp rax, 304
    je .st_304
    cmp rax, 400
    je .st_400
    cmp rax, 403
    je .st_403
    cmp rax, 404
    je .st_404
    cmp rax, 500
    je .st_500
    jmp .st_put
.st_302: lea rsi, [s_status_302]
    jmp .st_put
.st_304: lea rsi, [s_status_304]
    jmp .st_put
.st_400: lea rsi, [s_status_400]
    jmp .st_put
.st_403: lea rsi, [s_status_403]
    jmp .st_put
.st_404: lea rsi, [s_status_404]
    jmp .st_put
.st_500: lea rsi, [s_status_500]
.st_put:
    mov rdi, rsp
    call buf_append_cstr
.st_crlf:
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

.after_status:
    ; Emit all custom headers
    xor ebx, ebx
    lea r12, [g_resp_hdrs]
.hloop:
    cmp rbx, [g_resp_hdr_cnt]
    jae .chk_def_ct
    mov rdi, rsp
    mov rsi, [r12 + rbx*8]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append
    inc rbx
    jmp .hloop

.chk_def_ct:
    cmp qword [g_resp_has_ct], 0
    jne .end_hdrs
    mov rdi, rsp
    lea rsi, [s_ct_default]
    call buf_append_cstr
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

.end_hdrs:
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; http_build_http11_headers(uint64_t body_len, uint64_t keep_alive, uint64_t *out_cacheable) -> Str*
; Builds complete HTTP/1.1 status line + headers + Content-Length + Connection + \r\n.
; Sets *out_cacheable = 1 iff status == 200 and no Set-Cookie / Location header present.
; ============================================================================
section .rodata
s_http11_pfx:       db "HTTP/1.1 ", 0
s_cl_hdr:           db "Content-Length: ", 0
s_gz_hdrs:          db "Content-Encoding: gzip", 13, 10, "Vary: Accept-Encoding", 13, 10, 0
s_conn_ka:          db "Connection: keep-alive", 13, 10, 0
s_conn_cl:          db "Connection: close", 13, 10, 0
section .text

global http_build_http11_headers
http_build_http11_headers:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; 5 pushes (40) + 64 = 104 (+8=112, 16-aligned!)
    mov r13, rdi                ; body_len
    mov r14, rsi                ; keep_alive
    mov r15, rdx                ; out_cacheable*

    ; Flush all open OB buffers
.flush_ob:
    cmp qword [g_ob_depth], 0
    je .ob_done
    call ob_end_flush
    jmp .flush_ob
.ob_done:
    ; Re-read body_len if caller passed -1 (meaning use g_resp_body.len after OB flush)
    cmp r13, -1
    jne .bl_ok
    mov r13, [g_resp_body + BUF_LEN]
.bl_ok:
    mov rdi, rsp
    mov rsi, 512
    call buf_init
    test rax, rax
    js .oom

    ; Track cacheability in [rsp + BUF_SIZE]
    mov qword [rsp + BUF_SIZE], 1
    cmp qword [g_resp_status], 200
    je .st_emit
    mov qword [rsp + BUF_SIZE], 0

.st_emit:
    mov rdi, rsp
    lea rsi, [s_http11_pfx]
    call buf_append_cstr
    mov rsi, [g_resp_status_line]
    test rsi, rsi
    jz .def_st
    mov rdi, rsp
    call buf_append_str
    jmp .st_crlf
.def_st:
    mov rax, [g_resp_status]
    lea rsi, [s_status_200]
    cmp rax, 302
    je .s302
    cmp rax, 304
    je .s304
    cmp rax, 400
    je .s400
    cmp rax, 403
    je .s403
    cmp rax, 404
    je .s404
    cmp rax, 500
    je .s500
    jmp .sput
.s302: lea rsi, [s_status_302]
    jmp .sput
.s304: lea rsi, [s_status_304]
    jmp .sput
.s400: lea rsi, [s_status_400]
    jmp .sput
.s403: lea rsi, [s_status_403]
    jmp .sput
.s404: lea rsi, [s_status_404]
    jmp .sput
.s500: lea rsi, [s_status_500]
.sput:
    mov rdi, rsp
    call buf_append_cstr
.st_crlf:
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

    ; Emit all custom headers and check for Set-Cookie: / Location: (disables caching)
    xor ebx, ebx
    lea r12, [g_resp_hdrs]
.hloop:
    cmp rbx, [g_resp_hdr_cnt]
    jae .chk_ct
    mov rsi, [r12 + rbx*8]
    ; Quick check if header starts with "Set-Cookie:" (11) or "Location:" (9), case-insensitive
    cmp qword [rsp + BUF_SIZE], 0
    je .append_h
    mov r8, [rsi + STR_PTR]
    mov r9, [rsi + STR_LEN]
    cmp r9, 9
    jb .append_h
    mov al, [r8]
    or al, 0x20
    cmp al, 's'
    je .chk_sc
    cmp al, 'l'
    jne .append_h
    ; Check "location:"
    mov al, [r8 + 1]
    or al, 0x20
    cmp al, 'o'
    jne .append_h
    mov al, [r8 + 2]
    or al, 0x20
    cmp al, 'c'
    jne .append_h
    cmp byte [r8 + 8], ':'
    jne .append_h
    mov qword [rsp + BUF_SIZE], 0
    jmp .append_h
.chk_sc:
    cmp r9, 11
    jb .append_h
    mov al, [r8 + 4]
    or al, 0x20
    cmp al, 'c'
    jne .append_h
    cmp byte [r8 + 10], ':'
    jne .append_h
    mov qword [rsp + BUF_SIZE], 0
.append_h:
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append
    inc rbx
    jmp .hloop

.chk_ct:
    cmp qword [g_resp_has_ct], 0
    jne .add_cl
    mov rdi, rsp
    lea rsi, [s_ct_default]
    call buf_append_cstr
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

.add_cl:
    test r14, 2                 ; bit 1 = emit gzip Content-Encoding + Vary headers
    jz .no_gz_hdr
    mov rdi, rsp
    lea rsi, [s_gz_hdrs]
    call buf_append_cstr
.no_gz_hdr:
    mov rdi, rsp
    lea rsi, [s_cl_hdr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_u64
    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

    mov rdi, rsp
    lea rsi, [s_conn_ka]
    test r14, 1                 ; bit 0 = keep_alive
    jnz .put_conn
    lea rsi, [s_conn_cl]
.put_conn:
    call buf_append_cstr

    mov rdi, rsp
    lea rsi, [s_crlf]
    mov rdx, 2
    call buf_append

    test r15, r15
    jz .no_out_c
    mov rax, [rsp + BUF_SIZE]
    mov [r15], rax
.no_out_c:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Also export a tiny helper http_resp_is_cacheable() for FastCGI turbo mode
global http_resp_is_cacheable
http_resp_is_cacheable:
    cmp qword [g_resp_status], 200
    jne .no
    xor ecx, ecx
    lea r8, [g_resp_hdrs]
.loop:
    cmp rcx, [g_resp_hdr_cnt]
    jae .yes
    mov rsi, [r8 + rcx*8]
    mov r9, [rsi + STR_PTR]
    mov r10, [rsi + STR_LEN]
    cmp r10, 9
    jb .next
    mov al, [r9]
    or al, 0x20
    cmp al, 's'
    je .chk_sc
    cmp al, 'l'
    jne .next
    mov al, [r9 + 1]
    or al, 0x20
    cmp al, 'o'
    jne .next
    cmp byte [r9 + 8], ':'
    je .no
    jmp .next
.chk_sc:
    cmp r10, 11
    jb .next
    mov al, [r9 + 4]
    or al, 0x20
    cmp al, 'c'
    jne .next
    cmp byte [r9 + 10], ':'
    je .no
.next:
    inc rcx
    jmp .loop
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ============================================================================
; http_build_cgi_response() -> Str* (CGI/FastCGI headers + \r\n + body)
; ============================================================================
global http_build_cgi_response
http_build_cgi_response:
    push rbx
    sub rsp, BUF_SIZE
    call http_build_cgi_headers
    test rax, rax
    jz .oom
    mov rbx, rax
    mov rdi, rsp
    mov rsi, [rbx + STR_LEN]
    add rsi, [g_resp_body + BUF_LEN]
    call buf_init
    test rax, rax
    js .oom
    mov rdi, rsp
    mov rsi, [rbx + STR_PTR]
    mov rdx, [rbx + STR_LEN]
    call buf_append
    mov rdi, rsp
    mov rsi, [g_resp_body + BUF_PTR]
    mov rdx, [g_resp_body + BUF_LEN]
    call buf_append
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE
    pop rbx
    ret
