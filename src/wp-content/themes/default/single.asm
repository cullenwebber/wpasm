; ============================================================================
; src/wp-content/themes/default/single.asm
; Compiled WPASM 1.5.2 Theme Template: default/single.php
; Source: reference/wp-patched/wp-content/themes/default/single.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"

section .rodata
h_1:
    db 10, 9, "<div id=", 34, "content", 34, " class=", 34, "widecolumn", 34, ">", 10, 9, 9, 9, 9, 10, "  "
h_1_len equ $ - h_1
h_2:
    db 9, 10, 9, 9, "<div class=", 34, "navigation", 34, ">", 10, 9, 9, 9, "<div class=", 34, "alig"
    db "nleft", 34, ">"
h_2_len equ $ - h_2
s_1: db "&laquo; %link", 0
h_3:
    db "</div>", 10, 9, 9, 9, "<div class=", 34, "alignright", 34, ">"
h_3_len equ $ - h_3
s_2: db "%link &raquo;", 0
h_4:
    db "</div>", 10, 9, 9, "</div>", 10, 9, 10, 9, 9, "<div class=", 34, "post", 34, " id=", 34, "post-"
h_4_len equ $ - h_4
h_5:
    db 34, ">", 10, 9, 9, 9, "<h2><a href=", 34
h_5_len equ $ - h_5
h_6:
    db 34, " rel=", 34, "bookmark", 34, " title=", 34, "Permanent Link: "
h_6_len equ $ - h_6
h_7:
    db 34, ">"
h_7_len equ $ - h_7
h_8:
    db "</a></h2>", 10, 9, 10, 9, 9, 9, "<div class=", 34, "entrytext", 34, ">", 10, 9, 9, 9, 9
h_8_len equ $ - h_8
s_3: db "<p class=", 34, "serif", 34, ">Read the rest of this entry &raquo;</p>", 0
h_9:
    db 9, 10, 9, 9, 9, 9
h_9_len equ $ - h_9
s_4: db "<p><strong>Pages:</strong> ", 0
s_5: db "</p>", 0
s_6: db "number", 0
h_10:
    db 9, 10, 9, 9, 9, 9, "<p class=", 34, "postmetadata alt", 34, ">", 10, 9, 9, 9, 9, 9, "<small>", 10
    db 9, 9, 9, 9, 9, 9, "This entry was posted", 10, 9, 9, 9, 9, 9, 9
h_10_len equ $ - h_10
h_11:
    db " ", 10, 9, 9, 9, 9, 9, 9, "on "
h_11_len equ $ - h_11
s_7: db "l, F jS, Y", 0
h_12:
    db " at "
h_12_len equ $ - h_12
h_13:
    db 9, 9, 9, 9, 9, 9, "and is filed under "
h_13_len equ $ - h_13
s_8: db ", ", 0
h_14:
    db ".", 10, 9, 9, 9, 9, 9, 9, "You can follow any responses to this ent"
    db "ry through the "
h_14_len equ $ - h_14
s_9: db "RSS 2.0", 0
h_15:
    db " feed. ", 10, 9, 9, 9, 9, 9, 9, 10, 9, 9, 9, 9, 9, 9
h_15_len equ $ - h_15
s_10: db "comment_status", 0
s_11: db "ping_status", 0
s_12: db "open", 0
h_16:
    db 9, 9, 9, 9, 9, 9, 9, "You can <a href=", 34, "#respond", 34, ">leave a respon"
    db "se</a>, or <a href=", 34
h_16_len equ $ - h_16
h_17:
    db 34, " rel=", 34, "trackback", 34, ">trackback</a> from your own si"
    db "te.", 10, 9, 9, 9, 9, 9, 9, 10, 9, 9, 9, 9, 9, 9
h_17_len equ $ - h_17
h_18:
    db 9, 9, 9, 9, 9, 9, 9, "Responses are currently closed, but you c"
    db "an <a href=", 34
h_18_len equ $ - h_18
h_19:
    db " ", 34, " rel=", 34, "trackback", 34, ">trackback</a> from your own s"
    db "ite.", 10, 9, 9, 9, 9, 9, 9, 10, 9, 9, 9, 9, 9, 9
h_19_len equ $ - h_19
h_20:
    db 9, 9, 9, 9, 9, 9, 9, "You can skip to the end and leave a respo"
    db "nse. Pinging is currently not allowed.", 10, 9, 9, 9, 10, 9, 9, 9, 9, 9
    db 9
h_20_len equ $ - h_20
h_21:
    db 9, 9, 9, 9, 9, 9, 9, "Both comments and pings are currently clo"
    db "sed.", 9, 9, 9, 10, 9, 9, 9, 9, 9, 9, 10, 9, 9, 9, 9, 9, 9
h_21_len equ $ - h_21
s_13: db "Edit this entry.", 0
s_14: db 0
h_22:
    db 9, 9, 9, 9, 9, 9, 10, 9, 9, 9, 9, 9, "</small>", 10, 9, 9, 9, 9, "</p>", 10, 9, 10, 9, 9, 9, "</div>", 10, 9, 9, "</di"
    db "v>", 10, 9, 9, 10, 9
h_22_len equ $ - h_22
h_23:
    db 9, 10, 9
h_23_len equ $ - h_23
h_24:
    db 9, 10, 9, 9, "<p>Sorry, no posts matched your criteria.</p"
    db ">", 10, 9, 10
h_24_len equ $ - h_24
h_25:
    db 9, 10, 9, "</div>", 10, 10
h_25_len equ $ - h_25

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

_th_str_eq_cstr:
    push rbx
    test rdi, rdi
    jz .no
    mov rbx, rdi
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret

; source: wp-content/themes/default/single.php:1
global theme_default_single
theme_default_single:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; source: default/single.php:1
    call get_header
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: default/single.php:5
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
    ; source: default/single.php:8
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    call previous_post_link
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: default/single.php:9
    lea rdi, [s_2]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    call next_post_link
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: default/single.php:12
    call the_ID
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: default/single.php:13
    xor edi, edi
    call get_permalink
    mov rdi, rax
    call http_echo
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: default/single.php:13
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: default/single.php:13
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: default/single.php:16
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call the_content
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: default/single.php:18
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
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    call link_pages
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; line 23: (comment)
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: default/single.php:27
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    call the_time
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: default/single.php:27
    xor edi, edi
    call the_time
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: default/single.php:28
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call the_category
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: default/single.php:29
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call comments_rss_link
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: default/single.php:31
    mov rdi, [g_post]
    lea rsi, [s_10]
    call _th_obj_str
    mov rdi, rax
    lea rsi, [s_12]
    call _th_str_eq_cstr
    mov r14, rax
    mov rdi, [g_post]
    lea rsi, [s_11]
    call _th_obj_str
    mov rdi, rax
    lea rsi, [s_12]
    call _th_str_eq_cstr
    mov r15, rax
    test r14, r14
    jz .elif_5
    test r15, r15
    jz .elif_5
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: default/single.php:33
    mov edi, 1
    call trackback_url
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: default/single.php:35
    jmp .endif_6
.elif_5:
    test r14, r14
    jnz .elif_7
    test r15, r15
    jz .elif_7
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: default/single.php:37
    mov edi, 1
    call trackback_url
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: default/single.php:39
    jmp .endif_6
.elif_7:
    test r14, r14
    jz .elif_8
    test r15, r15
    jnz .elif_8
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: default/single.php:43
    jmp .endif_6
.elif_8:
    test r14, r14
    jnz .elif_9
    test r15, r15
    jnz .elif_9
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: default/single.php:47
.elif_9:
.endif_6:
    lea rdi, [s_13]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_14]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_14]
    call str_from_cstr
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call edit_post_link
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: default/single.php:55
    xor edi, edi
    call comments_template
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
    ; source: default/single.php:57
    jmp .wtop_3
.wend_4:
    jmp .endif_2
.else_1:
    lea rdi, [h_24]
    mov rsi, h_24_len
    call http_write
    ; source: default/single.php:61
.endif_2:
    lea rdi, [h_25]
    mov rsi, h_25_len
    call http_write
    ; source: default/single.php:65
    call get_footer
.epilogue:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
