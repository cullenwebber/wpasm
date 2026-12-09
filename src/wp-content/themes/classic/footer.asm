; ============================================================================
; src/wp-content/themes/classic/footer.asm
; Compiled WPASM 1.5.2 Theme Template: classic/footer.php
; Source: reference/wp-patched/wp-content/themes/classic/footer.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db "<!-- begin footer -->", 10, "</div>", 10, 10
h_1_len equ $ - h_1
h_2:
    db 10, "<p class=", 34, "credit", 34, "><!--"
h_2_len equ $ - h_2
h_3:
    db " queries. "
h_3_len equ $ - h_3
h_4:
    db " seconds. --> <cite>"
h_4_len equ $ - h_4
s_1: db "Powered by <a href='http://wordpress.org' title='%s'><strong>WPASM</strong></a>", 0
s_2: db "Powered by WPASM, state-of-the-art semantic personal publishing platform.", 0
h_5:
    db "</cite></p>", 10, 10, "</div>", 10, 10
h_5_len equ $ - h_5
h_6:
    db "</body>", 10, "</html>"
h_6_len equ $ - h_6

section .text

; source: wp-content/themes/classic/footer.php:1
global theme_classic_footer
theme_classic_footer:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: classic/footer.php:4
    call get_sidebar
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: classic/footer.php:6
    mov rdi, [g_wpdb + WPDB_NUM_QUERIES]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: classic/footer.php:6
    mov edi, 1
    mov esi, 3
    call timer_stop
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: classic/footer.php:6
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    mov [rsp], rax
    mov rdi, r12
    mov rsi, rsp
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: classic/footer.php:10
    call wp_footer
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
.epilogue:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
