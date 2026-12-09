; ============================================================================
; src/wp-content/themes/classic/comments-popup.asm
; Compiled WPASM 1.5.2 Theme Template: classic/comments-popup.php
; Source: reference/wp-patched/wp-content/themes/classic/comments-popup.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_THEMES
%include "wp_api.inc"
extern allowed_tags

section .rodata
s_1: db "comment_text", 0
h_1:
    db "<!DOCTYPE html PUBLIC ", 34, "-//W3C//DTD XHTML 1.0 Tra"
    db "nsitional//EN", 34, " ", 34, "http://www.w3.org/TR/xhtml1/DTD/"
    db "xhtml1-transitional.dtd", 34, ">", 10, "<html xmlns=", 34, "http://ww"
    db "w.w3.org/1999/xhtml", 34, ">", 10, "<head>", 10, "     <title>"
h_1_len equ $ - h_1
s_2: db "blogname", 0
h_2:
    db " - "
h_2_len equ $ - h_2
s_3: db "Comments on %s", 0
h_3:
    db "</title>", 10, 10, 9, "<meta http-equiv=", 34, "Content-Type", 34, " conte"
    db "nt=", 34
h_3_len equ $ - h_3
s_4: db "html_type", 0
h_4:
    db "; charset="
h_4_len equ $ - h_4
s_5: db "blog_charset", 0
h_5:
    db 34, " />", 10, 9, "<style type=", 34, "text/css", 34, " media=", 34, "screen", 34, ">", 10, 9, 9, "@"
    db "import url( "
h_5_len equ $ - h_5
s_6: db "stylesheet_url", 0
h_6:
    db " );", 10, 9, 9, "body { margin: 3px; }", 10, 9, "</style>", 10, 10, "</head>", 10, "<"
    db "body id=", 34, "commentspopup", 34, ">", 10, 10, "<h1 id=", 34, "header", 34, "><a hre"
    db "f=", 34, 34, " title=", 34
h_6_len equ $ - h_6
h_7:
    db 34, ">"
h_7_len equ $ - h_7
h_8:
    db "</a></h1>", 10, 10, "<h2 id=", 34, "comments", 34, ">"
h_8_len equ $ - h_8
s_7: db "Comments", 0
h_9:
    db "</h2>", 10, 10, "<p><a href=", 34
h_9_len equ $ - h_9
s_8: db "siteurl", 0
h_10:
    db "/wp-commentsrss2.php?p="
h_10_len equ $ - h_10
s_9: db "ID", 0
h_11:
    db 34, ">"
h_11_len equ $ - h_11
s_10: db "<abbr title=", 34, "Really Simple Syndication", 34, ">RSS</abbr> feed for comments on this post.", 0
h_12:
    db "</a></p>", 10, 10
h_12_len equ $ - h_12
s_11: db "ping_status", 0
s_12: db "open", 0
h_13:
    db "<p>"
h_13_len equ $ - h_13
s_13: db "The <acronym title=", 34, "Uniform Resource Identifier", 34, ">URI</acronym> to TrackBack this entry is:", 0
h_14:
    db " <em>"
h_14_len equ $ - h_14
h_15:
    db "</em></p>", 10
h_15_len equ $ - h_15
h_16:
    db 10
h_16_len equ $ - h_16
s_14: db "comment_author_", 0
s_15: db "comment_author_email_", 0
s_16: db "comment_author_url_", 0
s_17: db "wp-postpass_", 0
s_18: db "post_password", 0
s_19: db "SELECT * FROM ", 0
s_20: db " WHERE comment_post_ID = ", 0
s_21: db " AND comment_approved = '1' ORDER BY comment_date", 0
s_22: db "SELECT comment_status, post_password FROM ", 0
s_23: db " WHERE ID = ", 0
h_17:
    db 10
h_17_len equ $ - h_17
h_18:
    db "<ol id=", 34, "commentlist", 34, ">", 10
h_18_len equ $ - h_18
h_19:
    db 9, "<li id=", 34, "comment-"
h_19_len equ $ - h_19
h_20:
    db 34, ">", 10, 9
h_20_len equ $ - h_20
h_21:
    db 9, "<p><cite>"
h_21_len equ $ - h_21
s_24: db "Comment", 0
s_25: db "Trackback", 0
s_26: db "Pingback", 0
h_22:
    db " "
h_22_len equ $ - h_22
s_27: db "by", 0
h_23:
    db " "
h_23_len equ $ - h_23
h_24:
    db " &#8212; "
h_24_len equ $ - h_24
h_25:
    db " @ <a href=", 34, "#comment-"
h_25_len equ $ - h_25
h_26:
    db 34, ">"
h_26_len equ $ - h_26
h_27:
    db "</a></cite></p>", 10, 9, "</li>", 10, 10
h_27_len equ $ - h_27
h_28:
    db "</ol>", 10
h_28_len equ $ - h_28
h_29:
    db 9, "<p>"
h_29_len equ $ - h_29
s_28: db "No comments yet.", 0
h_30:
    db "</p>", 10
h_30_len equ $ - h_30
h_31:
    db 10
h_31_len equ $ - h_31
s_29: db "comment_status", 0
h_32:
    db "<h2>"
h_32_len equ $ - h_32
s_30: db "Leave a comment", 0
h_33:
    db "</h2>", 10, "<p>"
h_33_len equ $ - h_33
s_31: db "Line and paragraph breaks automatic, e-mail address never displayed, <acronym title=", 34, "Hypertext Markup Language", 34, ">HTML</acronym> allowed:", 0
h_34:
    db " <code>"
h_34_len equ $ - h_34
h_35:
    db "</code></p>", 10, 10, "<form action=", 34
h_35_len equ $ - h_35
h_36:
    db "/wp-comments-post.php", 34, " method=", 34, "post", 34, " id=", 34, "comment"
    db "form", 34, ">", 10, 9, "<p>", 10, 9, "  <input type=", 34, "text", 34, " name=", 34, "author", 34, " "
    db "id=", 34, "author", 34, " class=", 34, "textarea", 34, " value=", 34
h_36_len equ $ - h_36
h_37:
    db 34, " size=", 34, "28", 34, " tabindex=", 34, "1", 34, " />", 10, 9, "   <label for=", 34, "auth"
    db "or", 34, ">"
h_37_len equ $ - h_37
s_32: db "Name", 0
h_38:
    db "</label>", 10, 9, "<input type=", 34, "hidden", 34, " name=", 34, "comment_pos"
    db "t_ID", 34, " value=", 34
h_38_len equ $ - h_38
h_39:
    db 34, " />", 10, 9, "<input type=", 34, "hidden", 34, " name=", 34, "redirect_to", 34, " va"
    db "lue=", 34
h_39_len equ $ - h_39
s_33: db "REQUEST_URI", 0
h_40:
    db 34, " />", 10, 9, "</p>", 10, 10, 9, "<p>", 10, 9, "  <input type=", 34, "text", 34, " name=", 34, "ema"
    db "il", 34, " id=", 34, "email", 34, " value=", 34
h_40_len equ $ - h_40
h_41:
    db 34, " size=", 34, "28", 34, " tabindex=", 34, "2", 34, " />", 10, 9, "   <label for=", 34, "emai"
    db "l", 34, ">"
h_41_len equ $ - h_41
s_34: db "E-mail", 0
h_42:
    db "</label>", 10, 9, "</p>", 10, 10, 9, "<p>", 10, 9, "  <input type=", 34, "text", 34, " name="
    db 34, "url", 34, " id=", 34, "url", 34, " value=", 34
h_42_len equ $ - h_42
h_43:
    db 34, " size=", 34, "28", 34, " tabindex=", 34, "3", 34, " />", 10, 9, "   <label for=", 34, "url", 34
    db ">"
h_43_len equ $ - h_43
s_35: db "<acronym title=", 34, "Uniform Resource Identifier", 34, ">URI</acronym>", 0
h_44:
    db "</label>", 10, 9, "</p>", 10, 10, 9, "<p>", 10, 9, "  <label for=", 34, "comment", 34, ">"
h_44_len equ $ - h_44
s_36: db "Your Comment", 0
h_45:
    db "</label>", 10, 9, "<br />", 10, 9, "  <textarea name=", 34, "comment", 34, " id="
    db 34, "comment", 34, " cols=", 34, "70", 34, " rows=", 34, "4", 34, " tabindex=", 34, "4", 34, "></text"
    db "area>", 10, 9, "</p>", 10, 10, 9, "<p>", 10, 9, "  <input name=", 34, "submit", 34, " type=", 34
    db "submit", 34, " tabindex=", 34, "5", 34, " value=", 34
h_45_len equ $ - h_45
s_37: db "Say It!", 0
h_46:
    db 34, " />", 10, 9, "</p>", 10, 9
h_46_len equ $ - h_46
s_38: db "comment_form", 0
h_47:
    db "</form>", 10
h_47_len equ $ - h_47
h_48:
    db "<p>"
h_48_len equ $ - h_48
s_39: db "Sorry, the comment form is closed at this time.", 0
h_49:
    db "</p>", 10
h_49_len equ $ - h_49
h_50:
    db 10, "<div><strong><a href=", 34, "javascript:window.close()"
    db 34, ">"
h_50_len equ $ - h_50
s_40: db "Close this window.", 0
h_51:
    db "</a></strong></div>", 10, 10
h_51_len equ $ - h_51
h_52:
    db 10, "<!-- // this is just the end of the motor - don"
    db "'t touch that line either :) -->", 10
h_52_len equ $ - h_52
h_53:
    db " ", 10, "<p class=", 34, "credit", 34, ">"
h_53_len equ $ - h_53
h_54:
    db " "
h_54_len equ $ - h_54
s_41: db "<cite>Powered by <a href=", 34, "http://wordpress.org", 34, " title=", 34, "%s", 34, "><strong>Wordpress</strong></a></cite>", 0
s_42: db "Powered by WPASM, state-of-the-art semantic personal publishing platform.", 0
h_55:
    db "</p>", 10
h_55_len equ $ - h_55
h_56:
    db "<script type=", 34, "text/javascript", 34, ">", 10, "<!--", 10, "document.on"
    db "keypress = function esc(e) {", 9, 10, 9, "if(typeof(e) == ", 34
    db "undefined", 34, ") { e=event; }", 10, 9, "if (e.keyCode == 27) {"
    db " self.close(); }", 10, "}", 10, "// -->", 10, "</script>", 10, "</body>", 10, "</ht"
    db "ml>", 10
h_56_len equ $ - h_56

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

_th_popuplinks_cb:
    push rbx
    call zval_to_str
    mov rdi, rax
    call popuplinks
    mov rdi, rax
    call zval_str
    pop rbx
    ret


; source: wp-content/themes/classic/comments-popup.php:1
global theme_classic_comments_popup
theme_classic_comments_popup:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64
    ; source: classic/comments-popup.php:1
    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_th_popuplinks_cb]
    mov edx, 10
    mov ecx, 1
    call add_filter
    mov rax, [g_posts]
    test rax, rax
    jz .posts_end_2
    mov rax, [rax + ARR_HEAD]
    mov [rsp + 40], rax
.posts_loop_1:
    mov rax, [rsp + 40]
    test rax, rax
    jz .posts_end_2
    mov rcx, [rax + ENTRY_VAL]
    mov rcx, [rcx + ZVAL_VAL]
    mov [g_post], rcx
    mov rdi, rcx
    call setup_postdata
    lea rdi, [h_1]
    mov rsi, h_1_len
    call http_write
    ; source: classic/comments-popup.php:9
    lea rdi, [s_2]
    call _th_echo_opt
    lea rdi, [h_2]
    mov rsi, h_2_len
    call http_write
    ; source: classic/comments-popup.php:9
    lea rdi, [s_3]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call the_title
    mov rdi, rax
    call zval_str
    mov [rsp + 56], rax
    mov rdi, r12
    lea rsi, [rsp + 56]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo
    lea rdi, [h_3]
    mov rsi, h_3_len
    call http_write
    ; source: classic/comments-popup.php:11
    lea rdi, [s_4]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_4]
    mov rsi, h_4_len
    call http_write
    ; source: classic/comments-popup.php:11
    lea rdi, [s_5]
    call _th_echo_opt
    lea rdi, [h_5]
    mov rsi, h_5_len
    call http_write
    ; source: classic/comments-popup.php:13
    lea rdi, [s_6]
    call str_from_cstr
    mov rdi, rax
    call bloginfo
    lea rdi, [h_6]
    mov rsi, h_6_len
    call http_write
    ; source: classic/comments-popup.php:20
    lea rdi, [s_2]
    call _th_echo_opt
    lea rdi, [h_7]
    mov rsi, h_7_len
    call http_write
    ; source: classic/comments-popup.php:20
    lea rdi, [s_2]
    call _th_echo_opt
    lea rdi, [h_8]
    mov rsi, h_8_len
    call http_write
    ; source: classic/comments-popup.php:22
    lea rdi, [s_7]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_9]
    mov rsi, h_9_len
    call http_write
    ; source: classic/comments-popup.php:24
    lea rdi, [s_8]
    call _th_echo_opt
    lea rdi, [h_10]
    mov rsi, h_10_len
    call http_write
    ; source: classic/comments-popup.php:24
    mov rdi, [g_post]
    lea rsi, [s_9]
    call _th_obj_str
    mov rdi, rax
    call http_echo
    lea rdi, [h_11]
    mov rsi, h_11_len
    call http_write
    ; source: classic/comments-popup.php:24
    lea rdi, [s_10]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_12]
    mov rsi, h_12_len
    call http_write
    ; source: classic/comments-popup.php:26
    mov rdi, [g_post]
    lea rsi, [s_11]
    call _th_obj_str
    mov rdi, rax
    lea rsi, [s_12]
    call _th_str_eq_cstr
    test rax, rax
    jz .endif_3
    lea rdi, [h_13]
    mov rsi, h_13_len
    call http_write
    ; source: classic/comments-popup.php:27
    lea rdi, [s_13]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_14]
    mov rsi, h_14_len
    call http_write
    ; source: classic/comments-popup.php:27
    mov edi, 1
    call trackback_url
    lea rdi, [h_15]
    mov rsi, h_15_len
    call http_write
    ; source: classic/comments-popup.php:28
.endif_3:
    lea rdi, [h_16]
    mov rsi, h_16_len
    call http_write
    ; source: classic/comments-popup.php:30
    lea rdi, [s_14]
    mov esi, 1
    call _th_get_cookie
    mov [g_comment_author], rax
    lea rdi, [s_15]
    mov esi, 1
    call _th_get_cookie
    mov [g_comment_author_email], rax
    lea rdi, [s_16]
    mov esi, 1
    call _th_get_cookie
    mov [g_comment_author_url], rax
    mov rdi, rsp
    mov rsi, 160
    call buf_init
    mov rdi, rsp
    lea rsi, [s_19]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_20]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_21]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    mov [g_comments], rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_22]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_23]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov [rsp + 32], rax
    mov rdi, rax
    lea rsi, [s_18]
    call _th_obj_str
    mov r14, rax
    cmp qword [r14 + STR_LEN], 0
    je .pw_else_4
    lea rdi, [s_17]
    xor esi, esi
    call _th_get_cookie
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test rax, rax
    jnz .pw_else_4
    call get_the_password_form
    mov rdi, rax
    call http_echo
    jmp .pw_end_5
.pw_else_4:
    lea rdi, [h_17]
    mov rsi, h_17_len
    call http_write
    ; source: classic/comments-popup.php:41
    mov rdi, [g_comments]
    test rdi, rdi
    jz .else_6
    call arr_count
    test rax, rax
    jz .else_6
    lea rdi, [h_18]
    mov rsi, h_18_len
    call http_write
    ; source: classic/comments-popup.php:43
    mov rax, [g_comments]
    mov rax, [rax + ARR_HEAD]
    mov [rsp + 48], rax
.fe_loop_8:
    mov rax, [rsp + 48]
    test rax, rax
    jz .fe_end_9
    mov rcx, [rax + ENTRY_VAL]
    mov rcx, [rcx + ZVAL_VAL]
    mov [g_comment], rcx
    lea rdi, [h_19]
    mov rsi, h_19_len
    call http_write
    ; source: classic/comments-popup.php:44
    call comment_ID
    lea rdi, [h_20]
    mov rsi, h_20_len
    call http_write
    ; source: classic/comments-popup.php:45
    call comment_text
    lea rdi, [h_21]
    mov rsi, h_21_len
    call http_write
    ; source: classic/comments-popup.php:46
    lea rdi, [s_24]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    lea rdi, [s_25]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_26]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdx, rax
    mov rdi, rbx
    mov rsi, r12
    call comment_type
    lea rdi, [h_22]
    mov rsi, h_22_len
    call http_write
    ; source: classic/comments-popup.php:46
    lea rdi, [s_27]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_23]
    mov rsi, h_23_len
    call http_write
    ; source: classic/comments-popup.php:46
    call comment_author_link
    lea rdi, [h_24]
    mov rsi, h_24_len
    call http_write
    ; source: classic/comments-popup.php:46
    xor edi, edi
    call comment_date
    lea rdi, [h_25]
    mov rsi, h_25_len
    call http_write
    ; source: classic/comments-popup.php:46
    call comment_ID
    lea rdi, [h_26]
    mov rsi, h_26_len
    call http_write
    ; source: classic/comments-popup.php:46
    xor edi, edi
    call comment_time
    lea rdi, [h_27]
    mov rsi, h_27_len
    call http_write
    ; source: classic/comments-popup.php:49
    mov rax, [rsp + 48]
    mov rax, [rax + ENTRY_NEXT]
    mov [rsp + 48], rax
    jmp .fe_loop_8
.fe_end_9:
    lea rdi, [h_28]
    mov rsi, h_28_len
    call http_write
    ; source: classic/comments-popup.php:51
    jmp .endif_7
.else_6:
    lea rdi, [h_29]
    mov rsi, h_29_len
    call http_write
    ; source: classic/comments-popup.php:52
    lea rdi, [s_28]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_30]
    mov rsi, h_30_len
    call http_write
    ; source: classic/comments-popup.php:53
.endif_7:
    lea rdi, [h_31]
    mov rsi, h_31_len
    call http_write
    ; source: classic/comments-popup.php:55
    mov rdi, [rsp + 32]
    lea rsi, [s_29]
    call _th_obj_str
    mov rdi, rax
    lea rsi, [s_12]
    call _th_str_eq_cstr
    test rax, rax
    jz .else_10
    lea rdi, [h_32]
    mov rsi, h_32_len
    call http_write
    ; source: classic/comments-popup.php:56
    lea rdi, [s_30]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_33]
    mov rsi, h_33_len
    call http_write
    ; source: classic/comments-popup.php:57
    lea rdi, [s_31]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_34]
    mov rsi, h_34_len
    call http_write
    ; source: classic/comments-popup.php:57
    call allowed_tags
    mov rdi, rax
    call http_echo
    lea rdi, [h_35]
    mov rsi, h_35_len
    call http_write
    ; source: classic/comments-popup.php:59
    lea rdi, [s_8]
    call _th_echo_opt
    lea rdi, [h_36]
    mov rsi, h_36_len
    call http_write
    ; source: classic/comments-popup.php:61
    mov rdi, [g_comment_author]
    test rdi, rdi
    jnz .ca_ok_12
    call str_empty
    mov rdi, rax
.ca_ok_12:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_37]
    mov rsi, h_37_len
    call http_write
    ; source: classic/comments-popup.php:62
    lea rdi, [s_32]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_38]
    mov rsi, h_38_len
    call http_write
    ; source: classic/comments-popup.php:63
    mov rdi, [g_id]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [h_39]
    mov rsi, h_39_len
    call http_write
    ; source: classic/comments-popup.php:64
    ; PHP 4.4 parity: SAPI magic_quotes + wp-settings add_magic_quotes($_SERVER) slashes twice,
    ; so single stripslashes leaves 1 layer (which ASM's g_SERVER already has).
    mov rdi, [g_SERVER]
    lea rsi, [s_33]
    call _th_obj_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_40]
    mov rsi, h_40_len
    call http_write
    ; source: classic/comments-popup.php:68
    mov rdi, [g_comment_author_email]
    test rdi, rdi
    jnz .ca_ok_13
    call str_empty
    mov rdi, rax
.ca_ok_13:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_41]
    mov rsi, h_41_len
    call http_write
    ; source: classic/comments-popup.php:69
    lea rdi, [s_34]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_42]
    mov rsi, h_42_len
    call http_write
    ; source: classic/comments-popup.php:73
    mov rdi, [g_comment_author_url]
    test rdi, rdi
    jnz .ca_ok_14
    call str_empty
    mov rdi, rax
.ca_ok_14:
    mov esi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_43]
    mov rsi, h_43_len
    call http_write
    ; source: classic/comments-popup.php:74
    lea rdi, [s_35]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_44]
    mov rsi, h_44_len
    call http_write
    ; source: classic/comments-popup.php:78
    lea rdi, [s_36]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_45]
    mov rsi, h_45_len
    call http_write
    ; source: classic/comments-popup.php:84
    lea rdi, [s_37]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_46]
    mov rsi, h_46_len
    call http_write
    ; source: classic/comments-popup.php:86
    mov rdi, [g_post]
    lea rsi, [s_9]
    call _th_obj_int
    mov rdi, rax
    call zval_int
    sub rsp, 16
    mov [rsp], rax
    lea rdi, [s_38]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rsp
    mov edx, 1
    call do_action
    add rsp, 16
    lea rdi, [h_47]
    mov rsi, h_47_len
    call http_write
    ; source: classic/comments-popup.php:88
    jmp .endif_11
.else_10:
    lea rdi, [h_48]
    mov rsi, h_48_len
    call http_write
    ; source: classic/comments-popup.php:89
    lea rdi, [s_39]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_49]
    mov rsi, h_49_len
    call http_write
    ; source: classic/comments-popup.php:90
.endif_11:
.pw_end_5:
    lea rdi, [h_50]
    mov rsi, h_50_len
    call http_write
    ; source: classic/comments-popup.php:94
    lea rdi, [s_40]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [h_51]
    mov rsi, h_51_len
    call http_write
    ; source: classic/comments-popup.php:96
    mov rax, [rsp + 40]
    mov rax, [rax + ENTRY_NEXT]
    mov [rsp + 40], rax
    jmp .posts_loop_1
.posts_end_2:
    lea rdi, [h_52]
    mov rsi, h_52_len
    call http_write
    ; line 101: (comment)
    lea rdi, [h_53]
    mov rsi, h_53_len
    call http_write
    ; source: classic/comments-popup.php:102
    mov edi, 1
    mov esi, 3
    call timer_stop
    lea rdi, [h_54]
    mov rsi, h_54_len
    call http_write
    ; source: classic/comments-popup.php:102
    lea rdi, [s_41]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    lea rdi, [s_42]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    mov [rsp + 56], rax
    mov rdi, r12
    lea rsi, [rsp + 56]
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo
    lea rdi, [h_55]
    mov rsi, h_55_len
    call http_write
    ; line 103: (comment)
    lea rdi, [h_56]
    mov rsi, h_56_len
    call http_write
.epilogue:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
