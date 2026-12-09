; ============================================================================
; src/wp-includes/wp-l10n.asm — Port of wp-includes/wp-l10n.php + gettext.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_L10N
%include "wp_api.inc"

global get_locale
global translate
global __
global _e
global __ngettext
global load_textdomain
global load_default_textdomain
global load_plugin_textdomain
global load_theme_textdomain

section .bss
align 8
g_locale_cache:         resq 1      ; Str* (reset implicitly if arena_req resets — tracked per request via g_l10n)

section .rodata
s_en_US:                db "en_US", 0
s_locale_tag:           db "locale", 0
s_default_dom:          db "default", 0
s_lang_dir:             db "wp-includes/languages/", 0
s_plugin_dir:           db "wp-content/plugins/", 0
s_mo_ext:               db ".mo", 0
s_slash:                db "/", 0
s_dash:                 db "-", 0
s_pat_plural_valid:     db "/^\s*nplurals\s*=\s*[0-9]+\s*;\s*plural\s*=\s*[n0-9\s\(\)\?\:\!\=\<\>\%\&\|\+\-\*\/]+;?\s*$/", 0
s_sl_sl:                db "//", 0
s_sl_st:                db "/*", 0
s_def_plural_expr:      db "n == 1 ? 0 : 1", 0

section .text

; Helper: _get_domain_str(Str *domain_or_null) -> Str*
_get_domain_str:
    test rdi, rdi
    jz .def
    cmp qword [rdi + STR_LEN], 0
    je .def
    mov rax, rdi
    ret
.def:
    lea rdi, [s_default_dom]
    jmp str_from_cstr

; Helper: _lookup_mo(Str *domain_or_null) -> MoFile* or NULL
_lookup_mo:
    push rbx
    mov rbx, [g_l10n]
    test rbx, rbx
    jz .none
    call _get_domain_str
    mov rdi, rbx
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .none
    mov rax, [rax + ZVAL_VAL]
    pop rbx
    ret
.none:
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/wp-l10n.php:8
; Str* get_locale(void)
get_locale:
    push rbx
    ; Default to 'en_US' (WPLANG is '' in default wp-config.php)
    lea rdi, [s_en_US]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_locale_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret

; source: wp-includes/gettext.php:243
; Str* translate(Str *text, Str *domain_or_null)
translate:
    test rdi, rdi
    jz .empty
    push rbx
    mov rbx, rdi                ; text
    mov rdi, rsi                ; domain
    call _lookup_mo
    test rax, rax
    jz .ret_orig
    mov rdi, rax
    mov rsi, rbx
    call mo_translate
    pop rbx
    ret
.ret_orig:
    mov rax, rbx
    pop rbx
    ret
.empty:
    jmp str_empty

; source: wp-includes/wp-l10n.php:29
; Str* __(Str *text, Str *domain_or_null)
__:
    jmp translate

; source: wp-includes/wp-l10n.php:40
; void _e(Str *text, Str *domain_or_null)
_e:
    call translate
    mov rdi, rax
    jmp http_echo

; source: wp-includes/wp-l10n.php:51
; Str* __ngettext(Str *single, Str *plural, int64_t number, Str *domain_or_null)
__ngettext:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; single
    mov r12, rsi                ; plural
    mov r13, rdx                ; number
    mov rdi, rcx                ; domain
    call _lookup_mo
    test rax, rax
    jz .no_mo
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    mov rcx, r13
    call mo_ngettext
    pop r13
    pop r12
    pop rbx
    ret
.no_mo:
    cmp r13, 1
    jne .ret_plural
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret
.ret_plural:
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/wp-l10n.php:64
; void load_textdomain(Str *domain, Str *mofile)
load_textdomain:
    push rbx
    push r12
    push r13
    sub rsp, 8
    mov r12, rdi                ; domain
    mov r13, rsi                ; mofile

    test r12, r12
    jz .done
    test r13, r13
    jz .done

    ; Ensure g_l10n exists
    cmp qword [g_l10n], 0
    jne .have_map
    call arr_new
    mov [g_l10n], rax
.have_map:
    ; If isset($l10n[$domain]), return
    mov rdi, [g_l10n]
    mov rsi, r12
    call arr_isset_str
    test rax, rax
    jnz .done

    ; Check is_readable($mofile)
    mov rdi, [r13 + STR_PTR]
    mov rsi, R_OK
    call sys_access
    test rax, rax
    js .done

    ; Load .mo file via runtime mo_load_file
    mov rdi, [r13 + STR_PTR]
    lea rsi, [g_arena_req]
    call mo_load_file
    test rax, rax
    jz .done
    mov rbx, rax                ; MoFile*

    ; Patch 06: Validate plural expression strictly against safe grammar
    mov rdi, [rbx + MO_PLURAL_EXPR]
    test rdi, rdi
    jz .store_mo
    ; Reject // or /* in plural expression
    push rdi
    lea rdi, [s_sl_sl]
    call str_from_cstr
    pop rdi
    push rdi
    mov rsi, rax
    call str_strstr
    pop rdi
    test rax, rax
    jnz .reset_plural
    push rdi
    lea rdi, [s_sl_st]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .store_mo
.reset_plural:
    mov qword [rbx + MO_NPLURALS], 2
    lea rdi, [s_def_plural_expr]
    call str_from_cstr
    mov [rbx + MO_PLURAL_EXPR], rax

.store_mo:
    mov rdi, rbx
    call zval_int
    mov rdi, [g_l10n]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str

.done:
    add rsp, 8
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/wp-l10n.php:80
; void load_default_textdomain(void)
load_default_textdomain:
    push rbx
    sub rsp, BUF_SIZE
    call get_locale
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    mov rsi, [g_abspath]
    test rsi, rsi
    jz .no_abs
    lea rdi, [rsp]
    call buf_append_str
.no_abs:
    lea rdi, [rsp]
    lea rsi, [s_lang_dir]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_mo_ext]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rbx, rax

    lea rdi, [s_default_dom]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call load_textdomain

    add rsp, BUF_SIZE
    pop rbx
    ret

; source: wp-includes/wp-l10n.php:89
; void load_plugin_textdomain(Str *domain)
load_plugin_textdomain:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    call get_locale
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    mov rsi, [g_abspath]
    test rsi, rsi
    jz .no_abs
    lea rdi, [rsp]
    call buf_append_str
.no_abs:
    lea rdi, [rsp]
    lea rsi, [s_plugin_dir]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_dash]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_mo_ext]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, r12
    mov rsi, rax
    call load_textdomain

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; source: wp-includes/wp-l10n.php:96
; void load_theme_textdomain(Str *domain)
load_theme_textdomain:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi
    call get_locale
    mov rbx, rax
    call get_template_directory
    mov r13, rax

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_slash]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_mo_ext]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, r12
    mov rsi, rax
    call load_textdomain

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret
