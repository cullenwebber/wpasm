; ============================================================================
; src/wp-admin/upgrade.asm — Port of wp-admin/upgrade.php (WP 1.5.2 patched)
; System V AMD64 ABI | NASM 64-bit | Zero libc
; ============================================================================
bits 64
default rel

%define WP_IMPL_INSTALL_A7
%define WP_IMPL_A7_UPGRADE
%include "wp_api.inc"
%include "a7_internal.inc"

section .rodata

s_upg_cfg_rel:      db "wp-config.php", 0
s_upg_cfg_fallback: db "../wp-config.php", 0
s_upg_die_nocfg:
    db "There doesn't seem to be a wp-config.php file. Double check that you updated wp-config-sample.php with the proper database connection information and renamed it to wp-config.php.", 0
s_upg_k_step:       db "step", 0
s_upg_srv_req_uri:  db "REQUEST_URI", 0
s_upg_srv_php_self: db "PHP_SELF", 0
s_upg_upgrade_php:  db "upgrade.php", 0
s_upg_install_php:  db "install.php", 0
s_upg_inst_path:    db "wp-admin/install.php", 0
s_upg_inst_uri_def: db "/wp-admin/install.php", 0

; Exact HTML header (upgrade.php:11-64)
s_upg_head:
    db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
    db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
    db '<head>', 10
    db 9, '<title>WPASM &rsaquo; Upgrade</title>', 10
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
    db '.step a, .step input {', 10
    db 9, 'font-size: 2em;', 10
    db '}', 10
    db '.step, th {', 10
    db 9, 'text-align: right;', 10
    db '}', 10
    db '#footer {', 10
    db 'text-align: center; border-top: 1px solid #ccc; padding-top: 1em; font-style: italic;', 10
    db '}', 10
    db 9, '-->', 10
    db 9, '</style>', 10
    db '</head>', 10
    db '<body>', 10
    db '<h1 id="logo"><img alt="WPASM" src="http://static.wordpress.org/logo.png" /></h1>', 10, 0

; Step 0 HTML (upgrade.php:69-71)
s_upg_s0_1:         db ' ', 10, '<p>', 0
s_upg_s0_msg:       db 'This file upgrades you from any previous version of WPASM to the latest. It may take a while though, so be patient.', 0
s_upg_s0_2:         db '</p> ', 10, 9, '<h2 class="step"><a href="upgrade.php?step=1">', 0
s_upg_s0_link:      db 'Upgrade WPASM &raquo;', 0
s_upg_s0_3:         db '</a></h2>', 10, 0

; Step 1 HTML (upgrade.php:78-89)
s_upg_s1_1:         db ' ', 10, '<h2>', 0
s_upg_s1_h2:        db 'Step 1', 0
s_upg_s1_2:         db '</h2> ', 10, 9, '<p>', 0
s_upg_s1_done_fmt:  db "There's actually only one step. So if you see this, you're done. <a href='%s'>Have fun</a>!", 0
s_upg_dotdot:       db '../', 0
s_upg_s1_3:         db '</p>', 10, 10, '<!--', 10, '<pre>', 10, 0
s_upg_fmt_queries:  db '%s queries', 0
s_upg_nl1:          db 10, 0
s_upg_fmt_seconds:  db '%s seconds', 0
s_upg_s1_4:         db '</pre>', 10, '-->', 10, 10, 0

; Closing HTML (upgrade.php:93-95)
s_upg_foot:         db ' ', 10, '</body>', 10, '</html>', 10, 0

section .text

; Helper: _upg_e(const char *cstr)
_upg_e:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    add rsp, 8
    ret

; Helper: _upg_config_path() -> Str*
_upg_config_path:
    push rbx
    mov rbx, [g_abspath]
    test rbx, rbx
    jz .fallback
    cmp qword [rbx + STR_LEN], 0
    je .fallback
    lea rdi, [s_upg_cfg_rel]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    pop rbx
    ret
.fallback:
    lea rdi, [s_upg_cfg_fallback]
    call str_from_cstr
    pop rbx
    ret

; ============================================================================
; wp_upgrade_handler() -> void
; source: wp-admin/upgrade.php:1
; ============================================================================
global wp_upgrade_handler
wp_upgrade_handler:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 32
    ; [rbp-40] = step, [rbp-48] = sprintf_args[0]
    ; [rbp-56] = orig_req_uri (ZVal*), [rbp-64] = orig_php_self (ZVal*)

    ; 1. if (!file_exists('../wp-config.php')) die(...)
    call _upg_config_path
    mov rdi, [rax + STR_PTR]
    mov esi, F_OK
    call sys_access
    test rax, rax
    jns .cfg_ok
    lea rdi, [s_upg_die_nocfg]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.cfg_ok:
    ; Emulate define('WP_INSTALLING', true) (upgrade.php:2):
    ; wp-settings.asm checks PHP_SELF for 'install.php' and
    ; functions.asm:get_option_zval checks REQUEST_URI for 'wp-admin/install.php'.
    ; Rewriting 'upgrade.php' -> 'install.php' preserves any subdirectory prefix
    ; for populate_options()'s $guessurl while preventing get_settings()/get_option()
    ; from executing get_alloptions() (+1 query) during upgrade.php.
    mov qword [rbp - 56], 0
    mov qword [rbp - 64], 0

    mov r12, [g_SERVER]
    test r12, r12
    jnz .have_srv
    call arr_new
    mov [g_SERVER], rax
    mov r12, rax
.have_srv:
    mov rdi, r12
    lea rsi, [s_upg_srv_req_uri]
    call arr_get_cstr
    mov [rbp - 56], rax
    test rax, rax
    jz .set_def_uri
    mov rdi, rax
    call zval_to_str
    mov r13, rax

    lea rdi, [s_upg_upgrade_php]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_upg_install_php]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r13
    call str_replace
    mov r13, rax

    lea rdi, [s_upg_inst_path]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .store_uri
.set_def_uri:
    lea rdi, [s_upg_inst_uri_def]
    call str_from_cstr
    mov r13, rax
.store_uri:
    mov rdi, r13
    call zval_str
    mov rdi, r12
    lea rsi, [s_upg_srv_req_uri]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [s_upg_srv_php_self]
    call arr_get_cstr
    mov [rbp - 64], rax
    test rax, rax
    jz .set_def_self
    mov rdi, rax
    call zval_to_str
    mov r13, rax

    lea rdi, [s_upg_upgrade_php]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_upg_install_php]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r13
    call str_replace
    mov r13, rax

    lea rdi, [s_upg_install_php]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .store_self
.set_def_self:
    lea rdi, [s_upg_inst_uri_def]
    call str_from_cstr
    mov r13, rax
.store_self:
    mov rdi, r13
    call zval_str
    mov rdi, r12
    lea rsi, [s_upg_srv_php_self]
    mov rdx, rax
    call arr_set_cstr

    ; 2. Boot wp-settings if needed & start timer
    cmp qword [g_wpdb + WPDB_DBH_READY], 0
    jne .booted
    call wp_settings_boot
.booted:
    call timer_start

    ; 3. $step = $_GET['step']; if (!$step) $step = 0;
    mov qword [rbp - 40], 0
    mov rdi, [g_GET]
    lea rsi, [s_upg_k_step]
    call arr_get_cstr
    test rax, rax
    jz .step_ready
    mov rdi, rax
    call zval_to_int
    mov [rbp - 40], rax
.step_ready:

    ; 4. Emit header HTML (lines 11-64)
    lea rdi, [s_upg_head]
    call http_echo_cstr

    ; 5. switch ($step)
    mov rax, [rbp - 40]
    cmp rax, 0
    je .case_0
    cmp rax, 1
    je .case_1
    jmp .footer

.case_0:
    lea rdi, [s_upg_s0_1]
    call http_echo_cstr
    lea rdi, [s_upg_s0_msg]
    call _upg_e
    lea rdi, [s_upg_s0_2]
    call http_echo_cstr
    lea rdi, [s_upg_s0_link]
    call _upg_e
    lea rdi, [s_upg_s0_3]
    call http_echo_cstr
    jmp .footer

.case_1:
    call wp_upgrade

    lea rdi, [s_upg_s1_1]
    call http_echo_cstr
    lea rdi, [s_upg_s1_h2]
    call _upg_e
    lea rdi, [s_upg_s1_2]
    call http_echo_cstr

    lea rdi, [s_upg_dotdot]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov [rbp - 48], rax
    lea rdi, [s_upg_s1_done_fmt]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rbp - 48]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo

    lea rdi, [s_upg_s1_3]
    call http_echo_cstr

    ; printf(__('%s queries'), $wpdb->num_queries)
    mov rdi, [g_wpdb + WPDB_NUM_QUERIES]
    call zval_int
    mov [rbp - 48], rax
    lea rdi, [s_upg_fmt_queries]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rbp - 48]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo

    lea rdi, [s_upg_nl1]
    call http_echo_cstr

    ; printf(__('%s seconds'), timer_stop(0))
    xor edi, edi
    mov esi, 3
    call timer_stop
    mov rdi, rax
    call zval_str
    mov [rbp - 48], rax
    lea rdi, [s_upg_fmt_seconds]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rbp - 48]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo

    lea rdi, [s_upg_s1_4]
    call http_echo_cstr

.footer:
    lea rdi, [s_upg_foot]
    call http_echo_cstr

    ; Restore $_SERVER['REQUEST_URI'] and $_SERVER['PHP_SELF']
    mov r12, [g_SERVER]
    test r12, r12
    jz .epilogue

    mov rax, [rbp - 56]
    test rax, rax
    jz .unset_uri
    mov rdi, r12
    lea rsi, [s_upg_srv_req_uri]
    mov rdx, rax
    call arr_set_cstr
    jmp .restore_self
.unset_uri:
    lea rdi, [s_upg_srv_req_uri]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call arr_unset_str

.restore_self:
    mov rax, [rbp - 64]
    test rax, rax
    jz .unset_self
    mov rdi, r12
    lea rsi, [s_upg_srv_php_self]
    mov rdx, rax
    call arr_set_cstr
    jmp .epilogue
.unset_self:
    lea rdi, [s_upg_srv_php_self]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call arr_unset_str

.epilogue:
    add rsp, 32
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
