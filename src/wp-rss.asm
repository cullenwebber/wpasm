; ============================================================================
; src/wp-rss.asm — RSS 0.92 Feed Generator
; Ported from reference/wp-patched/wp-rss.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_RSS
%include "a6_internal.inc"

section .rodata
s_rss:                  db "rss", 0
s_ct_pfx:               db "Content-type: text/xml; charset=", 0
s_blog_charset:         db "blog_charset", 0
s_xml_open:             db '<?xml version="1.0" encoding="', 0
s_xml_gen:              db '"?><!-- generator="wordpress/', 0
s_rss_open:             db '" -->', 10, '<rss version="0.92">', 10, '<channel>', 10, 9, '<title>', 0
s_name:                 db "name", 0
s_t_close_l_open:       db '</title>', 10, 9, '<link>', 0
s_url:                  db "url", 0
s_l_close_d_open:       db '</link>', 10, 9, '<description>', 0
s_description:          db "description", 0
s_d_close_lb_open:      db '</description>', 10, 9, '<lastBuildDate>', 0
s_rss_date_fmt:         db "D, d M Y H:i:s +0000", 0
s_gmt:                  db "GMT", 0
s_lb_close_docs:        db '</lastBuildDate>', 10, 9, '<docs>http://backend.userland.com/rss092</docs>', 10, 9, '<language>', 0
s_rss_language:         db "rss_language", 0
s_lang_close:           db '</language>', 10, 10, 0
s_item_open:            db 9, '<item>', 10, 9, 9, '<title>', 0
s_item_title_close:     db '</title>', 10, 0
s_rss_use_excerpt:      db "rss_use_excerpt", 0
s_rss_excerpt_len:      db "rss_excerpt_length", 0
s_desc_cdata_open:      db 9, 9, '<description><![CDATA[', 0
s_desc_cdata_close:     db ']]></description>', 10, 0
s_desc_open:            db 9, 9, '<description>', 0
s_desc_close:           db '</description>', 10, 0
s_item_link_open:       db 9, 9, '<link>', 0
s_item_close:           db '</link>', 10, 9, '</item>', 10, 0
s_posts_per_rss:        db "posts_per_rss", 0
s_rss_close:            db '</channel>', 10, '</rss>', 10, 0

section .text

; ============================================================================
; source: wp-rss.php:3
; void wp_rss_handler(void)
; ============================================================================
global wp_rss_handler
wp_rss_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15

    ; if (empty($feed)) { $blog = 1; $feed = 'rss'; $doing_rss = 1; require('wp-blog-header.php'); }
    mov rax, [g_feed]
    test rax, rax
    jz .boot
    cmp qword [rax + STR_LEN], 0
    jne .after_boot
.boot:
    mov qword [g_blog_id], 1
    lea rdi, [s_rss]
    call str_from_cstr
    mov [g_feed], rax
    mov qword [g_doing_rss], 1
    call wp_blog_header
.after_boot:

    ; header('Content-type: text/xml; charset=' . get_settings('blog_charset'), true);
    lea rdi, [s_ct_pfx]
    call a6_send_xml_header
    mov qword [g_more], 1

    ; <?xml version="1.0" encoding="..."?>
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
    lea rdi, [s_d_close_lb_open]
    call http_echo_cstr

    ; mysql2date('D, d M Y H:i:s +0000', get_lastpostmodified('GMT'), false)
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

    lea rdi, [s_lb_close_docs]
    call http_echo_cstr
    lea rdi, [s_rss_language]
    call a6_get_option_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_lang_close]
    call http_echo_cstr

    ; $items_count = 0; if ($posts) { foreach ($posts as $post) { start_wp(); ... } }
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
    lea rdi, [s_item_title_close]
    call http_echo_cstr

    ; if (get_settings('rss_use_excerpt'))
    lea rdi, [s_rss_use_excerpt]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .use_content

    lea rdi, [s_desc_cdata_open]
    call http_echo_cstr
    call the_excerpt_rss
    lea rdi, [s_desc_cdata_close]
    call http_echo_cstr
    jmp .item_link

.use_content:
    lea rdi, [s_desc_open]
    call http_echo_cstr
    lea rdi, [s_rss_excerpt_len]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax                ; cut length
    call str_empty
    mov r15, rax
    mov rdi, r15                ; ''
    xor esi, esi                ; 0
    mov rdx, r15                ; ''
    mov rcx, r14                ; rss_excerpt_length
    xor r8d, r8d                ; encode_html = 0
    call the_content_rss
    lea rdi, [s_desc_close]
    call http_echo_cstr

.item_link:
    lea rdi, [s_item_link_open]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_item_close]
    call http_echo_cstr

    ; $items_count++; if (($items_count == get_settings('posts_per_rss')) && empty($m)) break;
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
    lea rdi, [s_rss_close]
    call http_echo_cstr

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
