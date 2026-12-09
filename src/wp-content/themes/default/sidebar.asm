; ============================================================================
; src/wp-content/themes/default/sidebar.asm
; Compiled WPASM 1.5.2 Theme Template: default/sidebar.php
; Source: reference/wp-patched/wp-content/themes/default/sidebar.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern theme_default_searchform

section .rodata
h_1:
    db 9, "<div id=", 34, "sidebar", 34, ">", 10, 9, 9, "<ul>", 10, 9, 9, 9, 10, 9, 9, 9, "<li>", 10, 9, 9, 9, 9
h_1_len equ $ - h_1
h_2:
    db 9, 9, 9, "</li>", 10, 10, 9, 9, 9, "<!-- Author information is disabled"
    db " per default. Uncomment and fill in your details"
    db " if you want to use it.", 10, 9, 9, 9, "<li><h2>Author</h2>", 10, 9
    db 9, 9, "<p>A little something about you, the author. N"
    db "othing lengthy, just an overview.</p>", 10, 9, 9, 9, "</li>", 10, 9
    db 9, 9, "-->", 10, 10, 9, 9, 9, "<li>", 10, 9, 9, 9
h_2_len equ $ - h_2
h_3:
    db 9, 9, 9
h_3_len equ $ - h_3
h_4:
    db 9, 9, 9, "<p>You are currently browsing the archives fo"
    db "r the "
h_4_len equ $ - h_4
h_5:
    db " category.</p>", 10, 9, 9, 9, 10, 9, 9, 9
h_5_len equ $ - h_5
h_6:
    db 9, 9, 9, "<p>You are currently browsing the <a href=", 34
h_6_len equ $ - h_6
s_1: db "siteurl", 0
h_7:
    db 34, ">"
h_7_len equ $ - h_7
s_2: db "name", 0
h_8:
    db "</a> weblog archives", 10, 9, 9, 9, "for the day "
h_8_len equ $ - h_8
s_3: db "l, F jS, Y", 0
h_9:
    db ".</p>", 10, 9, 9, 9, 10, 9, 9, 9
h_9_len equ $ - h_9
h_10:
    db 9, 9, 9, "<p>You are currently browsing the <a href=", 34
h_10_len equ $ - h_10
h_11:
    db 34, ">"
h_11_len equ $ - h_11
h_12:
    db "</a> weblog archives", 10, 9, 9, 9, "for "
h_12_len equ $ - h_12
s_4: db "F, Y", 0
h_13:
    db ".</p>", 10, 10, "      "
h_13_len equ $ - h_13
h_14:
    db 9, 9, 9, "<p>You are currently browsing the <a href=", 34
h_14_len equ $ - h_14
h_15:
    db 34, ">"
h_15_len equ $ - h_15
h_16:
    db "</a> weblog archives", 10, 9, 9, 9, "for the year "
h_16_len equ $ - h_16
s_5: db "Y", 0
h_17:
    db ".</p>", 10, 9, 9, 9, 10, 9, 9, " "
h_17_len equ $ - h_17
h_18:
    db 9, 9, 9, "<p>You have searched the <a href=", 34
h_18_len equ $ - h_18
h_19:
    db 34, ">"
h_19_len equ $ - h_19
h_20:
    db "</a> weblog archives", 10, 9, 9, 9, "for <strong>'"
h_20_len equ $ - h_20
h_21:
    db "'</strong>. If you are unable to find anything i"
    db "n these search results, you can try one of these"
    db " links.</p>", 10, 10, 9, 9, 9
h_21_len equ $ - h_21
s_6: db "paged", 0
h_22:
    db 9, 9, 9, "<p>You are currently browsing the <a href=", 34
h_22_len equ $ - h_22
h_23:
    db 34, ">"
h_23_len equ $ - h_23
h_24:
    db "</a> weblog archives.</p>", 10, 10, 9, 9, 9
h_24_len equ $ - h_24
h_25:
    db 9, 9, 9, "</li>", 10, 10, 9, 9, 9
h_25_len equ $ - h_25
s_7: db "title_li=<h2>Pages</h2>", 0
h_26:
    db 10, 9, 9, 9, "<li><h2>Archives</h2>", 10, 9, 9, 9, 9, "<ul>", 10, 9, 9, 9, 9
h_26_len equ $ - h_26
s_8: db "type=monthly", 0
h_27:
    db 9, 9, 9, 9, "</ul>", 10, 9, 9, 9, "</li>", 10, 10, 9, 9, 9, "<li><h2>Categories</h2>", 10, 9
    db 9, 9, 9, "<ul>", 10, 9, 9, 9, 9
h_27_len equ $ - h_27
s_9: db "sort_column=name&optioncount=1&hierarchical=0", 0
h_28:
    db 9, 9, 9, 9, "</ul>", 10, 9, 9, 9, "</li>", 10, 10, 9, 9, 9
h_28_len equ $ - h_28
h_29:
    db 9, 9, 9, 9, 10, 9, 9, 9, 9
h_29_len equ $ - h_29
h_30:
    db 9, 9, 9, 9, 10, 9, 9, 9, 9, "<li><h2>Meta</h2>", 10, 9, 9, 9, 9, "<ul>", 10, 9, 9, 9, 9, 9
h_30_len equ $ - h_30
h_31:
    db 9, 9, 9, 9, 9, "<li>"
h_31_len equ $ - h_31
h_32:
    db "</li>", 10, 9, 9, 9, 9, 9, "<li><a href=", 34, "http://validator.w3.org/"
    db "check/referer", 34, " title=", 34, "This page validates as XHT"
    db "ML 1.0 Transitional", 34, ">Valid <abbr title=", 34, "eXtensib"
    db "le HyperText Markup Language", 34, ">XHTML</abbr></a></"
    db "li>", 10, 9, 9, 9, 9, 9, "<li><a href=", 34, "http://gmpg.org/xfn/", 34, "><abb"
    db "r title=", 34, "XHTML Friends Network", 34, ">XFN</abbr></a></"
    db "li>", 10, 9, 9, 9, 9, 9, "<li><a href=", 34, "http://wordpress.org/", 34, " tit"
    db "le=", 34, "Powered by WPASM, state-of-the-art seman"
    db "tic personal publishing platform.", 34, ">WPASM</a>"
    db "</li>", 10, 9, 9, 9, 9, 9
h_32_len equ $ - h_32
h_33:
    db 9, 9, 9, 9, "</ul>", 10, 9, 9, 9, 9, "</li>", 10, 9, 9, 9
h_33_len equ $ - h_33
h_34:
    db 9, 9, 9, 10, 9, 9, "</ul>", 10, 9, "</div>", 10, 10
h_34_len equ $ - h_34

section .text

_th_echo_opt:
    push rbx
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .done
    mov rdi, rax
    call http_echo
.done:
    pop rbx
    ret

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

; source: wp-content/themes/default/sidebar.php:1
global theme_default_sidebar
theme_default_sidebar:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/sidebar.php:5
    call theme_default_searchform
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/sidebar.php:15
    call is_404
    test rax, rax
    jz .elif_1
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/sidebar.php:16
    jmp .endif_2
.elif_1:
    xor edi, edi
    call is_category
    test rax, rax
    jz .elif_3
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/sidebar.php:17
    xor edi, edi
    mov esi, 1
    call single_cat_title
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/sidebar.php:19
    jmp .endif_2
.elif_3:
    call is_day
    test rax, rax
    jz .elif_4
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: default/sidebar.php:20
    lea rdi, [s_1]
    call _th_echo_opt
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/sidebar.php:20
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: default/sidebar.php:21
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: default/sidebar.php:23
    jmp .endif_2
.elif_4:
    call is_month
    test rax, rax
    jz .elif_5
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: default/sidebar.php:24
    lea rdi, [s_1]
    call _th_echo_opt
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: default/sidebar.php:24
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: default/sidebar.php:25
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: default/sidebar.php:27
    jmp .endif_2
.elif_5:
    call is_year
    test rax, rax
    jz .elif_6
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: default/sidebar.php:28
    lea rdi, [s_1]
    call _th_echo_opt
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: default/sidebar.php:28
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: default/sidebar.php:29
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: default/sidebar.php:31
    jmp .endif_2
.elif_6:
    call is_search
    test rax, rax
    jz .elif_7
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: default/sidebar.php:32
    lea rdi, [s_1]
    call _th_echo_opt
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: default/sidebar.php:32
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: default/sidebar.php:33
    mov rdi, [g_s]
    test rdi, rdi
    jnz .s_ok_8
    call str_empty
    mov rdi, rax
.s_ok_8:
    mov esi, 0
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: default/sidebar.php:35
    jmp .endif_2
.elif_7:
    mov rdi, [g_GET]
    lea rsi, [s_6]
    call _th_obj_str
    mov rdi, rax
    call _th_str_truthy
    test rax, rax
    jz .elif_9
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: default/sidebar.php:36
    lea rdi, [s_1]
    call _th_echo_opt
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
    ; source: default/sidebar.php:36
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_24]
    mov rsi, h_24_len
    call http_write
    ; source: default/sidebar.php:38
.elif_9:
.endif_2:
    lea rdi, [h_25]
    mov rsi, h_25_len
    call http_write
    ; source: default/sidebar.php:41
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    call wp_list_pages
    lea rdi, [h_26]
    mov rsi, h_26_len
    call http_write
    ; source: default/sidebar.php:45
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    call wp_get_archives
    lea rdi, [h_27]
    mov rsi, h_27_len
    call http_write
    ; source: default/sidebar.php:51
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    call wp_list_cats
    lea rdi, [h_28]
    mov rsi, h_28_len
    call http_write
    ; source: default/sidebar.php:55
    call is_home
    test rax, rax
    jnz .hp_yes_10
    xor edi, edi
    call is_page
    test rax, rax
    jz .endif_11
.hp_yes_10:
    lea rdi, [h_29]
    mov rsi, h_29_len
    call http_write
    ; source: default/sidebar.php:56
    xor edi, edi
    call get_links_list
    lea rdi, [h_30]
    mov rsi, h_30_len
    call http_write
    ; source: default/sidebar.php:60
    xor edi, edi
    xor esi, esi
    call wp_register
    lea rdi, [h_31]
    mov rsi, h_31_len
    call http_write
    ; source: default/sidebar.php:61
    call wp_loginout
    lea rdi, [h_32]
    mov rsi, h_32_len
    call http_write
    ; source: default/sidebar.php:65
    call wp_meta
    lea rdi, [h_33]
    mov rsi, h_33_len
    call http_write
    ; source: default/sidebar.php:68
.endif_11:
    lea rdi, [h_34]
    mov rsi, h_34_len
    call http_write
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
