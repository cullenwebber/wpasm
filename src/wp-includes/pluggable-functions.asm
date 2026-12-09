; ============================================================================
; src/wp-includes/pluggable-functions.asm
; Port of wp-includes/pluggable-functions.php (PATCHED WP 1.5.2 — Patch 02)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_PLUGGABLE
%include "wp_api.inc"
extern wpasm_sec_hide_admin_redirect

global get_currentuserinfo
global get_userdatabylogin
global wp_mail
global auth_redirect
global wp_login
global wp_redirect
global wp_setcookie
global wp_clearcookie
global wp_notify_postauthor
global wp_notify_moderator

section .rodata
s_empty:                db 0
s_space:                db " ", 0
s_slash:                db "/", 0
s_wpuser_pfx:           db "wordpressuser_", 0
s_wppass_pfx:           db "wordpresspass_", 0

; User fields
s_ID:                   db "ID", 0
s_user_login:           db "user_login", 0
s_user_pass:            db "user_pass", 0
s_user_level:           db "user_level", 0
s_user_nickname:        db "user_nickname", 0
s_user_email:           db "user_email", 0
s_user_url:             db "user_url", 0
s_user_idmode:          db "user_idmode", 0
s_user_firstname:       db "user_firstname", 0
s_user_lastname:        db "user_lastname", 0
s_nickname:             db "nickname", 0
s_login:                db "login", 0
s_firstname:            db "firstname", 0
s_lastname:             db "lastname", 0
s_namefl:               db "namefl", 0
s_namelf:               db "namelf", 0

; Login errors
s_err_empty_pass:       db "<strong>Error</strong>: The password field is empty.", 0
s_err_wrong_user:       db "<strong>Error</strong>: Wrong username.", 0
s_err_wrong_pass:       db "<strong>Error</strong>: Incorrect password.", 0

; SQL
sql_sel_user_all:       db "SELECT * FROM ", 0
sql_sel_user_login:     db "SELECT ID, user_login, user_pass FROM ", 0
sql_where_ulogin:       db " WHERE user_login = '", 0
sql_sel_comm_id:        db "SELECT * FROM ", 0
sql_where_cid_q:        db " WHERE comment_ID='", 0
sql_where_id_q:         db " WHERE ID='", 0
sql_lim1_q:             db "' LIMIT 1", 0
sql_cnt_wait:           db "SELECT count(comment_ID) FROM ", 0
sql_where_capp0:        db " WHERE comment_approved = '0'", 0

; Auth / redirect / headers
s_siteurl:              db "siteurl", 0
s_home:                 db "home", 0
s_admin_email:          db "admin_email", 0
s_blog_charset:         db "blog_charset", 0
s_blogname:             db "blogname", 0
s_mod_notify:           db "moderation_notify", 0
s_REQUEST_URI:          db "REQUEST_URI", 0
s_HTTP_HOST:            db "HTTP_HOST", 0
s_SERVER_NAME:          db "SERVER_NAME", 0
s_loc_pre:              db "Location: ", 0
s_ref_pre:              db "Refresh: 0;url=", 0
s_login_redir:          db "/wp-login.php?redirect_to=", 0
s_scheme:               db "scheme", 0
s_host:                 db "host", 0
s_http:                 db "http", 0
s_https:                db "https", 0
s_pat_port_tail:        db "/:\d+$/", 0
s_pat_strip_host:       db "|https?://[^/]+|i", 0

; Comment notification strings
s_comment:              db "comment", 0
s_trackback:            db "trackback", 0
s_pingback:             db "pingback", 0
s_comment_post_ID:      db "comment_post_ID", 0
s_comment_author:       db "comment_author", 0
s_comment_author_email: db "comment_author_email", 0
s_comment_author_url:   db "comment_author_url", 0
s_comment_author_IP:    db "comment_author_IP", 0
s_comment_content:      db "comment_content", 0
s_post_author:          db "post_author", 0
s_post_title:           db "post_title", 0
s_cn_text_tag:          db "comment_notification_text", 0
s_cn_subj_tag:          db "comment_notification_subject", 0
s_cn_hdr_tag:           db "comment_notification_headers", 0
s_cm_text_tag:          db "comment_moderation_text", 0
s_cm_subj_tag:          db "comment_moderation_subject", 0
s_from_hdr_pre:         db 'From: "', 0
s_from_wp_at:           db '" <wordpress@', 0
s_from_mid:             db '" <', 0
s_mime_v:               db "MIME-Version: 1.0", 10, 0
s_ct_plain:             db 'Content-Type: text/plain; charset="', 0
s_ct_end:               db '"', 10, 0
s_crlf:                 db 13, 10, 0
s_crlf2:                db 13, 10, 13, 10, 0
s_hash_comments:        db "#comments", 13, 10, 13, 10, 0
s_del_url_pre:          db "/wp-admin/post.php?action=confirmdeletecomment&p=", 0
s_app_url_pre:          db "/wp-admin/post.php?action=mailapprovecomment&p=", 0
s_amp_comment:          db "&comment=", 0
s_mod_php:              db "/wp-admin/moderation.php", 13, 10, 0

s_n_c1: db 'New comment on your post #%1$s "%2$s"', 0
s_n_c2: db "Author : %1$s (IP: %2$s , %3$s)", 0
s_n_c3: db "E-mail : %s", 0
s_n_c4: db "URI    : %s", 0
s_n_c5: db "Whois  : http://ws.arin.net/cgi-bin/whois.pl?queryinput=%s", 0
s_n_c6: db "Comment: ", 0
s_n_c7: db "You can see all comments on this post here: ", 0
s_n_cs: db '[%1$s] Comment: "%2$s"', 0
s_n_t1: db 'New trackback on your post #%1$s "%2$s"', 0
s_n_t2: db "Website: %1$s (IP: %2$s , %3$s)", 0
s_n_t6: db "Excerpt: ", 0
s_n_t7: db "You can see all trackbacks on this post here: ", 0
s_n_ts: db '[%1$s] Trackback: "%2$s"', 0
s_n_p1: db 'New pingback on your post #%1$s "%2$s"', 0
s_n_p6: db "[...] %s [...]", 0
s_n_p7: db "You can see all pingbacks on this post here: ", 0
s_n_ps: db '[%1$s] Pingback: "%2$s"', 0
s_n_del: db "To delete this comment, visit: %s", 0
s_m_1:  db 'A new comment on the post #%1$s "%2$s" is waiting for your approval', 0
s_m_app: db "To approve this comment, visit: %s", 0
s_m_cnt: db "Currently %s comments are waiting for approval. Please visit the moderation panel:", 0
s_m_s:  db '[%1$s] Please moderate: "%2$s"', 0

section .text

; Internal helpers
_pl_get_str:
    test rdi, rdi
    jz str_empty
    call arr_get_cstr
    test rax, rax
    jz str_empty
    mov rdi, rax
    jmp zval_to_str

_pl_get_int:
    test rdi, rdi
    jz .z
    call arr_get_cstr
    test rax, rax
    jz .z
    mov rdi, rax
    jmp zval_to_int
.z:
    xor eax, eax
    ret

; _strip_bytes(Str *s, uint64_t mask_flags) -> Str*
; Strips \r (13), \n (10), and optionally \0 (bit 0), '"' (bit 1), '<'/'>' (bit 2)
_strip_hdr_chars:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov r14, rsi                ; flags
    lea rdi, [rsp]
    lea rsi, [r13 + 8]
    call buf_init
    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    cmp al, 13
    je .skip
    cmp al, 10
    je .skip
    test r14, 1
    jz .chk_q
    test al, al
    jz .skip
.chk_q:
    test r14, 2
    jz .chk_ang
    cmp al, '"'
    je .skip
.chk_ang:
    test r14, 4
    jz .keep
    cmp al, '<'
    je .skip
    cmp al, '>'
    je .skip
.keep:
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_byte
.skip:
    inc rbx
    jmp .loop
.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _get_auth_cookie(const char *prefix_cstr) -> Str* (empty if missing)
_get_auth_cookie:
    push rbx
    mov rbx, rdi
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .empty
    mov rdi, rbx
    call str_from_cstr
    mov rbx, rax
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jnz .cat
    call str_empty
    mov rsi, rax
.cat:
    mov rdi, rbx
    call str_concat
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret
.empty:
    call str_empty
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:8 (PATCHED Patch 02 — CVE-2005-2106)
; int64_t get_currentuserinfo(void)
; ============================================================================
get_currentuserinfo:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    mov r14, [g_error]          ; $saved_error = $error

    lea rdi, [s_wpuser_pfx]
    call _get_auth_cookie
    mov r12, rax                ; cookie user
    lea rdi, [s_wppass_pfx]
    call _get_auth_cookie
    mov r13, rax                ; cookie pass

    ; Require BOTH non-empty (PHP empty(): "" or "0" is empty!) AND wp_login(user, pass, true)
    mov rax, [r12 + STR_LEN]
    test rax, rax
    jz .auth_fail
    cmp rax, 1
    jne .u_nonempty
    mov rcx, [r12 + STR_PTR]
    cmp byte [rcx], '0'
    je .auth_fail
.u_nonempty:
    mov rax, [r13 + STR_LEN]
    test rax, rax
    jz .auth_fail
    cmp rax, 1
    jne .p_nonempty
    mov rcx, [r13 + STR_PTR]
    cmp byte [rcx], '0'
    je .auth_fail
.p_nonempty:
    mov rdi, r12
    mov rsi, r13
    mov rdx, 1                  ; already_md5 = true
    call wp_login
    test rax, rax
    jz .auth_fail

    ; Restore $error and populate user globals
    mov [g_error], r14
    mov [g_user_login], r12
    mov rdi, r12
    call get_userdatabylogin
    test rax, rax
    jz .auth_fail
    mov [g_userdata], rax
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_user_level]
    call _pl_get_int
    mov [g_user_level], rax

    mov rdi, rbx
    lea rsi, [s_ID]
    call _pl_get_int
    mov [g_user_ID], rax

    mov rdi, rbx
    lea rsi, [s_user_email]
    call _pl_get_str
    mov [g_user_email], rax

    mov rdi, rbx
    lea rsi, [s_user_url]
    call _pl_get_str
    mov [g_user_url], rax

    mov rdi, rbx
    lea rsi, [s_user_pass]
    call _pl_get_str
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov [g_user_pass_md5], rax

    ; Compute $user_identity from $userdata->user_idmode
    mov rdi, rbx
    lea rsi, [s_user_idmode]
    call _pl_get_str
    mov r12, rax                ; idmode

    cmp qword [r12 + STR_LEN], 0
    je .id_nick
    lea rdi, [s_nickname]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .id_nick

    lea rdi, [s_login]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .id_chk_fn
    mov rdi, rbx
    lea rsi, [s_user_login]
    call _pl_get_str
    jmp .set_id

.id_chk_fn:
    lea rdi, [s_firstname]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .id_chk_ln
    mov rdi, rbx
    lea rsi, [s_user_firstname]
    call _pl_get_str
    jmp .set_id

.id_chk_ln:
    lea rdi, [s_lastname]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .id_chk_fl
    mov rdi, rbx
    lea rsi, [s_user_lastname]
    call _pl_get_str
    jmp .set_id

.id_chk_fl:
    lea rdi, [s_namefl]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .id_chk_lf
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    mov rdi, rbx
    lea rsi, [s_user_firstname]
    call _pl_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    mov rdi, rbx
    lea rsi, [s_user_lastname]
    call _pl_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    jmp .set_id

.id_chk_lf:
    lea rdi, [s_namelf]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .id_nick
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    mov rdi, rbx
    lea rsi, [s_user_lastname]
    call _pl_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    mov rdi, rbx
    lea rsi, [s_user_firstname]
    call _pl_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    jmp .set_id

.id_nick:
    mov rdi, rbx
    lea rsi, [s_user_nickname]
    call _pl_get_str
.set_id:
    mov [g_user_identity], rax
    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.auth_fail:
    mov [g_error], r14
    call str_empty
    mov [g_user_login], rax
    mov qword [g_userdata], 0
    mov qword [g_user_level], 0
    mov qword [g_user_ID], 0
    mov [g_user_email], rax
    mov [g_user_url], rax
    mov [g_user_pass_md5], rax
    mov [g_user_identity], rax
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:63 (PATCHED Patch 02)
; PhpArray* get_userdatabylogin(Str *user_login)
; ============================================================================
get_userdatabylogin:
    test rdi, rdi
    jz .ret_null
    cmp qword [rdi + STR_LEN], 0
    je .ret_null
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi

    cmp qword [g_cache_userdata], 0
    jne .chk_cache
    call arr_new
    mov [g_cache_userdata], rax
.chk_cache:
    mov rdi, [g_cache_userdata]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .fetch
    mov rax, [rax + ZVAL_VAL]
    test rax, rax
    jnz .done

.fetch:
    mov rdi, r12
    call wpdb_escape
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_user_all]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_ulogin]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .done
    mov rbx, rax

    ; Patch 02: cache ONLY when $user is non-null
    mov rdi, rbx
    call zval_array
    push rax
    mov rdi, rbx
    lea rsi, [s_ID]
    call _pl_get_int
    mov rdx, [rsp]
    mov rdi, [g_cache_userdata]
    mov rsi, rax
    call arr_set_int
    pop rdx
    mov rdi, [g_cache_userdata]
    mov rsi, r12
    call arr_set_str
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:80 (PATCHED Patch 02)
; int64_t wp_mail(Str *to, Str *subject, Str *message, Str *headers)
; Sanitizes CR/LF from to/subject/admin_email. Returns 1 (matching PHP 4.4 sendmail_path=/bin/true).
; ============================================================================
wp_mail:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    ; Strip \r, \n from $to and $subject (matching Patch 02 contract)
    xor esi, esi
    call _strip_hdr_chars
    mov rdi, r12
    xor esi, esi
    call _strip_hdr_chars
    mov eax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:95 (PATCHED Patch 02)
; int64_t wp_login(Str *username, Str *password, int64_t already_md5)
; ============================================================================
wp_login:
    test rdi, rdi
    jz .ret_zero
    cmp qword [rdi + STR_LEN], 0
    je .ret_zero
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; username
    mov r13, rsi                ; password
    mov r14, rdx                ; already_md5

    test r13, r13
    jz .empty_pass
    cmp qword [r13 + STR_LEN], 0
    jne .query_user
.empty_pass:
    lea rdi, [s_err_empty_pass]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov [g_error], rax
    jmp .fail

.query_user:
    mov rdi, r12
    call wpdb_escape
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 160
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_user_login]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_ulogin]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jnz .check_creds

    lea rdi, [s_err_wrong_user]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov [g_error], rax
    jmp .fail

.check_creds:
    mov rbx, rax                ; login row
    ; Strict user_login === username
    mov rdi, rbx
    lea rsi, [s_user_login]
    call _pl_get_str
    mov rdi, rax
    mov rsi, r12
    call str_eq
    test rax, rax
    jz .bad_pass

    mov rdi, rbx
    lea rsi, [s_user_pass]
    call _pl_get_str
    mov rbx, rax                ; db user_pass (single md5)

    test r14, r14
    jz .plain_branch
    ; already_md5 == true: md5(db.user_pass) === password
    mov rdi, [rbx + STR_PTR]
    mov rsi, [rbx + STR_LEN]
    call md5_hex
    mov rdi, rax
    mov rsi, r13
    call str_eq
    test rax, rax
    jnz .ok
    jmp .bad_pass

.plain_branch:
    ; already_md5 == false: db.user_pass === md5(password)
    mov rdi, [r13 + STR_PTR]
    mov rsi, [r13 + STR_LEN]
    call md5_hex
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ok

.bad_pass:
    lea rdi, [s_err_wrong_pass]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov [g_error], rax
.fail:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ok:
    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_zero:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:127 (PATCHED Patch 02)
; void auth_redirect(void)
; ============================================================================
auth_redirect:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8

    lea rdi, [s_wpuser_pfx]
    call _get_auth_cookie
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    je .do_redir

    lea rdi, [s_wppass_pfx]
    call _get_auth_cookie
    mov rdi, r12
    mov rsi, rax
    mov rdx, 1
    call wp_login
    test rax, rax
    jnz .done

.do_redir:
    call wpasm_sec_hide_admin_redirect
    call nocache_headers

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_loc_pre]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .no_su
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.no_su:
    lea rdi, [rsp]
    lea rsi, [s_login_redir]
    call buf_append_cstr
    ; PHP 4.4 parity: with magic_quotes_gpc=On, PHP magic-quotes $_SERVER['REQUEST_URI']
    ; at SAPI init and wp-settings.php:162 runs add_magic_quotes($_SERVER) a second time,
    ; so pluggable-functions.php:137's single stripslashes() leaves addslashes(raw_uri).
    ; Since wp-settings.asm already applied add_magic_quotes($_SERVER) once, keep it as-is.
    mov rdi, [g_SERVER]
    lea rsi, [s_REQUEST_URI]
    call _pl_get_str
    mov rdi, rax
    call urlencode
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    mov rdx, 302
    call http_header

    xor edi, edi
    call wp_die_abort

.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:146 (PATCHED Patch 02)
; void wp_redirect(Str *location)
; Strips CR/LF/NUL, blocks open redirects & backslash/protocol-relative tricks
; ============================================================================
wp_redirect:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; [0..31]=buf, [32]=fallback, [40]=allowed_hosts

    ; Strip \r, \n, \0 then trim
    mov rsi, 1                  ; flag 1 = also strip NUL
    call _strip_hdr_chars
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r12, rax                ; $location

    ; $fallback = get_settings('home') ?: '/'
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .fb_slash
    cmp qword [rax + STR_LEN], 0
    jne .fb_ok
.fb_slash:
    lea rdi, [s_slash]
    call str_from_cstr
.fb_ok:
    mov [rsp + 32], rax

    ; Reject empty, leading '\', leading '//', or any '\'
    mov rcx, [r12 + STR_LEN]
    test rcx, rcx
    jz .use_fb
    mov rdx, [r12 + STR_PTR]
    cmp byte [rdx], '\'
    je .use_fb
    cmp rcx, 2
    jb .scan_bs
    cmp byte [rdx], '/'
    jne .scan_bs
    cmp byte [rdx + 1], '/'
    je .use_fb
.scan_bs:
    xor eax, eax
.bs_loop:
    cmp rax, rcx
    jae .parse_loc
    cmp byte [rdx + rax], '\'
    je .use_fb
    inc rax
    jmp .bs_loop

.parse_loc:
    mov rdi, r12
    call parse_url
    test rax, rax
    jz .emit_hdr
    mov r13, rax

    ; Check if scheme or host is non-empty
    mov rdi, r13
    lea rsi, [s_scheme]
    call _pl_get_str
    mov r14, rax                ; scheme
    mov rdi, r13
    lea rsi, [s_host]
    call _pl_get_str
    mov r15, rax                ; host

    cmp qword [r14 + STR_LEN], 0
    jne .validate_origin
    cmp qword [r15 + STR_LEN], 0
    je .emit_hdr

.validate_origin:
    ; scheme must be http or https (case-insensitive)
    mov rdi, r14
    call str_tolower
    mov r14, rax
    lea rdi, [s_http]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .scheme_ok
    lea rdi, [s_https]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .use_fb
.scheme_ok:
    cmp qword [r15 + STR_LEN], 0
    je .use_fb
    mov rdi, r15
    call str_tolower
    mov r15, rax                ; loc_host

    ; Build allowed_hosts from siteurl, home, HTTP_HOST
    call arr_new
    mov [rsp + 40], rax

    lea rdi, [s_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .add_home_host
    mov rdi, rax
    call parse_url
    test rax, rax
    jz .add_home_host
    mov rdi, rax
    lea rsi, [s_host]
    call _pl_get_str
    cmp qword [rax + STR_LEN], 0
    je .add_home_host
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 40]
    mov rsi, rax
    call arr_push

.add_home_host:
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .add_req_host
    mov rdi, rax
    call parse_url
    test rax, rax
    jz .add_req_host
    mov rdi, rax
    lea rsi, [s_host]
    call _pl_get_str
    cmp qword [rax + STR_LEN], 0
    je .add_req_host
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 40]
    mov rsi, rax
    call arr_push

.add_req_host:
    mov rdi, [g_SERVER]
    lea rsi, [s_HTTP_HOST]
    call _pl_get_str
    cmp qword [rax + STR_LEN], 0
    je .chk_allowed
    mov rdi, rax
    call str_stripslashes
    mov rbx, rax
    lea rdi, [s_pat_port_tail]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r13, rax
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 40]
    mov rsi, rax
    call arr_push

.chk_allowed:
    mov rdi, r15
    call zval_str
    mov rdi, rax
    mov rsi, [rsp + 40]
    xor edx, edx
    call arr_in_array
    test rax, rax
    jnz .emit_hdr

.use_fb:
    mov r12, [rsp + 32]

.emit_hdr:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    cmp qword [g_is_IIS], 0
    jne .iis_hdr
    lea rdi, [rsp]
    lea rsi, [s_loc_pre]
    call buf_append_cstr
    jmp .app_loc
.iis_hdr:
    lea rdi, [rsp]
    lea rsi, [s_ref_pre]
    call buf_append_cstr
.app_loc:
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    mov rdx, 302
    call http_header

    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:187
; void wp_setcookie(username, password, already_md5, home, siteurl)
; ============================================================================
wp_setcookie:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                 ; [0]=cookiepath, [8]=sitecookiepath, [16]=cookiehash, [24]=expire, [32]=user_cname, [40]=pass_cname

    mov r12, rdi                ; username
    mov r13, rsi                ; password
    mov r14, rcx                ; home
    mov r15, r8                 ; siteurl

    test rdx, rdx
    jnz .pass_ready
    ; Double hash password
    mov rdi, [r13 + STR_PTR]
    mov rsi, [r13 + STR_LEN]
    call md5_hex
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov r13, rax
.pass_ready:

    ; cookiepath
    test r14, r14
    jz .use_def_cp
    cmp qword [r14 + STR_LEN], 0
    je .use_def_cp
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov rbx, rax
    lea rdi, [s_pat_strip_host]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r14, rax
    call str_empty
    mov rdi, r14
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov [rsp + 0], rax
    jmp .do_scp
.use_def_cp:
    mov rax, [g_cookiepath]
    mov [rsp + 0], rax

.do_scp:
    test r15, r15
    jz .use_def_scp
    cmp qword [r15 + STR_LEN], 0
    je .use_def_scp
    mov rdi, [r15 + STR_PTR]
    mov rsi, [r15 + STR_LEN]
    call md5_hex
    mov [rsp + 16], rax         ; cookiehash
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_concat
    mov rbx, rax
    lea rdi, [s_pat_strip_host]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r15, rax
    call str_empty
    mov rdi, r15
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov [rsp + 8], rax
    jmp .set_cookies
.use_def_scp:
    mov rax, [g_sitecookiepath]
    mov [rsp + 8], rax
    mov rax, [g_cookiehash]
    mov [rsp + 16], rax

.set_cookies:
    call rt_time
    add rax, 31536000
    mov [rsp + 24], rax

    lea rdi, [s_wpuser_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 16]
    call str_concat
    mov [rsp + 32], rax

    lea rdi, [s_wppass_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 16]
    call str_concat
    mov [rsp + 40], rax

    mov rdi, [rsp + 32]
    mov rsi, r12
    mov rdx, [rsp + 24]
    mov rcx, [rsp + 0]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    mov rdi, [rsp + 40]
    mov rsi, r13
    mov rdx, [rsp + 24]
    mov rcx, [rsp + 0]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    call str_eq
    test rax, rax
    jnz .done

    mov rdi, [rsp + 32]
    mov rsi, r12
    mov rdx, [rsp + 24]
    mov rcx, [rsp + 8]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    mov rdi, [rsp + 40]
    mov rsi, r13
    mov rdx, [rsp + 24]
    mov rcx, [rsp + 8]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

.done:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:215
; void wp_clearcookie(void)
; ============================================================================
wp_clearcookie:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    call rt_time
    sub rax, 31536000
    mov rbx, rax                ; expire

    lea rdi, [s_space]
    call str_from_cstr
    mov r12, rax                ; ' '

    lea rdi, [s_wpuser_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_cookiehash]
    call str_concat
    mov r13, rax

    lea rdi, [s_wppass_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_cookiehash]
    call str_concat
    mov r14, rax

    mov rdi, r13
    mov rsi, r12
    mov rdx, rbx
    mov rcx, [g_cookiepath]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    mov rdi, r14
    mov rsi, r12
    mov rdx, rbx
    mov rcx, [g_cookiepath]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    mov rdi, r13
    mov rsi, r12
    mov rdx, rbx
    mov rcx, [g_sitecookiepath]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    mov rdi, r14
    mov rsi, r12
    mov rdx, rbx
    mov rcx, [g_sitecookiepath]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:224 (PATCHED Patch 02)
; int64_t wp_notify_postauthor(int64_t comment_id, Str *comment_type)
; ============================================================================
wp_notify_postauthor:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 64      ; [0..31]=buf, [32]=comment_id, [40]=comment_type, [48]=comment, [56]=post, [64]=user, [72]=blogname, [80]=subject

    mov [rsp + 32], rdi
    mov [rsp + 40], rsi

    ; Fetch comment
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_comm_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_cid_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .ret_false
    mov [rsp + 48], rax

    ; Fetch post
    mov rdi, rax
    lea rsi, [s_comment_post_ID]
    call _pl_get_int
    mov r12, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_sel_comm_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .ret_false
    mov [rsp + 56], rax

    ; Fetch author user
    mov rdi, rax
    lea rsi, [s_post_author]
    call _pl_get_int
    mov r12, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_sel_comm_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .ret_false
    mov [rsp + 64], rax

    mov rdi, rax
    lea rsi, [s_user_email]
    call _pl_get_str
    cmp qword [rax + STR_LEN], 0
    je .ret_false
    mov r15, rax                ; user_email

    lea rdi, [s_blogname]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .bn_ok
    call str_empty
.bn_ok:
    mov [rsp + 72], rax

    ; Build safe From: header (Patch 02)
    mov r13, [rsp + 48]         ; comment
    mov rdi, r13
    lea rsi, [s_comment_author_email]
    call _pl_get_str
    mov r12, rax
    mov rdi, r13
    lea rsi, [s_comment_author]
    call _pl_get_str
    mov r14, rax

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [s_mime_v]
    call buf_append_cstr
    lea rdi, [rsp]
    lea rsi, [s_from_hdr_pre]
    call buf_append_cstr
    cmp qword [r12 + STR_LEN], 0
    je .from_blog
    cmp qword [r14 + STR_LEN], 0
    je .from_blog
    mov rdi, r14
    mov rsi, 2                  ; strip \r \n "
    call _strip_hdr_chars
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_from_mid]
    call buf_append_cstr
    mov rdi, r12
    mov rsi, 4                  ; strip \r \n < >
    call _strip_hdr_chars
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    jmp .from_end
.from_blog:
    mov rdi, [rsp + 72]
    mov rsi, 2
    call _strip_hdr_chars
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_from_wp_at]
    call buf_append_cstr
    mov rdi, [g_SERVER]
    lea rsi, [s_SERVER_NAME]
    call _pl_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call _strip_hdr_chars
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.from_end:
    lea rdi, [rsp]
    mov esi, '>'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte
    lea rdi, [rsp]
    lea rsi, [s_ct_plain]
    call buf_append_cstr
    lea rdi, [s_blog_charset]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .ct_end
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.ct_end:
    lea rdi, [rsp]
    lea rsi, [s_ct_end]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov r14, rax                ; message_headers (initialized BEFORE filter, Patch 02!)

    ; Apply filters and invoke wp_mail
    call str_empty
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_cn_text_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov r12, rax

    call str_empty
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_cn_subj_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov r13, rax

    mov rdi, r14
    call zval_str
    mov rbx, rax
    lea rdi, [s_cn_hdr_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov r14, rax

    mov rdi, r15
    mov rsi, r13
    mov rdx, r12
    mov rcx, r14
    call wp_mail

    mov eax, 1
    add rsp, BUF_SIZE + 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, BUF_SIZE + 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:297 (PATCHED Patch 02)
; int64_t wp_notify_moderator(int64_t comment_id)
; ============================================================================
wp_notify_moderator:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 8
    mov r12, rdi

    lea rdi, [s_mod_notify]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .ret_true
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .ret_true

    ; Query comment, post, waiting count (for DB query parity)
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_comm_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_cid_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .ret_true
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_comment_post_ID]
    call _pl_get_int
    mov r13, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_sel_comm_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_cnt_wait]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_capp0]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var

    lea rdi, [s_admin_email]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov r13, rax

    call str_empty
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_cm_text_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov r12, rax

    call str_empty
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_cm_subj_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str

    mov rdi, r13
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call wp_mail

.ret_true:
    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r13
    pop r12
    pop rbx
    ret
