; ============================================================================
; src/wp-content/themes/default/404.asm
; Compiled WPASM 1.5.2 Theme Template: default/404.php
; Source: reference/wp-patched/wp-content/themes/default/404.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db 10, 9, "<div id=", 34, "content", 34, " class=", 34, "narrowcolumn", 34, ">", 10, 10, 9, 9, "<h2"
    db " class=", 34, "center", 34, ">Error 404 - Not Found</h2>", 10, 10, 9, "</d"
    db "iv>", 10, 10
h_1_len equ $ - h_1
h_2:
    db 10
h_2_len equ $ - h_2

section .text

; source: wp-content/themes/default/404.php:1
global theme_default_404
theme_default_404:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; source: default/404.php:1
    call get_header
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/404.php:9
    call get_sidebar
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/404.php:11
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
