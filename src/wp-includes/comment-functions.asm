; ============================================================================
; src/wp-includes/comment-functions.asm — WPASM 1.5.2 (Patched) Comments,
; Trackbacks, Pingbacks & Comment Template Tags
; Ported from reference/wp-patched/wp-includes/comment-functions.php
;         and reference/wp-patched/wp-includes/feed-functions.php (comment RSS)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_COMMENTS
%include "wp_api.inc"

section .rodata

; Default parameter strings
s_def_comments_file:    db "/comments.php", 0
s_def_zero:             db "No Comments", 0
s_def_one:              db "1 Comment", 0
s_def_more:             db "% Comments", 0
s_def_none:             db "Comments Off", 0
s_def_comment:          db "Comment", 0
s_def_trackback:        db "Trackback", 0
s_def_pingback:         db "Pingback", 0
s_def_comments_rss:     db "Comments RSS", 0
s_anonymous:            db "Anonymous", 0
s_classic:              db "classic", 0
s_popup:                db "popup", 0
s_open:                 db "open", 0
s_closed:               db "closed", 0
s_percent:              db "%", 0
s_space:                db " ", 0
s_nl:                   db 10, 0
s_dotdotdot:            db "...", 0
s_slash:                db "/", 0
s_at:                   db "@", 0
s_http_scheme:          db "http://", 0
s_https_scheme:         db "https", 0
s_http_word:            db "http", 0
s_http_colon:           db "http:", 0
s_semi_slashes:         db ";//", 0
s_colon_slashes:        db "://", 0
s_localhost:            db "localhost", 0
s_etc_hosts:            db "/etc/hosts", 0
s_w3c_validator:        db "W3C_Validator", 0
s_ddash:                db "--", 0
s_ddash_ent:            db "&#x2d;&#x2d;", 0

; Array/object property keys
k_ID:                   db "ID", 0
k_comment_ID:           db "comment_ID", 0
k_comment_post_ID:      db "comment_post_ID", 0
k_comment_author:       db "comment_author", 0
k_comment_author_email: db "comment_author_email", 0
k_comment_author_url:   db "comment_author_url", 0
k_comment_author_IP:    db "comment_author_IP", 0
k_comment_content:      db "comment_content", 0
k_comment_date:         db "comment_date", 0
k_comment_date_gmt:     db "comment_date_gmt", 0
k_comment_type:         db "comment_type", 0
k_comment_status:       db "comment_status", 0
k_ping_status:          db "ping_status", 0
k_post_password:        db "post_password", 0
k_HTTP_USER_AGENT:      db "HTTP_USER_AGENT", 0
k_scheme:               db "scheme", 0
k_host:                 db "host", 0
k_port:                 db "port", 0
k_user:                 db "user", 0
k_pass:                 db "pass", 0
k_path:                 db "path", 0
k_query:                db "query", 0

; Option names
opt_home:               db "home", 0
opt_siteurl:            db "siteurl", 0
opt_date_format:        db "date_format", 0
opt_time_format:        db "time_format", 0
opt_permalink_struct:   db "permalink_structure", 0
opt_comment_mod:        db "comment_moderation", 0
opt_comment_max_links:  db "comment_max_links", 0
opt_moderation_keys:    db "moderation_keys", 0
opt_comment_whitelist:  db "comment_whitelist", 0
opt_gmt_offset:         db "gmt_offset", 0
s_mysql_type:           db "mysql", 0

; Cookie prefixes
pfx_c_author:           db "comment_author_", 0
pfx_c_email:            db "comment_author_email_", 0
pfx_c_url:              db "comment_author_url_", 0
pfx_postpass:           db "wp-postpass_", 0

; Filter tag names
flt_comments_template:          db "comments_template", 0
flt_get_comments_number:        db "get_comments_number", 0
flt_comments_number:            db "comments_number", 0
flt_get_comment_ID:             db "get_comment_ID", 0
flt_get_comment_author:         db "get_comment_author", 0
flt_comment_author:             db "comment_author", 0
flt_get_comment_author_email:   db "get_comment_author_email", 0
flt_author_email:               db "author_email", 0
flt_comment_email:              db "comment_email", 0
flt_get_comment_author_link:    db "get_comment_author_link", 0
flt_get_comment_type:           db "get_comment_type", 0
flt_get_comment_author_url:     db "get_comment_author_url", 0
flt_comment_url:                db "comment_url", 0
flt_get_comment_author_url_lnk: db "get_comment_author_url_link", 0
flt_get_comment_author_IP:      db "get_comment_author_IP", 0
flt_get_comment_text:           db "get_comment_text", 0
flt_comment_text:               db "comment_text", 0
flt_get_comment_excerpt:        db "get_comment_excerpt", 0
flt_comment_excerpt:            db "comment_excerpt", 0
flt_get_comment_date:           db "get_comment_date", 0
flt_get_comment_time:           db "get_comment_time", 0
flt_comment_author_rss:         db "comment_author_rss", 0
flt_comment_text_rss:           db "comment_text_rss", 0
flt_post_comments_feed_link:    db "post_comments_feed_link", 0

; HTML / URL / SQL fragments
s_hash_comments:        db "#comments", 0
s_hash_comment_dash:    db "#comment-", 0
s_popup_js_1:           db "<script type='text/javascript'>", 10, "function wpopen (macagna) {", 10, "    window.open(macagna, '_blank', 'width=", 0
s_popup_js_2:           db ",height=", 0
s_popup_js_3:           db ",scrollbars=yes,status=yes');", 10, "}", 10, "</script>", 10, 0
s_enter_pass_comments:  db "Enter your password to view comments", 0
s_a_href_dq:            db '<a href="', 0
s_q_comments_popup:     db "?comments_popup=", 0
s_onclick_wpopen:       db '" onclick="wpopen(this.href); return false"', 0
s_class_dq:             db ' class="', 0
s_a_close:              db "</a>", 0
s_a_href_sq:            db "<a href='", 0
s_rel_ext_nofollow:     db "' rel='external nofollow'>", 0
s_rel_ext:              db "' rel='external'>", 0
s_a_mailto_sq:          db "<a href='mailto:", 0
s_sq_gt:                db "'>", 0
s_tb_php_p:             db "/wp-trackback.php?p=", 0
s_trackback_sl:         db "trackback/", 0
s_feed_sl:              db "feed/", 0
s_q_feed_rss2_p:        db "?feed=rss2&amp;p=", 0
s_type_comment:         db "comment", 0
s_ck_ccount_cache:      db "__ccount_cache", 0
s_type_trackback:       db "trackback", 0
s_type_pingback:        db "pingback", 0
s_gmt:                  db "gmt", 0
s_blog:                 db "blog", 0
s_server:               db "server", 0
s_st_deleted:           db "deleted", 0
s_st_approved:          db "approved", 0
s_st_unapproved:        db "unapproved", 0
s_st_spam:              db "spam", 0
s_1:                    db "1", 0
s_0:                    db "0", 0
s_spam:                 db "spam", 0

; Trackback RDF fragments (exact whitespace matching comment-functions.php:331-342)
s_rdf_1:                db '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#" ', 10
                        db 9, '    xmlns:dc="http://purl.org/dc/elements/1.1/"', 10
                        db 9, '    xmlns:trackback="http://madskills.com/public/xml/rss/module/trackback/">', 10
                        db 9, 9, '<rdf:Description rdf:about="', 0
s_rdf_2:                db '"', 10, '    dc:identifier="', 0
s_rdf_3:                db '"', 10, '    dc:title="', 0
s_rdf_4:                db '"', 10, '    trackback:ping="', 0
s_rdf_5:                db '" />', 10, '</rdf:RDF>', 0

; SQL fragments
sql_sel_all_from:       db "SELECT * FROM ", 0
sql_where_cpid:         db " WHERE comment_post_ID = '", 0
sql_and_appr_ord:       db "' AND comment_approved = '1' ORDER BY comment_date", 0
sql_and_or_auth_1:      db "' AND ( comment_approved = '1' OR ( comment_author = '", 0
sql_and_or_auth_2:      db "' AND comment_author_email = '", 0
sql_and_or_auth_3:      db "' AND comment_approved = '0' ) ) ORDER BY comment_date", 0
sql_cnt_star:           db "SELECT COUNT(*) FROM ", 0
sql_cnt_cid:            db "SELECT COUNT(comment_ID) FROM ", 0
sql_where_cpid_raw:     db " WHERE comment_post_ID = ", 0
sql_and_appr_1:         db "' AND comment_approved = '1'", 0
sql_and_appr_1_semi:    db " AND comment_approved = '1';", 0
sql_sel_link_1:         db "SELECT link_id FROM ", 0
sql_sel_link_2:         db " WHERE link_url LIKE ('%", 0
sql_sel_link_3:         db "%') LIMIT 1", 0
sql_sel_ok_1:           db "SELECT comment_approved FROM ", 0
sql_sel_ok_2:           db " WHERE comment_author = '", 0
sql_sel_ok_3:           db "' AND comment_author_email = '", 0
sql_sel_ok_4:           db "' and comment_approved = '1' LIMIT 1", 0
sql_sel_status_2:       db " WHERE comment_ID='", 0
sql_limit_1:            db "' LIMIT 1", 0
sql_lcm_gmt_1:          db "SELECT comment_date_gmt FROM ", 0
sql_lcm_blog_1:         db "SELECT comment_date FROM ", 0
sql_lcm_srv_1:          db "SELECT DATE_ADD(comment_date_gmt, INTERVAL '0' SECOND) FROM ", 0
sql_lcm_where:          db " WHERE comment_date_gmt <= '", 0
sql_lcm_ord:            db "' ORDER BY comment_date_gmt DESC LIMIT 1", 0

; Regex patterns
re_clean_proto:         db "/^(https?|ftps?|mailto|news|irc|gopher|nntp|feed|telnet):\/\//i", 0
re_clean_amp:           db "/&([^#])(?![a-z]{2,8};)/", 0
re_clean_amp_rep:       db "&#038;$1", 0
re_local_tld:           db "/\.(local|localhost|internal)$/", 0
re_ping_urls:           db "{\b http : [\w/#~:.?+=&%@!\-.:?\-] +? (?= [.:?\-] * [^\w/#~:.?+=&%@!\-.:?\-] | $)}x", 0
re_x_pingback:          db "#x-pingback: (.+)#is", 0
re_content_type:        db "#content-type: (.+)#is", 0
re_media_ct:            db "#(image|audio|video|model)/#is", 0

; Pingback discovery & XML-RPC strings
s_pb_rel_dq:            db 'rel="pingback"', 0
s_pb_rel_sq:            db "rel='pingback'", 0
s_pb_x_hdr:             db "x-pingback: ", 0
s_pb_ct_hdr:            db "content-type: ", 0
s_pb_href_eq:           db "href=", 0
s_http_get_1:           db "GET ", 0
s_http_get_2:           db " HTTP/1.1", 13, 10, "Host: ", 0
s_http_get_3:           db 13, 10, "User-Agent: WPASM/", 0
s_http_get_4:           db " PHP/4.4.4", 13, 10, "Connection: close", 13, 10, 13, 10, 0
s_http_post_1:          db "POST ", 0
s_http_post_2:          db " HTTP/1.0", 13, 10, "Host: ", 0
s_http_post_3:          db 13, 10, "Content-Type: text/xml", 13, 10
                        db "User-Agent: The Incutio XML-RPC PHP Library -- WPASM/", 0
s_http_post_4:          db 13, 10, "Content-Length: ", 0
s_crlf_crlf:            db 13, 10, 13, 10, 0
s_ixr_pb_1:             db '<?xml version="1.0"?>', 10
                        db "<methodCall>", 10
                        db "<methodName>pingback.ping</methodName>", 10
                        db "<params>", 10
                        db "<param><value><string>", 0
s_ixr_pb_2:             db "</string></value></param>", 10
                        db "<param><value><string>", 0
s_ixr_pb_3:             db "</string></value></param>", 10
                        db "</params></methodCall>", 0
s_http_200:             db " 200 ", 0
s_xml_fault:            db "<fault>", 0

; ----------------------------------------------------------------------------
; Per-request guarded module state (invalidated whenever g_timestart changes)
; ----------------------------------------------------------------------------
section .bss
align 8
s_req_tag_sec:          resq 1
s_req_tag_usec:         resq 1
s_wpcommentsjavascript: resq 1
s_wpcommentspopupfile:  resq 1
s_comment_count_cache:  resq 1
s_lastcm_cache:         resq 1

section .text

; ----------------------------------------------------------------------------
; Internal helper: _cf_ensure_req_state(void)
; Resets module-local per-request state whenever a new request starts.
; ----------------------------------------------------------------------------
_cf_ensure_req_state:
    mov rax, [g_timestart_sec]
    mov rdx, [g_timestart_usec]
    cmp rax, [s_req_tag_sec]
    jne .reset
    cmp rdx, [s_req_tag_usec]
    jne .reset
    ret
.reset:
    mov [s_req_tag_sec], rax
    mov [s_req_tag_usec], rdx
    mov qword [s_wpcommentsjavascript], 0
    mov qword [s_wpcommentspopupfile], 0
    mov qword [s_comment_count_cache], 0
    mov qword [s_lastcm_cache], 0
    ret

; ----------------------------------------------------------------------------
; Internal helper: _cf_apply_str_filter(const char *tag_cstr, Str *val) -> Str*
; Wraps Str* in ZVal, calls apply_filters(tag, zval, 0, 0), returns Str*.
; ----------------------------------------------------------------------------
_cf_apply_str_filter:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi                ; val Str*
    test r12, r12
    jnz .have_val
    call str_empty
    mov r12, rax
.have_val:
    call str_from_cstr
    mov rbx, rax                ; tag Str*
    mov rdi, r12
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _cf_get_field_str(PhpArray *obj, const char *key_cstr) -> Str*
; Returns obj[key] as Str*, or str_empty() if obj or key is NULL.
; ----------------------------------------------------------------------------
_cf_get_field_str:
    sub rsp, 8
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    ret
.empty:
    call str_empty
    add rsp, 8
    ret

; ----------------------------------------------------------------------------
; Internal helper: _cf_get_setting_str(const char *opt_cstr) -> Str*
; ----------------------------------------------------------------------------
_cf_get_setting_str:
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

; ----------------------------------------------------------------------------
; Internal helper: _cf_cookie_val(const char *pfx_cstr) -> Str*
; Returns $_COOKIE[pfx . COOKIEHASH] or str_empty().
; ----------------------------------------------------------------------------
_cf_cookie_val:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    cmp qword [g_COOKIE], 0
    je .empty
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_cstr
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .no_hash
    mov rdi, rsp
    call buf_append_str
.no_hash:
    mov rdi, rsp
    call buf_to_str
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    jmp .done
.empty:
    call str_empty
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _cf_parse_ipv4(const uint8_t *ptr, uint64_t len, uint32_t *out_ip) -> 1/0
; Parses strict dotted-quad a.b.c.d (0..255), stores network byte order into *out_ip.
; ----------------------------------------------------------------------------
_cf_parse_ipv4:
    push rbx
    push r12
    push r13
    xor r8d, r8d                ; index
    xor r9d, r9d                ; octet index (0..3)
    xor r10d, r10d              ; packed IP (network order: a | b<<8 | c<<16 | d<<24)
.oct_loop:
    cmp r8, rsi
    jae .fail
    xor eax, eax                ; cur octet value
    xor ecx, ecx                ; digit count
.dig_loop:
    cmp r8, rsi
    jae .dig_end
    movzx r11d, byte [rdi + r8]
    cmp r11b, '0'
    jb .dig_end
    cmp r11b, '9'
    ja .dig_end
    imul eax, eax, 10
    sub r11d, '0'
    add eax, r11d
    inc ecx
    inc r8
    cmp ecx, 3
    ja .fail
    jmp .dig_loop
.dig_end:
    test ecx, ecx
    jz .fail
    cmp eax, 255
    ja .fail
    ; Pack byte into r10d at shift (r9 * 8)
    mov ecx, r9d
    shl ecx, 3
    shl eax, cl
    or r10d, eax
    inc r9d
    cmp r9d, 4
    je .check_end
    cmp r8, rsi
    jae .fail
    cmp byte [rdi + r8], '.'
    jne .fail
    inc r8
    jmp .oct_loop
.check_end:
    cmp r8, rsi
    jne .fail
    test rdx, rdx
    jz .ok
    mov [rdx], r10d
.ok:
    mov eax, 1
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
; Internal helper: _cf_resolve_etc_hosts(Str *host, uint32_t *out_ip) -> 1/0
; Looks up host in /etc/hosts (case-insensitive) and parses its IPv4 address.
; ----------------------------------------------------------------------------
_cf_resolve_etc_hosts:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [0]=out_ip
    mov r12, rdi                ; host Str*
    mov [rsp + 0], rsi          ; out_ip

    lea rdi, [s_etc_hosts]
    call sys_read_file_all
    test rax, rax
    jz .fail
    mov r13, [rax + STR_PTR]
    mov r14, [rax + STR_LEN]
    xor ebx, ebx                ; cursor

.line_loop:
    cmp rbx, r14
    jae .fail
    ; Find end of line
    mov r15, rbx
.find_nl:
    cmp r15, r14
    jae .have_line
    cmp byte [r13 + r15], 10
    je .have_line
    inc r15
    jmp .find_nl
.have_line:
    ; Process line [rbx .. r15)
    mov r8, rbx
    ; Skip leading spaces/tabs
.skip_ws1:
    cmp r8, r15
    jae .next_line
    movzx eax, byte [r13 + r8]
    cmp al, ' '
    je .ws1_inc
    cmp al, 9
    je .ws1_inc
    cmp al, '#'
    je .next_line
    jmp .ip_start
.ws1_inc:
    inc r8
    jmp .skip_ws1
.ip_start:
    mov r9, r8
.ip_end:
    cmp r9, r15
    jae .next_line
    movzx eax, byte [r13 + r9]
    cmp al, ' '
    je .got_ip
    cmp al, 9
    je .got_ip
    cmp al, '#'
    je .next_line
    inc r9
    jmp .ip_end
.got_ip:
    ; Parse IP token [r8 .. r9)
    sub rsp, 16
    lea rdi, [r13 + r8]
    mov rsi, r9
    sub rsi, r8
    mov rdx, rsp
    call _cf_parse_ipv4
    mov r10d, [rsp]             ; parsed ip
    add rsp, 16
    test eax, eax
    jz .next_line

    ; Scan hostname tokens on the rest of this line [r9 .. r15)
    mov r8, r9
.tok_loop:
    cmp r8, r15
    jae .next_line
    movzx eax, byte [r13 + r8]
    cmp al, ' '
    je .tok_ws
    cmp al, 9
    je .tok_ws
    cmp al, 13
    je .next_line
    cmp al, '#'
    je .next_line
    mov r9, r8
.tok_end:
    cmp r9, r15
    jae .cmp_tok
    movzx eax, byte [r13 + r9]
    cmp al, ' '
    je .cmp_tok
    cmp al, 9
    je .cmp_tok
    cmp al, 13
    je .cmp_tok
    cmp al, '#'
    je .cmp_tok
    inc r9
    jmp .tok_end
.cmp_tok:
    ; Compare [r13+r8 .. r13+r9) with host (case-insensitive)
    mov rcx, r9
    sub rcx, r8
    cmp rcx, [r12 + STR_LEN]
    jne .tok_next
    push r8
    push r9
    push r10
    sub rsp, 8
    lea rdi, [r13 + r8]
    mov rsi, rcx
    call str_new
    mov rdi, rax
    mov rsi, r12
    call str_ieq
    add rsp, 8
    pop r10
    pop r9
    pop r8
    test eax, eax
    jnz .found
.tok_next:
    mov r8, r9
    jmp .tok_loop
.tok_ws:
    inc r8
    jmp .tok_loop

.next_line:
    lea rbx, [r15 + 1]
    jmp .line_loop

.found:
    mov rdi, [rsp + 0]
    test rdi, rdi
    jz .ret_ok
    mov [rdi], r10d
.ret_ok:
    mov eax, 1
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.fail:
    xor eax, eax
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _a4_validate_remote_url(Str *uri, uint32_t *out_ip_net) -> 1/0
; Exact SSRF protection matching reference/wp-patched/wp-includes/functions.php:1879
; ----------------------------------------------------------------------------
_a4_validate_remote_url:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [0]=out_ip, [8]=parsed_ip (4B)
    mov r12, rdi                ; uri
    mov [rsp + 0], rsi          ; out_ip

    test r12, r12
    jz .reject
    cmp qword [r12 + STR_LEN], 0
    je .reject

    ; Reject CR, LF, NUL anywhere in uri
    mov r8, [r12 + STR_PTR]
    mov r9, [r12 + STR_LEN]
    xor ecx, ecx
.chk_ctrl:
    cmp rcx, r9
    jae .ctrl_ok
    movzx eax, byte [r8 + rcx]
    cmp al, 13
    je .reject
    cmp al, 10
    je .reject
    test al, al
    jz .reject
    inc rcx
    jmp .chk_ctrl
.ctrl_ok:

    ; parse_url(uri)
    mov rdi, r12
    call parse_url
    mov r13, rax                ; parts PhpArray*
    test r13, r13
    jz .reject

    ; scheme must be http or https
    mov rdi, r13
    lea rsi, [k_scheme]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    je .reject
    mov rbx, rax
    lea rdi, [s_http_word]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_ieq
    test rax, rax
    jnz .scheme_ok
    lea rdi, [s_https_scheme]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_ieq
    test rax, rax
    jz .reject
.scheme_ok:

    ; Reject embedded user or pass
    mov rdi, r13
    lea rsi, [k_user]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    jne .reject
    mov rdi, r13
    lea rsi, [k_pass]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    jne .reject

    ; If port set, must be 80 or 443
    mov rdi, r13
    lea rsi, [k_port]
    call arr_get_cstr
    test rax, rax
    jz .port_ok
    mov rdi, rax
    call zval_to_int
    cmp rax, 80
    je .port_ok
    cmp rax, 443
    jne .reject
.port_ok:

    ; host = strtolower(trim(parts['host']))
    mov rdi, r13
    lea rsi, [k_host]
    call _cf_get_field_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call str_tolower
    mov r14, rax                ; host Str*
    cmp qword [r14 + STR_LEN], 0
    je .reject

    ; Reject 'localhost'
    lea rdi, [s_localhost]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .reject

    ; Reject ':' or leading '['
    mov r8, [r14 + STR_PTR]
    cmp byte [r8], '['
    je .reject
    mov r9, [r14 + STR_LEN]
    xor ecx, ecx
.chk_colon:
    cmp rcx, r9
    jae .no_colon
    cmp byte [r8 + rcx], ':'
    je .reject
    inc rcx
    jmp .chk_colon
.no_colon:

    ; Reject /\.(local|localhost|internal)$/
    lea rdi, [re_local_tld]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .reject

    ; Resolve host to IPv4 (try literal IPv4 first, then /etc/hosts)
    mov rdi, [r14 + STR_PTR]
    mov rsi, [r14 + STR_LEN]
    lea rdx, [rsp + 8]
    call _cf_parse_ipv4
    test eax, eax
    jnz .have_ip
    mov rdi, r14
    lea rsi, [rsp + 8]
    call _cf_resolve_etc_hosts
    test eax, eax
    jz .reject
.have_ip:
    ; Octets in network order: byte[rsp+8]=a, byte[rsp+9]=b, byte[rsp+10]=c, byte[rsp+11]=d
    movzx eax, byte [rsp + 8]   ; a
    movzx ebx, byte [rsp + 9]   ; b
    test eax, eax
    jz .reject                  ; 0.0.0.0/8
    cmp eax, 10
    je .reject                  ; 10.0.0.0/8
    cmp eax, 127
    je .reject                  ; 127.0.0.0/8
    cmp eax, 224
    jae .reject                 ; 224.0.0.0/4+
    cmp eax, 100
    jne .chk_169
    cmp ebx, 64
    jb .chk_169
    cmp ebx, 127
    jbe .reject                 ; 100.64.0.0/10
.chk_169:
    cmp eax, 169
    jne .chk_172
    cmp ebx, 254
    je .reject                  ; 169.254.0.0/16
.chk_172:
    cmp eax, 172
    jne .chk_192
    cmp ebx, 16
    jb .chk_192
    cmp ebx, 31
    jbe .reject                 ; 172.16.0.0/12
.chk_192:
    cmp eax, 192
    jne .allow
    cmp ebx, 168
    je .reject                  ; 192.168.0.0/16

.allow:
    mov rax, [rsp + 0]
    test rax, rax
    jz .ret_true
    mov edx, [rsp + 8]
    mov [rax], edx
.ret_true:
    mov eax, 1
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.reject:
    xor eax, eax
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; comments_template(Str *file_or_null) -> void
; source: wp-includes/comment-functions.php:5 (PATCHED)
; ============================================================================
global comments_template
comments_template:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE
    mov r12, rdi                ; file

    ; Default $file = '/comments.php'
    test r12, r12
    jz .def_file
    cmp qword [r12 + STR_LEN], 0
    jne .chk_cond
.def_file:
    lea rdi, [s_def_comments_file]
    call str_from_cstr
    mov r12, rax

.chk_cond:
    ; if ( is_single() || is_page() || $withcomments )
    xor edi, edi
    call is_single
    test rax, rax
    jnz .do_template
    xor edi, edi
    call is_page
    test rax, rax
    jnz .do_template
    cmp qword [g_withcomments], 0
    je .done

.do_template:
    ; Load commenter cookies: trim(stripslashes($_COOKIE[...]))
    lea rdi, [pfx_c_author]
    call _cf_cookie_val
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_comment_author], rax
    mov r13, rax

    lea rdi, [pfx_c_email]
    call _cf_cookie_val
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_comment_author_email], rax
    mov r14, rax

    lea rdi, [pfx_c_url]
    call _cf_cookie_val
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_comment_author_url], rax

    ; $post_id_sql = (int) $post->ID;
    mov rdi, [g_post]
    lea rsi, [k_ID]
    call _cf_get_field_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r15, rax                ; post_id_sql

    ; Build SQL query
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_where_cpid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_i64

    cmp qword [r13 + STR_LEN], 0
    jne .with_author
    mov rdi, rsp
    lea rsi, [sql_and_appr_ord]
    call buf_append_cstr
    jmp .run_query

.with_author:
    mov rdi, rsp
    lea rsi, [sql_and_or_auth_1]
    call buf_append_cstr
    mov rdi, r13
    call wpdb_escape
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_and_or_auth_2]
    call buf_append_cstr
    mov rdi, r14
    call wpdb_escape
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_and_or_auth_3]
    call buf_append_cstr

.run_query:
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov [g_comments], rax
    mov [g_wp_query + WPQ_COMMENTS], rax

    call get_currentuserinfo

    ; Apply 'comments_template' filter on TEMPLATEPATH . $file
    call get_template_directory
    mov rdi, rax
    mov rsi, r12
    call str_concat
    lea rdi, [flt_comments_template]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rbx, rax                ; filtered path

    ; Dispatch to compiled theme comments template
    call get_template
    mov r13, rax                ; template name ("default" or "classic")
    lea rdi, [s_popup]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_istr
    mov r14, rax                ; non-zero if popup template

    lea rdi, [s_classic]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_ieq
    test rax, rax
    jnz .dispatch_classic

    test r14, r14
    jnz .call_def_popup
    call theme_default_comments
    jmp .done
.call_def_popup:
    call theme_default_comments_popup
    jmp .done

.dispatch_classic:
    test r14, r14
    jnz .call_cls_popup
    call theme_classic_comments
    jmp .done
.call_cls_popup:
    call theme_classic_comments_popup

.done:
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; clean_url(Str *url) -> Str*
; source: wp-includes/comment-functions.php:34 (PATCHED: strict protocol whitelist)
; ============================================================================
global clean_url
clean_url:
    test rdi, rdi
    jz str_empty
    cmp qword [rdi + STR_LEN], 0
    je str_empty

    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]

    ; 1. preg_replace('|[^a-z0-9-~+_.?#=&;,/:]|i', '', $url)
    mov rdi, rsp
    lea rsi, [r13 + 16]
    call buf_init
    xor ebx, ebx
.filt_loop:
    cmp rbx, r13
    jae .filt_done
    movzx eax, byte [r12 + rbx]
    ; a-z
    cmp al, 'a'
    jb .chk_AZ
    cmp al, 'z'
    jbe .keep_ch
.chk_AZ:
    cmp al, 'A'
    jb .chk_09
    cmp al, 'Z'
    jbe .keep_ch
.chk_09:
    cmp al, '0'
    jb .chk_punct
    cmp al, '9'
    jbe .keep_ch
.chk_punct:
    cmp al, '-'
    je .keep_ch
    cmp al, '~'
    je .keep_ch
    cmp al, '+'
    je .keep_ch
    cmp al, '_'
    je .keep_ch
    cmp al, '.'
    je .keep_ch
    cmp al, '?'
    je .keep_ch
    cmp al, '#'
    je .keep_ch
    cmp al, '='
    je .keep_ch
    cmp al, '&'
    je .keep_ch
    cmp al, ';'
    je .keep_ch
    cmp al, ','
    je .keep_ch
    cmp al, '/'
    je .keep_ch
    cmp al, ':'
    jne .next_ch
.keep_ch:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
.next_ch:
    inc rbx
    jmp .filt_loop

.filt_done:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax                ; filtered url

    ; 2. str_replace(';//', '://', $url)
    lea rdi, [s_semi_slashes]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_colon_slashes]
    call str_from_cstr
    mov r13, rax                ; "://"
    mov rdi, r12
    mov rsi, r13
    mov rdx, rbx
    call str_replace
    mov rbx, rax

    ; 3. If strstr($url, '://'): require whitelisted scheme, else prepend 'http://'
    mov rdi, rbx
    mov rsi, r13
    call str_strstr
    test rax, rax
    jz .prepend_http

    lea rdi, [re_clean_proto]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .fix_amp
    call str_empty
    jmp .done

.prepend_http:
    lea rdi, [s_http_scheme]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax

.fix_amp:
    ; 4. preg_replace('/&([^#])(?![a-z]{2,8};)/', '&#038;$1', $url)
    lea rdi, [re_clean_amp]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r12, rax
    lea rdi, [re_clean_amp_rep]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace

.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; get_comments_number(int64_t post_id_or_0) -> int64_t
; source: wp-includes/comment-functions.php:48
; ============================================================================
global get_comments_number
get_comments_number:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi
    test rbx, rbx
    jnz .have_id
    mov rbx, [g_id]
.have_id:
    call _cf_ensure_req_state
    cmp qword [s_comment_count_cache], 0
    jne .have_cache
    call arr_new
    mov [s_comment_count_cache], rax
.have_cache:
    mov rdi, [s_comment_count_cache]
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jnz .got_val

    ; Also check update_post_caches() shared subcache in g_cache_userlogins["__ccount_cache"]
    mov rdi, [g_cache_userlogins]
    test rdi, rdi
    jz .query_db
    lea rsi, [s_ck_ccount_cache]
    call arr_get_cstr
    test rax, rax
    jz .query_db
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .query_db
    mov rdi, [rax + ZVAL_VAL]
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jnz .got_val

.query_db:
    ; Query DB: SELECT COUNT(*) FROM $wpdb->comments WHERE comment_post_ID = '$id' AND comment_approved = '1'
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_cnt_star]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_where_cpid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [sql_and_appr_1]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .store_cnt
    lea rdi, [s_0]
    call str_from_cstr
.store_cnt:
    mov rdi, rax
    call zval_str
    mov r12, rax
    mov rdi, [s_comment_count_cache]
    mov rsi, rbx
    mov rdx, r12
    call arr_set_int
    mov rax, r12

.got_val:
    mov rdi, rax
    call zval_to_str
    lea rdi, [flt_get_comments_number]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    mov rsi, 10
    call str_intval

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; comments_number(Str *zero, Str *one, Str *more, Str *number) -> void
; source: wp-includes/comment-functions.php:57
; ============================================================================
global comments_number
comments_number:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi                ; zero
    mov r13, rsi                ; one
    mov r14, rdx                ; more

    test r12, r12
    jnz .have_zero
    lea rdi, [s_def_zero]
    call str_from_cstr
    mov r12, rax
.have_zero:
    test r13, r13
    jnz .have_one
    lea rdi, [s_def_one]
    call str_from_cstr
    mov r13, rax
.have_one:
    test r14, r14
    jnz .have_more
    lea rdi, [s_def_more]
    call str_from_cstr
    mov r14, rax
.have_more:

    mov rdi, [g_id]
    call get_comments_number
    mov rbx, rax

    test rbx, rbx
    jnz .not_zero
    mov rax, r12
    jmp .filter
.not_zero:
    cmp rbx, 1
    jne .check_gt1
    mov rax, r13
    jmp .filter
.check_gt1:
    cmp rbx, 1
    jle .empty_blah
    mov rdi, rbx
    call str_from_i64
    mov rbx, rax
    lea rdi, [s_percent]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r14
    call str_replace
    jmp .filter
.empty_blah:
    call str_empty

.filter:
    lea rdi, [flt_comments_number]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo

    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; get_comments_link(void) -> Str*
; source: wp-includes/comment-functions.php:70
; ============================================================================
global get_comments_link
get_comments_link:
    push rbx
    xor edi, edi
    call get_permalink
    mov rbx, rax
    lea rdi, [s_hash_comments]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    pop rbx
    ret

; ============================================================================
; get_comment_link(void) -> Str*
; source: wp-includes/comment-functions.php:74
; ============================================================================
global get_comment_link
get_comment_link:
    push rbx
    sub rsp, BUF_SIZE
    mov rdi, [g_comment]
    lea rsi, [k_comment_post_ID]
    call _cf_get_field_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, rax
    call get_permalink
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 96
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_hash_comment_dash]
    call buf_append_cstr
    mov rdi, [g_comment]
    lea rsi, [k_comment_ID]
    call _cf_get_field_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; comments_link(Str *file, int64_t echo) -> void
; source: wp-includes/comment-functions.php:79
; ============================================================================
global comments_link
comments_link:
    sub rsp, 8
    call get_comments_link
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; comments_popup_script(int64_t width, int64_t height, Str *file) -> void
; source: wp-includes/comment-functions.php:83
; ============================================================================
global comments_popup_script
comments_popup_script:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi                ; width
    mov r12, rsi                ; height
    mov r13, rdx                ; file

    test rbx, rbx
    jnz .have_w
    mov rbx, 400
.have_w:
    test r12, r12
    jnz .have_h
    mov r12, 400
.have_h:
    call _cf_ensure_req_state
    test r13, r13
    jz .empty_file
    cmp qword [r13 + STR_LEN], 0
    jne .store_file
.empty_file:
    call str_empty
    mov r13, rax
.store_file:
    mov [s_wpcommentspopupfile], r13
    mov qword [s_wpcommentsjavascript], 1

    mov rdi, rsp
    mov rsi, 192
    call buf_init
    mov rdi, rsp
    lea rsi, [s_popup_js_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_popup_js_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_popup_js_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; comments_popup_link(Str *zero, Str *one, Str *more, Str *css_class, Str *none) -> void
; source: wp-includes/comment-functions.php:97 (PATCHED: (int) $id)
; ============================================================================
global comments_popup_link
comments_popup_link:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32]=none, [40]=number
    mov r12, rdi                ; zero
    mov r13, rsi                ; one
    mov r14, rdx                ; more
    mov r15, rcx                ; css_class
    mov [rsp + 32], r8          ; none

    ; if (!is_single() && !is_page())
    xor edi, edi
    call is_single
    test rax, rax
    jnz .done
    xor edi, edi
    call is_page
    test rax, rax
    jnz .done

    ; Defaults
    test r12, r12
    jnz .d1
    lea rdi, [s_def_zero]
    call str_from_cstr
    mov r12, rax
.d1:
    test r13, r13
    jnz .d2
    lea rdi, [s_def_one]
    call str_from_cstr
    mov r13, rax
.d2:
    test r14, r14
    jnz .d3
    lea rdi, [s_def_more]
    call str_from_cstr
    mov r14, rax
.d3:
    cmp qword [rsp + 32], 0
    jne .d4
    lea rdi, [s_def_none]
    call str_from_cstr
    mov [rsp + 32], rax
.d4:
    call _cf_ensure_req_state
    cmp qword [s_comment_count_cache], 0
    jne .have_cache
    call arr_new
    mov [s_comment_count_cache], rax
.have_cache:
    mov rbx, [g_id]             ; $id_int = (int) $id
    mov rdi, [s_comment_count_cache]
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jnz .have_num

    ; Also check update_post_caches() shared subcache in g_cache_userlogins["__ccount_cache"]
    mov rdi, [g_cache_userlogins]
    test rdi, rdi
    jz .query_db
    lea rsi, [s_ck_ccount_cache]
    call arr_get_cstr
    test rax, rax
    jz .query_db
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .query_db
    mov rdi, [rax + ZVAL_VAL]
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jnz .have_num

.query_db:
    ; Query COUNT(comment_ID)
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_cnt_cid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_where_cpid_raw]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [sql_and_appr_1_semi]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .cache_num
    lea rdi, [s_0]
    call str_from_cstr
.cache_num:
    mov rdi, rax
    call zval_str
    push rax
    sub rsp, 8
    mov rdi, [s_comment_count_cache]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int
    add rsp, 8
    pop rax
.have_num:
    mov rdi, rax
    call zval_to_int
    mov [rsp + 40], rax         ; $number

    ; if (0 == $number && 'closed' == $post->comment_status && 'closed' == $post->ping_status)
    test rax, rax
    jnz .check_pass
    lea rdi, [s_closed]
    call str_from_cstr
    mov rbx, rax
    mov rdi, [g_post]
    lea rsi, [k_comment_status]
    call _cf_get_field_str
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jz .check_pass
    mov rdi, [g_post]
    lea rsi, [k_ping_status]
    call _cf_get_field_str
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jz .check_pass
    mov rdi, [rsp + 32]         ; $none
    call http_echo
    jmp .done

.check_pass:
    mov rdi, [g_post]
    lea rsi, [k_post_password]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    je .emit_link
    mov rbx, rax                ; post_password
    lea rdi, [pfx_postpass]
    call _cf_cookie_val
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .emit_link
    lea rdi, [s_enter_pass_comments]
    call http_echo_cstr
    jmp .done

.emit_link:
    lea rdi, [s_a_href_dq]
    call http_echo_cstr

    cmp qword [s_wpcommentsjavascript], 0
    je .non_js_link

    ; Popup JS link
    mov rbx, [s_wpcommentspopupfile]
    test rbx, rbx
    jz .use_home
    cmp qword [rbx + STR_LEN], 0
    je .use_home
    lea rdi, [opt_siteurl]
    call _cf_get_setting_str
    jmp .build_popup_url
.use_home:
    lea rdi, [opt_home]
    call _cf_get_setting_str
.build_popup_url:
    mov rdi, rsp
    mov rsi, 128
    push rax
    sub rsp, 8
    call buf_init
    add rsp, 8
    pop rsi
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    mov sil, '/'
    call buf_append_byte
    test rbx, rbx
    jz .skip_pf
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
.skip_pf:
    mov rdi, rsp
    lea rsi, [s_q_comments_popup]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_onclick_wpopen]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo
    jmp .after_href

.non_js_link:
    xor edi, edi
    mov esi, 1
    call comments_link
    mov rdi, rsp
    mov rsi, 4
    call buf_init
    mov rdi, rsp
    mov sil, '"'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

.after_href:
    test r15, r15
    jz .close_open_tag
    cmp qword [r15 + STR_LEN], 0
    je .close_open_tag
    lea rdi, [s_class_dq]
    call http_echo_cstr
    mov rdi, r15
    call http_echo
    mov rdi, rsp
    mov rsi, 4
    call buf_init
    mov rdi, rsp
    mov sil, '"'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

.close_open_tag:
    mov rdi, rsp
    mov rsi, 4
    call buf_init
    mov rdi, rsp
    mov sil, '>'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

    mov rdi, r12
    mov rsi, r13
    mov rdx, r14
    xor ecx, ecx
    call comments_number

    lea rdi, [s_a_close]
    call http_echo_cstr

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; _cf_comments_rss(Str *commentsrssfilename) -> Str* (canonical comments_rss is in feed-functions.asm)
; source: wp-includes/feed-functions.php:81
; ============================================================================
_cf_comments_rss:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; commentsrssfilename

    lea rdi, [opt_permalink_struct]
    call _cf_get_setting_str
    cmp qword [rax + STR_LEN], 0
    je .no_perma

    xor edi, edi
    call get_permalink
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_feed_sl]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    jmp .filter

.no_perma:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [opt_home]
    call _cf_get_setting_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov sil, '/'
    call buf_append_byte
    test r12, r12
    jz .skip_fn
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
.skip_fn:
    mov rdi, rsp
    lea rsi, [s_q_feed_rss2_p]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str

.filter:
    lea rdi, [flt_post_comments_feed_link]
    mov rsi, rax
    call _cf_apply_str_filter

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; comments_rss_link(Str *link_text, Str *file) -> void
; source: wp-includes/feed-functions.php:76
; ============================================================================
global comments_rss_link
comments_rss_link:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; link_text
    mov rbx, rsi                ; file
    test r12, r12
    jnz .have_txt
    lea rdi, [s_def_comments_rss]
    call str_from_cstr
    mov r12, rax
.have_txt:
    mov rdi, rbx
    call _cf_comments_rss
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_a_href_sq]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sq_gt]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; get_comment_ID(void) -> Str* / comment_ID(void) -> void
; source: wp-includes/comment-functions.php:141-148
; ============================================================================
global get_comment_ID
get_comment_ID:
    sub rsp, 8
    mov rdi, [g_comment]
    lea rsi, [k_comment_ID]
    call _cf_get_field_str
    lea rdi, [flt_get_comment_ID]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    ret

global comment_ID
comment_ID:
    sub rsp, 8
    call get_comment_ID
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_author(void) -> Str* / comment_author(void) -> void
; source: wp-includes/comment-functions.php:150-162
; ============================================================================
global get_comment_author
get_comment_author:
    sub rsp, 8
    mov rdi, [g_comment]
    lea rsi, [k_comment_author]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    jne .filt
    lea rdi, [s_anonymous]
    call str_from_cstr
.filt:
    lea rdi, [flt_get_comment_author]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    ret

global comment_author
comment_author:
    sub rsp, 8
    call get_comment_author
    lea rdi, [flt_comment_author]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_author_email(void) -> Str* / comment_author_email(void) -> void
; source: wp-includes/comment-functions.php:164-171
; ============================================================================
global get_comment_author_email
get_comment_author_email:
    sub rsp, 8
    mov rdi, [g_comment]
    lea rsi, [k_comment_author_email]
    call _cf_get_field_str
    lea rdi, [flt_get_comment_author_email]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    ret

global comment_author_email
comment_author_email:
    sub rsp, 8
    call get_comment_author_email
    lea rdi, [flt_author_email]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_author_link(void) -> Str* / comment_author_link(void) -> void
; source: wp-includes/comment-functions.php:173-187
; ============================================================================
global get_comment_author_link
get_comment_author_link:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    call get_comment_author_url
    mov r12, rax
    call get_comment_author
    mov rbx, rax

    cmp qword [r12 + STR_LEN], 0
    jne .with_url
    mov rax, rbx
    jmp .filt
.with_url:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_a_href_sq]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_rel_ext_nofollow]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

.filt:
    lea rdi, [flt_get_comment_author_link]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

global comment_author_link
comment_author_link:
    sub rsp, 8
    call get_comment_author_link
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_type(void) -> Str* / comment_type(commenttxt, trackbacktxt, pingbacktxt) -> void
; source: wp-includes/comment-functions.php:189-210
; ============================================================================
global get_comment_type
get_comment_type:
    push rbx
    mov rdi, [g_comment]
    lea rsi, [k_comment_type]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    jne .filt
    lea rdi, [s_type_comment]
    call str_from_cstr
    mov rbx, rax
    cmp qword [g_comment], 0
    je .use_rbx
    mov rdi, rbx
    call zval_str
    mov rdi, [g_comment]
    lea rsi, [k_comment_type]
    mov rdx, rax
    call arr_set_cstr
.use_rbx:
    mov rax, rbx
.filt:
    lea rdi, [flt_get_comment_type]
    mov rsi, rax
    call _cf_apply_str_filter
    pop rbx
    ret

global comment_type
comment_type:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi                ; commenttxt
    mov r13, rsi                ; trackbacktxt
    mov r14, rdx                ; pingbacktxt

    test r12, r12
    jnz .d1
    lea rdi, [s_def_comment]
    call str_from_cstr
    mov r12, rax
.d1:
    test r13, r13
    jnz .d2
    lea rdi, [s_def_trackback]
    call str_from_cstr
    mov r13, rax
.d2:
    test r14, r14
    jnz .d3
    lea rdi, [s_def_pingback]
    call str_from_cstr
    mov r14, rax
.d3:
    call get_comment_type
    mov rbx, rax

    lea rdi, [s_type_trackback]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .echo_tb

    lea rdi, [s_type_pingback]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .echo_pb

    mov rdi, r12
    jmp .do_echo
.echo_tb:
    mov rdi, r13
    jmp .do_echo
.echo_pb:
    mov rdi, r14
.do_echo:
    call http_echo
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; get_comment_author_url(void) -> Str* / comment_author_url(void) -> void
; source: wp-includes/comment-functions.php:212-219
; ============================================================================
global get_comment_author_url
get_comment_author_url:
    sub rsp, 8
    mov rdi, [g_comment]
    lea rsi, [k_comment_author_url]
    call _cf_get_field_str
    lea rdi, [flt_get_comment_author_url]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    ret

global comment_author_url
comment_author_url:
    sub rsp, 8
    call get_comment_author_url
    lea rdi, [flt_comment_url]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; comment_author_email_link(Str *linktext, Str *before, Str *after) -> void
; source: wp-includes/comment-functions.php:221
; ============================================================================
global comment_author_email_link
comment_author_email_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; linktext
    mov r13, rsi                ; before
    mov r14, rdx                ; after

    mov rdi, [g_comment]
    lea rsi, [k_comment_author_email]
    call _cf_get_field_str
    lea rdi, [flt_comment_email]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rbx, rax                ; email

    cmp qword [rbx + STR_LEN], 0
    je .done
    lea rdi, [s_at]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .done

    ; display = (linktext != '') ? linktext : email
    test r12, r12
    jz .use_email
    cmp qword [r12 + STR_LEN], 0
    jne .build
.use_email:
    mov r12, rbx
.build:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    test r13, r13
    jz .no_bef
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
.no_bef:
    mov rdi, rsp
    lea rsi, [s_a_mailto_sq]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sq_gt]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    test r14, r14
    jz .emit
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
.emit:
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; get_comment_author_url_link / comment_author_url_link
; source: wp-includes/comment-functions.php:232-242
; ============================================================================
global get_comment_author_url_link
get_comment_author_url_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; linktext
    mov r13, rsi                ; before
    mov r14, rdx                ; after

    call get_comment_author_url
    mov rbx, rax                ; url
    test r12, r12
    jz .use_url
    cmp qword [r12 + STR_LEN], 0
    jne .build
.use_url:
    mov r12, rbx
.build:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    test r13, r13
    jz .no_bef
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
.no_bef:
    mov rdi, rsp
    lea rsi, [s_a_href_sq]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_rel_ext]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    test r14, r14
    jz .filt
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
.filt:
    mov rdi, rsp
    call buf_to_str
    lea rdi, [flt_get_comment_author_url_lnk]
    mov rsi, rax
    call _cf_apply_str_filter

    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global comment_author_url_link
comment_author_url_link:
    sub rsp, 8
    call get_comment_author_url_link
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_author_IP / comment_author_IP
; source: wp-includes/comment-functions.php:244-251
; ============================================================================
global get_comment_author_IP
get_comment_author_IP:
    sub rsp, 8
    mov rdi, [g_comment]
    lea rsi, [k_comment_author_IP]
    call _cf_get_field_str
    lea rdi, [flt_get_comment_author_IP]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    ret

global comment_author_IP
comment_author_IP:
    sub rsp, 8
    call get_comment_author_IP
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_text / comment_text
; source: wp-includes/comment-functions.php:253-260
; ============================================================================
global get_comment_text
get_comment_text:
    sub rsp, 8
    mov rdi, [g_comment]
    lea rsi, [k_comment_content]
    call _cf_get_field_str
    lea rdi, [flt_get_comment_text]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    ret

global comment_text
comment_text:
    sub rsp, 8
    call get_comment_text
    lea rdi, [flt_comment_text]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_excerpt / comment_excerpt
; source: wp-includes/comment-functions.php:262-283
; ============================================================================
global get_comment_excerpt
get_comment_excerpt:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    mov rdi, [g_comment]
    lea rsi, [k_comment_content]
    call _cf_get_field_str
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov rbx, rax

    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r12, rax                ; $blah PhpArray*

    mov r13, [r12 + ARR_COUNT]
    xor r14d, r14d              ; use_dotdotdot = 0
    cmp r13, 20
    jle .build
    mov r13, 20
    mov r14d, 1

.build:
    mov rdi, rsp
    mov rsi, 128
    call buf_init

    xor ebx, ebx                ; i = 0
.loop:
    cmp rbx, r13
    jge .after_words
    mov rdi, r12
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jz .sp_only
    mov rdi, rax
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.sp_only:
    mov rdi, rsp
    mov sil, ' '
    call buf_append_byte
    inc rbx
    jmp .loop

.after_words:
    test r14d, r14d
    jz .filt
    mov rdi, rsp
    lea rsi, [s_dotdotdot]
    call buf_append_cstr
.filt:
    mov rdi, rsp
    call buf_to_str
    lea rdi, [flt_get_comment_excerpt]
    mov rsi, rax
    call _cf_apply_str_filter

    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global comment_excerpt
comment_excerpt:
    sub rsp, 8
    call get_comment_excerpt
    lea rdi, [flt_comment_excerpt]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_date / comment_date
; source: wp-includes/comment-functions.php:285-296
; ============================================================================
global get_comment_date
get_comment_date:
    push rbx
    mov rbx, rdi                ; $d
    test rbx, rbx
    jz .def_fmt
    cmp qword [rbx + STR_LEN], 0
    jne .have_fmt
.def_fmt:
    lea rdi, [opt_date_format]
    call _cf_get_setting_str
    mov rbx, rax
.have_fmt:
    mov rdi, [g_comment]
    lea rsi, [k_comment_date]
    call _cf_get_field_str
    mov rdi, rbx
    mov rsi, rax
    mov edx, 1
    call mysql2date
    lea rdi, [flt_get_comment_date]
    mov rsi, rax
    call _cf_apply_str_filter
    pop rbx
    ret

global comment_date
comment_date:
    sub rsp, 8
    call get_comment_date
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; get_comment_time / comment_time
; source: wp-includes/comment-functions.php:298-310
; ============================================================================
global get_comment_time
get_comment_time:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; $d
    mov r12, rsi                ; $gmt

    mov rdi, [g_comment]
    lea rsi, [k_comment_date]
    test r12, r12
    jz .get_dt
    lea rsi, [k_comment_date_gmt]
.get_dt:
    call _cf_get_field_str
    mov r12, rax                ; comment_date

    test rbx, rbx
    jz .def_fmt
    cmp qword [rbx + STR_LEN], 0
    jne .have_fmt
.def_fmt:
    lea rdi, [opt_time_format]
    call _cf_get_setting_str
    mov rbx, rax
.have_fmt:
    mov rdi, rbx
    mov rsi, r12
    mov edx, 1
    call mysql2date
    lea rdi, [flt_get_comment_time]
    mov rsi, rax
    call _cf_apply_str_filter
    add rsp, 8
    pop r12
    pop rbx
    ret

global comment_time
comment_time:
    sub rsp, 8
    xor esi, esi
    call get_comment_time
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

; ============================================================================
; comment_author_rss / comment_text_rss / comment_link / comment_guid
; source: wp-includes/feed-functions.php:61-74, wp-commentsrss2.php:61
; ============================================================================
global comment_author_rss
comment_author_rss:
    sub rsp, 8
    call get_comment_author
    lea rdi, [flt_comment_author_rss]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

global comment_text_rss
comment_text_rss:
    sub rsp, 8
    call get_comment_text
    lea rdi, [flt_comment_text_rss]
    mov rsi, rax
    call _cf_apply_str_filter
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

global comment_link
comment_link:
    sub rsp, 8
    call get_comment_link
    mov rdi, rax
    call http_echo
    add rsp, 8
    ret

global comment_guid
comment_guid:
    jmp comment_link

; ============================================================================
; get_trackback_url / trackback_url
; source: wp-includes/comment-functions.php:312-326
; ============================================================================
global get_trackback_url
get_trackback_url:
    push rbx
    sub rsp, BUF_SIZE
    lea rdi, [opt_permalink_struct]
    call _cf_get_setting_str
    cmp qword [rax + STR_LEN], 0
    je .no_perma

    xor edi, edi
    call get_permalink
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_trackback_sl]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    jmp .done

.no_perma:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [opt_siteurl]
    call _cf_get_setting_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_tb_php_p]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str

.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

global trackback_url
trackback_url:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; display
    call get_trackback_url
    mov r12, rax
    test rbx, rbx
    jz .ret_val
    mov rdi, r12
    call http_echo
.ret_val:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; trackback_rdf(int64_t timezone) -> void
; source: wp-includes/comment-functions.php:328
; ============================================================================
global trackback_rdf
trackback_rdf:
    push rbx
    push r12
    sub rsp, 8
    ; Skip if HTTP_USER_AGENT contains W3C_Validator (case-insensitive)
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_USER_AGENT]
    call _cf_get_field_str
    mov rbx, rax
    lea rdi, [s_w3c_validator]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_istr
    test rax, rax
    jnz .done

    lea rdi, [s_rdf_1]
    call http_echo_cstr
    call the_permalink
    lea rdi, [s_rdf_2]
    call http_echo_cstr
    call the_permalink
    lea rdi, [s_rdf_3]
    call http_echo_cstr

    ; str_replace('--', '&#x2d;&#x2d;', wptexturize(strip_tags(get_the_title())))
    xor edi, edi
    call get_the_title
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    call wptexturize
    mov rbx, rax
    lea rdi, [s_ddash]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_ddash_ent]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    mov rdi, rax
    call http_echo

    lea rdi, [s_rdf_4]
    call http_echo_cstr
    xor edi, edi
    call trackback_url
    mov rdi, rax
    call http_echo
    lea rdi, [s_rdf_5]
    call http_echo_cstr

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; comments_open(int64_t post_id_or_0) -> int64_t (1/0)
; source: wp-includes/comment-functions.php:346
; ============================================================================
global comments_open
comments_open:
    push rbx
    mov rbx, [g_post]
    test rdi, rdi
    jz .have_post
    call get_post
    mov rbx, rax
.have_post:
    mov rdi, rbx
    lea rsi, [k_comment_status]
    call _cf_get_field_str
    mov rbx, rax
    lea rdi, [s_open]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    pop rbx
    ret

; ============================================================================
; pings_open(int64_t post_id_or_0) -> int64_t (1/0)
; source: wp-includes/comment-functions.php:354
; ============================================================================
global pings_open
pings_open:
    push rbx
    mov rbx, [g_post]
    test rdi, rdi
    jz .have_post
    call get_post
    mov rbx, rax
.have_post:
    mov rdi, rbx
    lea rsi, [k_ping_status]
    call _cf_get_field_str
    mov rbx, rax
    lea rdi, [s_open]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    pop rbx
    ret

; ============================================================================
; get_lastcommentmodified(Str *timezone) -> Str*
; source: wp-includes/comment-functions.php:364
; ============================================================================
global get_lastcommentmodified
get_lastcommentmodified:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi
    test rbx, rbx
    jz .def_tz
    cmp qword [rbx + STR_LEN], 0
    jne .have_tz
.def_tz:
    lea rdi, [s_server]
    call str_from_cstr
    mov rbx, rax
.have_tz:
    call _cf_ensure_req_state
    cmp qword [s_lastcm_cache], 0
    jne .have_cache
    call arr_new
    mov [s_lastcm_cache], rax
.have_cache:
    mov rdi, [s_lastcm_cache]
    mov rsi, rbx
    call arr_get_str
    test rax, rax
    jz .query_db
    mov rdi, rax
    call zval_to_str
    jmp .done

.query_db:
    lea rdi, [s_mysql_type]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    call current_time
    mov r12, rax                ; $now

    mov rdi, rbx
    call str_tolower
    mov r13, rax

    mov rdi, rsp
    mov rsi, 192
    call buf_init

    lea rdi, [s_gmt]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .tz_gmt

    lea rdi, [s_blog]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .tz_blog

    ; server (TZ=UTC -> offset 0)
    mov rdi, rsp
    lea rsi, [sql_lcm_srv_1]
    call buf_append_cstr
    jmp .finish_sql

.tz_gmt:
    mov rdi, rsp
    lea rsi, [sql_lcm_gmt_1]
    call buf_append_cstr
    jmp .finish_sql

.tz_blog:
    mov rdi, rsp
    lea rsi, [sql_lcm_blog_1]
    call buf_append_cstr

.finish_sql:
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_lcm_where]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_lcm_ord]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .cache_res
    call str_empty
.cache_res:
    mov r12, rax
    mov rdi, r12
    call zval_str
    mov rdi, [s_lastcm_cache]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_str
    mov rax, r12

.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_get_comment_status(int64_t comment_id) -> Str* (or NULL on unknown)
; source: wp-includes/comment-functions.php:612
; ============================================================================
global wp_get_comment_status
wp_get_comment_status:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_sel_ok_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_status_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [sql_limit_1]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .ret_del
    mov rbx, rax

    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ret_appr

    lea rdi, [s_0]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ret_unappr

    lea rdi, [s_spam]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ret_spam

    xor eax, eax
    jmp .done

.ret_del:
    lea rdi, [s_st_deleted]
    call str_from_cstr
    jmp .done
.ret_appr:
    lea rdi, [s_st_approved]
    call str_from_cstr
    jmp .done
.ret_unappr:
    lea rdi, [s_st_unapproved]
    call str_from_cstr
    jmp .done
.ret_spam:
    lea rdi, [s_st_spam]
    call str_from_cstr
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; discover_pingback_server_uri(Str *url, int64_t timeout_bytes) -> Str* or NULL
; source: wp-includes/comment-functions.php:489 (PATCHED: SSRF validation)
; ============================================================================
global discover_pingback_server_uri
discover_pingback_server_uri:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf req/resp, [32..63]=StrBuf headers/body, [64]=ipv4_net(4B),
    ;        [72]=timeout_bytes, [80]=fd, [88]=content_type Str*, [96]=read_buf(512B)
    sub rsp, 624
    mov r12, rdi                ; url
    mov r13, rsi                ; timeout_bytes
    cmp r13, 0
    jg .have_tb
    mov r13, 2048
.have_tb:
    mov [rsp + 72], r13
    mov qword [rsp + 80], -1

    ; SSRF validation (PATCHED)
    mov rdi, r12
    lea rsi, [rsp + 64]
    call _a4_validate_remote_url
    test eax, eax
    jz .ret_null

    ; Parse URL components
    mov rdi, r12
    call parse_url
    mov r14, rax                ; parts
    mov rdi, r14
    lea rsi, [k_host]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    je .ret_null
    mov r15, rax                ; host

    ; Build path (+ ?query if present)
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, r14
    lea rsi, [k_path]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    jne .have_path
    mov rdi, rsp
    mov sil, '/'
    call buf_append_byte
    jmp .chk_query
.have_path:
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.chk_query:
    mov rdi, r14
    lea rsi, [k_query]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    je .path_done
    push rax
    sub rsp, 8
    lea rdi, [rsp + 16]
    mov sil, '?'
    call buf_append_byte
    add rsp, 8
    pop rsi
    mov rdi, rsp
    call buf_append_str
.path_done:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax                ; path Str*

    ; Port (default 80)
    mov rdi, r14
    lea rsi, [k_port]
    call arr_get_cstr
    test rax, rax
    jz .def_port
    mov rdi, rax
    call zval_to_int
    jmp .do_connect
.def_port:
    mov eax, 80
.do_connect:
    mov edi, [rsp + 64]         ; ipv4_net
    mov rsi, rax                ; port
    call tcp_connect_ipv4
    test rax, rax
    js .ret_null
    mov [rsp + 80], rax         ; fd

    ; Set 2-second socket receive timeout (struct timeval {tv_sec=2, tv_usec=0})
    sub rsp, 16
    mov qword [rsp + 0], 2
    mov qword [rsp + 8], 0
    mov rdi, [rsp + 80 + 16]
    mov rsi, SOL_SOCKET
    mov rdx, SO_RCVTIMEO
    mov rcx, rsp
    mov r8d, 16
    call sys_setsockopt
    add rsp, 16

    ; Build HTTP GET request
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_http_get_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_http_get_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15                ; host
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_http_get_3]
    call buf_append_cstr
    mov rsi, [g_wp_version]
    test rsi, rsi
    jz .no_ver
    mov rdi, rsp
    call buf_append_str
.no_ver:
    mov rdi, rsp
    lea rsi, [s_http_get_4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    mov rdi, [rsp + 80]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all
    test rax, rax
    js .close_null

    ; Read response up to (headers + timeout_bytes) into buf at [rsp + 32]
    lea rdi, [rsp + 32]
    mov rsi, 4096
    call buf_init
    mov r14, [rsp + 72]
    add r14, 4096               ; total read cap (headers + body budget)
.read_loop:
    mov rax, [rsp + 32 + BUF_LEN]
    cmp rax, r14
    jae .read_done
    mov rdi, [rsp + 80]
    lea rsi, [rsp + 96]
    mov rdx, 512
    call sys_read
    test rax, rax
    jle .read_done
    lea rdi, [rsp + 32]
    lea rsi, [rsp + 96]
    mov rdx, rax
    call buf_append
    jmp .read_loop

.read_done:
    mov rdi, [rsp + 80]
    call sys_close
    mov qword [rsp + 80], -1

    lea rdi, [rsp + 32]
    call buf_to_str
    mov r12, rax                ; full raw HTTP response

    ; Split headers vs body at "\r\n\r\n"
    lea rdi, [s_crlf_crlf]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .all_hdr
    mov r13, rax                ; hdr_len
    mov rdi, r12
    xor esi, esi
    mov rdx, r13
    mov ecx, 1
    call str_substr
    mov r14, rax                ; headers Str*
    mov rdi, r12
    lea rsi, [r13 + 4]
    mov rdx, [rsp + 72]         ; cap body to timeout_bytes
    mov ecx, 1
    call str_substr
    mov r15, rax                ; body Str*
    jmp .check_hdrs
.all_hdr:
    mov r14, r12
    call str_empty
    mov r15, rax

.check_hdrs:
    ; Check X-Pingback header
    call arr_new
    mov rbx, rax
    lea rdi, [re_x_pingback]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .check_ct
    mov rdi, rbx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .check_ct
    mov rdi, rax
    call zval_to_str
    ; Trim at first CR/LF
    mov r12, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .trim_xpb
    mov rdi, r12
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov r12, rax
.trim_xpb:
    mov rdi, r12
    xor esi, esi
    call str_trim
    jmp .done

.check_ct:
    ; Check Content-Type for image|audio|video|model
    call arr_new
    mov rbx, rax
    lea rdi, [re_content_type]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .scan_body
    mov rdi, rbx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .scan_body
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    lea rdi, [re_media_ct]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .ret_null

.scan_body:
    ; Look for rel="pingback" or rel='pingback' in body
    lea rdi, [s_pb_rel_dq]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    xor edx, edx
    call str_pos
    mov r12, rax                ; dquote pos
    lea rdi, [s_pb_rel_sq]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    xor edx, edx
    call str_pos
    mov r13, rax                ; squote pos

    test r12, r12
    jns .use_dq
    test r13, r13
    js .ret_null
    mov bl, "'"
    mov r14, r13
    jmp .find_href
.use_dq:
    mov bl, '"'
    mov r14, r12
.find_href:
    lea rdi, [s_pb_href_eq]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    mov rdx, r14
    call str_pos
    test rax, rax
    js .ret_null
    lea r12, [rax + 6]          ; start after href="
    movzx edi, bl
    call str_chr
    mov rdi, r15
    mov rsi, rax
    mov rdx, r12
    call str_pos
    test rax, rax
    js .ret_null
    sub rax, r12                ; len
    jle .ret_null
    mov rdi, r15
    mov rsi, r12
    mov rdx, rax
    mov ecx, 1
    call str_substr
    jmp .done

.close_null:
    mov rdi, [rsp + 80]
    cmp rdi, 0
    jl .ret_null
    call sys_close
.ret_null:
    xor eax, eax
.done:
    add rsp, 624
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _cf_send_pingback_rpc(Str *server_url, uint32_t ip_net,
;                                        Str *from_url, Str *to_url) -> 1/0
; Sends XML-RPC pingback.ping call over TCP; returns 1 on HTTP 200 without <fault>.
; ----------------------------------------------------------------------------
_cf_send_pingback_rpc:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf xml, [32..63]=StrBuf http, [64]=ip_net(4B), [72]=fd, [80..591]=rbuf(512B)
    sub rsp, 608
    mov r12, rdi                ; server_url
    mov [rsp + 64], esi         ; ip_net
    mov r13, rdx                ; from_url
    mov r14, rcx                ; to_url
    mov qword [rsp + 72], -1

    ; Build XML-RPC payload
    mov rdi, rsp
    mov rsi, 384
    call buf_init
    mov rdi, rsp
    lea rsi, [s_ixr_pb_1]
    call buf_append_cstr
    mov rdi, r13
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_ixr_pb_2]
    call buf_append_cstr
    mov rdi, r14
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_ixr_pb_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r13, rax                ; xml body Str*

    ; Parse server_url
    mov rdi, r12
    call parse_url
    mov r14, rax
    mov rdi, r14
    lea rsi, [k_host]
    call _cf_get_field_str
    mov r15, rax                ; host

    ; Build path (+ ?query)
    lea rdi, [rsp + 32]
    mov rsi, 128
    call buf_init
    mov rdi, r14
    lea rsi, [k_path]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    jne .pb_hp
    lea rdi, [rsp + 32]
    mov sil, '/'
    call buf_append_byte
    jmp .pb_cq
.pb_hp:
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str
.pb_cq:
    mov rdi, r14
    lea rsi, [k_query]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    je .pb_pd
    push rax
    sub rsp, 8
    lea rdi, [rsp + 32 + 16]
    mov sil, '?'
    call buf_append_byte
    add rsp, 8
    pop rsi
    lea rdi, [rsp + 32]
    call buf_append_str
.pb_pd:
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rbx, rax                ; path Str*

    ; Port (default 80)
    mov rdi, r14
    lea rsi, [k_port]
    call arr_get_cstr
    test rax, rax
    jz .pb_dp
    mov rdi, rax
    call zval_to_int
    jmp .pb_conn
.pb_dp:
    mov eax, 80
.pb_conn:
    mov edi, [rsp + 64]
    mov rsi, rax
    call tcp_connect_ipv4
    test rax, rax
    js .fail
    mov [rsp + 72], rax

    ; 3-second timeout
    sub rsp, 16
    mov qword [rsp + 0], 3
    mov qword [rsp + 8], 0
    mov rdi, [rsp + 72 + 16]
    mov rsi, SOL_SOCKET
    mov rdx, SO_RCVTIMEO
    mov rcx, rsp
    mov r8d, 16
    call sys_setsockopt
    add rsp, 16

    ; Build HTTP POST
    lea rdi, [rsp + 32]
    mov rsi, 512
    call buf_init
    lea rdi, [rsp + 32]
    lea rsi, [s_http_post_1]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_http_post_2]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_http_post_3]
    call buf_append_cstr
    mov rsi, [g_wp_version]
    test rsi, rsi
    jz .pb_nv
    lea rdi, [rsp + 32]
    call buf_append_str
.pb_nv:
    lea rdi, [rsp + 32]
    lea rsi, [s_http_post_4]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [r13 + STR_LEN]
    call buf_append_u64
    lea rdi, [rsp + 32]
    lea rsi, [s_crlf_crlf]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 32]
    call buf_to_str

    mov rdi, [rsp + 72]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all
    test rax, rax
    js .fail_close

    ; Read response (up to 4096 bytes)
    lea rdi, [rsp + 32]
    mov rsi, 1024
    call buf_init
.rd_loop:
    cmp qword [rsp + 32 + BUF_LEN], 4096
    jae .rd_done
    mov rdi, [rsp + 72]
    lea rsi, [rsp + 80]
    mov rdx, 512
    call sys_read
    test rax, rax
    jle .rd_done
    lea rdi, [rsp + 32]
    lea rsi, [rsp + 80]
    mov rdx, rax
    call buf_append
    jmp .rd_loop
.rd_done:
    mov rdi, [rsp + 72]
    call sys_close
    mov qword [rsp + 72], -1

    lea rdi, [rsp + 32]
    call buf_to_str
    mov rbx, rax

    ; Check " 200 " present and "<fault>" absent
    lea rdi, [s_http_200]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .fail
    lea rdi, [s_xml_fault]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jns .fail

    mov eax, 1
    jmp .done

.fail_close:
    mov rdi, [rsp + 72]
    cmp rdi, 0
    jl .fail
    call sys_close
.fail:
    xor eax, eax
.done:
    add rsp, 608
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; pingback(Str *content, int64_t post_ID) -> void
; source: wp-includes/comment-functions.php:412 (PATCHED: SSRF validation)
; ============================================================================
global pingback
pingback:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [0]=pung, [8]=post_links, [16]=ipv4_net(4B), [24]=post_ID
    mov r12, rdi                ; content
    mov [rsp + 24], rsi         ; post_ID

    test r12, r12
    jz .done

    ; $pung = get_pung($post_ID);
    mov rdi, rsi
    call get_pung
    mov [rsp + 0], rax

    call arr_new
    mov [rsp + 8], rax          ; $post_links

    ; preg_match_all($re_ping_urls, $content, $post_links_temp)
    lea rdi, [re_ping_urls]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .done
    mov r13, rax
    call arr_new
    mov r14, rax                ; $post_links_temp
    mov rdi, r13
    mov rsi, r12
    mov rdx, r14
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    test rax, rax
    jle .done

    ; Get $post_links_temp[0]
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov rax, [rax + ZVAL_VAL]
    mov rbx, [rax + ARR_HEAD]

    ; Filter candidate links (skip already pung & root-only URLs)
.filter_loop:
    test rbx, rbx
    jz .ping_phase
    mov r15, [rbx + ENTRY_VAL]
    mov rdi, [rsp + 0]          ; pung
    test rdi, rdi
    jz .not_pung
    mov rsi, r15
    xor edx, edx
    call arr_in_array
    test rax, rax
    jnz .filter_next
.not_pung:
    mov rdi, r15
    call zval_to_str
    mov r13, rax                ; link_test Str*
    mov rdi, r13
    call parse_url
    mov r14, rax                ; test PhpArray*
    mov rdi, r14
    lea rsi, [k_query]
    call arr_get_cstr
    test rax, rax
    jnz .add_link
    mov rdi, r14
    lea rsi, [k_path]
    call _cf_get_field_str
    cmp qword [rax + STR_LEN], 0
    je .filter_next
    mov r12, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .filter_next
.add_link:
    mov rdi, [rsp + 8]
    mov rsi, r15
    call arr_push
.filter_next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .filter_loop

.ping_phase:
    mov rax, [rsp + 8]
    mov rbx, [rax + ARR_HEAD]
.ping_loop:
    test rbx, rbx
    jz .done
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov r13, rax                ; $pagelinkedto

    mov rdi, r13
    mov rsi, 2048
    call discover_pingback_server_uri
    test rax, rax
    jz .ping_next
    mov r14, rax                ; $pingback_server_url

    ; SSRF validate discovered pingback server URL (PATCHED)
    mov rdi, r14
    lea rsi, [rsp + 16]
    call _a4_validate_remote_url
    test eax, eax
    jz .ping_next

    mov rdi, [rsp + 24]
    call get_permalink
    mov r15, rax                ; $pagelinkedfrom

    mov rdi, r14
    mov esi, [rsp + 16]
    mov rdx, r15
    mov rcx, r13
    call _cf_send_pingback_rpc
    test eax, eax
    jz .ping_next

    mov rdi, [rsp + 24]
    mov rsi, r13
    call add_ping

.ping_next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .ping_loop

.done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; check_comment(author, email, url, comment, user_ip, user_agent, comment_type) -> int64_t (1/0)
; source: wp-includes/comment-functions.php:629 (PATCHED: !empty($domain) + wpdb_escape)
; Args: rdi=author, rsi=email, rdx=url, rcx=comment, r8=user_ip, r9=user_agent, [rsp+8]=comment_type
; ============================================================================
global check_comment
check_comment:
    ; Grab 7th arg from [rsp + 8] BEFORE pushing!
    mov rax, [rsp + 8]
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=author, [40]=email, [48]=url, [56]=comment,
    ;        [64]=user_ip, [72]=user_agent, [80]=comment_type, [88]=word_entry
    sub rsp, 96
    mov [rsp + 32], rdi
    mov [rsp + 40], rsi
    mov [rsp + 48], rdx
    mov [rsp + 56], rcx
    mov [rsp + 64], r8
    mov [rsp + 72], r9
    mov [rsp + 80], rax

    ; 1. Manual moderation check
    lea rdi, [opt_comment_mod]
    call _cf_get_setting_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp rax, 1
    je .ret_false

    ; 2. External link count check: (count(explode('http:', $comment)) - 1) >= comment_max_links
    lea rdi, [opt_comment_max_links]
    call _cf_get_setting_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rbx, rax                ; max_links
    test rbx, rbx
    jle .chk_mod_keys           ; in PHP if max_links=0: 0 >= 0 is true! wait: check exact PHP!
    jmp .do_link_cnt
.chk_mod_keys:
    ; Wait: in PHP 1.5.2, comment-functions.php:634 has NO if ($max_links) guard!
    ; (count(explode('http:', $comment)) - 1) >= get_settings('comment_max_links')
    ; When comment_max_links == 0, 0 >= 0 is true -> returns false!
.do_link_cnt:
    lea rdi, [s_http_colon]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 56]
    xor edx, edx
    call str_explode
    mov rax, [rax + ARR_COUNT]
    dec rax
    cmp rax, rbx
    jge .ret_false

    ; 3. Moderation keys loop
    lea rdi, [opt_moderation_keys]
    call _cf_get_setting_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .chk_whitelist

    mov rbx, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r12, [rax + ARR_HEAD]

.word_loop:
    test r12, r12
    jz .chk_whitelist
    mov [rsp + 88], r12
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .word_next

    ; $word = preg_quote($word, '#'); $pattern = "#$word#i";
    mov rdi, rax
    mov sil, '#'
    call regex_quote
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov sil, '#'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov sil, '#'
    call buf_append_byte
    mov rdi, rsp
    mov sil, 'i'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .word_next
    mov r13, rax                ; compiled regex

    ; Match against all 6 fields: author, email, url, comment, user_ip, user_agent
    xor r14d, r14d
.fld_loop:
    cmp r14d, 6
    jae .word_next
    mov rsi, [rsp + 32 + r14*8]
    test rsi, rsi
    jz .fld_next
    mov rdi, r13
    xor edx, edx
    call regex_match
    test rax, rax
    jnz .ret_false
.fld_next:
    inc r14d
    jmp .fld_loop

.word_next:
    mov r12, [rsp + 88]
    mov r12, [r12 + ENTRY_NEXT]
    jmp .word_loop

.chk_whitelist:
    ; 4. Comment whitelisting
    lea rdi, [opt_comment_whitelist]
    call _cf_get_setting_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp rax, 1
    jne .ret_true

    ; Check if comment_type == 'trackback' || comment_type == 'pingback'
    mov rbx, [rsp + 80]
    test rbx, rbx
    jz .wl_author
    lea rdi, [s_type_trackback]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .wl_tb_pb
    lea rdi, [s_type_pingback]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .wl_author

.wl_tb_pb:
    ; PATCHED: !empty($domain) && (wpdb link match || $domain == $home_domain)
    mov rdi, [rsp + 48]         ; url
    test rdi, rdi
    jz .ret_false
    call str_stripslashes
    mov rdi, rax
    call parse_url
    mov rdi, rax
    lea rsi, [k_host]
    call _cf_get_field_str
    mov r12, rax                ; $domain
    cmp qword [r12 + STR_LEN], 0
    je .ret_false               ; !empty($domain) guard (PATCHED)

    lea rdi, [opt_home]
    call _cf_get_setting_str
    mov rdi, rax
    call parse_url
    mov rdi, rax
    lea rsi, [k_host]
    call _cf_get_field_str
    mov r13, rax                ; $home_domain

    ; $domain_sql = $wpdb->escape($domain)
    mov rdi, r12
    call wpdb_escape
    mov r14, rax

    mov rdi, rsp
    mov rsi, 192
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_sel_link_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_link_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_link_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .chk_home_dom
    cmp qword [rax + STR_LEN], 0
    jne .ret_true
.chk_home_dom:
    mov rdi, r12
    mov rsi, r13
    call str_eq
    test rax, rax
    jnz .ret_true
    jmp .ret_false

.wl_author:
    ; elseif ( $author != '' && $email != '' )
    mov r12, [rsp + 32]
    mov r13, [rsp + 40]
    test r12, r12
    jz .ret_false
    cmp qword [r12 + STR_LEN], 0
    je .ret_false
    test r13, r13
    jz .ret_false
    cmp qword [r13 + STR_LEN], 0
    je .ret_false

    ; PATCHED: $wpdb->escape(stripslashes($author)) and email
    mov rdi, r12
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r14, rax                ; author_sql

    mov rdi, r13
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r15, rax                ; email_sql

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_sel_ok_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_ok_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_ok_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_ok_4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .ret_false
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp rax, 1
    jne .ret_false

    ; Check false === strpos($email, get_settings('moderation_keys'))
    lea rdi, [opt_moderation_keys]
    call _cf_get_setting_str
    cmp qword [rax + STR_LEN], 0
    je .ret_true
    mov rdi, r13
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jns .ret_false

.ret_true:
    mov eax, 1
    jmp .done
.ret_false:
    xor eax, eax
.done:
    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
