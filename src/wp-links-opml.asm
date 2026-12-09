; ============================================================================
; src/wp-links-opml.asm — OPML Blogroll Feed
; Ported from reference/wp-patched/wp-links-opml.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_LINKS_OPML
%include "a6_internal.inc"

section .rodata
s_ct_pfx:               db "Content-type: text/xml; charset=", 0
s_link_cat:             db "link_cat", 0
s_all:                  db "all", 0
s_zero:                 db "0", 0
s_sql_cat_pfx:          db "AND ", 0
s_sql_cat_mid:          db ".link_category = ", 0
s_sql_catname1:         db "SELECT ", 0
s_sql_catname2:         db ".cat_name FROM ", 0
s_sql_catname3:         db " WHERE ", 0
s_sql_catname4:         db ".cat_id = ", 0
s_colon_cat:            db ": category ", 0
s_xml_hdr:              db '<?xml version="1.0"?>', 10, '<!-- generator="wordpress/', 0
s_opml_open:            db '" -->', 10, '<opml version="1.0">', 10
                        db '    <head>', 10, '        <title>Links for ', 0
s_name:                 db "name", 0
s_head_mid:             db '</title>', 10, '        <dateCreated>', 0
s_opml_dt_fmt:          db "D, d M Y H:i:s", 0
s_head_close:           db ' GMT</dateCreated>', 10, '    </head>', 10, '    <body>', 10, 0
s_sql_links1:           db "SELECT ", 0
s_sql_links2:           db ".link_url, link_rss, ", 0
s_sql_links3:           db ".link_name, ", 0
s_sql_links4:           db ".link_category, ", 0
s_sql_links5:           db ".cat_name, link_updated ", 10, "FROM ", 0
s_sql_links6:           db " ", 10, " JOIN ", 0
s_sql_links7:           db " on ", 0
s_sql_links8:           db ".link_category = ", 0
s_sql_links9:           db ".cat_id", 10, " ", 0
s_sql_links10:          db 10, " ORDER BY ", 0
s_sql_links11:          db ".cat_name, ", 0
s_sql_links12:          db ".link_name ", 10, 0

k_link_category:        db "link_category", 0
k_cat_name:             db "cat_name", 0
k_link_name:            db "link_name", 0
k_link_rss:             db "link_rss", 0
k_link_url:             db "link_url", 0
k_link_updated:         db "link_updated", 0
s_zero_date:            db "0000-00-00 00:00:00", 0

s_outline_close:        db '        </outline>', 10, 0
s_outline_cat_open:     db '        <outline type="category" title="', 0
s_outline_cat_close:    db '">', 10, 0
s_outline_link1:        db '            <outline title="', 0
s_outline_link2:        db '" type="link" xmlUrl="', 0
s_outline_link3:        db '" htmlUrl="', 0
s_outline_link4:        db '" updated="', 0
s_outline_link5:        db '" />', 10, 0
s_opml_close:           db '        </outline>', 10, '    </body>', 10, '</opml>', 0

section .text

; ============================================================================
; source: wp-links-opml.php:2
; void wp_links_opml_handler(void)
; ============================================================================
global wp_links_opml_handler
wp_links_opml_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    mov qword [g_doing_rss], 1
    call wp_blog_header

    lea rdi, [s_ct_pfx]
    call a6_send_xml_header

    ; Defaults: $sql_cat = '', $cat_name = ''
    call str_empty
    mov r12, rax                ; $sql_cat
    mov r13, rax                ; $cat_name

    mov rdi, [g_GET]
    lea rsi, [s_link_cat]
    call a6_arr_get_str
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .cat_done
    lea rdi, [s_all]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .cat_done
    lea rdi, [s_zero]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .cat_done

    ; $link_cat = intval(addslashes_gpc(urldecode($link_cat)));
    mov rdi, rbx
    call urldecode
    mov rdi, rax
    call addslashes_gpc
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax                ; int link_cat
    test r14, r14
    jz .cat_done

    ; $sql_cat = "AND $wpdb->links.link_category = $link_cat"
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cat_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cat_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov r12, rax

    ; $cat_name = $wpdb->get_var("SELECT $wpdb->linkcategories.cat_name FROM $wpdb->linkcategories WHERE $wpdb->linkcategories.cat_id = $link_cat")
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_catname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_catname2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_catname3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_catname4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .cat_done
    cmp qword [rax + STR_LEN], 0
    je .cat_done
    mov rbx, rax
    lea rdi, [s_colon_cat]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov r13, rax

.cat_done:
    lea rdi, [s_xml_hdr]
    call http_echo_cstr
    mov rdi, [g_wp_version]
    test rdi, rdi
    jz .no_ver
    call http_echo
.no_ver:
    lea rdi, [s_opml_open]
    call http_echo_cstr
    lea rdi, [s_name]
    call a6_get_bloginfo_cstr
    mov rdi, rax
    call http_echo
    mov rdi, r13
    call http_echo
    lea rdi, [s_head_mid]
    call http_echo_cstr

    call rt_time
    mov rbx, rax
    lea rdi, [s_opml_dt_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    call http_echo
    lea rdi, [s_head_close]
    call http_echo_cstr

    ; Build links SQL
    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_links1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links5]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links6]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links7]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links8]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links9]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links10]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links11]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_links12]
    call buf_append_cstr

    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .close_opml

    xor r14d, r14d              ; $prev_cat_id = 0
    mov r15, [rax + ARR_HEAD]

.row_loop:
    test r15, r15
    jz .close_opml
    mov rdi, [r15 + ENTRY_VAL]
    test rdi, rdi
    jz .row_next
    mov rbx, [rdi + ZVAL_VAL]   ; result row PhpArray*

    mov rdi, rbx
    lea rsi, [k_link_category]
    call a6_arr_get_int
    cmp rax, r14
    je .emit_link

    ; New category
    push rax
    test r14, r14
    jz .open_cat
    lea rdi, [s_outline_close]
    call http_echo_cstr
.open_cat:
    lea rdi, [s_outline_cat_open]
    call http_echo_cstr
    mov rdi, rbx
    lea rsi, [k_cat_name]
    call a6_arr_get_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [s_outline_cat_close]
    call http_echo_cstr
    pop r14                     ; $prev_cat_id = $result->link_category

.emit_link:
    lea rdi, [s_outline_link1]
    call http_echo_cstr
    mov rdi, rbx
    lea rsi, [k_link_name]
    call a6_arr_get_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call http_echo

    lea rdi, [s_outline_link2]
    call http_echo_cstr
    mov rdi, rbx
    lea rsi, [k_link_rss]
    call a6_arr_get_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call http_echo

    lea rdi, [s_outline_link3]
    call http_echo_cstr
    mov rdi, rbx
    lea rsi, [k_link_url]
    call a6_arr_get_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call http_echo

    lea rdi, [s_outline_link4]
    call http_echo_cstr
    mov rdi, rbx
    lea rsi, [k_link_updated]
    call a6_arr_get_str
    mov r12, rax
    lea rdi, [s_zero_date]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .skip_upd
    mov rdi, r12
    call http_echo
.skip_upd:
    lea rdi, [s_outline_link5]
    call http_echo_cstr

.row_next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .row_loop

.close_opml:
    lea rdi, [s_opml_close]
    call http_echo_cstr

    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
