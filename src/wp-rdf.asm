; ============================================================================
; src/wp-rdf.asm — RDF / RSS 1.0 Feed Generator
; Ported from reference/wp-patched/wp-rdf.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_RDF
%include "a6_internal.inc"

section .rodata
s_rdf:                  db "rdf", 0
s_ct_pfx:               db "Content-type: application/rdf+xml; charset=", 0
s_blog_charset:         db "blog_charset", 0
s_xml_open:             db '<?xml version="1.0" encoding="', 0
s_xml_gen:              db '"?><!-- generator="wordpress/', 0
s_rdf_open:             db '" -->', 10, '<rdf:RDF', 10
                        db 9, 'xmlns="http://purl.org/rss/1.0/"', 10
                        db 9, 'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"', 10
                        db 9, 'xmlns:dc="http://purl.org/dc/elements/1.1/"', 10
                        db 9, 'xmlns:sy="http://purl.org/rss/1.0/modules/syndication/"', 10
                        db 9, 'xmlns:admin="http://webns.net/mvcb/"', 10
                        db 9, 'xmlns:content="http://purl.org/rss/1.0/modules/content/"', 10
                        db '>', 10, '<channel rdf:about="', 0
s_url:                  db "url", 0
s_ch_t_open:            db '">', 10, 9, '<title>', 0
s_name:                 db "name", 0
s_ch_l_open:            db '</title>', 10, 9, '<link>', 0
s_ch_d_open:            db '</link>', 10, 9, '<description>', 0
s_description:          db "description", 0
s_ch_dc_open:           db '</description>', 10, 9, '<dc:date>', 0
s_iso_fmt:              db 'Y-m-d\TH:i:s\Z', 0
s_gmt:                  db "GMT", 0
s_ch_gen_open:          db '</dc:date>', 10, 9, '<admin:generatorAgent rdf:resource="http://wordpress.org/?v=', 0
s_ch_sy:                db '"/>', 10, 9, '<sy:updatePeriod>hourly</sy:updatePeriod>', 10
                        db 9, '<sy:updateFrequency>1</sy:updateFrequency>', 10
                        db 9, '<sy:updateBase>2000-01-01T12:00+00:00</sy:updateBase>', 10
                        db 9, '<items>', 10, 9, 9, '<rdf:Seq>', 10, 9, 9, 0
s_seq_li_open:          db 9, 9, 9, '<rdf:li rdf:resource="', 0
s_seq_li_close:         db '"/>', 10, 9, 9, 0
s_seq_close:            db 9, 9, '</rdf:Seq>', 10, 9, '</items>', 10, '</channel>', 10, 0
s_posts_per_rss:        db "posts_per_rss", 0
s_item_open:            db '<item rdf:about="', 0
s_item_t_open:          db '">', 10, 9, '<title>', 0
s_item_l_open:          db '</title>', 10, 9, '<link>', 0
s_item_dc_open:         db '</link>', 10, 9, ' <dc:date>', 0
s_post_date_gmt:        db "post_date_gmt", 0
s_item_cr_open:         db '</dc:date>', 10, 9, '<dc:creator>', 0
s_item_cr_close:        db '</dc:creator>', 10, 9, 0
s_nl:                   db 10, 0
s_rss_use_excerpt:      db "rss_use_excerpt", 0
s_rss_excerpt_len:      db "rss_excerpt_length", 0
s_desc_open:            db 9, '<description>', 0
s_desc_close:           db '</description>', 10, 0
s_ce_open:              db 9, '<content:encoded><![CDATA[', 0
s_ce_close:             db ']]></content:encoded>', 10, 0
s_item_close:           db 9, 10, '</item>', 10, 0
s_rdf_close:            db '</rdf:RDF>', 0

section .text

; ============================================================================
; source: wp-rdf.php:3
; void wp_rdf_handler(void)
; ============================================================================
global wp_rdf_handler
wp_rdf_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov rax, [g_feed]
    test rax, rax
    jz .boot
    cmp qword [rax + STR_LEN], 0
    jne .after_boot
.boot:
    mov qword [g_blog_id], 1
    lea rdi, [s_rdf]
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
    mov rdi, [g_wp_version]
    test rdi, rdi
    jz .no_v1
    call http_echo
.no_v1:
    lea rdi, [s_rdf_open]
    call http_echo_cstr
    lea rdi, [s_url]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_ch_t_open]
    call http_echo_cstr
    lea rdi, [s_name]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_ch_l_open]
    call http_echo_cstr
    lea rdi, [s_url]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_ch_d_open]
    call http_echo_cstr
    lea rdi, [s_description]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_ch_dc_open]
    call http_echo_cstr

    lea rdi, [s_gmt]
    call str_from_cstr
    mov rdi, rax
    call get_lastpostmodified
    mov rbx, rax
    lea rdi, [s_iso_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call mysql2date
    mov rdi, rax
    call http_echo

    lea rdi, [s_ch_gen_open]
    call http_echo_cstr
    mov rdi, [g_wp_version]
    test rdi, rdi
    jz .no_v2
    call http_echo
.no_v2:
    lea rdi, [s_ch_sy]
    call http_echo_cstr

    ; First loop: <rdf:Seq> items (capped by posts_per_rss when empty($m))
    xor r12d, r12d
    mov rax, [g_posts]
    test rax, rax
    jz .after_seq
    mov r13, [rax + ARR_HEAD]
.seq_loop:
    test r13, r13
    jz .after_seq
    mov rdi, [r13 + ENTRY_VAL]
    test rdi, rdi
    jz .seq_next
    mov rax, [rdi + ZVAL_VAL]
    mov [g_post], rax
    call a6_start_wp

    lea rdi, [s_seq_li_open]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_seq_li_close]
    call http_echo_cstr

    inc r12
    lea rdi, [s_posts_per_rss]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp r12, rax
    jne .seq_next
    mov rax, [g_m]
    test rax, rax
    jz .after_seq
    cmp qword [rax + STR_LEN], 0
    je .after_seq

.seq_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .seq_loop

.after_seq:
    lea rdi, [s_seq_close]
    call http_echo_cstr

    ; Second loop: <item rdf:about="..."> (no break in WP 1.5.2)
    mov rax, [g_posts]
    test rax, rax
    jz .after_items
    mov r13, [rax + ARR_HEAD]
.item_loop:
    test r13, r13
    jz .after_items
    mov rdi, [r13 + ENTRY_VAL]
    test rdi, rdi
    jz .item_next
    mov rax, [rdi + ZVAL_VAL]
    mov [g_post], rax
    call a6_start_wp

    lea rdi, [s_item_open]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_item_t_open]
    call http_echo_cstr
    call the_title_rss
    lea rdi, [s_item_l_open]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_item_dc_open]
    call http_echo_cstr

    mov rdi, [g_post]
    lea rsi, [s_post_date_gmt]
    call a6_arr_get_str
    mov rbx, rax
    lea rdi, [s_iso_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call mysql2date
    mov rdi, rax
    call http_echo

    lea rdi, [s_item_cr_open]
    call http_echo_cstr
    xor edi, edi
    mov rsi, 1
    call the_author
    lea rdi, [s_item_cr_close]
    call http_echo_cstr

    lea rdi, [s_rdf]
    call str_from_cstr
    mov rdi, rax
    call the_category_rss

    lea rdi, [s_rss_use_excerpt]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .item_full

    lea rdi, [s_desc_open]
    call http_echo_cstr
    call the_excerpt_rss
    lea rdi, [s_desc_close]
    call http_echo_cstr
    jmp .item_end

.item_full:
    lea rdi, [s_desc_open]
    call http_echo_cstr
    lea rdi, [s_rss_excerpt_len]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax
    call str_empty
    mov r15, rax
    mov rdi, r15
    xor esi, esi
    mov rdx, r15
    mov rcx, r14
    mov r8, 2
    call the_content_rss
    lea rdi, [s_desc_close]
    call http_echo_cstr

    lea rdi, [s_ce_open]
    call http_echo_cstr
    mov rdi, r15
    xor esi, esi
    mov rdx, r15
    call the_content
    lea rdi, [s_ce_close]
    call http_echo_cstr

.item_end:
    lea rdi, [s_item_close]
    call http_echo_cstr

.item_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .item_loop

.after_items:
    lea rdi, [s_rdf_close]
    call http_echo_cstr

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
