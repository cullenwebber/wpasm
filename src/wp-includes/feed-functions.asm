; ============================================================================
; src/wp-includes/feed-functions.asm — Feed Helpers, rss_enclosure & A6 Utils
; Ported from reference/wp-patched/wp-includes/feed-functions.php
; Note: Feed symbols already owned by A3/A4 in wp_api.inc are NOT duplicated.
; ============================================================================
bits 64
default rel

%define A6_IMPL_FEED_FUNCS
%include "a6_internal.inc"

section .rodata
s_permalink_struct:     db "permalink_structure", 0
s_home:                 db "home", 0
s_feed_slash:           db "feed/", 0
s_q_feed_rss2:          db "?feed=rss2&amp;p=", 0
s_f_post_comm_feed:     db "post_comments_feed_link", 0
s_post_password:        db "post_password", 0
s_wp_postpass_pfx:      db "wp-postpass_", 0
s_enclosure:            db "enclosure", 0
s_nl:                   db 10, 0
s_enc_open:             db "<enclosure url='", 0
s_enc_len:              db "' length='", 0
s_enc_type:             db "' type='", 0
s_enc_close:            db "'/>", 10, 0
s_post_date:            db "post_date", 0
s_post_date_gmt:        db "post_date_gmt", 0
s_f_get_the_time:       db "get_the_time", 0
s_comment_date:         db "comment_date", 0
s_comment_date_gmt:     db "comment_date_gmt", 0
s_time_format:          db "time_format", 0
s_f_get_comment_time:   db "get_comment_time", 0
s_cdata_close:          db "]]>", 0
s_cdata_esc:            db "]]&gt;", 0
s_blog_charset:         db "blog_charset", 0
s_localhost:            db "localhost", 0
s_etc_hosts:            db "/etc/hosts", 0

section .text

; ============================================================================
; Intra-A6 Helpers
; ============================================================================

; Str* a6_arr_get_str(PhpArray *arr, const char *key_cstr)
; Returns Str* value or str_empty() if missing/NULL.
global a6_arr_get_str
a6_arr_get_str:
    sub rsp, 8
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .empty
    add rsp, 8
    ret
.empty:
    call str_empty
    add rsp, 8
    ret

; int64_t a6_arr_get_int(PhpArray *arr, const char *key_cstr)
global a6_arr_get_int
a6_arr_get_int:
    sub rsp, 8
    test rdi, rdi
    jz .zero
    call arr_get_cstr
    test rax, rax
    jz .zero
    mov rdi, rax
    call zval_to_int
    add rsp, 8
    ret
.zero:
    xor eax, eax
    add rsp, 8
    ret

; Str* a6_get_settings_cstr(const char *key)
global a6_get_settings_cstr
a6_get_settings_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .ok
    call str_empty
.ok:
    add rsp, 8
    ret

; Str* a6_get_option_cstr(const char *key)
global a6_get_option_cstr
a6_get_option_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call get_option
    test rax, rax
    jnz .ok
    call str_empty
.ok:
    add rsp, 8
    ret

; void a6_bloginfo_cstr(const char *key)
global a6_bloginfo_cstr
a6_bloginfo_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    add rsp, 8
    ret

; void a6_bloginfo_rss_cstr(const char *key)
global a6_bloginfo_rss_cstr
a6_bloginfo_rss_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call bloginfo_rss
    add rsp, 8
    ret

; Str* a6_get_bloginfo_cstr(const char *key)
global a6_get_bloginfo_cstr
a6_get_bloginfo_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call get_bloginfo
    test rax, rax
    jnz .ok
    call str_empty
.ok:
    add rsp, 8
    ret

; Str* a6_translate_cstr(const char *text)
global a6_translate_cstr
a6_translate_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    add rsp, 8
    ret

; void a6_echo_translate_cstr(const char *text)
global a6_echo_translate_cstr
a6_echo_translate_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    add rsp, 8
    ret

; Str* a6_apply_filter_str(const char *tag_cstr, Str *val)
global a6_apply_filter_str
a6_apply_filter_str:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; tag cstr
    mov r12, rsi                ; val Str*
    test r12, r12
    jnz .have_v
    call str_empty
    mov r12, rax
.have_v:
    mov rdi, rbx
    call str_from_cstr
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    test rax, rax
    jz .fallback
    mov rdi, rax
    call zval_to_str
    jmp .done
.fallback:
    mov rax, r12
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; void a6_do_action_0(const char *tag_cstr)
global a6_do_action_0
a6_do_action_0:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action
    add rsp, 8
    ret

; void a6_do_action_1_str(const char *tag_cstr, Str *arg)
global a6_do_action_1_str
a6_do_action_1_str:
    push rbx
    sub rsp, 16                 ; [rsp] = ZVal* args[1]
    mov rbx, rdi
    mov rdi, rsi
    test rdi, rdi
    jnz .mkz
    call str_empty
    mov rdi, rax
.mkz:
    call zval_str
    mov [rsp], rax
    mov rdi, rbx
    call str_from_cstr
    mov rdi, rax
    mov rsi, rsp
    mov rdx, 1
    call do_action
    add rsp, 16
    pop rbx
    ret

; void a6_do_action_1_int(const char *tag_cstr, int64_t arg)
global a6_do_action_1_int
a6_do_action_1_int:
    push rbx
    sub rsp, 16
    mov rbx, rdi
    mov rdi, rsi
    call zval_int
    mov [rsp], rax
    mov rdi, rbx
    call str_from_cstr
    mov rdi, rax
    mov rsi, rsp
    mov rdx, 1
    call do_action
    add rsp, 16
    pop rbx
    ret

; Str* a6_escape_cdata(Str *s)
; Replaces "]]>" with "]]&gt;" (PATCHED wp-rss2.php & wp-commentsrss2.php)
global a6_escape_cdata
a6_escape_cdata:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jnz .ok
    call str_empty
    jmp .done
.ok:
    lea rdi, [s_cdata_close]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_cdata_esc]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    call str_replace
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; void a6_send_xml_header(const char *prefix_cstr)
; Sends header(prefix . get_settings('blog_charset'), true)
global a6_send_xml_header
a6_send_xml_header:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_cstr
    lea rdi, [s_blog_charset]
    call a6_get_settings_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:871 (start_wp)
; void a6_start_wp(void)
; ============================================================================
global a6_start_wp
a6_start_wp:
    sub rsp, 8
    lea rdi, [g_wp_query]
    call wp_query_next_post
    mov rdi, [g_post]
    call setup_postdata
    add rsp, 8
    ret

; ============================================================================
; source: wp-includes/template-functions-general.php:613 (get_post_time)
; Str* a6_get_post_time(Str *d, int64_t gmt)
; ============================================================================
global a6_get_post_time
a6_get_post_time:
    push rbx
    push r12
    push r13
    sub rsp, 32                 ; [rsp] = extra[2] (16B) + pad
    mov rbx, rdi                ; d
    mov r12, rsi                ; gmt
    mov rdi, [g_post]
    test r12, r12
    jnz .use_gmt
    lea rsi, [s_post_date]
    jmp .get_dt
.use_gmt:
    lea rsi, [s_post_date_gmt]
.get_dt:
    call a6_arr_get_str
    mov rdi, rbx
    mov rsi, rax
    mov rdx, 1                  ; translate=true (default)
    call mysql2date
    mov r13, rax

    ; apply_filters('get_the_time', $time, $d, $gmt)
    mov rdi, rbx
    call zval_str
    mov [rsp], rax
    mov rdi, r12
    call zval_bool
    mov [rsp + 8], rax

    lea rdi, [s_f_get_the_time]
    call str_from_cstr
    mov rbx, rax
    mov rdi, r13
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    mov rdx, rsp
    mov rcx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/comment-functions.php:298 (get_comment_time)
; Str* a6_get_comment_time(Str *d, int64_t gmt)
; ============================================================================
global a6_get_comment_time
a6_get_comment_time:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; d
    mov r12, rsi                ; gmt
    mov rdi, [g_comment]
    test r12, r12
    jnz .use_gmt
    lea rsi, [s_comment_date]
    jmp .get_dt
.use_gmt:
    lea rsi, [s_comment_date_gmt]
.get_dt:
    call a6_arr_get_str
    mov r12, rax                ; comment_date

    test rbx, rbx
    jz .def_fmt
    cmp qword [rbx + STR_LEN], 0
    jne .have_fmt
.def_fmt:
    lea rdi, [s_time_format]
    call a6_get_settings_cstr
    mov rbx, rax
.have_fmt:
    mov rdi, rbx
    mov rsi, r12
    mov rdx, 1
    call mysql2date
    lea rdi, [s_f_get_comment_time]
    mov rsi, rax
    call a6_apply_filter_str

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/feed-functions.php:57
; void permalink_single_rss(Str *file_or_null)
; ============================================================================
global permalink_single_rss
permalink_single_rss:
    sub rsp, 8
    xor edi, edi
    call get_permalink
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; source: wp-includes/feed-functions.php:81
; Str* comments_rss(Str *commentsrssfilename_or_null)
; ============================================================================
global comments_rss
comments_rss:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi                ; filename (may be NULL)

    lea rdi, [s_permalink_struct]
    call a6_get_settings_cstr
    cmp qword [rax + STR_LEN], 0
    je .no_perma

    ; '' != get_settings('permalink_structure')
    ; $url = trailingslashit( get_permalink() ) . 'feed/';
    xor edi, edi
    call get_permalink
    mov rdi, rax
    call trailingslashit
    mov r12, rax
    lea rdi, [s_feed_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    jmp .filter

.no_perma:
    ; $url = get_settings('home') . "/$commentsrssfilename?feed=rss2&amp;p=$id";
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call a6_get_settings_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    test rbx, rbx
    jz .skip_fn
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
.skip_fn:
    mov rdi, rsp
    lea rsi, [s_q_feed_rss2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str

.filter:
    lea rdi, [s_f_post_comm_feed]
    mov rsi, rax
    call a6_apply_filter_str

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/feed-functions.php:139
; void rss_enclosure(void)
; ============================================================================
global rss_enclosure
rss_enclosure:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    ; if (!empty($post->post_password) && ($_COOKIE['wp-postpass_'.COOKIEHASH] != $post->post_password)) return;
    mov rdi, [g_post]
    test rdi, rdi
    jz .check_custom
    lea rsi, [s_post_password]
    call a6_arr_get_str
    mov r12, rax                ; post_password
    cmp qword [r12 + STR_LEN], 0
    je .check_custom

    ; Build cookie key "wp-postpass_" . COOKIEHASH
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_wp_postpass_pfx]
    call buf_append_cstr
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .no_ch
    mov rdi, rsp
    call buf_append_str
.no_ch:
    mov rdi, rsp
    call buf_to_str
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .done                    ; cookie missing != non-empty password
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .done
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r12
    call str_eq
    test eax, eax
    jz .done

.check_custom:
    ; $custom_fields = get_post_custom();
    xor edi, edi
    call get_post_custom
    test rax, rax
    jz .done
    mov rbx, [rax + ARR_HEAD]   ; iterate custom_fields entries

.outer_loop:
    test rbx, rbx
    jz .done
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    jne .outer_next
    mov r12, [rbx + ENTRY_KEY_STR]
    test r12, r12
    jz .outer_next
    lea rdi, [s_enclosure]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .outer_next

    ; $val = entry->val; if (is_array($val))
    mov r13, [rbx + ENTRY_VAL]
    test r13, r13
    jz .outer_next
    cmp qword [r13 + ZVAL_TYPE], Z_ARRAY
    jne .outer_next
    mov r13, [r13 + ZVAL_VAL]
    test r13, r13
    jz .outer_next
    mov r14, [r13 + ARR_HEAD]

.inner_loop:
    test r14, r14
    jz .outer_next
    mov rdi, [r14 + ENTRY_VAL]
    test rdi, rdi
    jz .inner_next
    call zval_to_str
    mov r15, rax                ; $enc Str*

    ; $enclosure = split("\n", $enc) -> str_explode("\n", $enc, 0)
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    xor edx, edx
    call str_explode
    mov r15, rax                ; PhpArray* $enclosure

    ; Build: "<enclosure url='".trim(htmlspecialchars($enclosure[0]))."' length='".trim($enclosure[1])."' type='".trim($enclosure[2])."'/>\n"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_enc_open]
    call buf_append_cstr

    ; [0]: trim(htmlspecialchars($enclosure[0]))
    mov rdi, r15
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .e0_done
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.e0_done:
    mov rdi, rsp
    lea rsi, [s_enc_len]
    call buf_append_cstr

    ; [1]: trim($enclosure[1])
    mov rdi, r15
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .e1_done
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.e1_done:
    mov rdi, rsp
    lea rsi, [s_enc_type]
    call buf_append_cstr

    ; [2]: trim($enclosure[2])
    mov rdi, r15
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .e2_done
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.e2_done:
    mov rdi, rsp
    lea rsi, [s_enc_close]
    call buf_append_cstr

    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

.inner_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .inner_loop

.outer_next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .outer_loop

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Network Helpers for IXR_Client & POP3
; ============================================================================

; Internal: _parse_ipv4_cstr(const uint8_t *ptr, uint64_t len) -> uint32_t net-order (0 on fail)
_parse_ipv4:
    xor r8d, r8d                ; result (4 bytes)
    xor r9d, r9d                ; octet count (0..3)
    xor r10d, r10d              ; pos
.oct:
    cmp r10, rsi
    jae .fail
    xor eax, eax                ; cur val
    xor ecx, ecx                ; digits
.dig:
    cmp r10, rsi
    jae .end_oct
    movzx edx, byte [rdi + r10]
    cmp dl, '.'
    je .end_oct
    sub edx, '0'
    cmp edx, 9
    ja .fail
    imul eax, eax, 10
    add eax, edx
    cmp eax, 255
    ja .fail
    inc ecx
    inc r10
    jmp .dig
.end_oct:
    test ecx, ecx
    jz .fail
    ; Store octet in byte r9 (network order: octet0 is lowest byte in uint32_t)
    mov ecx, r9d
    shl ecx, 3
    shl eax, cl
    or r8d, eax
    inc r9d
    cmp r9d, 4
    je .check_end
    cmp r10, rsi
    jae .fail
    cmp byte [rdi + r10], '.'
    jne .fail
    inc r10
    jmp .oct
.check_end:
    cmp r10, rsi
    jne .fail
    mov eax, r8d
    ret
.fail:
    xor eax, eax
    ret

; uint32_t a6_resolve_ipv4(Str *host) -> network-order IPv4 or 0 on error
global a6_resolve_ipv4
a6_resolve_ipv4:
    push rbx
    push r12
    push r13
    push r14
    push r15
    test rdi, rdi
    jz .fail
    mov rbx, rdi

    ; 1. Try dotted-quad IPv4 directly
    mov rdi, [rbx + STR_PTR]
    mov rsi, [rbx + STR_LEN]
    call _parse_ipv4
    test eax, eax
    jnz .ret

    ; 2. Check "localhost"
    lea rdi, [s_localhost]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_ieq
    test eax, eax
    jz .hosts
    mov eax, 0x0100007F         ; 127.0.0.1 in network byte order
    jmp .ret

.hosts:
    ; 3. Scan /etc/hosts for matching hostname
    lea rdi, [s_etc_hosts]
    call sys_read_file_all
    test rax, rax
    jz .fail
    mov r12, [rax + STR_PTR]
    mov r13, [rax + STR_LEN]
    xor r14d, r14d              ; pos

.line_loop:
    cmp r14, r13
    jae .fail
    ; Find end of line
    mov r15, r14
.eol:
    cmp r15, r13
    jae .got_line
    cmp byte [r12 + r15], 10
    je .got_line
    inc r15
    jmp .eol
.got_line:
    ; Skip leading whitespace
    mov r8, r14
.lws:
    cmp r8, r15
    jae .next_line
    mov al, [r12 + r8]
    cmp al, ' '
    je .lws_i
    cmp al, 9
    je .lws_i
    cmp al, '#'
    je .next_line
    jmp .ip_tok
.lws_i:
    inc r8
    jmp .lws
.ip_tok:
    mov r9, r8
.ip_scan:
    cmp r9, r15
    jae .next_line
    mov al, [r12 + r9]
    cmp al, ' '
    je .ip_end
    cmp al, 9
    je .ip_end
    inc r9
    jmp .ip_scan
.ip_end:
    push r9
    lea rdi, [r12 + r8]
    mov rsi, r9
    sub rsi, r8
    call _parse_ipv4
    pop r9
    test eax, eax
    jz .next_line
    push rax                    ; save parsed ipv4
    ; Check host tokens on rest of line
.h_tok:
    cmp r9, r15
    jae .h_none
    mov al, [r12 + r9]
    cmp al, ' '
    je .h_ws
    cmp al, 9
    je .h_ws
    cmp al, 13
    je .h_ws
    cmp al, '#'
    je .h_none
    mov r8, r9
.h_end:
    cmp r9, r15
    jae .h_cmp
    mov al, [r12 + r9]
    cmp al, ' '
    je .h_cmp
    cmp al, 9
    je .h_cmp
    cmp al, 13
    je .h_cmp
    cmp al, '#'
    je .h_cmp
    inc r9
    jmp .h_end
.h_cmp:
    push r9
    lea rdi, [r12 + r8]
    mov rsi, r9
    sub rsi, r8
    call str_new
    mov rdi, rax
    mov rsi, rbx
    call str_ieq
    pop r9
    test eax, eax
    jnz .h_matched
    jmp .h_tok
.h_ws:
    inc r9
    jmp .h_tok
.h_matched:
    pop rax
    jmp .ret
.h_none:
    pop rax
.next_line:
    lea r14, [r15 + 1]
    jmp .line_loop

.fail:
    xor eax, eax
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Str* a6_sock_read_line(int64_t fd, int64_t max_len)
; Reads up to max_len-1 bytes stopping after '\n'. Returns NULL on EOF/error (0 bytes read).
global a6_sock_read_line
a6_sock_read_line:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; [rsp]=buf(32B), [rsp+32]=ch(1B)
    mov rbx, rdi                ; fd
    mov r12, rsi                ; max_len
    cmp r12, 2
    jae .ok_max
    mov r12, 512
.ok_max:
    dec r12                     ; max bytes = max_len - 1 (PHP fgets semantics)
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    xor r13d, r13d              ; count = 0

.loop:
    cmp r13, r12
    jae .finish
    mov rdi, rbx
    lea rsi, [rsp + 32]
    mov rdx, 1
    call sys_read
    cmp rax, -4                 ; EINTR
    je .loop
    cmp rax, 1
    jne .finish
    movzx esi, byte [rsp + 32]
    push rsi
    mov rdi, rsp
    add rdi, 8                  ; buf ptr
    call buf_append_byte
    pop rsi
    inc r13
    cmp sil, 10                 ; '\n'
    je .finish
    jmp .loop

.finish:
    test r13, r13
    jz .eof
    mov rdi, rsp
    call buf_to_str
    jmp .ret
.eof:
    xor eax, eax
.ret:
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret
