; ============================================================================
; src/wp-content/themes/default/archives.asm
; Compiled WPASM 1.5.2 Theme Template: default/archives.php
; Source: reference/wp-patched/wp-content/themes/default/archives.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern theme_default_searchform

section .rodata
h_1:
    db 10
h_1_len equ $ - h_1
h_2:
    db 10, "<div id=", 34, "content", 34, " class=", 34, "widecolumn", 34, ">", 10, 10
h_2_len equ $ - h_2
h_3:
    db 10, "<h2>Archives by Month:</h2>", 10, "  <ul>", 10, "    "
h_3_len equ $ - h_3
s_1: db "type=monthly", 0
h_4:
    db "  </ul>", 10, 10, "<h2>Archives by Subject:</h2>", 10, "  <ul>", 10, "  "
    db "   "
h_4_len equ $ - h_4
h_5:
    db "  </ul>", 10, 10, "</div>", 9, 10, 10
h_5_len equ $ - h_5

section .text

; source: wp-content/themes/default/archives.php:1
global theme_default_archives
theme_default_archives:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; line 1: (comment)
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/archives.php:7
    call get_header
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/archives.php:11
    call theme_default_searchform
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/archives.php:15
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call wp_get_archives
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/archives.php:20
    xor edi, edi
    call wp_list_cats
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/archives.php:25
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
