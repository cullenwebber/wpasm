; ============================================================================
; src/wp-content/themes/classic/comments.asm
; Compiled WPASM 1.5.2 Theme Template: classic/comments.php
; Source: reference/wp-patched/wp-content/themes/classic/comments.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern allowed_tags

section .rodata
s_1: db "post_password", 0
s_2: db "wp-postpass_", 0
s_3: db "require_name_email", 0
h_1:
    db "<p>"
h_1_len equ $ - h_1
s_4: db "Enter your password to view comments.", 0
h_2:
    db "</p>", 10
h_2_len equ $ - h_2
h_3:
    db 10, "<h2 id=", 34, "comments", 34, ">"
h_3_len equ $ - h_3
s_5: db "No Comments", 0
s_6: db "1 Comment", 0
s_7: db "% Comments", 0
h_4:
    db " ", 10
h_4_len equ $ - h_4
h_5:
    db 9, "<a href=", 34, "#postcomment", 34, " title=", 34
h_5_len equ $ - h_5
s_8: db "Leave a comment", 0
h_6:
    db 34, ">&raquo;</a>", 10
h_6_len equ $ - h_6
h_7:
    db "</h2>", 10, 10
h_7_len equ $ - h_7
h_8:
    db "<ol id=", 34, "commentlist", 34, ">", 10, 10
h_8_len equ $ - h_8
h_9:
    db 9, "<li id=", 34, "comment-"
h_9_len equ $ - h_9
h_10:
    db 34, ">", 10, 9
h_10_len equ $ - h_10
h_11:
    db 9, "<p><cite>"
h_11_len equ $ - h_11
s_9: db "Comment", 0
s_10: db "Trackback", 0
s_11: db "Pingback", 0
h_12:
    db " "
h_12_len equ $ - h_12
s_12: db "by", 0
h_13:
    db " "
h_13_len equ $ - h_13
h_14:
    db " &#8212; "
h_14_len equ $ - h_14
h_15:
    db " @ <a href=", 34, "#comment-"
h_15_len equ $ - h_15
h_16:
    db 34, ">"
h_16_len equ $ - h_16
h_17:
    db "</a></cite> "
h_17_len equ $ - h_17
s_13: db "Edit This", 0
s_14: db " |", 0
h_18:
    db "</p>", 10, 9, "</li>", 10, 10
h_18_len equ $ - h_18
h_19:
    db 10, "</ol>", 10, 10
h_19_len equ $ - h_19
h_20:
    db 9, "<p>"
h_20_len equ $ - h_20
s_15: db "No comments yet.", 0
h_21:
    db "</p>", 10
h_21_len equ $ - h_21
h_22:
    db 10, "<p>"
h_22_len equ $ - h_22
s_16: db "<abbr title=", 34, "Really Simple Syndication", 34, ">RSS</abbr> feed for comments on this post.", 0
h_23:
    db " ", 10
h_23_len equ $ - h_23
h_24:
    db 9, "<a href=", 34
h_24_len equ $ - h_24
h_25:
    db 34, " rel=", 34, "trackback", 34, ">"
h_25_len equ $ - h_25
s_17: db "TrackBack <abbr title=", 34, "Uniform Resource Identifier", 34, ">URI</abbr>", 0
h_26:
    db "</a>", 10
h_26_len equ $ - h_26
h_27:
    db "</p>", 10, 10
h_27_len equ $ - h_27
h_28:
    db "<h2 id=", 34, "postcomment", 34, ">"
h_28_len equ $ - h_28
h_29:
    db "</h2>", 10, 10
h_29_len equ $ - h_29
s_18: db "comment_registration", 0
h_30:
    db "<p>You must be <a href=", 34
h_30_len equ $ - h_30
s_19: db "siteurl", 0
h_31:
    db "/wp-login.php?redirect_to="
h_31_len equ $ - h_31
h_32:
    db 34, ">logged in</a> to post a comment.</p>", 10
h_32_len equ $ - h_32
h_33:
    db 10, "<form action=", 34
h_33_len equ $ - h_33
h_34:
    db "/wp-comments-post.php", 34, " method=", 34, "post", 34, " id=", 34, "comment"
    db "form", 34, ">", 10, 10
h_34_len equ $ - h_34
h_35:
    db 10, "<p>Logged in as <a href=", 34
h_35_len equ $ - h_35
h_36:
    db "/wp-admin/profile.php", 34, ">"
h_36_len equ $ - h_36
h_37:
    db "</a>. <a href=", 34
h_37_len equ $ - h_37
h_38:
    db "/wp-login.php?action=logout", 34, " title=", 34
h_38_len equ $ - h_38
s_20: db "Log out of this account", 0
h_39:
    db 34, ">Logout &raquo;</a></p>", 10, 10
h_39_len equ $ - h_39
h_40:
    db 10, "<p><input type=", 34, "text", 34, " name=", 34, "author", 34, " id=", 34, "author", 34
    db " value=", 34
h_40_len equ $ - h_40
h_41:
    db 34, " size=", 34, "22", 34, " tabindex=", 34, "1", 34, " />", 10, "<label for=", 34, "author", 34, ">"
    db "<small>Name "
h_41_len equ $ - h_41
s_21: db "(required)", 0
h_42:
    db "</small></label></p>", 10, 10, "<p><input type=", 34, "text", 34, " name"
    db "=", 34, "email", 34, " id=", 34, "email", 34, " value=", 34
h_42_len equ $ - h_42
h_43:
    db 34, " size=", 34, "22", 34, " tabindex=", 34, "2", 34, " />", 10, "<label for=", 34, "email", 34, "><"
    db "small>Mail (will not be published) "
h_43_len equ $ - h_43
h_44:
    db "</small></label></p>", 10, 10, "<p><input type=", 34, "text", 34, " name"
    db "=", 34, "url", 34, " id=", 34, "url", 34, " value=", 34
h_44_len equ $ - h_44
h_45:
    db 34, " size=", 34, "22", 34, " tabindex=", 34, "3", 34, " />", 10, "<label for=", 34, "url", 34, "><sm"
    db "all>Website</small></label></p>", 10, 10
h_45_len equ $ - h_45
h_46:
    db 10, "<!--<p><small><strong>XHTML:</strong> You can u"
    db "se these tags: "
h_46_len equ $ - h_46
h_47:
    db "</small></p>-->", 10, 10, "<p><textarea name=", 34, "comment", 34, " id="
    db 34, "comment", 34, " cols=", 34, "100%", 34, " rows=", 34, "10", 34, " tabindex=", 34, "4", 34, "></t"
    db "extarea></p>", 10, 10, "<p><input name=", 34, "submit", 34, " type=", 34, "subm"
    db "it", 34, " id=", 34, "submit", 34, " tabindex=", 34, "5", 34, " value=", 34, "Submit Comme"
    db "nt", 34, " />", 10, "<input type=", 34, "hidden", 34, " name=", 34, "comment_post_I"
    db "D", 34, " value=", 34
h_47_len equ $ - h_47
h_48:
    db 34, " />", 10, "</p>", 10
h_48_len equ $ - h_48
s_22: db "comment_form", 0
s_23: db "ID", 0
h_49:
    db 10, "</form>", 10, 10
h_49_len equ $ - h_49
h_50:
    db 10
h_50_len equ $ - h_50
h_51:
    db "<p>"
h_51_len equ $ - h_51
s_24: db "Sorry, the comment form is closed at this time.", 0
h_52:
    db "</p>", 10
h_52_len equ $ - h_52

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

_th_obj_int:
    push rbx
    test rdi, rdi
    jz .zero
    call arr_get_cstr
    test rax, rax
    jz .zero
    mov rdi, rax
    call zval_to_int
    pop rbx
    ret
.zero:
    xor eax, eax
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

; _th_get_cookie(const char *prefix_cstr, int64_t strip_and_trim) -> Str*
_th_get_cookie:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    call str_from_cstr
    mov rbx, rax
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .noh
    mov rdi, rbx
    call str_concat
    mov rbx, rax
.noh:
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .empty
    mov rsi, rbx
    call arr_get_str
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test r12, r12
    jz .done
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    jmp .done
.empty:
    call str_empty
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-content/themes/classic/comments.php:1
global theme_classic_comments
theme_classic_comments:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64
    ; source: classic/comments.php:1
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call _th_str_truthy
    mov [rsp + 32], rax
    mov rdi, [g_post]
    lea rsi, [s_1]
    call _th_obj_str
    mov r14, rax
    cmp qword [r14 + STR_LEN], 0
    je .pw_ok_1
    lea rdi, [s_2]
    xor esi, esi
    call _th_get_cookie
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test rax, rax
    jnz .pw_ok_1
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: classic/comments.php:2
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: classic/comments.php:3
    jmp .epilogue
.pw_ok_1:
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: classic/comments.php:5
    lea rdi, [s_5]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    xor ecx, ecx
    call comments_number
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: classic/comments.php:6
    xor edi, edi
    call comments_open
    test rax, rax
    jz .else_2
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: classic/comments.php:7
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: classic/comments.php:8
.else_2:
.endif_3:
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: classic/comments.php:11
    mov rdi, [g_comments]
    test rdi, rdi
    jz .else_4
    call arr_count
    test rax, rax
    jz .else_4
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: classic/comments.php:14
    mov rax, [g_comments]
    mov rax, [rax + ARR_HEAD]
    mov [rsp + 48], rax
.fe_loop_6:
    mov rax, [rsp + 48]
    test rax, rax
    jz .fe_end_7
    mov rcx, [rax + ENTRY_VAL]
    mov rcx, [rcx + ZVAL_VAL]
    mov [g_comment], rcx
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: classic/comments.php:15
    call comment_ID
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: classic/comments.php:16
    call comment_text
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: classic/comments.php:17
    lea rdi, [s_9]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_11]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call comment_type
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: classic/comments.php:17
    lea rdi, [s_12]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: classic/comments.php:17
    call comment_author_link
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: classic/comments.php:17
    xor edi, edi
    call comment_date
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: classic/comments.php:17
    call comment_ID
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: classic/comments.php:17
    xor edi, edi
    call comment_time
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: classic/comments.php:17
    lea rdi, [s_13]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    lea rdi, [s_14]
    call str_from_cstr
    mov rsi, rax
    mov rdi, rbx
    xor edx, edx
    call edit_comment_link
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: classic/comments.php:20
    mov rax, [rsp + 48]
    mov rax, [rax + ENTRY_NEXT]
    mov [rsp + 48], rax
    jmp .fe_loop_6
.fe_end_7:
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: classic/comments.php:24
    jmp .endif_5
.else_4:
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: classic/comments.php:25
    lea rdi, [s_15]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: classic/comments.php:26
.endif_5:
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: classic/comments.php:28
    lea rdi, [s_16]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    xor esi, esi
    call comments_rss_link
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
    ; source: classic/comments.php:29
    xor edi, edi
    call pings_open
    test rax, rax
    jz .endif_8
    lea rdi, [h_24]
    mov rsi, h_24_len
    call http_write
    ; source: classic/comments.php:30
    mov edi, 1
    call trackback_url
    lea rdi, [h_25]
    mov rsi, h_25_len
    call http_write
    ; source: classic/comments.php:30
    lea rdi, [s_17]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_26]
    mov rsi, h_26_len
    call http_write
    ; source: classic/comments.php:31
.endif_8:
    lea rdi, [h_27]
    mov rsi, h_27_len
    call http_write
    ; source: classic/comments.php:34
    xor edi, edi
    call comments_open
    test rax, rax
    jz .else_9
    lea rdi, [h_28]
    mov rsi, h_28_len
    call http_write
    ; source: classic/comments.php:35
    lea rdi, [s_8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_29]
    mov rsi, h_29_len
    call http_write
    ; source: classic/comments.php:37
    cmp qword [g_user_ID], 0
    jne .else_11
    lea rdi, [s_18]
    call str_from_cstr
    mov rdi, rax
    call get_option
    mov rdi, rax
    call _th_str_truthy
    test rax, rax
    jz .else_11
    lea rdi, [h_30]
    mov rsi, h_30_len
    call http_write
    ; source: classic/comments.php:38
    lea rdi, [s_19]
    call _th_echo_opt
    lea rdi, [h_31]
    mov rsi, h_31_len
    call http_write
    ; source: classic/comments.php:38
    call the_permalink
    lea rdi, [h_32]
    mov rsi, h_32_len
    call http_write
    ; source: classic/comments.php:39
    jmp .endif_12
.else_11:
    lea rdi, [h_33]
    mov rsi, h_33_len
    call http_write
    ; source: classic/comments.php:41
    lea rdi, [s_19]
    call _th_echo_opt
    lea rdi, [h_34]
    mov rsi, h_34_len
    call http_write
    ; source: classic/comments.php:43
    cmp qword [g_user_ID], 0
    je .else_13
    lea rdi, [h_35]
    mov rsi, h_35_len
    call http_write
    ; source: classic/comments.php:45
    lea rdi, [s_19]
    call _th_echo_opt
    lea rdi, [h_36]
    mov rsi, h_36_len
    call http_write
    ; source: classic/comments.php:45
    mov rdi, [g_user_identity]
    test rdi, rdi
    jz .uid_skip_15
    call http_echo
.uid_skip_15:
    lea rdi, [h_37]
    mov rsi, h_37_len
    call http_write
    ; source: classic/comments.php:45
    lea rdi, [s_19]
    call _th_echo_opt
    lea rdi, [h_38]
    mov rsi, h_38_len
    call http_write
    ; source: classic/comments.php:45
    lea rdi, [s_20]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_39]
    mov rsi, h_39_len
    call http_write
    ; source: classic/comments.php:47
    jmp .endif_14
.else_13:
    lea rdi, [h_40]
    mov rsi, h_40_len
    call http_write
    ; source: classic/comments.php:49
    mov rdi, [g_comment_author]
    test rdi, rdi
    jnz .ca_ok_16
    call str_empty
    mov rdi, rax
.ca_ok_16:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_41]
    mov rsi, h_41_len
    call http_write
    ; source: classic/comments.php:50
    cmp qword [rsp + 32], 0
    je .noreq_17
    lea rdi, [s_21]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
.noreq_17:
    lea rdi, [h_42]
    mov rsi, h_42_len
    call http_write
    ; source: classic/comments.php:52
    mov rdi, [g_comment_author_email]
    test rdi, rdi
    jnz .ca_ok_18
    call str_empty
    mov rdi, rax
.ca_ok_18:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_43]
    mov rsi, h_43_len
    call http_write
    ; source: classic/comments.php:53
    cmp qword [rsp + 32], 0
    je .noreq_19
    lea rdi, [s_21]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
.noreq_19:
    lea rdi, [h_44]
    mov rsi, h_44_len
    call http_write
    ; source: classic/comments.php:55
    mov rdi, [g_comment_author_url]
    test rdi, rdi
    jnz .ca_ok_20
    call str_empty
    mov rdi, rax
.ca_ok_20:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_45]
    mov rsi, h_45_len
    call http_write
    ; source: classic/comments.php:58
.endif_14:
    lea rdi, [h_46]
    mov rsi, h_46_len
    call http_write
    ; source: classic/comments.php:60
    call allowed_tags
    mov rdi, rax
    call http_echo
    lea rdi, [h_47]
    mov rsi, h_47_len
    call http_write
    ; source: classic/comments.php:65
    mov rdi, [g_id]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [h_48]
    mov rsi, h_48_len
    call http_write
    ; source: classic/comments.php:67
    mov rdi, [g_post]
    lea rsi, [s_23]
    call _th_obj_int
    mov rdi, rax
    call zval_int
    sub rsp, 16
    mov [rsp], rax
    lea rdi, [s_22]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rsp
    mov edx, 1
    call do_action
    add rsp, 16
    lea rdi, [h_49]
    mov rsi, h_49_len
    call http_write
    ; source: classic/comments.php:71
.endif_12:
    lea rdi, [h_50]
    mov rsi, h_50_len
    call http_write
    ; source: classic/comments.php:73
    jmp .endif_10
.else_9:
    lea rdi, [h_51]
    mov rsi, h_51_len
    call http_write
    ; source: classic/comments.php:74
    lea rdi, [s_24]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_52]
    mov rsi, h_52_len
    call http_write
    ; source: classic/comments.php:75
.endif_10:
.epilogue:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
