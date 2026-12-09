; ============================================================================
; src/wp-content/themes/default/searchform.asm
; Compiled WPASM 1.5.2 Theme Template: default/searchform.php
; Source: reference/wp-patched/wp-content/themes/default/searchform.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db "<form method=", 34, "get", 34, " id=", 34, "searchform", 34, " action=", 34
h_1_len equ $ - h_1
s_1: db "PHP_SELF", 0
h_2:
    db 34, ">", 10, "<div><input type=", 34, "text", 34, " value=", 34
h_2_len equ $ - h_2
h_3:
    db 34, " name=", 34, "s", 34, " id=", 34, "s", 34, " />", 10, "<input type=", 34, "submit", 34, " id=", 34, "se"
    db "archsubmit", 34, " value=", 34, "Search", 34, " />", 10, "</div>", 10, "</form>"
h_3_len equ $ - h_3

section .text

_th_obj_str:
    push rbx
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jnz .ok
.empty:
    call str_empty
.ok:
    pop rbx
    ret

; source: wp-content/themes/default/searchform.php:1
global theme_default_searchform
theme_default_searchform:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/searchform.php:1
    mov rdi, [g_SERVER]
    lea rsi, [s_1]
    call _th_obj_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/searchform.php:2
    mov rdi, [g_s]
    test rdi, rdi
    jnz .s_ok_1
    call str_empty
    mov rdi, rax
.s_ok_1:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
