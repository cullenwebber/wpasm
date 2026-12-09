; ============================================================================
; src/wp-content/themes/default/archive.asm
; Compiled WPASM 1.5.2 Theme Template: default/archive.php
; Source: reference/wp-patched/wp-content/themes/default/archive.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern theme_default_searchform

section .rodata
h_1:
    db 10, 9, "<div id=", 34, "content", 34, " class=", 34, "narrowcolumn", 34, ">", 10, 10, 9, 9
h_1_len equ $ - h_1
h_2:
    db 10, 9, 9, " "
h_2_len equ $ - h_2
h_3:
    db 9, 9, 9, 9, 10, 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Archive for the '"
h_3_len equ $ - h_3
h_4:
    db "' Category</h2>", 10, 9, 9, 10, " ", 9, "  "
h_4_len equ $ - h_4
h_5:
    db 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Archive for "
h_5_len equ $ - h_5
s_1: db "F jS, Y", 0
h_6:
    db "</h2>", 10, 9, 9, 10, 9, " "
h_6_len equ $ - h_6
h_7:
    db 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Archive for "
h_7_len equ $ - h_7
s_2: db "F, Y", 0
h_8:
    db "</h2>", 10, 10, 9, 9
h_8_len equ $ - h_8
h_9:
    db 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Archive for "
h_9_len equ $ - h_9
s_3: db "Y", 0
h_10:
    db "</h2>", 10, 9, 9, 10, 9, "  "
h_10_len equ $ - h_10
h_11:
    db 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Search Results</h2>", 10, 9, 9, 10, 9
    db "  "
h_11_len equ $ - h_11
h_12:
    db 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Author Archive</h2>", 10, 10, 9, 9
h_12_len equ $ - h_12
s_4: db "paged", 0
h_13:
    db 9, 9, "<h2 class=", 34, "pagetitle", 34, ">Blog Archives</h2>", 10, 10, 9, 9
h_13_len equ $ - h_13
h_14:
    db 10, 10, 9, 9, "<div class=", 34, "navigation", 34, ">", 10, 9, 9, 9, "<div class=", 34, "alig"
    db "nleft", 34, ">"
h_14_len equ $ - h_14
s_5: db "&laquo; Previous Entries", 0
h_15:
    db "</div>", 10, 9, 9, 9, "<div class=", 34, "alignright", 34, ">"
h_15_len equ $ - h_15
s_6: db "Next Entries &raquo;", 0
h_16:
    db "</div>", 10, 9, 9, "</div>", 10, 10, 9, 9
h_16_len equ $ - h_16
h_17:
    db 9, 9, "<div class=", 34, "post", 34, ">", 10, 9, 9, 9, 9, "<h3 id=", 34, "post-"
h_17_len equ $ - h_17
h_18:
    db 34, "><a href=", 34
h_18_len equ $ - h_18
h_19:
    db 34, " rel=", 34, "bookmark", 34, " title=", 34, "Permanent Link to "
h_19_len equ $ - h_19
h_20:
    db 34, ">"
h_20_len equ $ - h_20
h_21:
    db "</a></h3>", 10, 9, 9, 9, 9, "<small>"
h_21_len equ $ - h_21
s_7: db "l, F jS, Y", 0
h_22:
    db "</small>", 10, 9, 9, 9, 9, 10, 9, 9, 9, 9, "<div class=", 34, "entry", 34, ">", 10, 9, 9, 9, 9, 9
h_22_len equ $ - h_22
h_23:
    db 9, 9, 9, 9, "</div>", 10, 9, 9, 10, 9, 9, 9, 9, "<p class=", 34, "postmetadata", 34, ">Posted"
    db " in "
h_23_len equ $ - h_23
s_8: db ", ", 0
h_24:
    db " <strong>|</strong> "
h_24_len equ $ - h_24
s_9: db "Edit", 0
s_10: db 0
s_11: db "<strong>|</strong>", 0
h_25:
    db "  "
h_25_len equ $ - h_25
s_12: db "No Comments &#187;", 0
s_13: db "1 Comment &#187;", 0
s_14: db "% Comments &#187;", 0
h_26:
    db "</p> ", 10, 10, 9, 9, 9, "</div>", 10, 9, 10, 9, 9
h_26_len equ $ - h_26
h_27:
    db 10, 9, 9, "<div class=", 34, "navigation", 34, ">", 10, 9, 9, 9, "<div class=", 34, "align"
    db "left", 34, ">"
h_27_len equ $ - h_27
h_28:
    db "</div>", 10, 9, 9, 9, "<div class=", 34, "alignright", 34, ">"
h_28_len equ $ - h_28
h_29:
    db "</div>", 10, 9, 9, "</div>", 10, 9, 10, 9
h_29_len equ $ - h_29
h_30:
    db 10, 9, 9, "<h2 class=", 34, "center", 34, ">Not Found</h2>", 10, 9, 9
h_30_len equ $ - h_30
h_31:
    db 10, 9
h_31_len equ $ - h_31
h_32:
    db 9, 9, 10, 9, "</div>", 10, 10
h_32_len equ $ - h_32
h_33:
    db 10
h_33_len equ $ - h_33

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

_th_str_truthy:
    test rdi, rdi
    jz .no
    mov rax, [rdi + STR_LEN]
    test rax, rax
    jz .no
    cmp rax, 1
    jne .yes
    mov rcx, [rdi + STR_PTR]
    cmp byte [rcx], '0'
    je .no
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; source: wp-content/themes/default/archive.php:1
global theme_default_archive
theme_default_archive:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; source: default/archive.php:1
    call get_header
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/archive.php:5
    call have_posts
    test rax, rax
    jz .else_1
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/archive.php:7
    mov rdi, [g_posts]
    test rdi, rdi
    jz .p0_skip_3
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .p0_skip_3
    mov rax, [rax + ZVAL_VAL]
    mov [g_post], rax
.p0_skip_3:
    ; source: default/archive.php:8
    xor edi, edi
    call is_category
    test rax, rax
    jz .elif_4
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/archive.php:9
    xor edi, edi
    mov esi, 1
    call single_cat_title
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/archive.php:11
    jmp .endif_5
.elif_4:
    call is_day
    test rax, rax
    jz .elif_6
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/archive.php:12
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: default/archive.php:14
    jmp .endif_5
.elif_6:
    call is_month
    test rax, rax
    jz .elif_7
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/archive.php:15
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: default/archive.php:17
    jmp .endif_5
.elif_7:
    call is_year
    test rax, rax
    jz .elif_8
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: default/archive.php:18
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: default/archive.php:20
    jmp .endif_5
.elif_8:
    call is_search
    test rax, rax
    jz .elif_9
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: default/archive.php:23
    jmp .endif_5
.elif_9:
    xor edi, edi
    call is_author
    test rax, rax
    jz .elif_10
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: default/archive.php:26
    jmp .endif_5
.elif_10:
    mov rdi, [g_GET]
    lea rsi, [s_4]
    call _th_obj_str
    mov rdi, rax
    call _th_str_truthy
    test rax, rax
    jz .elif_11
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: default/archive.php:29
.elif_11:
.endif_5:
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: default/archive.php:33
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call next_posts_link
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: default/archive.php:34
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    call previous_posts_link
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: default/archive.php:37
.wtop_12:
    call have_posts
    test rax, rax
    jz .wend_13
    call the_post
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: default/archive.php:39
    call the_ID
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: default/archive.php:39
    call the_permalink
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: default/archive.php:39
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: default/archive.php:39
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: default/archive.php:40
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: default/archive.php:43
    call the_excerpt
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
    ; source: default/archive.php:46
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call the_category
    lea rdi, [h_24]
    mov rsi, h_24_len
    call http_write
    ; source: default/archive.php:46
    lea rdi, [s_9]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_10]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_11]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call edit_post_link
    lea rdi, [h_25]
    mov rsi, h_25_len
    call http_write
    ; source: default/archive.php:46
    lea rdi, [s_12]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_13]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_14]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    xor ecx, ecx
    xor r8d, r8d
    call comments_popup_link
    lea rdi, [h_26]
    mov rsi, h_26_len
    call http_write
    ; source: default/archive.php:50
    jmp .wtop_12
.wend_13:
    lea rdi, [h_27]
    mov rsi, h_27_len
    call http_write
    ; source: default/archive.php:53
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call next_posts_link
    lea rdi, [h_28]
    mov rsi, h_28_len
    call http_write
    ; source: default/archive.php:54
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    call previous_posts_link
    lea rdi, [h_29]
    mov rsi, h_29_len
    call http_write
    ; source: default/archive.php:57
    jmp .endif_2
.else_1:
    lea rdi, [h_30]
    mov rsi, h_30_len
    call http_write
    ; source: default/archive.php:60
    call theme_default_searchform
    lea rdi, [h_31]
    mov rsi, h_31_len
    call http_write
    ; source: default/archive.php:62
.endif_2:
    lea rdi, [h_32]
    mov rsi, h_32_len
    call http_write
    ; source: default/archive.php:66
    call get_sidebar
    lea rdi, [h_33]
    mov rsi, h_33_len
    call http_write
    ; source: default/archive.php:68
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
