; ============================================================================
; src/wp-content/themes/default/footer.asm
; Compiled WPASM 1.5.2 Theme Template: default/footer.php
; Source: reference/wp-patched/wp-content/themes/default/footer.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db 10, "<hr />", 10, "<div id=", 34, "footer", 34, ">", 10, 9, "<p>", 10, 9, 9
h_1_len equ $ - h_1
s_1: db "name", 0
h_2:
    db " is proudly powered by ", 10, 9, 9, "<a href=", 34, "http://wordpr"
    db "ess.org", 34, ">WPASM</a>", 10, 9, 9, "<br /><a href=", 34, "feed:"
h_2_len equ $ - h_2
s_2: db "rss2_url", 0
h_3:
    db 34, ">Entries (RSS)</a>", 10, 9, 9, "and <a href=", 34, "feed:"
h_3_len equ $ - h_3
s_3: db "comments_rss2_url", 0
h_4:
    db 34, ">Comments (RSS)</a>.", 10, 9, 9, "<!-- "
h_4_len equ $ - h_4
h_5:
    db " queries. "
h_5_len equ $ - h_5
h_6:
    db " seconds. -->", 10, 9, "</p>", 10, "</div>", 10, "</div>", 10, 10, "<!-- Gorgeous"
    db " design by Michael Heilemann - http://binarybons"
    db "ai.com/kubrick/ -->", 10
h_6_len equ $ - h_6
h_7:
    db 10, 9, 9
h_7_len equ $ - h_7
h_8:
    db 10, "</body>", 10, "</html>"
h_8_len equ $ - h_8

section .text

; source: wp-content/themes/default/footer.php:1
global theme_default_footer
theme_default_footer:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/footer.php:5
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: default/footer.php:7
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/footer.php:8
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/footer.php:9
    mov rdi, [g_wpdb + WPDB_NUM_QUERIES]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/footer.php:9
    mov edi, 1
    mov esi, 3
    call timer_stop
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; line 15: (comment)
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/footer.php:17
    call wp_footer
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
