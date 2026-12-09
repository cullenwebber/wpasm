; ============================================================================
; src/wp-content/themes/default/header.asm
; Compiled WPASM 1.5.2 Theme Template: default/header.php
; Source: reference/wp-patched/wp-content/themes/default/header.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db "<!DOCTYPE html PUBLIC ", 34, "-//W3C//DTD XHTML 1.0 Tra"
    db "nsitional//EN", 34, " ", 34, "http://www.w3.org/TR/xhtml1/DTD/"
    db "xhtml1-transitional.dtd", 34, ">", 10, "<html xmlns=", 34, "http://ww"
    db "w.w3.org/1999/xhtml", 34, ">", 10, 10, "<head profile=", 34, "http://gmp"
    db "g.org/xfn/11", 34, ">", 10, "<meta http-equiv=", 34, "Content-Type", 34, " c"
    db "ontent=", 34
h_1_len equ $ - h_1
s_1: db "html_type", 0
h_2:
    db "; charset="
h_2_len equ $ - h_2
s_2: db "charset", 0
h_3:
    db 34, " />", 10, 10, "<title>"
h_3_len equ $ - h_3
s_3: db "name", 0
h_4:
    db " "
h_4_len equ $ - h_4
h_5:
    db " &raquo; Blog Archive "
h_5_len equ $ - h_5
h_6:
    db " "
h_6_len equ $ - h_6
h_7:
    db "</title>", 10, 10, "<meta name=", 34, "generator", 34, " content=", 34, "WPASM "
h_7_len equ $ - h_7
s_4: db "version", 0
h_8:
    db 34, " /> <!-- leave this for stats -->", 10, 10, "<link rel=", 34, "s"
    db "tylesheet", 34, " href=", 34
h_8_len equ $ - h_8
s_5: db "stylesheet_url", 0
h_9:
    db 34, " type=", 34, "text/css", 34, " media=", 34, "screen", 34, " />", 10, "<link rel=", 34, "a"
    db "lternate", 34, " type=", 34, "application/rss+xml", 34, " title=", 34, "RSS "
    db "2.0", 34, " href=", 34
h_9_len equ $ - h_9
s_6: db "rss2_url", 0
h_10:
    db 34, " />", 10, "<link rel=", 34, "alternate", 34, " type=", 34, "text/xml", 34, " title"
    db "=", 34, "RSS .92", 34, " href=", 34
h_10_len equ $ - h_10
s_7: db "rss_url", 0
h_11:
    db 34, " />", 10, "<link rel=", 34, "alternate", 34, " type=", 34, "application/ato"
    db "m+xml", 34, " title=", 34, "Atom 0.3", 34, " href=", 34
h_11_len equ $ - h_11
s_8: db "atom_url", 0
h_12:
    db 34, " />", 10, "<link rel=", 34, "pingback", 34, " href=", 34
h_12_len equ $ - h_12
s_9: db "pingback_url", 0
h_13:
    db 34, " />", 10, 10, "<style type=", 34, "text/css", 34, " media=", 34, "screen", 34, ">", 10, "/*", 9
    db "To accomodate differing install paths of WPASM"
    db ", images are referred only here,", 10, 9, "and not in t"
    db "he wp-layout.css file. If you prefer to use only"
    db " CSS for colors and what", 10, 9, "not, then go right ahe"
    db "ad and delete the following lines, and the image"
    db " files. */", 10, 9, 9, 10, 9, "body { background: url(", 34
h_13_len equ $ - h_13
s_10: db "stylesheet_directory", 0
h_14:
    db "/images/kubrickbgcolor.jpg", 34, "); }", 9, 10
h_14_len equ $ - h_14
h_15:
    db 9, "#page { background: url(", 34
h_15_len equ $ - h_15
h_16:
    db "/images/kubrickbg.jpg", 34, ") repeat-y top; border: no"
    db "ne; }", 10
h_16_len equ $ - h_16
h_17:
    db 9, "#page { background: url(", 34
h_17_len equ $ - h_17
h_18:
    db "/images/kubrickbgwide.jpg", 34, ") repeat-y top; border"
    db ": none; } ", 10
h_18_len equ $ - h_18
h_19:
    db 9, "#header { background: url(", 34
h_19_len equ $ - h_19
h_20:
    db "/images/kubrickheader.jpg", 34, ") no-repeat bottom cen"
    db "ter; }", 10, 9, "#footer { background: url(", 34
h_20_len equ $ - h_20
h_21:
    db "/images/kubrickfooter.jpg", 34, ") no-repeat bottom; bo"
    db "rder: none;}", 10, 10, "/*", 9, "Because the template is slightl"
    db "y different, size-wise, with images, this needs "
    db "to be set here", 10, 9, "If you don't want to use the tem"
    db "plate's images, you can also delete the followin"
    db "g two lines. */", 10, 9, 9, 10, 9, "#header ", 9, "{ margin: 0 !import"
    db "ant; margin: 0 0 0 1px; padding: 1px; height: 19"
    db "8px; width: 758px; }", 10, 9, "#headerimg ", 9, "{ margin: 7px "
    db "9px 0; height: 192px; width: 740px; } ", 10, 10, "/* ", 9, "To e"
    db "ase the insertion of a personal header image, I "
    db "have done it in such a way,", 10, 9, "that you simply dro"
    db "p in an image called 'personalheader.jpg' into y"
    db "our /images/", 10, 9, "directory. Dimensions should be at"
    db " least 760px x 200px. Anything above that will", 10, 9
    db "get cropped off of the image. */", 10, 9, "/*", 10, 9, "#headerimg"
    db " { background: url('"
h_21_len equ $ - h_21
h_22:
    db "/images/personalheader.jpg') no-repeat top;}", 10, 9, "*/"
    db 10, "</style>", 10, 10
h_22_len equ $ - h_22
s_11: db "type=monthly&format=link", 0
h_23:
    db 10
h_23_len equ $ - h_23
h_24:
    db "</head>", 10, "<body>", 10, 10, "<div id=", 34, "page", 34, ">", 10, 10, 10, "<div id=", 34, "heade"
    db "r", 34, ">", 10, 9, "<div id=", 34, "headerimg", 34, ">", 10, 9, 9, "<h1><a href=", 34
h_24_len equ $ - h_24
s_12: db "home", 0
h_25:
    db 34, ">"
h_25_len equ $ - h_25
h_26:
    db "</a></h1>", 10, 9, 9, "<div class=", 34, "description", 34, ">"
h_26_len equ $ - h_26
s_13: db "description", 0
h_27:
    db "</div>", 10, 9, "</div>", 10, "</div>", 10, "<hr />", 10
h_27_len equ $ - h_27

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

; source: wp-content/themes/default/header.php:1
global theme_default_header
theme_default_header:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/header.php:5
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/header.php:5
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/header.php:7
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/header.php:7
    xor edi, edi
    call is_single
    test rax, rax
    jz .endif_1
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/header.php:7
.endif_1:
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: default/header.php:7
    xor edi, edi
    mov esi, 1
    call wp_title
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/header.php:9
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: default/header.php:11
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: default/header.php:12
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: default/header.php:13
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: default/header.php:14
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: default/header.php:15
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: default/header.php:22
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: default/header.php:23
    cmp qword [g_withcomments], 0
    jne .else_2
    xor edi, edi
    call is_single
    test rax, rax
    jnz .else_2
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: default/header.php:24
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: default/header.php:25
    jmp .endif_3
.else_2:
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: default/header.php:26
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: default/header.php:27
.endif_3:
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: default/header.php:28
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: default/header.php:29
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: default/header.php:42
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: default/header.php:46
    lea rdi, [s_11]
    call str_from_cstr
    mov rdi, rax
    call wp_get_archives
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
    ; source: default/header.php:48
    call wp_head
    lea rdi, [h_24]
    mov rsi, h_24_len
    call http_write
    ; source: default/header.php:57
    lea rdi, [s_12]
    call _th_echo_opt
    lea rdi, [h_25]
    mov rsi, h_25_len
    call http_write
    ; source: default/header.php:57
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_26]
    mov rsi, h_26_len
    call http_write
    ; source: default/header.php:58
    lea rdi, [s_13]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_27]
    mov rsi, h_27_len
    call http_write
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
