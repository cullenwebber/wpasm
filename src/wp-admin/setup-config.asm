; ============================================================================
; src/wp-admin/setup-config.asm — Port of wp-admin/setup-config.php (WP 1.5.2 PATCHED)
; Includes Patch 05 hardening:
;   - Prefix validated against /^[a-zA-Z0-9_]+$/
;   - \ and ' escaped in generated wp-config.php constants
;   - chmod 0640 on generated wp-config.php
; System V AMD64 ABI | NASM 64-bit | Zero libc
; ============================================================================
bits 64
default rel

%define WP_IMPL_INSTALL_A7
%define WP_IMPL_A7_SETUP_CONFIG
%include "wp_api.inc"
%include "a7_internal.inc"

section .rodata

s_sc_cfg_name:          db "wp-config.php", 0
s_sc_sample_name:       db "wp-config-sample.php", 0
s_sc_dotdot:            db "../", 0
s_sc_ct_hdr:            db "Content-Type: text/html; charset=utf-8", 0

s_sc_die_exists:
    db "The file 'wp-config.php' already exists. If you need to reset any of the configuration items in this file, please delete it first. You may try <a href='install.php'>installing now</a>.", 0
s_sc_die_nosample:
    db "Sorry, I need a wp-config-sample.php file to work from. Please re-upload this file from your WPASM installation.", 0
s_sc_die_nowrite:
    db "Sorry, I can't write to the directory. You'll have to either change the permissions on your WPASM directory or create your wp-config.php manually.", 0
s_sc_die_badpfx:
    db "<strong>ERROR</strong>: Table prefix can only contain numbers, letters, and underscores.", 0

s_sc_k_step:            db "step", 0
s_sc_k_dbname:          db "dbname", 0
s_sc_k_uname:           db "uname", 0
s_sc_k_pwd:             db "pwd", 0
s_sc_k_dbhost:          db "dbhost", 0
s_sc_k_prefix:          db "prefix", 0
s_sc_def_pfx:           db "wp_", 0

; 16-byte line prefixes in wp-config-sample.php
s_sc_p_dbname:          db "define('DB_NAME'", 0
s_sc_p_dbuser:          db "define('DB_USER'", 0
s_sc_p_dbpass:          db "define('DB_PASSW", 0
s_sc_p_dbhost:          db "define('DB_HOST'", 0
s_sc_p_prefix:          db "$table_prefix  =", 0

s_sc_tok_wordpress:     db "wordpress", 0
s_sc_tok_username:      db "'username'", 0
s_sc_tok_password:      db "'password'", 0
s_sc_tok_localhost:     db "localhost", 0
s_sc_tok_wppfx:         db "wp_", 0

; Exact HTML header (setup-config.php:17-51)
s_sc_head:
    db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
    db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
    db '<head>', 10
    db '<title>WPASM &rsaquo; Setup Configuration File</title>', 10
    db '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10
    db '<style media="screen" type="text/css">', 10
    db '    <!--', 10
    db 9, 'body {', 10
    db 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10
    db 9, 9, 'margin-left: 15%;', 10
    db 9, 9, 'margin-right: 15%;', 10
    db 9, '}', 10
    db 9, '#logo {', 10
    db 9, 9, 'margin: 0;', 10
    db 9, 9, 'padding: 0;', 10
    db 9, 9, 'background-image: url(http://wordpress.org/images/logo.png);', 10
    db 9, 9, 'background-repeat: no-repeat;', 10
    db 9, 9, 'height: 60px;', 10
    db 9, 9, 'border-bottom: 4px solid #333;', 10
    db 9, '}', 10
    db 9, '#logo a {', 10
    db 9, 9, 'display: block;', 10
    db 9, 9, 'height: 60px;', 10
    db 9, '}', 10
    db 9, '#logo a span {', 10
    db 9, 9, 'display: none;', 10
    db 9, '}', 10
    db 9, 'p, li {', 10
    db 9, 9, 'line-height: 140%;', 10
    db 9, '}', 10
    db '    -->', 10
    db 9, '</style>', 10
    db '</head>', 10
    db '<body> ', 10
    db '<h1 id="logo"><a href="http://wordpress.org"><span>WPASM</span></a></h1> ', 10, 0

; Exact Step 0 HTML (setup-config.php:56-66)
s_sc_step0:
    db ' ', 10
    db '<p>Welcome to WPASM. Before getting started, we need some information on the database. You will need to know the following items before proceeding.</p> ', 10
    db '<ol> ', 10
    db '  <li>Database name</li> ', 10
    db '  <li>Database username</li> ', 10
    db '  <li>Database password</li> ', 10
    db '  <li>Database host</li> ', 10
    db '  <li>Table prefix (if you want to run more than one WPASM in a single database) </li>', 10
    db '</ol> ', 10
    db "<p><strong>If for any reason this automatic file creation doesn't work, don't worry. All this does is fill in the database information to a configuration file. You may also simply open <code>wp-config-sample.php</code> in a text editor, fill in your information, and save it as <code>wp-config.php</code>. </strong></p>", 10
    db '<p>In all likelihood, these items were supplied to you by your ISP. If you do not have this information, then you will need to contact them before you can continue. If you&#8217;re all ready, <a href="setup-config.php?step=1">let&#8217;s go</a>! </p>', 10, 0

; Exact Step 1 HTML (setup-config.php:71-103)
s_sc_step1:
    db ' ', 10
    db '</p> ', 10
    db '<form method="post" action="setup-config.php?step=2"> ', 10
    db "  <p>Below you should enter your database connection details. If you're not sure about these, contact your host. </p>", 10
    db '  <table> ', 10
    db '    <tr> ', 10
    db '      <th scope="row">Database Name</th> ', 10
    db '      <td><input name="dbname" type="text" size="45" value="wordpress" /></td> ', 10
    db '      <td>The name of the database you want to run WP in. </td> ', 10
    db '    </tr> ', 10
    db '    <tr> ', 10
    db '      <th scope="row">User Name</th> ', 10
    db '      <td><input name="uname" type="text" size="45" value="username" /></td> ', 10
    db '      <td>Your MySQL username</td> ', 10
    db '    </tr> ', 10
    db '    <tr> ', 10
    db '      <th scope="row">Password</th> ', 10
    db '      <td><input name="pwd" type="text" size="45" value="password" /></td> ', 10
    db '      <td>...and MySQL password.</td> ', 10
    db '    </tr> ', 10
    db '    <tr> ', 10
    db '      <th scope="row">Database Host</th> ', 10
    db '      <td><input name="dbhost" type="text" size="45" value="localhost" /></td> ', 10
    db "      <td>99% chance you won't need to change this value.</td> ", 10
    db '    </tr> ', 10
    db '    <tr>', 10
    db '      <th scope="row">Table Prefix</th>', 10
    db '      <td><input name="prefix" type="text" id="prefix" value="wp_" size="45" /></td>', 10
    db '      <td>If you want to run multiple WPASM installations in a single database, change this.</td>', 10
    db '    </tr> ', 10
    db '  </table> ', 10
    db '  <input name="submit" type="submit" value="Submit" /> ', 10
    db '</form> ', 10, 0

; Exact Step 2 HTML (setup-config.php:156-157)
s_sc_step2:
    db ' ', 10
    db "<p>All right sparky! You've made it through this part of the installation. WPASM can now communicate with your database. If you are ready, time now to <a href=", '"', "install.php", '"', ">run the install!</a></p> ", 10, 0

; Closing HTML (setup-config.php:162-164)
s_sc_foot:
    db ' ', 10, '</body>', 10, '</html>', 10, 0

section .text

; ============================================================================
; wp_setup_config_validate_prefix(Str *prefix) -> int64_t (1 valid, 0 invalid)
; source: wp-admin/setup-config.php:114
; Validates $prefix against /^[a-zA-Z0-9_]+$/ (non-empty alphanumeric/underscore).
; ============================================================================
global wp_setup_config_validate_prefix
wp_setup_config_validate_prefix:
    test rdi, rdi
    jz .invalid
    mov rcx, [rdi + STR_LEN]
    test rcx, rcx
    jz .invalid
    mov rsi, [rdi + STR_PTR]
.loop:
    movzx eax, byte [rsi]
    cmp al, 'a'
    jb .chk_upper
    cmp al, 'z'
    jbe .ok_char
.chk_upper:
    cmp al, 'A'
    jb .chk_digit
    cmp al, 'Z'
    jbe .ok_char
.chk_digit:
    cmp al, '0'
    jb .invalid
    cmp al, '9'
    jbe .ok_char
    cmp al, '_'
    je .ok_char
    jmp .invalid
.ok_char:
    inc rsi
    dec rcx
    jnz .loop
    mov eax, 1
    ret
.invalid:
    xor eax, eax
    ret

; ============================================================================
; wp_setup_config_escape_php_single(Str *val) -> Str*
; source: wp-admin/setup-config.php:126
; Escapes \ -> \\ and ' -> \' (exact str_replace(array('\\', "'"), array('\\\\', "\\'"), $val)).
; ============================================================================
global wp_setup_config_escape_php_single
wp_setup_config_escape_php_single:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi

    test rbx, rbx
    jnz .have_str
    call str_empty
    jmp .done

.have_str:
    mov rdi, rsp
    mov rsi, [rbx + STR_LEN]
    add rsi, 16
    call buf_init

    mov r12, [rbx + STR_PTR]
    mov r13, [rbx + STR_LEN]
    test r13, r13
    jz .finish

.loop:
    movzx r14d, byte [r12]
    cmp r14b, '\'
    je .esc
    cmp r14b, "'"
    je .esc
    mov rdi, rsp
    mov sil, r14b
    call buf_append_byte
    jmp .next
.esc:
    mov rdi, rsp
    mov sil, '\'
    call buf_append_byte
    mov rdi, rsp
    mov sil, r14b
    call buf_append_byte
.next:
    inc r12
    dec r13
    jnz .loop

.finish:
    mov rdi, rsp
    call buf_to_str
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _sc_wrap_sq(Str *s) -> Str* ("'" . s . "'")
_sc_wrap_sq:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, [rbx + STR_LEN]
    add rsi, 4
    call buf_init
    mov rdi, rsp
    mov sil, "'"
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov sil, "'"
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; wp_setup_config_rewrite_lines(Str *sample, Str *dbname, Str *uname,
;                               Str *passwrd, Str *dbhost, Str *prefix) -> Str*
; source: wp-admin/setup-config.php:126-153
; Rewrites wp-config-sample.php lines preserving original line endings.
; ============================================================================
global wp_setup_config_rewrite_lines
wp_setup_config_rewrite_lines:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 88
    ; [rbp-48]=sample, [rbp-56]=dbname_esc, [rbp-64]=uname_q ("'uname_esc'")
    ; [rbp-72]=pass_q ("'passwrd_esc'"), [rbp-80]=dbhost_esc, [rbp-88]=prefix
    ; [rbp-96]=scan_ptr, [rbp-104]=scan_end
    ; [rsp]=out StrBuf
    mov [rbp - 48], rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    mov r15, r8
    mov [rbp - 88], r9

    ; Escape all 4 DB constants
    mov rdi, r12
    call wp_setup_config_escape_php_single
    mov [rbp - 56], rax

    mov rdi, r13
    call wp_setup_config_escape_php_single
    mov rdi, rax
    call _sc_wrap_sq
    mov [rbp - 64], rax

    mov rdi, r14
    call wp_setup_config_escape_php_single
    mov rdi, rax
    call _sc_wrap_sq
    mov [rbp - 72], rax

    mov rdi, r15
    call wp_setup_config_escape_php_single
    mov [rbp - 80], rax

    mov rdi, rsp
    mov rsi, 2048
    call buf_init

    mov rax, [rbp - 48]
    test rax, rax
    jz .done
    mov rbx, [rax + STR_PTR]
    mov rcx, [rax + STR_LEN]
    lea rdx, [rbx + rcx]
    mov [rbp - 96], rbx
    mov [rbp - 104], rdx

.line_loop:
    mov r12, [rbp - 96]
    mov r13, [rbp - 104]
    cmp r12, r13
    jae .done

    ; Find end of line (inclusive of '\n')
    mov r14, r12
.find_nl:
    cmp r14, r13
    jae .got_line
    mov al, byte [r14]
    inc r14
    cmp al, 10
    jne .find_nl

.got_line:
    mov [rbp - 96], r14
    mov rsi, r14
    sub rsi, r12                ; line_len
    mov rdi, r12
    call str_new
    mov r15, rax                ; $line Str*

    cmp qword [r15 + STR_LEN], 16
    jb .emit_line

    ; Check 5 16-byte cases
    mov rdi, [r15 + STR_PTR]
    lea rsi, [s_sc_p_dbname]
    mov edx, 16
    call rt_memcmp
    test rax, rax
    jnz .chk_dbuser
    lea rdi, [s_sc_tok_wordpress]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 56]
    mov rdx, r15
    call str_replace
    mov r15, rax
    jmp .emit_line

.chk_dbuser:
    mov rdi, [r15 + STR_PTR]
    lea rsi, [s_sc_p_dbuser]
    mov edx, 16
    call rt_memcmp
    test rax, rax
    jnz .chk_dbpass
    lea rdi, [s_sc_tok_username]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 64]
    mov rdx, r15
    call str_replace
    mov r15, rax
    jmp .emit_line

.chk_dbpass:
    mov rdi, [r15 + STR_PTR]
    lea rsi, [s_sc_p_dbpass]
    mov edx, 16
    call rt_memcmp
    test rax, rax
    jnz .chk_dbhost
    lea rdi, [s_sc_tok_password]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 72]
    mov rdx, r15
    call str_replace
    mov r15, rax
    jmp .emit_line

.chk_dbhost:
    mov rdi, [r15 + STR_PTR]
    lea rsi, [s_sc_p_dbhost]
    mov edx, 16
    call rt_memcmp
    test rax, rax
    jnz .chk_prefix
    lea rdi, [s_sc_tok_localhost]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 80]
    mov rdx, r15
    call str_replace
    mov r15, rax
    jmp .emit_line

.chk_prefix:
    mov rdi, [r15 + STR_PTR]
    lea rsi, [s_sc_p_prefix]
    mov edx, 16
    call rt_memcmp
    test rax, rax
    jnz .emit_line
    lea rdi, [s_sc_tok_wppfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 88]
    mov rdx, r15
    call str_replace
    mov r15, rax

.emit_line:
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    jmp .line_loop

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; Helper: _sc_base_dir() -> Str* (ABSPATH or "../")
_sc_base_dir:
    sub rsp, 8
    mov rax, [g_abspath]
    test rax, rax
    jz .fb
    cmp qword [rax + STR_LEN], 0
    je .fb
    add rsp, 8
    ret
.fb:
    lea rdi, [s_sc_dotdot]
    call str_from_cstr
    add rsp, 8
    ret

; Helper: _sc_get_post_trimmed(const char *key) -> Str* (trim(stripslashes($_POST[key])))
_sc_get_post_trimmed:
    sub rsp, 8
    mov rsi, rdi
    mov rdi, [g_POST]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    add rsp, 8
    ret

; ============================================================================
; wp_setup_config_handler() -> void
; source: wp-admin/setup-config.php:1
; ============================================================================
global wp_setup_config_handler
wp_setup_config_handler:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104
    ; [rbp-48]=base_dir, [rbp-56]=cfg_path, [rbp-64]=sample_path, [rbp-72]=sample_content
    ; [rbp-80]=step, [rbp-88]=dbname, [rbp-96]=uname, [rbp-104]=passwrd
    ; [rbp-112]=dbhost, [rbp-120]=prefix, [rbp-128]=fd

    call _sc_base_dir
    mov [rbp - 48], rax

    ; cfg_path = base_dir . "wp-config.php"
    lea rdi, [s_sc_cfg_name]
    call str_from_cstr
    mov rdi, [rbp - 48]
    mov rsi, rax
    call str_concat
    mov [rbp - 56], rax

    ; 1. if (file_exists('../wp-config.php')) die(...)
    mov rdi, [rax + STR_PTR]
    mov esi, F_OK
    call sys_access
    test rax, rax
    js .no_cfg
    lea rdi, [s_sc_die_exists]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.no_cfg:
    ; sample_path = base_dir . "wp-config-sample.php"
    lea rdi, [s_sc_sample_name]
    call str_from_cstr
    mov rdi, [rbp - 48]
    mov rsi, rax
    call str_concat
    mov [rbp - 64], rax

    ; 2. if (!file_exists('../wp-config-sample.php')) die(...)
    mov rdi, [rax + STR_PTR]
    mov esi, F_OK
    call sys_access
    test rax, rax
    jns .has_sample
    lea rdi, [s_sc_die_nosample]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.has_sample:
    mov rax, [rbp - 64]
    mov rdi, [rax + STR_PTR]
    call sys_read_file_all
    mov [rbp - 72], rax

    ; 3. if (!is_writable('../')) die(...)
    mov rax, [rbp - 48]
    mov rdi, [rax + STR_PTR]
    mov esi, W_OK
    call sys_access
    test rax, rax
    jns .writable_ok
    lea rdi, [s_sc_die_nowrite]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.writable_ok:
    ; 4. $step = isset($_GET['step']) ? $_GET['step'] : 0
    mov qword [rbp - 80], 0
    mov rdi, [g_GET]
    lea rsi, [s_sc_k_step]
    call arr_get_cstr
    test rax, rax
    jz .step_ready
    mov rdi, rax
    call zval_to_int
    mov [rbp - 80], rax
.step_ready:

    ; 5. header('Content-Type: text/html; charset=utf-8')
    lea rdi, [s_sc_ct_hdr]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header

    ; 6. Emit HTML header
    lea rdi, [s_sc_head]
    call http_echo_cstr

    ; 7. switch ($step)
    mov rax, [rbp - 80]
    cmp rax, 0
    je .case_0
    cmp rax, 1
    je .case_1
    cmp rax, 2
    je .case_2
    jmp .footer

.case_0:
    lea rdi, [s_sc_step0]
    call http_echo_cstr
    jmp .footer

.case_1:
    lea rdi, [s_sc_step1]
    call http_echo_cstr
    jmp .footer

.case_2:
    lea rdi, [s_sc_k_dbname]
    call _sc_get_post_trimmed
    mov [rbp - 88], rax

    lea rdi, [s_sc_k_uname]
    call _sc_get_post_trimmed
    mov [rbp - 96], rax

    lea rdi, [s_sc_k_pwd]
    call _sc_get_post_trimmed
    mov [rbp - 104], rax

    lea rdi, [s_sc_k_dbhost]
    call _sc_get_post_trimmed
    mov [rbp - 112], rax

    lea rdi, [s_sc_k_prefix]
    call _sc_get_post_trimmed
    mov [rbp - 120], rax

    ; if (empty($prefix)) $prefix = 'wp_'
    cmp qword [rax + STR_LEN], 0
    jne .chk_pfx
    lea rdi, [s_sc_def_pfx]
    call str_from_cstr
    mov [rbp - 120], rax

.chk_pfx:
    ; PATCHED (Patch 05): validate $prefix against /^[a-zA-Z0-9_]+$/
    mov rdi, [rbp - 120]
    call wp_setup_config_validate_prefix
    test eax, eax
    jnz .pfx_ok
    lea rdi, [s_sc_die_badpfx]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.pfx_ok:
    ; Test DB connection with provided credentials
    mov rax, [rbp - 88]
    mov [g_db_name], rax
    mov rax, [rbp - 96]
    mov [g_db_user], rax
    mov rax, [rbp - 104]
    mov [g_db_pass], rax
    mov rax, [rbp - 112]
    mov [g_db_host], rax

    ; Reset persistent connection handle so wpdb_init tests the new credentials
    mov qword [g_wpdb + WPDB_CONN], 0
    mov qword [g_wpdb + WPDB_DBH_READY], 0
    call wpdb_init
    test rax, rax
    jnz .db_ok
    xor edi, edi
    call wp_die_abort

.db_ok:
    ; Rewrite wp-config-sample.php with escaped constants
    mov rdi, [rbp - 72]
    mov rsi, [rbp - 88]
    mov rdx, [rbp - 96]
    mov rcx, [rbp - 104]
    mov r8, [rbp - 112]
    mov r9, [rbp - 120]
    call wp_setup_config_rewrite_lines
    mov rbx, rax                ; final wp-config.php contents

    ; Open ../wp-config.php (O_WRONLY|O_CREAT|O_TRUNC, 0640)
    mov rax, [rbp - 56]
    mov rdi, [rax + STR_PTR]
    mov esi, O_WRONLY | O_CREAT | O_TRUNC
    mov edx, 0o640
    call sys_open
    test rax, rax
    js .after_write
    mov [rbp - 128], rax

    mov rdi, rax
    mov rsi, [rbx + STR_PTR]
    mov rdx, [rbx + STR_LEN]
    call sys_write_all

    mov rdi, [rbp - 128]
    call sys_close

.after_write:
    ; PATCHED (Patch 05): chmod('../wp-config.php', 0640)
    mov rax, [rbp - 56]
    mov rdi, [rax + STR_PTR]
    mov esi, 0o640
    call sys_chmod

    lea rdi, [s_sc_step2]
    call http_echo_cstr

.footer:
    lea rdi, [s_sc_foot]
    call http_echo_cstr

    add rsp, 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
