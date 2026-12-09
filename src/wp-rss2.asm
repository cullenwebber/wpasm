; ============================================================================
; src/wp-rss2.asm — RSS 2.0 Feed Generator [PATCHED CDATA escape]
; Ported from reference/wp-patched/wp-rss2.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_RSS2
%include "a6_internal.inc"

section .rodata
s_rss2:                 db "rss2", 0
s_ct_pfx:               db "Content-type: text/xml; charset=", 0
s_blog_charset:         db "blog_charset", 0
s_xml_open:             db '<?xml version="1.0" encoding="', 0
s_xml_gen:              db '"?>', 10, '<!-- generator="wordpress/', 0
s_version:              db "version", 0
s_rss2_hdr:             db '" -->', 10, '<rss version="2.0" ', 10
                        db 9, 'xmlns:content="http://purl.org/rss/1.0/modules/content/"', 10
                        db 9, 'xmlns:wfw="http://wellformedweb.org/CommentAPI/"', 10
                        db 9, 'xmlns:dc="http://purl.org/dc/elements/1.1/"', 10
                        db '>', 10, 10, '<channel>', 10, 9, '<title>', 0
s_name:                 db "name", 0
s_t_close_l_open:       db '</title>', 10, 9, '<link>', 0
s_url:                  db "url", 0
s_l_close_d_open:       db '</link>', 10, 9, '<description>', 0
s_description:          db "description", 0
s_d_close_pd_open:      db '</description>', 10, 9, '<pubDate>', 0
s_rss_date_fmt:         db "D, d M Y H:i:s +0000", 0
s_mysql_fmt:            db "Y-m-d H:i:s", 0
s_gmt:                  db "GMT", 0
s_pd_close_gen:         db '</pubDate>', 10, 9, '<generator>http://wordpress.org/?v=', 0
s_gen_close_lang:       db '</generator>', 10, 9, '<language>', 0
s_rss_language:         db "rss_language", 0
s_lang_close:           db '</language>', 10, 10, 9, 0
s_item_open:            db 9, '<item>', 10, 9, 9, '<title>', 0
s_item_l_open:          db '</title>', 10, 9, 9, '<link>', 0
s_item_c_open:          db '</link>', 10, 9, 9, '<comments>', 0
s_item_pd_open:         db '</comments>', 10, 9, 9, '<pubDate>', 0
s_item_dc_open:         db '</pubDate>', 10, 9, 9, '<dc:creator>', 0
s_item_dc_close:        db '</dc:creator>', 10, 9, 9, 0
s_item_guid_open:       db 10, 9, 9, '<guid>', 0
s_item_guid_close:      db '</guid>', 10, 0
s_rss_use_excerpt:      db "rss_use_excerpt", 0
s_post_content:         db "post_content", 0
s_desc_cdata_open:      db 9, 9, '<description><![CDATA[', 0
s_desc_cdata_close:     db ']]></description>', 10, 0
s_desc_cdata_close_t:   db ']]></description>', 10, 9, 0
s_ce_open:              db 9, 9, '<content:encoded><![CDATA[', 0
s_ce_close:             db ']]></content:encoded>', 10, 9, 0
s_wfw_open:             db 9, 9, '<wfw:commentRSS>', 0
s_wfw_close:            db '</wfw:commentRSS>', 10, 0
s_item_close:           db 9, '</item>', 10, 9, 0
s_posts_per_rss:        db "posts_per_rss", 0
s_rss2_close:           db '</channel>', 10, '</rss>', 10, 0

section .text

; ============================================================================
; source: wp-rss2.php:3
; void wp_rss2_handler(void)
; ============================================================================
global wp_rss2_handler
wp_rss2_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15

    ; if (empty($feed)) { $blog = 1; $feed = 'rss2'; $doing_rss = 1; require('wp-blog-header.php'); }
    mov rax, [g_feed]
    test rax, rax
    jz .boot
    cmp qword [rax + STR_LEN], 0
    jne .after_boot
.boot:
    mov qword [g_blog_id], 1
    lea rdi, [s_rss2]
    call str_from_cstr
    mov [g_feed], rax
    mov qword [g_doing_rss], 1
    call wp_blog_header
.after_boot:

    lea rdi, [s_ct_pfx]
    call a6_send_xml_header
    mov qword [g_more], 1

    lea rdi, [s_xml_open]
    call http_echo_cstr
    lea rdi, [s_blog_charset]
    call a6_get_settings_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_xml_gen]
    call http_echo_cstr
    lea rdi, [s_version]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_rss2_hdr]
    call http_echo_cstr

    lea rdi, [s_name]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_t_close_l_open]
    call http_echo_cstr
    lea rdi, [s_url]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_l_close_d_open]
    call http_echo_cstr
    lea rdi, [s_description]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_d_close_pd_open]
    call http_echo_cstr

    lea rdi, [s_gmt]
    call str_from_cstr
    mov rdi, rax
    call get_lastpostmodified
    mov rbx, rax
    lea rdi, [s_rss_date_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call mysql2date
    mov rdi, rax
    call http_echo

    lea rdi, [s_pd_close_gen]
    call http_echo_cstr
    lea rdi, [s_version]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_gen_close_lang]
    call http_echo_cstr
    lea rdi, [s_rss_language]
    call a6_get_option_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_lang_close]
    call http_echo_cstr

    xor r12d, r12d              ; items_count = 0
    mov rax, [g_posts]
    test rax, rax
    jz .after_loop
    mov r13, [rax + ARR_HEAD]

.post_loop:
    test r13, r13
    jz .after_loop
    mov rdi, [r13 + ENTRY_VAL]
    test rdi, rdi
    jz .next_post
    mov rax, [rdi + ZVAL_VAL]
    mov [g_post], rax
    call a6_start_wp

    lea rdi, [s_item_open]
    call http_echo_cstr
    call the_title_rss
    lea rdi, [s_item_l_open]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_item_c_open]
    call http_echo_cstr
    xor edi, edi
    mov rsi, 1
    call comments_link
    lea rdi, [s_item_pd_open]
    call http_echo_cstr

    ; mysql2date('D, d M Y H:i:s +0000', get_post_time('Y-m-d H:i:s', true), false)
    lea rdi, [s_mysql_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    call a6_get_post_time
    mov rbx, rax
    lea rdi, [s_rss_date_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call mysql2date
    mov rdi, rax
    call http_echo

    lea rdi, [s_item_dc_open]
    call http_echo_cstr
    xor edi, edi
    mov rsi, 1
    call the_author
    lea rdi, [s_item_dc_close]
    call http_echo_cstr

    xor edi, edi
    call the_category_rss

    lea rdi, [s_item_guid_open]
    call http_echo_cstr
    call the_permalink
    lea rdi, [s_item_guid_close]
    call http_echo_cstr

    ; if (get_settings('rss_use_excerpt'))
    lea rdi, [s_rss_use_excerpt]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .full_content

    lea rdi, [s_desc_cdata_open]
    call http_echo_cstr
    call the_excerpt_rss
    lea rdi, [s_desc_cdata_close]
    call http_echo_cstr
    jmp .wfw

.full_content:
    lea rdi, [s_desc_cdata_open]
    call http_echo_cstr
    call the_excerpt_rss
    lea rdi, [s_desc_cdata_close_t]
    call http_echo_cstr

    ; if (strlen($post->post_content) > 0)
    mov rdi, [g_post]
    lea rsi, [s_post_content]
    call a6_arr_get_str
    cmp qword [rax + STR_LEN], 0
    je .ce_excerpt

    lea rdi, [s_ce_open]
    call http_echo_cstr
    ; PATCHED: ob_start(); the_content('', 0, ''); echo str_replace(']]>', ']]&gt;', ob_get_clean());
    call ob_start
    call str_empty
    mov r14, rax
    mov rdi, r14
    xor esi, esi
    mov rdx, r14
    call the_content
    call ob_get_contents
    mov rbx, rax
    call ob_end_clean
    mov rdi, rbx
    call a6_escape_cdata
    mov rdi, rax
    call http_echo
    lea rdi, [s_ce_close]
    call http_echo_cstr
    jmp .wfw

.ce_excerpt:
    lea rdi, [s_ce_open]
    call http_echo_cstr
    call ob_start
    call the_excerpt_rss
    call ob_get_contents
    mov rbx, rax
    call ob_end_clean
    mov rdi, rbx
    call a6_escape_cdata
    mov rdi, rax
    call http_echo
    lea rdi, [s_ce_close]
    call http_echo_cstr

.wfw:
    lea rdi, [s_wfw_open]
    call http_echo_cstr
    xor edi, edi
    call comments_rss
    mov rdi, rax
    call http_echo
    lea rdi, [s_wfw_close]
    call http_echo_cstr

    call rss_enclosure

    lea rdi, [s_item_close]
    call http_echo_cstr

    inc r12
    lea rdi, [s_posts_per_rss]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp r12, rax
    jne .next_post
    mov rax, [g_m]
    test rax, rax
    jz .after_loop
    cmp qword [rax + STR_LEN], 0
    je .after_loop

.next_post:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .post_loop

.after_loop:
    lea rdi, [s_rss2_close]
    call http_echo_cstr

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
