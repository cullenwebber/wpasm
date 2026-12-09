; ============================================================================
; src/wp-content/themes/default/index.asm
; Compiled WPASM 1.5.2 Theme Template: default/index.php
; Source: reference/wp-patched/wp-content/themes/default/index.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern theme_default_searchform

section .rodata
h_1:
    db 10, 9, "<div id=", 34, "content", 34, " class=", 34, "narrowcolumn", 34, ">", 10, 10, 9
h_1_len equ $ - h_1
h_2:
    db 9, 9, 10, 9, 9
h_2_len equ $ - h_2
h_3:
    db 9, 9, 9, 9, 10, 9, 9, 9, "<div class=", 34, "post", 34, " id=", 34, "post-"
h_3_len equ $ - h_3
h_4:
    db 34, ">", 10, 9, 9, 9, 9, "<h2><a href=", 34
h_4_len equ $ - h_4
h_5:
    db 34, " rel=", 34, "bookmark", 34, " title=", 34, "Permanent Link to "
h_5_len equ $ - h_5
h_6:
    db 34, ">"
h_6_len equ $ - h_6
h_7:
    db "</a></h2>", 10, 9, 9, 9, 9, "<small>"
h_7_len equ $ - h_7
s_1: db "F jS, Y", 0
h_8:
    db " <!-- by "
h_8_len equ $ - h_8
h_9:
    db " --></small>", 10, 9, 9, 9, 9, 10, 9, 9, 9, 9, "<div class=", 34, "entry", 34, ">", 10, 9, 9, 9, 9, 9
h_9_len equ $ - h_9
s_2: db "Read the rest of this entry &raquo;", 0
h_10:
    db 9, 9, 9, 9, "</div>", 10, 9, 9, 10, 9, 9, 9, 9, "<p class=", 34, "postmetadata", 34, ">Posted"
    db " in "
h_10_len equ $ - h_10
s_3: db ", ", 0
h_11:
    db " <strong>|</strong> "
h_11_len equ $ - h_11
s_4: db "Edit", 0
s_5: db 0
s_6: db "<strong>|</strong>", 0
h_12:
    db "  "
h_12_len equ $ - h_12
s_7: db "No Comments &#187;", 0
s_8: db "1 Comment &#187;", 0
s_9: db "% Comments &#187;", 0
h_13:
    db "</p>", 10, 9, 9, 9, "</div>", 10, 9, 10, 9, 9
h_13_len equ $ - h_13
h_14:
    db 10, 9, 9, "<div class=", 34, "navigation", 34, ">", 10, 9, 9, 9, "<div class=", 34, "align"
    db "left", 34, ">"
h_14_len equ $ - h_14
s_10: db "&laquo; Previous Entries", 0
h_15:
    db "</div>", 10, 9, 9, 9, "<div class=", 34, "alignright", 34, ">"
h_15_len equ $ - h_15
s_11: db "Next Entries &raquo;", 0
h_16:
    db "</div>", 10, 9, 9, "</div>", 10, 9, 9, 10, 9
h_16_len equ $ - h_16
h_17:
    db 10, 9, 9, "<h2 class=", 34, "center", 34, ">Not Found</h2>", 10, 9, 9, "<p class="
    db 34, "center", 34, ">Sorry, but you are looking for somethin"
    db "g that isn't here.</p>", 10, 9, 9
h_17_len equ $ - h_17
h_18:
    db 10, 9
h_18_len equ $ - h_18
h_19:
    db 10, 9, "</div>", 10, 10
h_19_len equ $ - h_19
h_20:
    db 10
h_20_len equ $ - h_20

section .text

; source: wp-content/themes/default/index.php:1
global theme_default_index
theme_default_index:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; source: default/index.php:1
    call get_header
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/index.php:5
    call have_posts
    test rax, rax
    jz .else_1
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/index.php:7
.wtop_3:
    call have_posts
    test rax, rax
    jz .wend_4
    call the_post
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/index.php:9
    call the_ID
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/index.php:10
    call the_permalink
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/index.php:10
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: default/index.php:10
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/index.php:11
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: default/index.php:11
    xor edi, edi
    mov esi, 1
    call the_author
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: default/index.php:14
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call the_content
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: default/index.php:17
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call the_category
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: default/index.php:17
    lea rdi, [s_4]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_5]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_6]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call edit_post_link
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: default/index.php:17
    lea rdi, [s_7]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_8]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_9]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    xor ecx, ecx
    xor r8d, r8d
    call comments_popup_link
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: default/index.php:20
    jmp .wtop_3
.wend_4:
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: default/index.php:23
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call next_posts_link
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: default/index.php:24
    lea rdi, [s_11]
    call str_from_cstr
    mov rdi, rax
    call previous_posts_link
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: default/index.php:27
    jmp .endif_2
.else_1:
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: default/index.php:31
    call theme_default_searchform
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: default/index.php:33
.endif_2:
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: default/index.php:37
    call get_sidebar
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: default/index.php:39
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
