; ============================================================================
; src/wp-register.asm — User Registration Handler [PATCHED]
; Ported from reference/wp-patched/wp-register.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_REGISTER
%include "a6_internal.inc"

section .rodata
k_action:               db "action", 0
k_user_login:           db "user_login", 0
k_user_email:           db "user_email", 0
k_remote_addr:          db "REMOTE_ADDR", 0
k_http_ua:              db "HTTP_USER_AGENT", 0

s_users_can_reg:        db "users_can_register", 0
s_new_users_blog:       db "new_users_can_blog", 0
s_admin_email:          db "admin_email", 0
s_siteurl:              db "siteurl", 0
s_blogname:             db "blogname", 0
s_blog_charset:         db "blog_charset", 0
s_html_type:            db "html_type", 0
s_charset:              db "charset", 0
s_home:                 db "home", 0
s_wpurl:                db "wpurl", 0
s_register:             db "register", 0
s_disabled:             db "disabled", 0
s_hdr_ct_pfx:           db "Content-Type: ", 0
s_hdr_ct_cs:            db "; charset=", 0
s_pat_user_login:       db "|[^a-z0-9 _.\-@]|i", 0
s_fmt_mysql:            db "Y-m-d H:i:s", 0
s_a_user_register:      db "user_register", 0
s_crlf:                 db 13, 10, 0
s_crlf2:                db 13, 10, 13, 10, 0
s_login_sfx:            db "/wp-login.php", 0
s_strong_o:             db "<strong>", 0
s_strong_c:             db "</strong>", 0

; SQL
s_sql_dup1:             db "SELECT user_login FROM ", 0
s_sql_dup2:             db " WHERE user_login = '", 0
s_sql_q:                db "'", 0
s_sql_ins1:             db "INSERT INTO ", 0
s_sql_ins2:             db " (user_login, user_pass, user_nickname, user_email, user_ip, user_browser, user_registered, user_level, user_idmode, user_nicename) VALUES ('", 0
s_sql_ins_md5:          db "', MD5('", 0
s_sql_ins_sep:          db "'), '", 0
s_sql_comma:            db "', '", 0
s_sql_ins_end:          db "', 'nickname', '", 0
s_sql_ins_close:        db "')", 0

; Messages
m_err_no_user:          db "<strong>ERROR</strong>: Please enter a username.", 0
m_err_no_email:         db "<strong>ERROR</strong>: Please type your e-mail address.", 0
m_err_bad_email:        db "<strong>ERROR</strong>: The email address isn&#8217;t correct.", 0
m_err_dup_user:         db "<strong>ERROR</strong>: This username is already registered, please choose another one.", 0
m_err_insert_fmt:       db '<strong>ERROR</strong>: Couldn&#8217;t register you... please contact the <a href="mailto:%s">webmaster</a> !', 0
m_user_fmt:             db "Username: %s", 0
m_pass_fmt:             db "Password: %s", 0
m_email_fmt:            db "E-mail: %s", 0
m_subj_user:            db "[%s] Your username and password", 0
m_adm_intro:            db "New user registration on your blog %s:", 0
m_subj_adm:             db "[%s] New User Registration", 0
m_reg_complete:         db "Registration Complete", 0
m_emailed_to_you:       db "emailed to you", 0
m_login:                db "Login", 0
m_reg_cur_dis:          db "Registration Currently Disabled", 0
m_reg_dis:              db "Registration Disabled", 0
m_reg_not_allowed:      db "User registration is currently not allowed.", 0
m_go_back:              db "Go back to the blog", 0
m_home:                 db "Home", 0
m_reg_form:             db "Registration Form", 0
m_reg_for_blog:         db "Register for this blog", 0
m_username_col:         db "Username:", 0
m_email_col:            db "E-mail:", 0
m_register:             db "Register", 0
m_are_you_lost:         db "Are you lost?", 0
m_back_to_blog:         db "Back to blog", 0
m_pw_lost_found:        db "Password Lost and Found", 0
m_lost_your_pw:         db "Lost your password?", 0

; HTML fragments — Registration Complete (wp-register.php:92-116)
h_rc_1: db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
        db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
        db '<head>', 10, 9, '<title>WPASM &raquo; ', 0
h_rc_2: db '</title>', 10, 9, '<meta http-equiv="Content-Type" content="', 0
h_rc_3: db '; charset=', 0
h_rc_4: db '" />', 9, 10
        db 9, '<link rel="stylesheet" href="wp-admin/wp-admin.css" type="text/css" />', 10
        db 9, '<style type="text/css">', 10
        db 9, '.submit {', 10, 9, 9, 'font-size: 1.7em;', 10, 9, '}', 10, 9, '</style>', 10
        db '</head>', 10, '<body>', 10, 10
        db '<div id="login"> ', 10, 9, '<h2>', 0
h_rc_5: db '</h2>', 10, 9, '<p>', 0
h_rc_6: db '<br />', 10, 9, 0
h_rc_7: db ' <br />', 10, 9, 0
h_rc_8: db '</p>', 10, 9, '<p class="submit"><a href="wp-login.php">', 0
h_rc_9: db ' &raquo;</a></p>', 10, '</div>', 10, '</body>', 10, '</html>', 10, 10, 9, 0

; HTML fragments — Registration Disabled (wp-register.php:122-142)
h_rd_4: db '">', 10
        db 9, '<link rel="stylesheet" href="wp-admin/wp-admin.css" type="text/css">', 10
        db '</head>', 10, 10, '<body>', 10, 10, '<div id="login">', 10, 9, '<h2>', 0
h_rd_5: db '</h2>', 10, 9, '<p>', 0
h_rd_6: db '<br />', 10, 9, '<a href="', 0
h_rd_7: db '/" title="', 0
h_rd_8: db '">', 0
h_rd_9: db '</a>', 10, 9, '</p>', 10, '</div>', 10, 10, '</body>', 10, '</html>', 10, 10, 9, 0

; HTML fragments — Registration Form (wp-register.php:148-182)
h_rf_4: db '" />', 10
        db 9, '<link rel="stylesheet" href="wp-admin/wp-admin.css" type="text/css" />', 10
        db 9, '<style type="text/css">', 10
        db 9, '#user_email, #user_login, #submit {', 10, 9, 9, 'font-size: 1.7em;', 10, 9, '}', 10, 9, '</style>', 10
        db '</head>', 10, 10, '<body>', 10, '<div id="login">', 10
        db '<h1><a href="http://wordpress.org/">WPASM</a></h1>', 10
        db '<h2>', 0
h_rf_5: db '</h2>', 10, 10
        db '<form method="post" action="wp-register.php" id="registerform">', 10
        db 9, '<p><input type="hidden" name="action" value="register" />', 10
        db 9, '<label for="user_login">', 0
h_rf_6: db '</label><br /> <input type="text" name="user_login" id="user_login" size="20" maxlength="20" /><br /></p>', 10
        db 9, '<p><label for="user_email">', 0
h_rf_7: db '</label><br /> <input type="text" name="user_email" id="user_email" size="25" maxlength="100" /></p>', 10
        db 9, '<p>A password will be emailed to you.</p>', 10
        db 9, '<p class="submit"><input type="submit" value="', 0
h_rf_8: db ' &raquo;" id="submit" name="submit" /></p>', 10
        db '</form>', 10
        db '<ul>', 10, 9, '<li><a href="', 0
h_rf_9: db '" title="', 0
h_rf_10: db '">&laquo; ', 0
h_rf_11: db '</a></li>', 10, 9, '<li><a href="', 0
h_rf_12: db '/wp-login.php">', 0
h_rf_13: db '/wp-login.php?action=lostpassword" title="', 0
h_rf_14: db '">', 0
h_rf_end: db '</a></li>', 10, '</ul>', 10, '</div>', 10, 10, '</body>', 10, '</html>', 10, 0

section .text

; Helper: _reg_sprintf1(Str *fmt, Str *arg) -> Str*
_reg_sprintf1:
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

; Helper: _reg_wrap_strong(Str *s) -> Str*
_reg_wrap_strong:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_strong_o]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_strong_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-register.php:2
; void wp_register_handler(void)
; ============================================================================
global wp_register_handler
wp_register_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=user_login, [40]=user_email, [48]=password, [56]=user_login_sql
    sub rsp, BUF_SIZE + 48

    cmp qword [g_wpdb + WPDB_DBH_READY], 0
    jne .booted
    call wp_settings_boot
.booted:

    ; Determine $action from POST then GET
    mov rdi, [g_POST]
    lea rsi, [k_action]
    call a6_arr_get_str
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    jne .chk_enabled
    mov rdi, [g_GET]
    lea rsi, [k_action]
    call a6_arr_get_str
    mov r12, rax

.chk_enabled:
    lea rdi, [s_users_can_reg]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .send_ct
    lea rdi, [s_disabled]
    call str_from_cstr
    mov r12, rax

.send_ct:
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

    ; switch ($action)
    lea rdi, [s_register]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .case_register

    lea rdi, [s_disabled]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .case_disabled

    jmp .case_default

; ----------------------------------------------------------------------------
; case 'register' (wp-register.php:27) [PATCHED]
; ----------------------------------------------------------------------------
.case_register:
    ; PATCHED: $user_login = strip_tags(stripslashes($_POST['user_login']));
    ;          $user_login = trim(preg_replace('|[^a-z0-9 _.\-@]|i', '', $user_login));
    mov rdi, [g_POST]
    lea rsi, [k_user_login]
    call a6_arr_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov r13, rax

    lea rdi, [s_pat_user_login]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .ul_trim
    push rax
    call str_empty
    pop rdi
    mov rsi, rax
    mov rdx, r13
    xor ecx, ecx
    call regex_replace
    mov r13, rax
.ul_trim:
    mov rdi, r13
    xor esi, esi
    call str_trim
    mov [rsp + 32], rax         ; $user_login

    ; $user_email = trim(stripslashes($_POST['user_email']));
    mov rdi, [g_POST]
    lea rsi, [k_user_email]
    call a6_arr_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 40], rax         ; $user_email

    mov rax, [rsp + 32]
    cmp qword [rax + STR_LEN], 0
    jne .chk_email
    lea rdi, [m_err_no_user]
    call a6_echo_translate_cstr
    xor edi, edi
    call wp_die_abort

.chk_email:
    mov r14, [rsp + 40]
    cmp qword [r14 + STR_LEN], 0
    jne .chk_valid_email
    lea rdi, [m_err_no_email]
    call a6_echo_translate_cstr
    xor edi, edi
    call wp_die_abort

.chk_valid_email:
    mov rdi, r14
    call is_email
    test rax, rax
    jnz .chk_dup
    lea rdi, [m_err_bad_email]
    call a6_echo_translate_cstr
    xor edi, edi
    call wp_die_abort

.chk_dup:
    mov rdi, [rsp + 32]
    call wpdb_escape
    mov [rsp + 56], rax         ; $user_login_sql

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_dup1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_dup2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_q]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .do_insert
    mov rdi, rax
    call arr_count
    test rax, rax
    jz .do_insert
    lea rdi, [m_err_dup_user]
    call a6_echo_translate_cstr
    xor edi, edi
    call wp_die_abort

.do_insert:
    ; Generate 7-char password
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
    mov edx, 7
    mov ecx, 1
    call str_substr
    mov [rsp + 48], rax         ; $password

    ; Build INSERT SQL
    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_ins1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_ins2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]         ; user_login_sql
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_ins_md5]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 48]         ; password
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_ins_sep]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]         ; user_nickname = user_login_sql
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_comma]
    call buf_append_cstr
    mov rdi, [rsp + 40]
    call wpdb_escape
    mov rdi, rsp
    mov rsi, rax                ; user_email_sql
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_comma]
    call buf_append_cstr
    mov rdi, [g_SERVER]
    lea rsi, [k_remote_addr]
    call a6_arr_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov rdi, rsp
    mov rsi, rax                ; user_ip
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_comma]
    call buf_append_cstr
    mov rdi, [g_SERVER]
    lea rsi, [k_http_ua]
    call a6_arr_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov rdi, rsp
    mov rsi, rax                ; user_browser
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_comma]
    call buf_append_cstr
    call rt_time
    push rax
    lea rdi, [s_fmt_mysql]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    call rt_gmdate
    mov rdi, rsp
    mov rsi, rax                ; now
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_comma]
    call buf_append_cstr
    lea rdi, [s_new_users_blog]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, rsp
    mov rsi, rax                ; (int) user_level
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_ins_end]
    call buf_append_cstr
    mov rdi, [rsp + 32]
    xor esi, esi
    call sanitize_title
    mov rdi, rax
    call wpdb_escape
    mov rdi, rsp
    mov rsi, rax                ; user_nicename
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_ins_close]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    mov r13, rax

    lea rdi, [s_a_user_register]
    mov rsi, [g_wpdb + WPDB_INSERT_ID]
    call a6_do_action_1_int

    test r13, r13
    jnz .send_emails
    lea rdi, [m_err_insert_fmt]
    call a6_translate_cstr
    push rax
    lea rdi, [s_admin_email]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    mov rdi, rax
    call http_echo
    xor edi, edi
    call wp_die_abort

.send_emails:
    ; User email
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    lea rdi, [m_user_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, [rsp + 32]
    call _reg_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    lea rdi, [m_pass_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, [rsp + 48]
    call _reg_sprintf1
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
    lea rsi, [s_login_sfx]
    call buf_append_cstr
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r13, rax

    lea rdi, [m_subj_user]
    call a6_translate_cstr
    push rax
    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    mov rdi, [rsp + 40]
    mov rsi, rax
    mov rdx, r13
    xor ecx, ecx
    call wp_mail

    ; Admin email
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    lea rdi, [m_adm_intro]
    call a6_translate_cstr
    push rax
    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [m_user_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, [rsp + 32]
    call _reg_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [m_email_fmt]
    call a6_translate_cstr
    mov rdi, rax
    mov rsi, [rsp + 40]
    call _reg_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r13, rax

    lea rdi, [m_subj_adm]
    call a6_translate_cstr
    push rax
    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    push rax
    lea rdi, [s_admin_email]
    call a6_get_settings_cstr
    pop rsi
    mov rdi, rax
    mov rdx, r13
    xor ecx, ecx
    call wp_mail

    ; Render Registration Complete HTML (PATCHED escaping on user_login & user_email)
    lea rdi, [h_rc_1]
    call http_echo_cstr
    lea rdi, [m_reg_complete]
    call a6_echo_translate_cstr
    lea rdi, [h_rc_2]
    call http_echo_cstr
    lea rdi, [s_html_type]
    call a6_bloginfo_cstr
    lea rdi, [h_rc_3]
    call http_echo_cstr
    lea rdi, [s_blog_charset]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [h_rc_4]
    call http_echo_cstr
    lea rdi, [m_reg_complete]
    call a6_echo_translate_cstr
    lea rdi, [h_rc_5]
    call http_echo_cstr

    lea rdi, [m_user_fmt]
    call a6_translate_cstr
    push rax
    mov rdi, [rsp + 32 + 8]
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call _reg_wrap_strong
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    mov rdi, rax
    call http_echo
    lea rdi, [h_rc_6]
    call http_echo_cstr

    lea rdi, [m_pass_fmt]
    call a6_translate_cstr
    push rax
    lea rdi, [m_emailed_to_you]
    call a6_translate_cstr
    mov rdi, rax
    call _reg_wrap_strong
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    mov rdi, rax
    call http_echo
    lea rdi, [h_rc_7]
    call http_echo_cstr

    lea rdi, [m_email_fmt]
    call a6_translate_cstr
    push rax
    mov rdi, [rsp + 40 + 8]
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call _reg_wrap_strong
    pop rdi
    mov rsi, rax
    call _reg_sprintf1
    mov rdi, rax
    call http_echo

    lea rdi, [h_rc_8]
    call http_echo_cstr
    lea rdi, [m_login]
    call a6_echo_translate_cstr
    lea rdi, [h_rc_9]
    call http_echo_cstr
    jmp .done

; ----------------------------------------------------------------------------
; case 'disabled' (wp-register.php:119)
; ----------------------------------------------------------------------------
.case_disabled:
    lea rdi, [h_rc_1]
    call http_echo_cstr
    lea rdi, [m_reg_cur_dis]
    call a6_echo_translate_cstr
    lea rdi, [h_rc_2]
    call http_echo_cstr
    lea rdi, [s_html_type]
    call a6_bloginfo_cstr
    lea rdi, [h_rc_3]
    call http_echo_cstr
    lea rdi, [s_blog_charset]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [h_rd_4]
    call http_echo_cstr
    lea rdi, [m_reg_dis]
    call a6_echo_translate_cstr
    lea rdi, [h_rd_5]
    call http_echo_cstr
    lea rdi, [m_reg_not_allowed]
    call a6_echo_translate_cstr
    lea rdi, [h_rd_6]
    call http_echo_cstr
    lea rdi, [s_home]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [h_rd_7]
    call http_echo_cstr
    lea rdi, [m_go_back]
    call a6_echo_translate_cstr
    lea rdi, [h_rd_8]
    call http_echo_cstr
    lea rdi, [m_home]
    call a6_echo_translate_cstr
    lea rdi, [h_rd_9]
    call http_echo_cstr
    jmp .done

; ----------------------------------------------------------------------------
; default: Registration Form (wp-register.php:145)
; ----------------------------------------------------------------------------
.case_default:
    lea rdi, [h_rc_1]
    call http_echo_cstr
    lea rdi, [m_reg_form]
    call a6_echo_translate_cstr
    lea rdi, [h_rc_2]
    call http_echo_cstr
    lea rdi, [s_html_type]
    call a6_bloginfo_cstr
    lea rdi, [h_rc_3]
    call http_echo_cstr
    lea rdi, [s_blog_charset]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [h_rf_4]
    call http_echo_cstr
    lea rdi, [m_reg_for_blog]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_5]
    call http_echo_cstr
    lea rdi, [m_username_col]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_6]
    call http_echo_cstr
    lea rdi, [m_email_col]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_7]
    call http_echo_cstr
    lea rdi, [m_register]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_8]
    call http_echo_cstr
    lea rdi, [s_home]
    call a6_bloginfo_cstr
    lea rdi, [h_rf_9]
    call http_echo_cstr
    lea rdi, [m_are_you_lost]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_10]
    call http_echo_cstr
    lea rdi, [m_back_to_blog]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_11]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    lea rdi, [h_rf_12]
    call http_echo_cstr
    lea rdi, [m_login]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_11]
    call http_echo_cstr
    lea rdi, [s_wpurl]
    call a6_bloginfo_cstr
    lea rdi, [h_rf_13]
    call http_echo_cstr
    lea rdi, [m_pw_lost_found]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_14]
    call http_echo_cstr
    lea rdi, [m_lost_your_pw]
    call a6_echo_translate_cstr
    lea rdi, [h_rf_end]
    call http_echo_cstr

.done:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
