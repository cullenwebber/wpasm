; ============================================================================
; src/wp-content/themes/classic/sidebar.asm
; Compiled WPASM 1.5.2 Theme Template: classic/sidebar.php
; Source: reference/wp-patched/wp-content/themes/classic/sidebar.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db 10, "<!-- begin sidebar -->", 10, "<div id=", 34, "menu", 34, ">", 10, 10, "<ul>", 10, 9
h_1_len equ $ - h_1
h_2:
    db 9
h_2_len equ $ - h_2
h_3:
    db " <li id=", 34, "categories", 34, ">"
h_3_len equ $ - h_3
s_1: db "Categories:", 0
h_4:
    db 9, "<ul>", 10, 9
h_4_len equ $ - h_4
h_5:
    db 9, "</ul>", 10, " </li>", 10, " <li id=", 34, "search", 34, ">", 10, "   <label for=", 34, "s"
    db 34, ">"
h_5_len equ $ - h_5
s_2: db "Search:", 0
h_6:
    db "</label>", 9, 10, "   <form id=", 34, "searchform", 34, " method=", 34, "get", 34, " "
    db "action=", 34
h_6_len equ $ - h_6
s_3: db "PHP_SELF", 0
h_7:
    db 34, ">", 10, 9, "<div>", 10, 9, 9, "<input type=", 34, "text", 34, " name=", 34, "s", 34, " id=", 34, "s", 34, " s"
    db "ize=", 34, "15", 34, " /><br />", 10, 9, 9, "<input type=", 34, "submit", 34, " value=", 34
h_7_len equ $ - h_7
s_4: db "Search", 0
h_8:
    db 34, " />", 10, 9, "</div>", 10, 9, "</form>", 10, " </li>", 10, " <li id=", 34, "archives", 34, ">"
h_8_len equ $ - h_8
s_5: db "Archives:", 0
h_9:
    db " ", 9, "<ul>", 10, 9, " "
h_9_len equ $ - h_9
s_6: db "type=monthly", 0
h_10:
    db " ", 9, "</ul>", 10, " </li>", 10, " <li id=", 34, "meta", 34, ">"
h_10_len equ $ - h_10
s_7: db "Meta:", 0
h_11:
    db " ", 9, "<ul>", 10, 9, 9
h_11_len equ $ - h_11
h_12:
    db 9, 9, "<li>"
h_12_len equ $ - h_12
h_13:
    db "</li>", 10, 9, 9, "<li><a href=", 34, "feed:"
h_13_len equ $ - h_13
s_8: db "rss2_url", 0
h_14:
    db 34, " title=", 34
h_14_len equ $ - h_14
s_9: db "Syndicate this site using RSS", 0
h_15:
    db 34, ">"
h_15_len equ $ - h_15
s_10: db "<abbr title=", 34, "Really Simple Syndication", 34, ">RSS</abbr>", 0
h_16:
    db "</a></li>", 10, 9, 9, "<li><a href=", 34, "feed:"
h_16_len equ $ - h_16
s_11: db "comments_rss2_url", 0
h_17:
    db 34, " title=", 34
h_17_len equ $ - h_17
s_12: db "The latest comments to all posts in RSS", 0
h_18:
    db 34, ">"
h_18_len equ $ - h_18
s_13: db "Comments <abbr title=", 34, "Really Simple Syndication", 34, ">RSS</abbr>", 0
h_19:
    db "</a></li>", 10, 9, 9, "<li><a href=", 34, "http://validator.w3.org"
    db "/check/referer", 34, " title=", 34
h_19_len equ $ - h_19
s_14: db "This page validates as XHTML 1.0 Transitional", 0
h_20:
    db 34, ">"
h_20_len equ $ - h_20
s_15: db "Valid <abbr title=", 34, "eXtensible HyperText Markup Language", 34, ">XHTML</abbr>", 0
h_21:
    db "</a></li>", 10, 9, 9, "<li><a href=", 34, "http://gmpg.org/xfn/", 34, "><"
    db "abbr title=", 34, "XHTML Friends Network", 34, ">XFN</abbr></a"
    db "></li>", 10, 9, 9, "<li><a href=", 34, "http://wordpress.org/", 34, " tit"
    db "le=", 34
h_21_len equ $ - h_21
s_16: db "Powered by WPASM, state-of-the-art semantic personal publishing platform.", 0
h_22:
    db 34, "><abbr title=", 34, "WPASM", 34, ">WP</abbr></a></li>", 10, 9, 9
h_22_len equ $ - h_22
h_23:
    db 9, "</ul>", 10, " </li>", 10, 10, "</ul>", 10, 10, "</div>", 10, "<!-- end sidebar --"
    db ">", 10
h_23_len equ $ - h_23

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

; source: wp-content/themes/classic/sidebar.php:1
global theme_classic_sidebar
theme_classic_sidebar:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: classic/sidebar.php:6
    xor edi, edi
    call wp_list_pages
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: classic/sidebar.php:7
    xor edi, edi
    call get_links_list
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: classic/sidebar.php:8
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: classic/sidebar.php:10
    xor edi, edi
    call wp_list_cats
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: classic/sidebar.php:14
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: classic/sidebar.php:15
    mov rdi, [g_SERVER]
    lea rsi, [s_3]
    call _th_obj_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: classic/sidebar.php:18
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: classic/sidebar.php:22
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: classic/sidebar.php:24
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    call wp_get_archives
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: classic/sidebar.php:27
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: classic/sidebar.php:29
    xor edi, edi
    xor esi, esi
    call wp_register
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: classic/sidebar.php:30
    call wp_loginout
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: classic/sidebar.php:31
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: classic/sidebar.php:31
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: classic/sidebar.php:31
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: classic/sidebar.php:32
    lea rdi, [s_11]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: classic/sidebar.php:32
    lea rdi, [s_12]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: classic/sidebar.php:32
    lea rdi, [s_13]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: classic/sidebar.php:33
    lea rdi, [s_14]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: classic/sidebar.php:33
    lea rdi, [s_15]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: classic/sidebar.php:35
    lea rdi, [s_16]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: classic/sidebar.php:36
    call wp_meta
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
