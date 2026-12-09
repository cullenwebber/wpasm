; ============================================================================
; src/wp-content/themes/default/links.asm
; Compiled WPASM 1.5.2 Theme Template: default/links.php
; Source: reference/wp-patched/wp-content/themes/default/links.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db 10
h_1_len equ $ - h_1
h_2:
    db 10, "<div id=", 34, "content", 34, " class=", 34, "widecolumn", 34, ">", 10, 10, "<h2>Link"
    db "s:</h2>", 10, "<ul>", 10
h_2_len equ $ - h_2
h_3:
    db "</ul>", 10, 10, "</div>", 9, 10, 10
h_3_len equ $ - h_3

section .text

; source: wp-content/themes/default/links.php:1
global theme_default_links
theme_default_links:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; line 1: (comment)
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/links.php:7
    call get_header
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/links.php:13
    xor edi, edi
    call get_links_list
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/links.php:18
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
