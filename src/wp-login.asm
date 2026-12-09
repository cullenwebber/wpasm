; ============================================================================
; src/wp-login.asm — User Login, Logout & Password Reset [PATCHED]
; Ported from reference/wp-patched/wp-login.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_LOGIN
%include "a6_internal.inc"
extern wpasm_sec_block_default_login
extern wpasm_sec_check_lockout
extern wpasm_sec_on_login_fail
extern wpasm_sec_on_login_success
extern wpasm_sec_get_login_path
extern wpasm_sec_get_login_rel

section .rodata
k_action:               db "action", 0
k_user_login:           db "user_login", 0
k_user_email:           db "user_email", 0
k_user_level:           db "user_level", 0
k_email:                db "email", 0
k_key:                  db "key", 0
k_log:                  db "log", 0
k_pwd:                  db "pwd", 0
k_redirect_to:          db "redirect_to", 0
k_http_raw_post:        db "HTTP_RAW_POST_DATA", 0
k_content_type:         db "CONTENT_TYPE", 0
s_multipart_ct:         db "multipart/form-data", 0
s_urlenc_ct:            db "application/x-www-form-urlencoded", 0

s_logout:               db "logout", 0
s_lostpassword:         db "lostpassword", 0
s_retrievepassword:     db "retrievepassword", 0
s_resetpass:            db "resetpass", 0
s_wp_login_php:         db "wp-login.php", 0
s_wp_admin_slash:       db "wp-admin/", 0
s_profile_sfx:          db "/wp-admin/profile.php", 0
s_siteurl:              db "siteurl", 0
s_blogname:             db "blogname", 0
s_admin_email:          db "admin_email", 0
s_users_can_reg:        db "users_can_register", 0
s_html_type:            db "html_type", 0
s_charset:              db "charset", 0
s_home:                 db "home", 0
s_wpurl:                db "wpurl", 0
s_ck_user_pfx:          db "wordpressuser_", 0
s_ck_pass_pfx:          db "wordpresspass_", 0

; Headers
s_hdr_expires:          db "Expires: Wed, 11 Jan 1984 05:00:00 GMT", 0
s_hdr_lastmod_pfx:      db "Last-Modified: ", 0
s_hdr_gmt:              db " GMT", 0
s_dt_fmt_hdr:           db "D, d M Y H:i:s", 0
s_hdr_cc:               db "Cache-Control: no-cache, must-revalidate", 0
s_hdr_cc_logout:        db "Cache-Control: no-cache, must-revalidate, max-age=0", 0
s_hdr_pragma:           db "Pragma: no-cache", 0
s_hdr_ct_pfx:           db "Content-Type: ", 0
s_hdr_ct_cs:            db "; charset=", 0

; Regexes
s_pat_redir:            db "|[^a-z0-9-~+_.?#=&;,/:]|i", 0
s_pat_key:              db "/[^a-z0-9]/i", 0

; Hooks
s_a_wp_logout:          db "wp_logout", 0
s_a_lost_password:      db "lost_password", 0
s_a_retreive_pw:        db "retreive_password", 0
s_a_retrieve_pw:        db "retrieve_password", 0
s_a_pw_reset:           db "password_reset", 0
s_a_wp_auth:            db "wp_authenticate", 0
s_a_wp_login:           db "wp_login", 0

; SQL
s_sql_upd_key1:         db "UPDATE ", 0
s_sql_upd_key2:         db " SET user_activation_key = '", 0
s_sql_upd_key3:         db "' WHERE user_login = '", 0
s_sql_quote:            db "'", 0
s_sql_sel_key1:         db "SELECT * FROM ", 0
s_sql_sel_key2:         db " WHERE user_activation_key = '", 0
s_sql_upd_pw1:          db "UPDATE ", 0
s_sql_upd_pw2:          db " SET user_pass = MD5('", 0
s_sql_upd_pw3:          db "'), user_activation_key = '' WHERE user_login = '", 0

; Translatable messages & templates
m_lost_pw:              db "Lost Password", 0
m_lost_intro:           db "Please enter your information here. We will send you a new password.", 0
m_username_col:         db "Username:", 0
m_email_col:            db "E-mail:", 0
m_retrieve_pw:          db "Retrieve Password", 0
m_are_you_lost:         db "Are you lost?", 0
m_back_to_blog:         db "Back to blog", 0
m_register:             db "Register", 0
m_login:                db "Login", 0
m_password_col:         db "Password:", 0
m_pw_lost_found:        db "Password Lost and Found", 0
m_lost_your_pw:         db "Lost your password?", 0
m_sess_expired:         db "Your session has expired.", 0
m_no_user_fmt:          db 'Sorry, that user does not seem to exist in our database. Perhaps you have the wrong username or e-mail address? <a href="%s">Try again</a>.', 0
s_lostpw_url:           db "wp-login.php?action=lostpassword", 0
m_reset_intro:          db "Someone has asked to reset the password for the following site and username.", 0
m_user_fmt:             db "Username: %s", 0
m_pass_fmt:             db "Password: %s", 0
m_reset_instr:          db "To reset your password visit the following address, otherwise just ignore this email and nothing will happen.", 0
s_reset_url_mid:        db "/wp-login.php?action=resetpass&key=", 0
s_login_url_sfx:        db "/wp-login.php", 0
m_subj_reset:           db "[%s] Password Reset", 0
m_subj_newpw:           db "[%s] Your new password", 0
m_subj_adm:             db "[%s] Password Lost/Change", 0
m_adm_body:             db "Password Lost and Changed for user: %s", 0
m_mail_fail1:           db "The e-mail could not be sent.", 0
m_mail_fail2:           db "Possible reason: your host may have disabled the mail() function...", 0
m_mail_ok_fmt:          db "The e-mail was sent successfully to %s's e-mail address.", 0
m_newpw_in_mail:        db "Your new password is in the mail.", 0
m_check_email:          db "Check your e-mail first, of course", 0
m_click_login:          db "Click here to login!", 0
m_invalid_key:          db "Sorry, that key does not appear to be valid.", 0
s_crlf:                 db 13, 10, 0
s_crlf2:                db 13, 10, 13, 10, 0
s_p_open:               db "<p>", 0
s_br_nl:                db "<br />", 10, 0
s_br:                   db "<br />", 0
s_p_close:              db "</p>", 0
s_login_a1:             db "<a href='wp-login.php' title='", 0
s_login_a2:             db "'>", 0
s_login_a3:             db "</a></p>", 0
s_err_div_o:            db "<div id='login_error'>", 0
s_err_div_c:            db "</div>", 0

; Exact HTML fragments for lostpassword (wp-login.php:39-86)
h_lp_1: db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
        db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
        db '<head>', 10, 9, '<title>WPASM &raquo; ', 0
h_lp_2: db '</title>', 10, 9, '<meta http-equiv="Content-Type" content="', 0
h_lp_3: db '; charset=', 0
h_lp_4: db '" />', 10, 9, '<link rel="stylesheet" href="', 0
h_lp_5: db '/wp-admin/wp-admin.css" type="text/css" />', 10
        db 9, '<script type="text/javascript">', 10
        db 9, 'function focusit() {', 10
        db 9, 9, '// focus on first input field', 10
        db 9, 9, "document.getElementById('user_login').focus();", 10
        db 9, '}', 10
        db 9, 'window.onload = focusit;', 10
        db 9, '</script>', 10
        db 9, '<style type="text/css">', 10
        db 9, '#user_login, #email, #submit {', 10
        db 9, 9, 'font-size: 1.7em;', 10
        db 9, '}', 10
        db 9, '</style>', 10
        db '</head>', 10
        db '<body>', 10
        db '<div id="login">', 10
        db '<h1><a href="http://wordpress.org/">WPASM</a></h1>', 10
        db '<p>', 0
h_lp_6: db '</p>', 10, 0
h_lp_7: db 10, '<form name="lostpass" action="wp-login.php" method="post" id="lostpass">', 10
        db '<p>', 10
        db '<input type="hidden" name="action" value="retrievepassword" />', 10
        db '<label>', 0
h_lp_8: db '<br />', 10
        db '<input type="text" name="user_login" id="user_login" value="" size="20" tabindex="1" /></label></p>', 10
        db '<p><label>', 0
h_lp_9: db '<br />', 10
        db '<input type="text" name="email" id="email" value="" size="25" tabindex="2" /></label><br />', 10
        db '</p>', 10
        db '<p class="submit"><input type="submit" name="submit" id="submit" value="', 0
h_lp_10: db ' &raquo;" tabindex="3" /></p>', 10
         db '</form>', 10
         db '<ul>', 10, 9, '<li><a href="', 0
h_lp_11: db '" title="', 0
h_lp_12: db '">&laquo; ', 0
h_lp_13: db '</a></li>', 10, 0
h_lp_reg1: db 9, '<li><a href="', 0
h_lp_reg2: db '/wp-register.php">', 0
h_lp_log2: db '/wp-login.php">', 0
h_lp_end:  db '</ul>', 10, '</div>', 10, '</body>', 10, '</html>', 10, 0

; Exact HTML fragments for login form (wp-login.php:206-251, verified vs 26_login_form_get.json)
h_lg_1: db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
        db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
        db '<head>', 10, 9, '<title>WPASM &rsaquo; ', 0
h_lg_5: db '/wp-admin/wp-admin.css" type="text/css" />', 10
        db 9, '<script type="text/javascript">', 10
        db 9, 'function focusit() {', 10
        db 9, 9, "document.getElementById('log').focus();", 10
        db 9, '}', 10
        db 9, 'window.onload = focusit;', 10
        db 9, '</script>', 10
        db 9, '<style type="text/css">', 10
        db 9, '#log, #pwd, #submit {', 10
        db 9, 9, 'font-size: 1.7em;', 10
        db 9, '}', 10
        db 9, '</style>', 10
        db '</head>', 10
        db '<body>', 10, 10
        db '<div id="login">', 10
        db '<h1><a href="http://wordpress.org/">WPASM</a></h1>', 10, 0
h_lg_6a: db 10, '<form name="loginform" id="loginform" action="', 0
h_lg_6b: db '" method="post">', 10, '<p><label>', 0
h_lg_7: db '<br /><input type="text" name="log" id="log" value="" size="20" tabindex="1" /></label></p>', 10
        db '<p><label>', 0
h_lg_8: db '<br /> <input type="password" name="pwd" id="pwd" value="" size="20" tabindex="2" /></label></p>', 10
        db '<p class="submit">', 10
        db 9, '<input type="submit" name="submit" id="submit" value="', 0
h_lg_9: db ' &raquo;" tabindex="3" />', 10
        db 9, '<input type="hidden" name="redirect_to" value="', 0
h_lg_10: db '" />', 10, '</p>', 10, '</form>', 10, '<ul>', 10, 9, '<li><a href="', 0
h_lg_lp1: db 9, '<li><a href="', 0
h_lg_lp2: db '?action=lostpassword" title="', 0
h_lg_lp3: db '">', 0
h_lg_end: db '</ul>', 10, '</div>', 10, 10, '</body>', 10, '</html>', 10, 0

section .text

; Helper: _login_send_nocache_headers(int64_t is_logout)
_login_send_nocache_headers:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi

    lea rdi, [s_hdr_expires]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; Last-Modified: gmdate('D, d M Y H:i:s') . ' GMT'
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_hdr_lastmod_pfx]
    call buf_append_cstr
    call rt_time
    push rax
    lea rdi, [s_dt_fmt_hdr]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    call rt_gmdate
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_hdr_gmt]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    test rbx, rbx
    jnz .cc_out
    lea rdi, [s_hdr_cc]
    jmp .cc_send
.cc_out:
    lea rdi, [s_hdr_cc_logout]
.cc_send:
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_hdr_pragma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    add rsp, BUF_SIZE
    pop rbx
    ret

; Helper: _login_sprintf1(Str *fmt, Str *arg1) -> Str*
_login_sprintf1:
    push rbx
    sub rsp, 16
    mov rbx, rdi
    mov rdi, rsi
    call zval_str
    mov [rsp], rax
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 1
    call rt_sprintf
    add rsp, 16
    pop rbx
    ret

; Helper: _login_gen_token(int64_t len) -> Str*
; substr(md5(uniqid(mt_rand() . microtime(), true)), 0, len)
_login_gen_token:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    xor edi, edi
    mov rsi, 0x7FFFFFFF
    call wp_rand
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    call rt_microtime
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call rt_uniqid
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov rdi, rax
    xor esi, esi
    mov rdx, rbx
    mov ecx, 1
    call str_substr
    add rsp, BUF_SIZE
    pop rbx
    ret

; Helper: _login_sanitize_redirect(Str *raw) -> Str*
_login_sanitize_redirect:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [s_pat_redir]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .raw
    mov r12, rax
    call str_empty
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    jmp .done
.raw:
    mov rax, rbx
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: _login_has_bare_colon_port(Str *s) -> int64_t (1 if PHP 4.4 parse_url
; parses a bare path:port without scheme:// as host+port, e.g. wp-admin/X-Injected:1)
_login_has_bare_colon_port:
    test rdi, rdi
    jz .no
    mov rsi, [rdi + STR_PTR]
    mov rcx, [rdi + STR_LEN]
    ; First find limit = first '?' or '#' (or end)
    xor rdx, rdx
.lim_l:
    cmp rdx, rcx
    jae .lim_ok
    mov al, [rsi + rdx]
    cmp al, '?'
    je .lim_ok
    cmp al, '#'
    je .lim_ok
    inc rdx
    jmp .lim_l
.lim_ok:
    ; Scan [0..rdx) for "://" -> if present, normal scheme URL (return 0)
    xor r8, r8
.sch_l:
    lea rax, [r8 + 2]
    cmp rax, rdx
    jae .chk_col
    cmp byte [rsi + r8], ':'
    jne .sch_n
    cmp byte [rsi + r8 + 1], '/'
    jne .sch_n
    cmp byte [rsi + r8 + 2], '/'
    je .no
.sch_n:
    inc r8
    jmp .sch_l
.chk_col:
    ; Scan [0..rdx) for ':' followed by 1+ digits up to '/' or end-of-limit
    xor r8, r8
.col_l:
    cmp r8, rdx
    jae .no
    cmp byte [rsi + r8], ':'
    jne .col_n
    lea r9, [r8 + 1]
    cmp r9, rdx
    jae .col_n
    xor r10d, r10d              ; digit count
.dig_l:
    cmp r9, rdx
    jae .dig_end
    mov al, [rsi + r9]
    cmp al, '/'
    je .dig_end
    cmp al, '0'
    jb .col_n
    cmp al, '9'
    ja .col_n
    inc r10d
    inc r9
    jmp .dig_l
.dig_end:
    test r10d, r10d
    jnz .yes
.col_n:
    inc r8
    jmp .col_l
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; Helper: _login_copy_into_req(PhpArray *src) -> copies entries into [g_REQUEST]
_login_copy_into_req:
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

; Helper: _login_normalize_post(void)
; Matches PHP 4.4 php_std_post_handler for POST requests:
;   - Only application/x-www-form-urlencoded and multipart/form-data populate $_POST.
;   - For application/x-www-form-urlencoded, '&'-delimited segments without '='
;     (or with empty key before '=') are ignored in $_POST and $_REQUEST.
_login_normalize_post:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31]=StrBuf, [32]=clamped_len, [40]=scratch

    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .done
    lea rsi, [k_http_raw_post]
    call arr_get_cstr
    test rax, rax
    jz .done
    mov rdi, rax
    call zval_to_str
    mov r12, rax                ; raw POST body Str*
    cmp qword [r12 + STR_LEN], 0
    je .done

    ; Inspect CONTENT_TYPE
    xor ebx, ebx                ; is_urlenc = 0
    mov rdi, [g_SERVER]
    lea rsi, [k_content_type]
    call arr_get_cstr
    test rax, rax
    jz .rebuild_post
    mov rdi, rax
    call zval_to_str
    mov r13, rax                ; content_type Str*

    ; If multipart/form-data, keep http_parse_multipart's g_POST/g_REQUEST as-is
    lea rdi, [s_multipart_ct]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    xor edx, edx
    call str_ipos
    test rax, rax
    jns .done

    ; Check case-insensitive prefix "application/x-www-form-urlencoded" (33 bytes)
    cmp qword [r13 + STR_LEN], 33
    jb .rebuild_post
    mov rdi, [r13 + STR_PTR]
    mov rsi, 33
    call str_new
    mov [rsp + 40], rax
    lea rdi, [s_urlenc_ct]
    call str_from_cstr
    mov rdi, [rsp + 40]
    mov rsi, rax
    call str_ieq
    test eax, eax
    jz .rebuild_post
    cmp qword [r13 + STR_LEN], 33
    je .is_urlenc
    mov rax, [r13 + STR_PTR]
    mov al, [rax + 33]
    cmp al, ';'
    je .is_urlenc
    cmp al, ' '
    je .is_urlenc
    cmp al, 9
    jne .rebuild_post
.is_urlenc:
    mov ebx, 1

.rebuild_post:
    call arr_new
    mov r14, rax                ; new g_POST
    test ebx, ebx
    jz .set_post

    ; Filter raw POST body (up to first literal NUL) keeping only segments containing
    ; '=' with a non-empty key before '='
    mov rdi, rsp
    mov rsi, [r12 + STR_LEN]
    add rsi, 16
    call buf_init

    mov r8, [r12 + STR_PTR]
    mov r15, [r12 + STR_LEN]
    xor ecx, ecx
.nul_scan:
    cmp rcx, r15
    jae .nul_ok
    cmp byte [r8 + rcx], 0
    je .nul_cut
    inc rcx
    jmp .nul_scan
.nul_cut:
    mov r15, rcx
.nul_ok:
    xor r13d, r13d              ; pos = 0

.seg_loop:
    cmp r13, r15
    jae .seg_done
    mov r8, [r12 + STR_PTR]
    mov rbx, r13
.find_amp:
    cmp rbx, r15
    jae .got_seg
    cmp byte [r8 + rbx], '&'
    je .got_seg
    inc rbx
    jmp .find_amp
.got_seg:
    ; Search [r13 .. rbx) for '=' with at least 1 byte before '='
    mov rcx, r13
.find_eq:
    cmp rcx, rbx
    jae .next_seg               ; no '=' -> skip segment
    cmp byte [r8 + rcx], '='
    je .found_eq
    inc rcx
    jmp .find_eq
.found_eq:
    cmp rcx, r13
    je .next_seg                ; empty key before '=' -> skip segment

    cmp qword [rsp + BUF_LEN], 0
    je .append_seg
    mov rdi, rsp
    mov esi, '&'
    call buf_append_byte
.append_seg:
    mov rdi, rsp
    mov rsi, [r12 + STR_PTR]
    add rsi, r13
    mov rdx, rbx
    sub rdx, r13
    call buf_append
.next_seg:
    lea r13, [rbx + 1]
    jmp .seg_loop

.seg_done:
    mov rdi, rsp
    call buf_to_str
    cmp qword [rax + STR_LEN], 0
    je .set_post
    mov rdi, rax
    mov rsi, r14
    mov rdx, 1
    call http_parse_str

.set_post:
    mov [g_POST], r14
    call arr_new
    mov [g_REQUEST], rax
    mov rdi, [g_GET]
    call _login_copy_into_req
    mov rdi, [g_POST]
    call _login_copy_into_req
    mov rdi, [g_COOKIE]
    call _login_copy_into_req

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-login.php:2
; void wp_login_handler(void)
; ============================================================================
global wp_login_handler
wp_login_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 64      ; [0..31]=StrBuf, [32]=user_login, [40]=user_pass, [48]=redirect_to, [56]=using_cookie, [64]=redirect_to_is_array

    cmp qword [g_wpdb + WPDB_DBH_READY], 0
    jne .booted
    call wp_settings_boot
.booted:
    call wpasm_sec_block_default_login
    call _login_normalize_post

    ; $action = $_REQUEST['action']; $error = '';
    call str_empty
    mov [g_error], rax
    mov rdi, [g_REQUEST]
    lea rsi, [k_action]
    call a6_arr_get_str
    mov r12, rax                ; $action

    ; Check if logout early: in PHP, replacing Expires/Last-Modified/Cache-Control/Pragma
    ; inside case 'logout' removes & re-appends them AFTER wp_clearcookie()'s Set-Cookie headers.
    lea rdi, [s_logout]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    mov r15d, eax               ; r15 = is_logout
    test eax, eax
    jnz .send_ct

    ; Send default headers (for non-logout actions)
    xor edi, edi
    call _login_send_nocache_headers

.send_ct:
    ; Content-Type: get_bloginfo('html_type') . '; charset=' . get_bloginfo('charset')
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_hdr_ct_pfx]
    call buf_append_cstr
    lea rdi, [s_html_type]
    call a6_get_bloginfo_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_hdr_ct_cs]
    call buf_append_cstr
    lea rdi, [s_charset]
    call a6_get_bloginfo_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; Dispatch switch($action)
    test r15d, r15d
    jnz .case_logout

    lea rdi, [s_lostpassword]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .case_lostpassword

    lea rdi, [s_retrievepassword]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .case_retrievepassword

    lea rdi, [s_resetpass]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .case_resetpass

    jmp .case_login

; ----------------------------------------------------------------------------
; case 'logout' (wp-login.php:23)
; ----------------------------------------------------------------------------
.case_logout:
    call wp_clearcookie
    lea rdi, [s_a_wp_logout]
    call a6_do_action_0
    mov edi, 1
    call _login_send_nocache_headers
    call wpasm_sec_get_login_rel
    mov rdi, rax
    call wp_redirect
    xor edi, edi
    call wp_die_abort

; ----------------------------------------------------------------------------
; case 'lostpassword' (wp-login.php:36)
; ----------------------------------------------------------------------------
.case_lostpassword:
    lea rdi, [s_a_lost_password]
    call a6_do_action_0

    lea rdi, [h_lp_1]
    call http_echo_cstr
    lea rdi, [m_lost_pw]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_2]
    call http_echo_cstr
    lea rdi, [s_html_type]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_3]
    call http_echo_cstr
    lea rdi, [s_charset]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_4]
    call http_echo_cstr
    lea rdi, [s_siteurl]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [h_lp_5]
    call http_echo_cstr
    lea rdi, [m_lost_intro]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_6]
    call http_echo_cstr

    mov rax, [g_error]
    test rax, rax
    jz .lp_no_err
    cmp qword [rax + STR_LEN], 0
    je .lp_no_err
    lea rdi, [s_err_div_o]
    call http_echo_cstr
    mov rdi, [g_error]
    call http_echo
    lea rdi, [s_err_div_c]
    call http_echo_cstr
.lp_no_err:
    lea rdi, [h_lp_7]
    call http_echo_cstr
    lea rdi, [m_username_col]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_8]
    call http_echo_cstr
    lea rdi, [m_email_col]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_9]
    call http_echo_cstr
    lea rdi, [m_retrieve_pw]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_10]
    call http_echo_cstr
    lea rdi, [s_home]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_11]
    call http_echo_cstr
    lea rdi, [m_are_you_lost]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_12]
    call http_echo_cstr
    lea rdi, [m_back_to_blog]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_13]
    call http_echo_cstr

    lea rdi, [s_users_can_reg]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .lp_no_reg
    lea rdi, [h_lp_reg1]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_reg2]
    call http_echo_cstr
    lea rdi, [m_register]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_13]
    call http_echo_cstr
.lp_no_reg:
    lea rdi, [h_lp_reg1]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_log2]
    call http_echo_cstr
    lea rdi, [m_login]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_13]
    call http_echo_cstr
    lea rdi, [h_lp_end]
    call http_echo_cstr
    jmp .done

; ----------------------------------------------------------------------------
; case 'retrievepassword' (wp-login.php:90) [PATCHED]
; ----------------------------------------------------------------------------
.case_retrievepassword:
    mov rdi, [g_POST]
    lea rsi, [k_user_login]
    call a6_arr_get_str
    mov rdi, rax
    call get_userdatabylogin
    mov rbx, rax                ; $user_data
    test rbx, rbx
    jz .rp_no_user
    mov rdi, rbx
    lea rsi, [k_user_login]
    call a6_arr_get_str
    mov r13, rax                ; $user_login
    mov rdi, rbx
    lea rsi, [k_user_email]
    call a6_arr_get_str
    mov r14, rax                ; $user_email
    cmp qword [r14 + STR_LEN], 0
    je .rp_no_user
    mov rdi, [g_POST]
    lea rsi, [k_email]
    call a6_arr_get_str
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .rp_ok_user

.rp_no_user:
    lea rdi, [m_no_user_fmt]
    call a6_translate_cstr
    push rax
    lea rdi, [s_lostpw_url]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call _login_sprintf1
    mov rdi, rax
    call http_echo
    xor edi, edi
    call wp_die_abort

.rp_ok_user:
    lea rdi, [s_a_retreive_pw]
    mov rsi, r13
    call a6_do_action_1_str
    lea rdi, [s_a_retrieve_pw]
    mov rsi, r13
    call a6_do_action_1_str

    mov edi, 50
    call _login_gen_token
    mov r15, rax                ; $key
    mov rdi, r13
    call wpdb_escape
    mov rbx, rax                ; $user_login_sql

    ; UPDATE $wpdb->users SET user_activation_key = '$key' WHERE user_login = '$user_login_sql'
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_upd_key1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_upd_key2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_upd_key3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_quote]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Build reset email body
    mov rdi, rsp
    mov rsi, 512
    call buf_init
    lea rdi, [m_reset_intro]
    call a6_translate_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call a6_get_option_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [m_user_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, r13
    call _login_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [m_reset_instr]
    call a6_translate_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call a6_get_settings_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_reset_url_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax                ; $message

    lea rdi, [m_subj_reset]
    call a6_translate_cstr
    push rax
    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _login_sprintf1
    mov rdi, r14                ; $user_email
    mov rsi, rax                ; subject
    mov rdx, rbx                ; message
    xor ecx, ecx
    call wp_mail
    test rax, rax
    jz .mail_failed

    ; Success — PATCHED: wp_specialchars($user_login, 1)
    lea rdi, [s_p_open]
    call http_echo_cstr
    lea rdi, [m_mail_ok_fmt]
    call a6_translate_cstr
    push rax
    mov rdi, r13
    mov rsi, 1
    call wp_specialchars
    pop rdi
    mov rsi, rax
    call _login_sprintf1
    mov rdi, rax
    call http_echo
    lea rdi, [s_br]
    call http_echo_cstr
    lea rdi, [s_login_a1]
    call http_echo_cstr
    lea rdi, [m_check_email]
    call a6_echo_translate_cstr
    lea rdi, [s_login_a2]
    call http_echo_cstr
    lea rdi, [m_click_login]
    call a6_echo_translate_cstr
    lea rdi, [s_login_a3]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.mail_failed:
    lea rdi, [s_p_open]
    call http_echo_cstr
    lea rdi, [m_mail_fail1]
    call a6_echo_translate_cstr
    lea rdi, [s_br_nl]
    call http_echo_cstr
    lea rdi, [m_mail_fail2]
    call a6_echo_translate_cstr
    lea rdi, [s_p_close]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

; ----------------------------------------------------------------------------
; case 'resetpass' (wp-login.php:127) [PATCHED]
; ----------------------------------------------------------------------------
.case_resetpass:
    ; $key = preg_replace('/[^a-z0-9]/i', '', $_GET['key']);
    mov rdi, [g_GET]
    lea rsi, [k_key]
    call a6_arr_get_str
    mov r13, rax
    lea rdi, [s_pat_key]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .rk_chk
    push rax
    call str_empty
    pop rdi
    mov rsi, rax
    mov rdx, r13
    xor ecx, ecx
    call regex_replace
    mov r13, rax
.rk_chk:
    cmp qword [r13 + STR_LEN], 0
    je .bad_key

    mov rdi, r13
    call wpdb_escape
    mov r13, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_sel_key1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_sel_key2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_quote]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov rbx, rax                ; $user
    test rbx, rbx
    jnz .valid_key

.bad_key:
    lea rdi, [m_invalid_key]
    call a6_echo_translate_cstr
    xor edi, edi
    call wp_die_abort

.valid_key:
    lea rdi, [s_a_pw_reset]
    call a6_do_action_0

    mov edi, 7
    call _login_gen_token
    mov r14, rax                ; $new_pass

    mov rdi, rbx
    lea rsi, [k_user_login]
    call a6_arr_get_str
    mov r15, rax                ; $user->user_login
    mov rdi, r15
    call wpdb_escape
    mov r13, rax                ; $user_login_sql

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_upd_pw1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_upd_pw2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_upd_pw3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_quote]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Build new password email
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    lea rdi, [m_user_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, r15
    call _login_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    lea rdi, [m_pass_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, r14
    call _login_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call a6_get_settings_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_login_url_sfx]
    call buf_append_cstr
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r13, rax                ; $message

    lea rdi, [m_subj_newpw]
    call a6_translate_cstr
    push rax
    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _login_sprintf1
    push rax
    mov rdi, rbx
    lea rsi, [k_user_email]
    call a6_arr_get_str
    pop rsi
    mov rdi, rax
    mov rdx, r13
    xor ecx, ecx
    call wp_mail
    test rax, rax
    jz .mail_failed

    lea rdi, [s_p_open]
    call http_echo_cstr
    lea rdi, [m_newpw_in_mail]
    call a6_echo_translate_cstr
    lea rdi, [s_br]
    call http_echo_cstr
    lea rdi, [s_login_a1]
    call http_echo_cstr
    lea rdi, [m_check_email]
    call a6_echo_translate_cstr
    lea rdi, [s_login_a2]
    call http_echo_cstr
    lea rdi, [m_click_login]
    call a6_echo_translate_cstr
    lea rdi, [s_login_a3]
    call http_echo_cstr

    ; Notify admin
    lea rdi, [m_adm_body]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, r15
    call _login_sprintf1
    push rax
    lea rdi, [s_crlf]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov r13, rax

    lea rdi, [m_subj_adm]
    call a6_translate_cstr
    push rax
    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _login_sprintf1
    push rax
    lea rdi, [s_admin_email]
    call a6_get_settings_cstr
    pop rsi
    mov rdi, rax
    mov rdx, r13
    xor ecx, ecx
    call wp_mail

    xor edi, edi
    call wp_die_abort

; ----------------------------------------------------------------------------
; case 'login' / default (wp-login.php:163) [PATCHED]
; ----------------------------------------------------------------------------
.case_login:
    call str_empty
    mov [rsp + 32], rax         ; $user_login = ''
    mov [rsp + 40], rax         ; $user_pass = ''
    lea rdi, [s_wp_admin_slash]
    call str_from_cstr
    mov [rsp + 48], rax         ; $redirect_to = 'wp-admin/'
    mov qword [rsp + 56], 0     ; $using_cookie = false
    mov qword [rsp + 64], 0     ; redirect_to_is_array = 0

    ; if (!empty($_POST))
    mov rdi, [g_POST]
    test rdi, rdi
    jz .chk_cookie
    call arr_count
    test rax, rax
    jz .chk_cookie

    mov rdi, [g_POST]
    lea rsi, [k_log]
    call a6_arr_get_str
    mov [rsp + 32], rax
    mov rdi, [g_POST]
    lea rsi, [k_pwd]
    call a6_arr_get_str
    mov [rsp + 40], rax
    mov rdi, [g_POST]
    lea rsi, [k_redirect_to]
    call arr_get_cstr
    test rax, rax
    jz .post_redir_empty
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .post_redir_arr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call _login_sanitize_redirect
    mov [rsp + 48], rax
    mov qword [rsp + 64], 0
    jmp .do_auth_hook
.post_redir_empty:
    call str_empty
    mov [rsp + 48], rax
    mov qword [rsp + 64], 0
    jmp .do_auth_hook
.post_redir_arr:
    mov qword [rsp + 64], 1
    jmp .do_auth_hook

.chk_cookie:
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .do_auth_hook
    call arr_count
    test rax, rax
    jz .do_auth_hook

    ; wordpressuser_ . COOKIEHASH
    lea rdi, [s_ck_user_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .ck_p
    call str_concat
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .ck_p
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .ck_p
    mov [rsp + 32], rax

.ck_p:
    lea rdi, [s_ck_pass_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .do_auth_hook
    call str_concat
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .do_auth_hook
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .do_auth_hook
    mov [rsp + 40], rax
    mov qword [rsp + 56], 1

.do_auth_hook:
    lea rdi, [s_a_wp_auth]
    call a6_do_action_0

    ; if ($user_login && $user_pass) — PHP truthiness: "" and "0" are falsy!
    mov r13, [rsp + 32]
    mov r14, [rsp + 40]
    mov rax, [r13 + STR_LEN]
    test rax, rax
    jz .chk_req_redir
    cmp rax, 1
    jne .ul_truthy
    mov rcx, [r13 + STR_PTR]
    cmp byte [rcx], '0'
    je .chk_req_redir
.ul_truthy:
    mov rax, [r14 + STR_LEN]
    test rax, rax
    jz .chk_req_redir
    cmp rax, 1
    jne .up_truthy
    mov rcx, [r14 + STR_PTR]
    cmp byte [rcx], '0'
    je .chk_req_redir
.up_truthy:

    mov rdi, r13
    call get_userdatabylogin
    test rax, rax
    jz .set_profile_redir
    mov rdi, rax
    lea rsi, [k_user_level]
    call a6_arr_get_int
    test rax, rax
    jnz .try_login
.set_profile_redir:
    lea rdi, [s_siteurl]
    call a6_get_settings_cstr
    push rax
    lea rdi, [s_profile_sfx]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov [rsp + 48], rax
    mov qword [rsp + 64], 0

.try_login:
    cmp qword [rsp + 56], 0
    jne .do_wp_login
    call wpasm_sec_check_lockout
    test rax, rax
    jnz .chk_req_redir
.do_wp_login:
    mov rdi, r13
    mov rsi, r14
    mov rdx, [rsp + 56]
    call wp_login
    test rax, rax
    jz .login_fail

    cmp qword [rsp + 56], 0
    jne .skip_setck
    call wpasm_sec_on_login_success
    mov rdi, r13
    mov rsi, r14
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call wp_setcookie
.skip_setck:
    lea rdi, [s_a_wp_login]
    mov rsi, r13
    call a6_do_action_1_str
    mov rdi, [rsp + 48]
    call _login_has_bare_colon_port
    test eax, eax
    jz .do_redir
    call str_empty
    mov rdi, rax
    jmp .call_redir
.do_redir:
    mov rdi, [rsp + 48]
.call_redir:
    call wp_redirect
    xor edi, edi
    call wp_die_abort

.login_fail:
    cmp qword [rsp + 56], 0
    jne .login_fail_cookie
    mov rdi, r13
    call wpasm_sec_on_login_fail
    jmp .chk_req_redir
.login_fail_cookie:
    lea rdi, [m_sess_expired]
    call a6_translate_cstr
    mov [g_error], rax

.chk_req_redir:
    mov rdi, [g_REQUEST]
    test rdi, rdi
    jz .render_login
    lea rsi, [k_redirect_to]
    call arr_get_cstr
    test rax, rax
    jz .render_login
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .req_redir_arr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call _login_sanitize_redirect
    mov [rsp + 48], rax
    mov qword [rsp + 64], 0
    jmp .render_login
.req_redir_arr:
    mov qword [rsp + 64], 1

.render_login:
    lea rdi, [h_lg_1]
    call http_echo_cstr
    lea rdi, [m_login]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_2]
    call http_echo_cstr
    lea rdi, [s_html_type]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_3]
    call http_echo_cstr
    lea rdi, [s_charset]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_4]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    lea rdi, [h_lg_5]
    call http_echo_cstr

    mov rax, [g_error]
    test rax, rax
    jz .lg_no_err
    cmp qword [rax + STR_LEN], 0
    je .lg_no_err
    lea rdi, [s_err_div_o]
    call http_echo_cstr
    mov rdi, [g_error]
    call http_echo
    lea rdi, [s_err_div_c]
    call http_echo_cstr
.lg_no_err:
    lea rdi, [h_lg_6a]
    call http_echo_cstr
    call wpasm_sec_get_login_rel
    mov rdi, rax
    call http_echo
    lea rdi, [h_lg_6b]
    call http_echo_cstr
    lea rdi, [m_username_col]
    call a6_echo_translate_cstr
    lea rdi, [h_lg_7]
    call http_echo_cstr
    lea rdi, [m_password_col]
    call a6_echo_translate_cstr
    lea rdi, [h_lg_8]
    call http_echo_cstr
    lea rdi, [m_login]
    call a6_echo_translate_cstr
    lea rdi, [h_lg_9]
    call http_echo_cstr
    ; WP 1.5.2 wp_specialchars() has a stray '-' on functions-formatting.php:101,
    ; causing PHP 4.4 Fatal error "Unsupported operand types" on array $redirect_to
    ; and aborting output immediately after value=".
    cmp qword [rsp + 64], 0
    jnz .done
    ; PATCHED: wp_specialchars($redirect_to, 1)
    mov rdi, [rsp + 48]
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_lg_10]
    call http_echo_cstr
    lea rdi, [s_home]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_11]
    call http_echo_cstr
    lea rdi, [m_are_you_lost]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_12]
    call http_echo_cstr
    lea rdi, [m_back_to_blog]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_13]
    call http_echo_cstr

    lea rdi, [s_users_can_reg]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .lg_no_reg
    lea rdi, [h_lp_reg1]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    lea rdi, [h_lp_reg2]
    call http_echo_cstr
    lea rdi, [m_register]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_13]
    call http_echo_cstr
.lg_no_reg:
    lea rdi, [h_lg_lp1]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    call wpasm_sec_get_login_path
    mov rdi, rax
    call http_echo
    lea rdi, [h_lg_lp2]
    call http_echo_cstr
    lea rdi, [m_pw_lost_found]
    call a6_echo_translate_cstr
    lea rdi, [h_lg_lp3]
    call http_echo_cstr
    lea rdi, [m_lost_your_pw]
    call a6_echo_translate_cstr
    lea rdi, [h_lp_13]
    call http_echo_cstr
    lea rdi, [h_lg_end]
    call http_echo_cstr

.done:
    add rsp, BUF_SIZE + 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
