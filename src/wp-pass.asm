; ============================================================================
; src/wp-pass.asm — WPASM 1.5.2 (Patched) wp-pass.php
; Ported from reference/wp-patched/wp-pass.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_COMMENTS_ROOT
%include "wp_api.inc"

section .rodata

k_post_password:        db "post_password", 0
k_HTTP_REFERER:         db "HTTP_REFERER", 0
pfx_postpass:           db "wp-postpass_", 0

section .text

; ============================================================================
; wp_pass_handler(void) -> void
; source: wp-pass.php:1-11 (PATCHED: stripslashes on post_password and HTTP_REFERER)
; ============================================================================
global wp_pass_handler
wp_pass_handler:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8

    ; $_POST['post_password'] (magic_quotes_gpc = On -> stripslashes)
    cmp qword [g_POST], 0
    je .empty_pass
    mov rdi, [g_POST]
    lea rsi, [k_post_password]
    call arr_get_cstr
    test rax, rax
    jz .empty_pass
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_stripslashes
    mov r12, rax
    jmp .build_name
.empty_pass:
    call str_empty
    mov r12, rax

.build_name:
    ; Cookie name: 'wp-postpass_' . COOKIEHASH
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [pfx_postpass]
    call buf_append_cstr
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .no_hash
    mov rdi, rsp
    call buf_append_str
.no_hash:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax                ; cookie name Str*

    ; 10 days = 864000 seconds
    call rt_time
    add rax, 864000
    mov rdi, rbx                ; name
    mov rsi, r12                ; value
    mov rdx, rax                ; expire
    mov rcx, [g_cookiepath]     ; path
    xor r8d, r8d                ; domain = NULL
    xor r9d, r9d                ; secure = 0
    call http_setcookie

    ; wp_redirect(stripslashes($_SERVER['HTTP_REFERER']))
    cmp qword [g_SERVER], 0
    je .empty_ref
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_REFERER]
    call arr_get_cstr
    test rax, rax
    jz .empty_ref
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_stripslashes
    jmp .do_redir
.empty_ref:
    call str_empty
.do_redir:
    mov rdi, rax
    call wp_redirect

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
