; ============================================================================
; src/wp-content/themes/classic/header.asm
; Compiled WPASM 1.5.2 Theme Template: classic/header.php
; Source: reference/wp-patched/wp-content/themes/classic/header.php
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
    db "g.org/xfn/11", 34, ">", 10, 9, "<meta http-equiv=", 34, "Content-Type", 34, " "
    db "content=", 34
h_1_len equ $ - h_1
s_1: db "html_type", 0
h_2:
    db "; charset="
h_2_len equ $ - h_2
s_2: db "charset", 0
h_3:
    db 34, " />", 10, 10, 9, "<title>"
h_3_len equ $ - h_3
s_3: db "name", 0
h_4:
    db "</title>", 10, 9, 10, 9, "<meta name=", 34, "generator", 34, " content=", 34, "WPASM "
h_4_len equ $ - h_4
s_4: db "version", 0
h_5:
    db 34, " /> <!-- leave this for stats please -->", 10, 10, 9, "<sty"
    db "le type=", 34, "text/css", 34, " media=", 34, "screen", 34, ">", 10, 9, 9, "@import url"
    db "( "
h_5_len equ $ - h_5
s_5: db "stylesheet_url", 0
h_6:
    db " );", 10, 9, "</style>", 10, 10, 9, "<link rel=", 34, "alternate", 34, " type=", 34, "appl"
    db "ication/rss+xml", 34, " title=", 34, "RSS 2.0", 34, " href=", 34
h_6_len equ $ - h_6
s_6: db "rss2_url", 0
h_7:
    db 34, " />", 10, 9, "<link rel=", 34, "alternate", 34, " type=", 34, "text/xml", 34, " titl"
    db "e=", 34, "RSS .92", 34, " href=", 34
h_7_len equ $ - h_7
s_7: db "rss_url", 0
h_8:
    db 34, " />", 10, 9, "<link rel=", 34, "alternate", 34, " type=", 34, "application/at"
    db "om+xml", 34, " title=", 34, "Atom 0.3", 34, " href=", 34
h_8_len equ $ - h_8
s_8: db "atom_url", 0
h_9:
    db 34, " />", 10, 9, 10, 9, "<link rel=", 34, "pingback", 34, " href=", 34
h_9_len equ $ - h_9
s_9: db "pingback_url", 0
h_10:
    db 34, " />", 10, "    "
h_10_len equ $ - h_10
s_10: db "type=monthly&format=link", 0
h_11:
    db 9
h_11_len equ $ - h_11
h_12:
    db 9
h_12_len equ $ - h_12
h_13:
    db "</head>", 10, 10, "<body>", 10, "<div id=", 34, "rap", 34, ">", 10, "<h1 id=", 34, "header", 34, "><"
    db "a href=", 34
h_13_len equ $ - h_13
s_11: db "url", 0
h_14:
    db 34, ">"
h_14_len equ $ - h_14
h_15:
    db "</a></h1>", 10, 10, "<div id=", 34, "content", 34, ">", 10, "<!-- end header --"
    db ">"
h_15_len equ $ - h_15

section .text

; source: wp-content/themes/classic/header.php:1
global theme_classic_header
theme_classic_header:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: classic/header.php:5
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: classic/header.php:5
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: classic/header.php:7
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    ; source: classic/header.php:7
    xor edi, edi
    mov esi, 1
    call wp_title
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: classic/header.php:9
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: classic/header.php:12
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: classic/header.php:15
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: classic/header.php:16
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: classic/header.php:17
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: classic/header.php:19
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: classic/header.php:20
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    call wp_get_archives
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; line 21: (comment)
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: classic/header.php:22
    call wp_head
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: classic/header.php:27
    lea rdi, [s_11]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: classic/header.php:27
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
