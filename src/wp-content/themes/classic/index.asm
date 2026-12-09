; ============================================================================
; src/wp-content/themes/classic/index.asm
; Compiled WPASM 1.5.2 Theme Template: classic/index.php
; Source: reference/wp-patched/wp-content/themes/classic/index.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern wp_link_pages

section .rodata
h_1:
    db 10
h_1_len equ $ - h_1
h_2:
    db 10
h_2_len equ $ - h_2
s_1: db 0
s_2: db "<h2>", 0
s_3: db "</h2>", 0
h_3:
    db 9, 10, "<div class=", 34, "post", 34, " id=", 34, "post-"
h_3_len equ $ - h_3
h_4:
    db 34, ">", 10, 9, " <h3 class=", 34, "storytitle", 34, "><a href=", 34
h_4_len equ $ - h_4
h_5:
    db 34, " rel=", 34, "bookmark", 34, ">"
h_5_len equ $ - h_5
h_6:
    db "</a></h3>", 10, 9, "<div class=", 34, "meta", 34, ">"
h_6_len equ $ - h_6
s_4: db "Filed under:", 0
h_7:
    db " "
h_7_len equ $ - h_7
s_5: db ",", 0
h_8:
    db " &#8212; "
h_8_len equ $ - h_8
h_9:
    db " @ "
h_9_len equ $ - h_9
h_10:
    db " "
h_10_len equ $ - h_10
s_6: db "Edit This", 0
h_11:
    db "</div>", 10, 9, 10, 9, "<div class=", 34, "storycontent", 34, ">", 10, 9, 9
h_11_len equ $ - h_11
s_7: db "(more...)", 0
h_12:
    db 9, "</div>", 10, 9, 10, 9, "<div class=", 34, "feedback", 34, ">", 10, "            "
h_12_len equ $ - h_12
h_13:
    db "            "
h_13_len equ $ - h_13
s_8: db "Comments (0)", 0
s_9: db "Comments (1)", 0
s_10: db "Comments (%)", 0
h_14:
    db 9, "</div>", 10, 10, "</div>", 10, 10
h_14_len equ $ - h_14
h_15:
    db 10
h_15_len equ $ - h_15
h_16:
    db "<p>"
h_16_len equ $ - h_16
s_11: db "Sorry, no posts matched your criteria.", 0
h_17:
    db "</p>", 10
h_17_len equ $ - h_17
h_18:
    db 10
h_18_len equ $ - h_18
s_12: db " &#8212; ", 0
s_13: db "&laquo; Previous Page", 0
s_14: db "Next Page &raquo;", 0
h_19:
    db 10
h_19_len equ $ - h_19

section .text

; source: wp-content/themes/classic/index.php:1
global theme_classic_index
theme_classic_index:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; source: classic/index.php:1
    call get_header
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: classic/index.php:5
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
    ; source: classic/index.php:7
    lea rdi, [s_1]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_2]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_3]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    mov ecx, 1
    call the_date
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: classic/index.php:9
    call the_ID
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: classic/index.php:10
    call the_permalink
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: classic/index.php:10
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: classic/index.php:11
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: classic/index.php:11
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call the_category
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: classic/index.php:11
    xor edi, edi
    mov esi, 1
    call the_author
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: classic/index.php:11
    xor edi, edi
    call the_time
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: classic/index.php:11
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call edit_post_link
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: classic/index.php:14
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call the_content
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: classic/index.php:18
    xor edi, edi
    call wp_link_pages
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: classic/index.php:19
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    xor ecx, ecx
    xor r8d, r8d
    call comments_popup_link
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: classic/index.php:24
    xor edi, edi
    call comments_template
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: classic/index.php:26
    jmp .wtop_3
.wend_4:
    jmp .endif_2
.else_1:
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: classic/index.php:27
    lea rdi, [s_11]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: classic/index.php:28
.endif_2:
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: classic/index.php:30
    lea rdi, [s_12]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_13]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_14]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call posts_nav_link
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: classic/index.php:32
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
