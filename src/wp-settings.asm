; ============================================================================
; src/wp-settings.asm — WPASM 1.5.2 (PATCHED) Core Bootstrap
; Port of reference/wp-patched/wp-settings.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_SETTINGS
%include "wp_api.inc"
extern wpasm_sec_boot_request
extern wp_shop_boot

section .rodata
k_REQUEST_URI:      db "REQUEST_URI", 0
k_SCRIPT_NAME:      db "SCRIPT_NAME", 0
k_QUERY_STRING:     db "QUERY_STRING", 0
k_PHP_SELF:         db "PHP_SELF", 0
k_HTTP_RAW_POST:    db "HTTP_RAW_POST_DATA", 0
k_siteurl:          db "siteurl", 0
k_home:             db "home", 0

s_install_php:      db "install.php", 0
s_setup_cfg_php:    db "setup-config.php", 0
s_wp_admin:         db "wp-admin", 0
s_wp_admin_inst:    db "wp-admin/install.php", 0
s_not_inst_fmt:     db "It doesn't look like you've installed WP yet. Try running <a href='%s'>install.php</a>.", 0
s_slash:            db "/", 0
re_strip_host:      db "|https?://[^/]+|i", 0

h_core_loaded:      db "core_files_loaded", 0
h_plugins_loaded:   db "plugins_loaded", 0
h_init:             db "init", 0

section .text

; Internal helper: _srv_get_str(const char *key) -> Str* or NULL
_srv_get_str:
    push rbx
    mov rbx, rdi
    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .null
    mov rsi, rbx
    call arr_get_cstr
    test rax, rax
    jz .null
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret
.null:
    xor eax, eax
    pop rbx
    ret

; Internal helper: _str_contains_cstr(Str *hay, const char *needle) -> 1 or 0
_str_contains_cstr:
    push rbx
    mov rbx, rdi
    test rbx, rbx
    jz .no
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    setnz al
    movzx eax, al
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret

; ----------------------------------------------------------------------------
; int64_t wp_settings_boot(void)
; Executes the WPASM 1.5.2 (PATCHED) wp-settings.php bootstrap sequence.
; source: wp-settings.php:1
; ----------------------------------------------------------------------------
global wp_settings_boot
wp_settings_boot:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; 5 pushes(40)+48=88 (+8=96, 16-aligned!)

    ; 1. Reset all per-request WPASM globals & hook table
    call wp_state_reset

    ; Ensure g_SERVER exists (in case called in unit tests without http_init_request)
    cmp qword [g_SERVER], 0
    jne .have_srv
    call arr_new
    mov [g_SERVER], rax
.have_srv:

    ; 2. Fix for IIS / missing REQUEST_URI & PHP_SELF (wp-settings.php:27-34)
    lea rdi, [k_PHP_SELF]
    call _srv_get_str
    test rax, rax
    jnz .chk_req_uri
    lea rdi, [k_SCRIPT_NAME]
    call _srv_get_str
    test rax, rax
    jz .chk_req_uri
    mov rdi, rax
    call zval_str
    mov rdi, [g_SERVER]
    lea rsi, [k_PHP_SELF]
    mov rdx, rax
    call arr_set_cstr

.chk_req_uri:
    lea rdi, [k_REQUEST_URI]
    call _srv_get_str
    test rax, rax
    jnz .req_uri_ok

    lea rdi, [k_SCRIPT_NAME]
    call _srv_get_str
    test rax, rax
    jnz .got_sn
    call str_empty
.got_sn:
    mov r12, rax
    lea rdi, [k_QUERY_STRING]
    call _srv_get_str
    test rax, rax
    jz .set_req_uri
    cmp qword [rax + STR_LEN], 0
    je .set_req_uri
    mov r13, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov esi, '?'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax
.set_req_uri:
    mov rdi, r12
    call zval_str
    mov rdi, [g_SERVER]
    lea rsi, [k_REQUEST_URI]
    mov rdx, rax
    call arr_set_cstr

.req_uri_ok:
    ; 3. Start timer (wp-settings.php:49)
    call timer_start

    ; 4. Connect DB and initialize table names (wp-settings.php:59-70)
    call wpdb_init
    test rax, rax
    jz .fail

    ; 5. Register default filters (wp-settings.php:88)
    call wp_default_filters_init

    ; Check if we are running install.php or setup-config.php
    lea rdi, [k_PHP_SELF]
    call _srv_get_str
    mov r12, rax                ; PHP_SELF Str* (may be NULL)
    xor r13d, r13d              ; is_installing = 0
    mov rdi, r12
    lea rsi, [s_install_php]
    call _str_contains_cstr
    test eax, eax
    jnz .mark_installing
    mov rdi, r12
    lea rsi, [s_setup_cfg_php]
    call _str_contains_cstr
    test eax, eax
    jz .not_installing
.mark_installing:
    mov r13d, 1

.not_installing:
    ; 6. update_user_cache & installation check (wp-settings.php:91-99)
    call wpdb_hide_errors
    call update_user_cache
    test r13d, r13d
    jnz .after_inst_chk

    mov rdi, [g_cache_userdata]
    test rdi, rdi
    jz .chk_blog_inst
    call arr_count
    test rax, rax
    jnz .after_inst_chk

.chk_blog_inst:
    call is_blog_installed
    test rax, rax
    jnz .after_inst_chk

    ; Not installed -> die with install link (wp-settings.php:93-97)
    mov rdi, r12
    lea rsi, [s_wp_admin]
    call _str_contains_cstr
    test eax, eax
    jnz .inst_in_admin
    lea rdi, [s_wp_admin_inst]
    jmp .inst_link_str
.inst_in_admin:
    lea rdi, [s_install_php]
.inst_link_str:
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov [rsp + BUF_SIZE], rax   ; args[0]
    lea rdi, [s_not_inst_fmt]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __                     ; translate
    mov rdi, rax
    lea rsi, [rsp + BUF_SIZE]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo
    xor edi, edi
    call wp_die_abort

.after_inst_chk:
    call wpdb_show_errors

    ; 7. Initialize KSES allowed tags (wp-settings.php:112)
    call wp_kses_init

    ; 8. Initialize global WP_Query and WP_Rewrite (wp-settings.php:103)
    lea rdi, [g_wp_query]
    call wp_query_init
    call wp_rewrite_init

    ; 9. COOKIEHASH = md5(get_settings('siteurl')) — PATCHED: runs for import-*.php too,
    ;    only skipped for install.php (wp-settings.php:115-119)
    test r13d, r13d
    jnz .do_vars
    lea rdi, [k_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .hash_siteurl
    call str_empty
.hash_siteurl:
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov [g_cookiehash], rax

.do_vars:
    ; 10. vars.php init (browser detection, $pagenow, smilies, COOKIEPATH, SITECOOKIEPATH)
    call wp_vars_init

    ; Ensure g_cookiepath and g_sitecookiepath are populated if vars.asm left them NULL
    cmp qword [g_cookiepath], 0
    jne .chk_sitecookiepath
    lea rdi, [k_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .mk_cp
    call str_empty
.mk_cp:
    mov r14, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r14, rax
    lea rdi, [re_strip_host]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r15, rax
    call str_empty
    mov rdi, r15
    mov rsi, rax
    mov rdx, r14
    xor ecx, ecx
    call regex_replace
    mov [g_cookiepath], rax

.chk_sitecookiepath:
    cmp qword [g_sitecookiepath], 0
    jne .after_vars
    lea rdi, [k_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .mk_scp
    call str_empty
.mk_scp:
    mov r14, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r14, rax
    lea rdi, [re_strip_host]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r15, rax
    call str_empty
    mov rdi, r15
    mov rsi, rax
    mov rdx, r14
    xor ecx, ecx
    call regex_replace
    mov [g_sitecookiepath], rax

.after_vars:
    ; 11. core_files_loaded & plugins_loaded actions (wp-settings.php:123, 146)
    lea rdi, [h_core_loaded]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

    call wp_shop_boot

    lea rdi, [h_plugins_loaded]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

    ; 12. Load default textdomain & locale (wp-settings.php:151-154)
    call load_default_textdomain
    call wp_locale_init

    ; 13. PATCHED: unconditionally apply add_magic_quotes($_SERVER) (wp-settings.php:162)
    ;     Preserve HTTP_RAW_POST_DATA unslashed (in PHP 4.4 it is a top-level global, not in $_SERVER).
    ;     Note: add_magic_quotes mutates ZVal.val in place, so save the raw Str* pointer!
    xor r14d, r14d
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_RAW_POST]
    call arr_get_cstr
    test rax, rax
    jz .do_magic_srv
    mov r14, [rax + ZVAL_VAL]
.do_magic_srv:
    mov rdi, [g_SERVER]
    call add_magic_quotes
    mov [g_SERVER], rax
    test r14, r14
    jz .after_raw_post_restore
    mov rdi, r14
    call zval_str
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_RAW_POST]
    mov rdx, rax
    call arr_set_cstr
.after_raw_post_restore:

    ; 14. Everything is loaded: do_action('init') (wp-settings.php:170)
    lea rdi, [h_init]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

    ; 15. Native compiled-in plugins (WPASM Security policy + headers)
    call wpasm_sec_boot_request

    mov eax, 1
    jmp .done

.fail:
    xor eax, eax
.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
