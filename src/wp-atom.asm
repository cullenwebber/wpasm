; ============================================================================
; src/wp-atom.asm — Atom 0.3 Feed Generator
; Ported from reference/wp-patched/wp-atom.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_ATOM
%include "a6_internal.inc"

section .rodata
s_atom:                 db "atom", 0
s_ct_pfx:               db "Content-type: application/atom+xml; charset=", 0
s_blog_charset:         db "blog_charset", 0
s_xml_open:             db '<?xml version="1.0" encoding="', 0
s_feed_open:            db '"?><feed version="0.3"', 10
                        db '  xmlns="http://purl.org/atom/ns#"', 10
                        db '  xmlns:dc="http://purl.org/dc/elements/1.1/"', 10
                        db '  xml:lang="', 0
s_rss_language:         db "rss_language", 0
s_feed_hdr2:            db '"', 10, '  >', 10, 9, '<title>', 0
s_name:                 db "name", 0
s_t_close_l_open:       db '</title>', 10, 9, '<link rel="alternate" type="text/html" href="', 0
s_home:                 db "home", 0
s_l_close_tag:          db '" />', 10, 9, '<tagline>', 0
s_description:          db "description", 0
s_tag_close_mod:        db '</tagline>', 10, 9, '<modified>', 0
s_iso_fmt:              db 'Y-m-d\TH:i:s\Z', 0
s_gmt:                  db "GMT", 0
s_mod_close_copy:       db '</modified>', 10, 9, '<copyright>Copyright ', 0
s_fmt_Y:                db "Y", 0
s_blog:                 db "blog", 0
s_copy_close_gen:       db '</copyright>', 10, 9, '<generator url="http://wordpress.org/" version="', 0
s_version:              db "version", 0
s_gen_close:            db '">WPASM</generator>', 10, 9, 10, 9, 0
s_entry_open:           db 9, '<entry>', 10, 9, '  ', 9, '<author>', 10, 9, 9, 9, '<name>', 0
s_author_close:         db '</name>', 10, 9, 9, '</author>', 10, 9, 9, '<title type="text/html" mode="escaped"><![CDATA[', 0
s_title_close:          db ']]></title>', 10, 9, 9, '<link rel="alternate" type="text/html" href="', 0
s_link_close:           db '" />', 10, 9, 9, '<id>', 0
s_id_close:             db '</id>', 10, 9, 9, '<modified>', 0
s_mod_close:            db '</modified>', 10, 9, 9, '<issued>', 0
s_issued_close:         db '</issued>', 10, 9, 9, 0
s_rdf:                  db "rdf", 0
s_cat_close_sum:        db ' ', 10, 9, 9, '<summary type="text/plain" mode="escaped"><![CDATA[', 0
s_sum_close:            db ']]></summary>', 10, 0
s_rss_use_excerpt:      db "rss_use_excerpt", 0
s_content_open:         db 9, 9, '<content type="', 0
s_html_type:            db "html_type", 0
s_content_mid:          db '" mode="escaped" xml:base="', 0
s_content_cdata:        db '"><![CDATA[', 0
s_content_close:        db ']]></content>', 10, 0
s_entry_close:          db 9, '</entry>', 10, 9, 0
s_posts_per_rss:        db "posts_per_rss", 0
s_feed_close:           db '</feed>', 10, 0

section .text

; ============================================================================
; source: wp-atom.php:3
; void wp_atom_handler(void)
; ============================================================================
global wp_atom_handler
wp_atom_handler:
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
    lea rdi, [s_atom]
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
    lea rdi, [s_feed_open]
    call http_echo_cstr
    lea rdi, [s_rss_language]
    call a6_get_option_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_feed_hdr2]
    call http_echo_cstr

    lea rdi, [s_name]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_t_close_l_open]
    call http_echo_cstr
    lea rdi, [s_home]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_l_close_tag]
    call http_echo_cstr
    lea rdi, [s_description]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_tag_close_mod]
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

    lea rdi, [s_mod_close_copy]
    call http_echo_cstr
    lea rdi, [s_blog]
    call str_from_cstr
    mov rdi, rax
    call get_lastpostdate
    mov rbx, rax
    lea rdi, [s_fmt_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call mysql2date
    mov rdi, rax
    call http_echo

    lea rdi, [s_copy_close_gen]
    call http_echo_cstr
    lea rdi, [s_version]
    call a6_bloginfo_rss_cstr
    lea rdi, [s_gen_close]
    call http_echo_cstr

    xor r12d, r12d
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

    lea rdi, [s_entry_open]
    call http_echo_cstr
    xor edi, edi
    mov rsi, 1
    call the_author
    lea rdi, [s_author_close]
    call http_echo_cstr
    call the_title_rss
    lea rdi, [s_title_close]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_link_close]
    call http_echo_cstr
    xor edi, edi
    call the_guid
    lea rdi, [s_id_close]
    call http_echo_cstr

    lea rdi, [s_iso_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    call a6_get_post_time
    mov r14, rax
    mov rdi, r14
    call http_echo
    lea rdi, [s_mod_close]
    call http_echo_cstr
    mov rdi, r14
    call http_echo
    lea rdi, [s_issued_close]
    call http_echo_cstr

    lea rdi, [s_rdf]
    call str_from_cstr
    mov rdi, rax
    call the_category_rss

    lea rdi, [s_cat_close_sum]
    call http_echo_cstr
    call the_excerpt_rss
    lea rdi, [s_sum_close]
    call http_echo_cstr

    ; if ( !get_settings('rss_use_excerpt') )
    lea rdi, [s_rss_use_excerpt]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .do_enc

    lea rdi, [s_content_open]
    call http_echo_cstr
    lea rdi, [s_html_type]
    call a6_bloginfo_cstr
    lea rdi, [s_content_mid]
    call http_echo_cstr
    xor edi, edi
    call permalink_single_rss
    lea rdi, [s_content_cdata]
    call http_echo_cstr
    call str_empty
    mov r15, rax
    mov rdi, r15
    xor esi, esi
    mov rdx, r15
    call the_content
    lea rdi, [s_content_close]
    call http_echo_cstr

.do_enc:
    call rss_enclosure
    lea rdi, [s_entry_close]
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
    lea rdi, [s_feed_close]
    call http_echo_cstr

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
