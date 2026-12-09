; ============================================================================
; src/wp-commentsrss2.asm — Comments RSS 2.0 Feed [PATCHED CDATA & (int)$id]
; Ported from reference/wp-patched/wp-commentsrss2.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_COMMENTSRSS2
%include "a6_internal.inc"

section .rodata
s_rss2:                 db "rss2", 0
s_ct_pfx:               db "Content-type: text/xml;charset=", 0
s_blog_charset:         db "blog_charset", 0
s_xml_open:             db '<?xml version="1.0" encoding="', 0
s_xml_gen:              db '"?><!-- generator="wordpress/', 0
s_rss_open:             db '" -->', 10, '<rss version="2.0" ', 10
                        db 9, 'xmlns:content="http://purl.org/rss/1.0/modules/content/">', 10
                        db '<channel>', 10, 0
s_t_open:               db 9, '<title>', 0
s_comm_on:              db "Comments on: ", 0
s_name:                 db "name", 0
s_comm_sfx:             db " Comments", 0
s_t_close_l_open:       db '</title>', 10, 9, '<link>', 0
s_url:                  db "url", 0
s_l_close_d_open:       db '</link>', 10, 9, '<description>', 0
s_description:          db "description", 0
s_d_close_pd_open:      db '</description>', 10, 9, '<pubDate>', 0
s_fmt_r:                db "r", 0
s_pd_close_gen:         db '</pubDate>', 10, 9, '<generator>http://wordpress.org/?v=', 0
s_gen_close:            db '</generator>', 10, 10, 0
s_posts_per_rss:        db "posts_per_rss", 0
s_fmt_single_dt:        db "Y-m-d H:i:59", 0
s_fmt_all_dt:           db "Y-m-d H:i:s", 0
s_rss_date_fmt:         db "D, d M Y H:i:s +0000", 0

; SQL fragments
s_sql_sel1:             db "SELECT comment_ID, comment_author, comment_author_email, comment_author_url, comment_date, comment_date_gmt, comment_content, comment_post_ID, ", 0
s_sql_sel2:             db ".ID, ", 0
s_sql_sel3:             db ".post_password FROM ", 0
s_sql_join:             db " LEFT JOIN ", 0
s_sql_on_single:        db " ON comment_post_id = id WHERE comment_post_ID = '", 0
s_sql_s_and1:           db "' AND ", 0
s_sql_s_appr:           db ".comment_approved = '1' AND (", 0
s_sql_pub:              db ".post_status = 'publish' OR ", 0
s_sql_stat:             db ".post_status = 'static') AND post_date < '", 0
s_sql_on_all:           db " ON comment_post_id = id WHERE (", 0
s_sql_a_and:            db ".post_status = 'static') AND ", 0
s_sql_a_appr:           db ".comment_approved = '1' AND post_date < '", 0
s_sql_ord_lim:          db "' ORDER BY comment_date DESC LIMIT ", 0

s_item_open:            db 9, '<item>', 10, ' ', 9, 9, '<title>', 0
s_comment_post_ID:      db "comment_post_ID", 0
s_f_the_title:          db "the_title", 0
s_f_the_title_rss:      db "the_title_rss", 0
s_comment_on_sp:        db "Comment on ", 0
s_by_colon:             db " by: ", 0
s_item_l_open:          db '</title>', 10, 9, 9, '<link>', 0
s_item_pd_open:         db '</link>', 10, 9, 9, '<pubDate>', 0
s_item_guid_open:       db '</pubDate>', 10, 9, 9, '<guid>', 0
s_item_guid_close:      db '</guid>', 10, 9, 9, 9, 0
s_post_password:        db "post_password", 0
s_wp_postpass:          db "wp-postpass", 0
s_prot_desc:            db 9, 9, '<description>Protected Comments: Please enter your password to view comments.</description>', 10
                        db 9, 9, '<content:encoded><![CDATA[', 0
s_desc_open:            db 9, 9, '<description>', 0
s_desc_close_ce:        db '</description>', 10, 9, 9, '<content:encoded><![CDATA[', 0
s_ce_close:             db ']]></content:encoded>', 10, 9, 9, 9, 0
s_item_close:           db 9, '</item>', 10, 0
s_rss_close:            db '</channel>', 10, '</rss>', 10, 0

section .text

; ============================================================================
; source: wp-commentsrss2.php:2
; void wp_commentsrss2_handler(void)
; ============================================================================
global wp_commentsrss2_handler
wp_commentsrss2_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    ; if ( empty($feed) ) { $feed = 'rss2'; $withcomments = 1; $doing_rss = 1; require('wp-blog-header.php'); }
    mov rax, [g_feed]
    test rax, rax
    jz .boot
    cmp qword [rax + STR_LEN], 0
    jne .after_boot
.boot:
    lea rdi, [s_rss2]
    call str_from_cstr
    mov [g_feed], rax
    mov qword [g_withcomments], 1
    mov qword [g_doing_rss], 1
    call wp_blog_header
.after_boot:

    ; header('Content-type: text/xml;charset=' . get_settings('blog_charset'), true);
    lea rdi, [s_ct_pfx]
    call a6_send_xml_header

    lea rdi, [s_xml_open]
    call http_echo_cstr
    lea rdi, [s_blog_charset]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_xml_gen]
    call http_echo_cstr
    mov rdi, [g_wp_version]
    test rdi, rdi
    jz .no_ver
    call http_echo
.no_ver:
    lea rdi, [s_rss_open]
    call http_echo_cstr

    ; $i = 0; if (have_posts()) : while (have_posts()) : the_post(); if ($i < 1) { $i++; ... }
    xor r12d, r12d              ; $i = 0
.have_loop:
    call have_posts
    test rax, rax
    jz .done_posts
    call the_post
    cmp r12, 1
    jge .have_loop
    inc r12

    ; <title>
    lea rdi, [s_t_open]
    call http_echo_cstr
    xor edi, edi
    call is_single
    test rax, rax
    jnz .title_single
    xor edi, edi
    call is_page
    test rax, rax
    jnz .title_single
    lea rdi, [s_name]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_comm_sfx]
    call http_echo_cstr
    jmp .title_done
.title_single:
    lea rdi, [s_comm_on]
    call http_echo_cstr
    call the_title_rss
.title_done:
    lea rdi, [s_t_close_l_open]
    call http_echo_cstr

    ; <link>
    xor edi, edi
    call is_single
    test rax, rax
    jz .link_blog
    xor edi, edi
    call permalink_single_rss
    jmp .link_done
.link_blog:
    lea rdi, [s_url]
    call a6_bloginfo_rss_cstr
.link_done:
    lea rdi, [s_l_close_d_open]
    call http_echo_cstr

    lea rdi, [s_description]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_d_close_pd_open]
    call http_echo_cstr

    ; gmdate('r')
    call rt_time
    mov rbx, rax
    lea rdi, [s_fmt_r]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    call http_echo

    lea rdi, [s_pd_close_gen]
    call http_echo_cstr
    mov rdi, [g_wp_version]
    test rdi, rdi
    jz .no_ver2
    call http_echo
.no_ver2:
    lea rdi, [s_gen_close]
    call http_echo_cstr

    ; Build SQL query for comments
    mov rdi, rsp
    mov rsi, 512
    call buf_init

    mov rdi, rsp
    lea rsi, [s_sql_sel1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_sel2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_sel3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_join]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str

    xor edi, edi
    call is_single
    test rax, rax
    jnz .sql_single
    xor edi, edi
    call is_page
    test rax, rax
    jnz .sql_single

    ; All comments branch
    mov rdi, rsp
    lea rsi, [s_sql_on_all]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_pub]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_a_and]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_a_appr]
    call buf_append_cstr
    call rt_time
    mov rbx, rax
    lea rdi, [s_fmt_all_dt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call rt_date
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    jmp .sql_tail

.sql_single:
    ; Single/Page comments branch: $id_sql = (int) $id;
    mov rdi, rsp
    lea rsi, [s_sql_on_single]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_id]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_s_and1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_s_appr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_pub]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_stat]
    call buf_append_cstr
    call rt_time
    mov rbx, rax
    lea rdi, [s_fmt_single_dt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call rt_date
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.sql_tail:
    mov rdi, rsp
    lea rsi, [s_sql_ord_lim]
    call buf_append_cstr
    lea rdi, [s_posts_per_rss]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64

    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov [g_comments], rax
    test rax, rax
    jz .have_loop
    mov r13, [rax + ARR_HEAD]

.comm_loop:
    test r13, r13
    jz .have_loop
    mov rdi, [r13 + ENTRY_VAL]
    test rdi, rdi
    jz .comm_next
    mov r14, [rdi + ZVAL_VAL]   ; comment PhpArray*
    mov [g_comment], r14

    lea rdi, [s_item_open]
    call http_echo_cstr

    ; if ( (! is_single()) || (! is_page()) )
    xor edi, edi
    call is_single
    test rax, rax
    jz .do_comm_title
    xor edi, edi
    call is_page
    test rax, rax
    jnz .after_comm_title
.do_comm_title:
    mov rdi, r14
    lea rsi, [s_comment_post_ID]
    call a6_arr_get_int
    mov rdi, rax
    call get_the_title
    lea rdi, [s_f_the_title]
    mov rsi, rax
    call a6_apply_filter_str
    lea rdi, [s_f_the_title_rss]
    mov rsi, rax
    call a6_apply_filter_str
    mov rbx, rax
    lea rdi, [s_comment_on_sp]
    call http_echo_cstr
    mov rdi, rbx
    call http_echo
.after_comm_title:
    lea rdi, [s_by_colon]
    call http_echo_cstr
    call comment_author_rss

    lea rdi, [s_item_l_open]
    call http_echo_cstr
    call comment_link

    lea rdi, [s_item_pd_open]
    call http_echo_cstr
    lea rdi, [s_fmt_all_dt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    call a6_get_comment_time
    mov rbx, rax
    lea rdi, [s_rss_date_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call mysql2date
    mov rdi, rax
    call http_echo

    lea rdi, [s_item_guid_open]
    call http_echo_cstr
    call comment_link
    lea rdi, [s_item_guid_close]
    call http_echo_cstr

    ; if (!empty($comment->post_password) && $_COOKIE['wp-postpass'] != $comment->post_password)
    mov rdi, r14
    lea rsi, [s_post_password]
    call a6_arr_get_str
    mov r15, rax
    cmp qword [r15 + STR_LEN], 0
    je .comm_open
    mov rdi, [g_COOKIE]
    lea rsi, [s_wp_postpass]
    call a6_arr_get_str
    mov rdi, rax
    mov rsi, r15
    call str_eq
    test eax, eax
    jnz .comm_open

    ; Protected comments
    lea rdi, [s_prot_desc]
    call http_echo_cstr
    call get_the_password_form
    mov rdi, rax
    call http_echo
    lea rdi, [s_ce_close]
    call http_echo_cstr
    jmp .comm_item_end

.comm_open:
    lea rdi, [s_desc_open]
    call http_echo_cstr
    call comment_text_rss
    lea rdi, [s_desc_close_ce]
    call http_echo_cstr
    ; PATCHED: ob_start(); comment_text(); echo str_replace(']]>', ']]&gt;', ob_get_clean());
    call ob_start
    call comment_text
    call ob_get_contents
    mov rbx, rax
    call ob_end_clean
    mov rdi, rbx
    call a6_escape_cdata
    mov rdi, rax
    call http_echo
    lea rdi, [s_ce_close]
    call http_echo_cstr

.comm_item_end:
    lea rdi, [s_item_close]
    call http_echo_cstr

.comm_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .comm_loop

.done_posts:
    lea rdi, [s_rss_close]
    call http_echo_cstr

    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
