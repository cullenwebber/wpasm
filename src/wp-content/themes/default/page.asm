; ============================================================================
; src/wp-content/themes/default/page.asm
; Compiled WPASM 1.5.2 Theme Template: default/page.php
; Source: reference/wp-patched/wp-content/themes/default/page.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db 10, 9, "<div id=", 34, "content", 34, " class=", 34, "narrowcolumn", 34, ">", 10, 10, "    "
h_1_len equ $ - h_1
h_2:
    db 9, 9, "<div class=", 34, "post", 34, " id=", 34, "post-"
h_2_len equ $ - h_2
h_3:
    db 34, ">", 10, 9, 9, "<h2>"
h_3_len equ $ - h_3
h_4:
    db "</h2>", 10, 9, 9, 9, "<div class=", 34, "entrytext", 34, ">", 10, 9, 9, 9, 9
h_4_len equ $ - h_4
s_1: db "<p class=", 34, "serif", 34, ">Read the rest of this page &raquo;</p>", 0
h_5:
    db 9, 10, 9, 9, 9, 9
h_5_len equ $ - h_5
s_2: db "<p><strong>Pages:</strong> ", 0
s_3: db "</p>", 0
s_4: db "number", 0
h_6:
    db 9, 10, 9, 9, 9, "</div>", 10, 9, 9, "</div>", 10, 9, "  "
h_6_len equ $ - h_6
h_7:
    db 9
h_7_len equ $ - h_7
s_5: db "Edit this entry.", 0
s_6: db "<p>", 0
h_8:
    db 9, "</div>", 10, 10
h_8_len equ $ - h_8
h_9:
    db 10
h_9_len equ $ - h_9

section .text

; source: wp-content/themes/default/page.php:1
global theme_default_page
theme_default_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; source: default/page.php:1
    call get_header
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/page.php:5
    call have_posts
    test rax, rax
    jz .else_1
.wtop_3:
    call have_posts
    test rax, rax
    jz .wend_4
    call the_post
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/page.php:6
    call the_ID
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/page.php:7
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/page.php:9
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call the_content
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/page.php:11
    lea rdi, [s_2]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_3]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_4]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    call link_pages
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: default/page.php:15
    jmp .wtop_3
.wend_4:
.else_1:
.endif_2:
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/page.php:16
    lea rdi, [s_5]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_6]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_3]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call edit_post_link
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: default/page.php:19
    call get_sidebar
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: default/page.php:21
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
