; ============================================================================
; src/wp-admin/install.asm — Port of wp-admin/install.php (WP 1.5.2 patched)
; System V AMD64 ABI | NASM 64-bit | Zero libc
; ============================================================================
bits 64
default rel

%define WP_IMPL_INSTALL_A7
%define WP_IMPL_A7_INSTALL
%include "wp_api.inc"
%include "a7_internal.inc"

section .rodata

s_inst_cfg_rel:         db "wp-config.php", 0
s_inst_cfg_fallback:    db "../wp-config.php", 0
s_inst_die_nocfg:
    db "There doesn't seem to be a <code>wp-config.php</code> file. I need this before we can get started. Need more help? <a href='http://wordpress.org/docs/faq/#wp-config'>We got it</a>. You can <a href='setup-config.php'>create a <code>wp-config.php</code> file through a web interface</a>, but this doesn't work for all server setups. The safest way is to manually create the file.", 0

s_inst_http_pfx:        db "http://", 0
s_inst_srv_host:        db "HTTP_HOST", 0
s_inst_srv_self:        db "PHP_SELF", 0
s_inst_step2_frag:      db "/wp-admin/install.php?step=2", 0
s_inst_k_step:          db "step", 0
s_inst_k_title:         db "weblog_title", 0
s_inst_k_email:         db "admin_email", 0
s_inst_ct_hdr:          db "Content-Type: text/html; charset=utf-8", 0

s_inst_sel_users:       db "SELECT * FROM ", 0
s_inst_tbl_users:       db "users", 0
s_inst_pfx_def:         db "wp_", 0
s_inst_already_msg:     db "<h1>Already Installed</h1><p>You appear to have already installed WPASM. To reinstall please clear your old database tables first.</p>", 0
s_inst_already_end:     db "</body></html>", 0

; Exact HTML header (install.php:17-76)
s_inst_head1:
    db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
    db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
    db '<head>', 10
    db 9, '<title>', 0

s_inst_title_tr:
    db 'WPASM &rsaquo; Installation', 0

s_inst_head2:
    db '</title>', 10
    db 9, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10
    db 9, '<style media="screen" type="text/css">', 10
    db 9, '<!--', 10
    db 9, 'html {', 10
    db 9, 9, 'background: #eee;', 10
    db 9, '}', 10
    db 9, 'body {', 10
    db 9, 9, 'background: #fff;', 10
    db 9, 9, 'color: #000;', 10
    db 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10
    db 9, 9, 'margin-left: 20%;', 10
    db 9, 9, 'margin-right: 20%;', 10
    db 9, 9, 'padding: .2em 2em;', 10
    db 9, '}', 10
    db 9, 10
    db 9, 'h1 {', 10
    db 9, 9, 'color: #006;', 10
    db 9, 9, 'font-size: 18px;', 10
    db 9, 9, 'font-weight: lighter;', 10
    db 9, '}', 10
    db 9, 10
    db 9, 'h2 {', 10
    db 9, 9, 'font-size: 16px;', 10
    db 9, '}', 10
    db 9, 10
    db 9, 'p, li, dt {', 10
    db 9, 9, 'line-height: 140%;', 10
    db 9, 9, 'padding-bottom: 2px;', 10
    db 9, '}', 10, 10
    db 9, 'ul, ol {', 10
    db 9, 9, 'padding: 5px 5px 5px 20px;', 10
    db 9, '}', 10
    db 9, '#logo {', 10
    db 9, 9, 'margin-bottom: 2em;', 10
    db 9, '}', 10
    db 9, '.step a, .step input {', 10
    db 9, 9, 'font-size: 2em;', 10
    db 9, '}', 10
    db 9, 'td input {', 10
    db 9, 9, 'font-size: 1.5em;', 10
    db 9, '}', 10
    db 9, '.step, th {', 10
    db 9, 9, 'text-align: right;', 10
    db 9, '}', 10
    db 9, '#footer {', 10
    db 9, 9, 'text-align: center; ', 10
    db 9, 9, 'border-top: 1px solid #ccc; ', 10
    db 9, 9, 'padding-top: 1em; ', 10
    db 9, 9, 'font-style: italic;', 10
    db 9, '}', 10
    db 9, '-->', 10
    db 9, '</style>', 10
    db '</head>', 10
    db '<body>', 10
    db '<h1 id="logo"><img alt="WPASM" src="http://static.wordpress.org/logo.png" /></h1>', 10, 0

; Step 0 HTML (install.php:88-89)
s_inst_p_open:          db '<p>', 0
s_inst_s0_welcome:
    db 'Welcome to WPASM installation. We&#8217;re now going to go through a few steps to get you up and running with the latest in personal publishing platforms. You may want to peruse the <a href="%s">ReadMe documentation</a> at your leisure.', 0
s_inst_readme:          db '../readme.html', 0
s_inst_s0_mid:          db '</p>', 10, 9, '<h2 class="step"><a href="install.php?step=1">', 0
s_inst_s0_link:         db 'First Step &raquo;', 0
s_inst_s0_end:          db '</a></h2>', 10, 0

; Step 1 HTML (install.php:96-114)
s_inst_h1_open:         db '<h1>', 0
s_inst_s1_h1:           db 'First Step', 0
s_inst_h1_close_p:      db '</h1>', 10, '<p>', 0
s_inst_s1_intro:        db "Before we begin we need a little bit of information. Don't worry, you can always change these later.", 0
s_inst_s1_form1:
    db '</p>', 10, 10
    db '<form id="setup" method="post" action="install.php?step=2">', 10
    db '<table width="100%">', 10
    db '<tr>', 10
    db '<th width="33%">', 0
s_inst_s1_l_title:      db 'Weblog title:', 0
s_inst_s1_form2:
    db '</th>', 10
    db '<td><input name="weblog_title" type="text" id="weblog_title" size="25" /></td>', 10
    db '</tr>', 10
    db '<tr>', 10
    db '<th>', 0
s_inst_s1_l_email:      db 'Your e-mail:', 0
s_inst_s1_form3:
    db '</th>', 10
    db 9, '<td><input name="admin_email" type="text" id="admin_email" size="25" /></td>', 10
    db '</tr>', 10
    db '</table>', 10
    db '<p><em>', 0
s_inst_s1_check:        db 'Double-check that email address before continuing.', 0
s_inst_s1_form4:
    db '</em></p>', 10
    db '<h2 class="step">', 10
    db '<input type="submit" name="Submit" value="', 0
s_inst_s1_btn:          db 'Continue to Second Step &raquo;', 0
s_inst_s1_form5:
    db '" />', 10
    db '</h2>', 10
    db '</form>', 10, 10, 0

; Step 2 errors & HTML (install.php:125-207)
s_inst_err_empty_em:    db "<strong>ERROR</strong>: please type your e-mail address", 0
s_inst_err_bad_em:      db "<strong>ERROR</strong>: the e-mail address isn't correct", 0
s_inst_s2_h1:           db 'Second Step', 0
s_inst_s2_p1:           db 'Now we&#8217;re going to create the database tables and fill them with some default data.', 0
s_inst_s2_p1_end:       db '</p>', 10, 10, 10, 0
s_inst_s2_fin_open:     db 10, '<p><em>', 0
s_inst_s2_fin:          db 'Finished!', 0
s_inst_s2_fin_mid:      db '</em></p>', 10, 10, '<p>', 0
s_inst_s2_login_fmt:
    db 'Now you can <a href="%1$s">log in</a> with the <strong>username</strong> "<code>admin</code>" and <strong>password</strong> "<code>%2$s</code>".', 0
s_inst_wplogin:         db '../wp-login.php', 0
s_inst_s2_note_open:    db '</p>', 10, '<p>', 0
s_inst_s2_note:
    db '<strong><em>Note that password</em></strong> carefully! It is a <em>random</em> password that was generated just for you. If you lose it, you will have to delete the tables from the database yourself, and re-install WPASM. So to review:', 0
s_inst_s2_dl1:          db 10, '</p>', 10, '<dl>', 10, '<dt>', 0
s_inst_s2_dt_user:      db 'Username', 0
s_inst_s2_dl2:          db '</dt>', 10, '<dd><code>admin</code></dd>', 10, '<dt>', 0
s_inst_s2_dt_pass:      db 'Password', 0
s_inst_s2_dl3:          db '</dt>', 10, '<dd><code>', 0
s_inst_s2_dl4:          db '</code></dd>', 10, 9, '<dt>', 0
s_inst_s2_dt_addr:      db 'Login address', 0
s_inst_s2_dl5:          db '</dt>', 10, '<dd><a href="../wp-login.php">wp-login.php</a></dd>', 10, '</dl>', 10, '<p>', 0
s_inst_s2_done:         db 'Were you expecting more steps? Sorry to disappoint. All done! :)', 0
s_inst_s2_done_end:     db '</p>', 10, 0

; Footer (install.php:212-214)
s_inst_foot1:           db '<p id="footer">', 0
s_inst_foot_tr:         db '<a href="http://wordpress.org/">WPASM</a>, personal publishing platform.', 0
s_inst_foot2:           db '</p>', 10, '</body>', 10, '</html>', 10, 0

section .text

; Helper: _inst_e(const char *cstr) -> calls _e(str_from_cstr(cstr), NULL)
_inst_e:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    add rsp, 8
    ret

; Helper: _inst_config_path() -> Str* (ABSPATH . "wp-config.php" or "../wp-config.php")
_inst_config_path:
    push rbx
    mov rbx, [g_abspath]
    test rbx, rbx
    jz .fallback
    cmp qword [rbx + STR_LEN], 0
    je .fallback
    lea rdi, [s_inst_cfg_rel]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    pop rbx
    ret
.fallback:
    lea rdi, [s_inst_cfg_fallback]
    call str_from_cstr
    pop rbx
    ret

; ============================================================================
; wp_install_handler() -> void
; source: wp-admin/install.php:1
; ============================================================================
global wp_install_handler
wp_install_handler:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 56
    ; [rbp-48]=guessurl, [rbp-56]=step (int64), [rbp-64]=weblog_title
    ; [rbp-72]=admin_email, [rbp-80]=sprintf_args[0], [rbp-72/88] -> use [rbp-96]/[rbp-88]

    ; 1. if (!file_exists('../wp-config.php')) die(...)
    call _inst_config_path
    mov rdi, [rax + STR_PTR]
    mov esi, F_OK
    call sys_access
    test rax, rax
    jns .cfg_ok
    lea rdi, [s_inst_die_nocfg]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.cfg_ok:
    ; 2. Boot wp-settings if DB not yet initialized
    cmp qword [g_wpdb + WPDB_DBH_READY], 0
    jne .booted
    call wp_settings_boot
.booted:

    ; 3. $guessurl = str_replace('/wp-admin/install.php?step=2', '', 'http://' . $_SERVER['HTTP_HOST'] . dirname($_SERVER['PHP_SELF']))
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_http_pfx]
    call buf_append_cstr

    mov rdi, [g_SERVER]
    lea rsi, [s_inst_srv_host]
    call arr_get_cstr
    test rax, rax
    jz .no_host
    mov rdi, rax
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.no_host:
    mov rdi, [g_SERVER]
    lea rsi, [s_inst_srv_self]
    call arr_get_cstr
    test rax, rax
    jz .no_self
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_dirname
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.no_self:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

    lea rdi, [s_inst_step2_frag]
    call str_from_cstr
    mov r12, rax
    call str_empty
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    mov [rbp - 48], rax         ; $guessurl

    ; 4. $step = isset($_GET['step']) ? $_GET['step'] : 0
    mov qword [rbp - 56], 0
    mov rdi, [g_GET]
    lea rsi, [s_inst_k_step]
    call arr_get_cstr
    test rax, rax
    jz .step_ready
    mov rdi, rax
    call zval_to_int
    mov [rbp - 56], rax
.step_ready:

    ; 5. header('Content-Type: text/html; charset=utf-8')
    lea rdi, [s_inst_ct_hdr]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header

    ; 6. Emit HTML header (lines 17-76)
    lea rdi, [s_inst_head1]
    call http_echo_cstr
    lea rdi, [s_inst_title_tr]
    call _inst_e
    lea rdi, [s_inst_head2]
    call http_echo_cstr

    ; 7. Check if already installed (lines 79-82)
    call wpdb_hide_errors
    mov rbx, [g_wpdb + WPDB_USERS]
    test rbx, rbx
    jnz .have_utbl
    mov r12, [g_table_prefix]
    test r12, r12
    jnz .have_pfx
    lea rdi, [s_inst_pfx_def]
    call str_from_cstr
    mov r12, rax
.have_pfx:
    lea rdi, [s_inst_tbl_users]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rbx, rax
.have_utbl:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_sel_users]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .not_installed
    mov rdi, rax
    call arr_count
    test rax, rax
    jz .not_installed

    lea rdi, [s_inst_already_msg]
    call _inst_e
    lea rdi, [s_inst_already_end]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.not_installed:
    call wpdb_show_errors

    ; 8. switch ($step)
    mov rax, [rbp - 56]
    cmp rax, 0
    je .case_0
    cmp rax, 1
    je .case_1
    cmp rax, 2
    je .case_2
    jmp .footer

.case_0:
    lea rdi, [s_inst_p_open]
    call http_echo_cstr

    lea rdi, [s_inst_readme]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov [rbp - 96], rax

    lea rdi, [s_inst_s0_welcome]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rbp - 96]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo

    lea rdi, [s_inst_s0_mid]
    call http_echo_cstr
    lea rdi, [s_inst_s0_link]
    call _inst_e
    lea rdi, [s_inst_s0_end]
    call http_echo_cstr
    jmp .footer

.case_1:
    lea rdi, [s_inst_h1_open]
    call http_echo_cstr
    lea rdi, [s_inst_s1_h1]
    call _inst_e
    lea rdi, [s_inst_h1_close_p]
    call http_echo_cstr
    lea rdi, [s_inst_s1_intro]
    call _inst_e
    lea rdi, [s_inst_s1_form1]
    call http_echo_cstr
    lea rdi, [s_inst_s1_l_title]
    call _inst_e
    lea rdi, [s_inst_s1_form2]
    call http_echo_cstr
    lea rdi, [s_inst_s1_l_email]
    call _inst_e
    lea rdi, [s_inst_s1_form3]
    call http_echo_cstr
    lea rdi, [s_inst_s1_check]
    call _inst_e
    lea rdi, [s_inst_s1_form4]
    call http_echo_cstr
    lea rdi, [s_inst_s1_btn]
    call _inst_e
    lea rdi, [s_inst_s1_form5]
    call http_echo_cstr
    jmp .footer

.case_2:
    ; Read $_POST['weblog_title'] and $_POST['admin_email']
    mov rdi, [g_POST]
    lea rsi, [s_inst_k_title]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov [rbp - 64], rax

    mov rdi, [g_POST]
    lea rsi, [s_inst_k_email]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov [rbp - 72], rax

    ; Validate email
    cmp qword [rax + STR_LEN], 0
    jne .chk_valid_email
    lea rdi, [s_inst_err_empty_em]
    call _inst_e
    xor edi, edi
    call wp_die_abort

.chk_valid_email:
    mov rdi, rax
    call is_email
    test rax, rax
    jnz .email_ok
    lea rdi, [s_inst_err_bad_em]
    call _inst_e
    xor edi, edi
    call wp_die_abort

.email_ok:
    lea rdi, [s_inst_h1_open]
    call http_echo_cstr
    lea rdi, [s_inst_s2_h1]
    call _inst_e
    lea rdi, [s_inst_h1_close_p]
    call http_echo_cstr
    lea rdi, [s_inst_s2_p1]
    call _inst_e
    lea rdi, [s_inst_s2_p1_end]
    call http_echo_cstr

    ; Execute DB setup, user creation, welcome email, upgrade_all
    mov rdi, [rbp - 64]
    mov rsi, [rbp - 72]
    mov rdx, [rbp - 48]
    call wp_install
    mov r12, rax                ; $random_password

    ; Emit Finished! summary
    lea rdi, [s_inst_s2_fin_open]
    call http_echo_cstr
    lea rdi, [s_inst_s2_fin]
    call _inst_e
    lea rdi, [s_inst_s2_fin_mid]
    call http_echo_cstr

    lea rdi, [s_inst_wplogin]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov [rbp - 96], rax
    mov rdi, r12
    call zval_str
    mov [rbp - 88], rax
    lea rdi, [s_inst_s2_login_fmt]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rbp - 96]
    mov edx, 2
    call rt_sprintf
    mov rdi, rax
    call http_echo

    lea rdi, [s_inst_s2_note_open]
    call http_echo_cstr
    lea rdi, [s_inst_s2_note]
    call _inst_e
    lea rdi, [s_inst_s2_dl1]
    call http_echo_cstr
    lea rdi, [s_inst_s2_dt_user]
    call _inst_e
    lea rdi, [s_inst_s2_dl2]
    call http_echo_cstr
    lea rdi, [s_inst_s2_dt_pass]
    call _inst_e
    lea rdi, [s_inst_s2_dl3]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [s_inst_s2_dl4]
    call http_echo_cstr
    lea rdi, [s_inst_s2_dt_addr]
    call _inst_e
    lea rdi, [s_inst_s2_dl5]
    call http_echo_cstr
    lea rdi, [s_inst_s2_done]
    call _inst_e
    lea rdi, [s_inst_s2_done_end]
    call http_echo_cstr

.footer:
    lea rdi, [s_inst_foot1]
    call http_echo_cstr
    lea rdi, [s_inst_foot_tr]
    call _inst_e
    lea rdi, [s_inst_foot2]
    call http_echo_cstr

    add rsp, BUF_SIZE + 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
