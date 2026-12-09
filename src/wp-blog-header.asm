; ============================================================================
; src/wp-blog-header.asm — WPASM 1.5.2 (PATCHED) Blog Header & FCGI Router
; Port of reference/wp-patched/wp-blog-header.php (PATCHED: no eval())
;   + wp_dispatch_request top-level FastCGI router
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_BLOG_HEADER
%include "wp_api.inc"
extern wpasm_sec_check_front_request

section .rodata
; Server / query keys
k_error:            db "error", 0
k_PATH_INFO:        db "PATH_INFO", 0
k_ORIG_PATH_INFO:   db "ORIG_PATH_INFO", 0
k_REQUEST_URI:      db "REQUEST_URI", 0
k_QUERY_STRING:     db "QUERY_STRING", 0
k_SCRIPT_NAME:      db "SCRIPT_NAME", 0
k_PHP_SELF:         db "PHP_SELF", 0
k_HTTP_INM:         db "HTTP_IF_NONE_MATCH", 0
k_HTTP_IMS:         db "HTTP_IF_MODIFIED_SINCE", 0
k_home:             db "home", 0
k_path:             db "path", 0
k_html_type:        db "html_type", 0
k_blog_charset:     db "blog_charset", 0
k_pingback_url:     db "pingback_url", 0
k_gzipcompression:  db "gzipcompression", 0

; Standard $wpvarstoreset names (wp-blog-header.php:93)
qv_m:               db "m", 0
qv_p:               db "p", 0
qv_posts:           db "posts", 0
qv_w:               db "w", 0
qv_cat:             db "cat", 0
qv_withcomments:    db "withcomments", 0
qv_withoutcomments: db "withoutcomments", 0
qv_s:               db "s", 0
qv_search:          db "search", 0
qv_exact:           db "exact", 0
qv_sentence:        db "sentence", 0
qv_debug:           db "debug", 0
qv_calendar:        db "calendar", 0
qv_page:            db "page", 0
qv_paged:           db "paged", 0
qv_more:            db "more", 0
qv_tb:              db "tb", 0
qv_pb:              db "pb", 0
qv_author:          db "author", 0
qv_order:           db "order", 0
qv_orderby:         db "orderby", 0
qv_year:            db "year", 0
qv_monthnum:        db "monthnum", 0
qv_day:             db "day", 0
qv_hour:            db "hour", 0
qv_minute:          db "minute", 0
qv_second:          db "second", 0
qv_name:            db "name", 0
qv_category_name:   db "category_name", 0
qv_feed:            db "feed", 0
qv_author_name:     db "author_name", 0
qv_static:          db "static", 0
qv_pagename:        db "pagename", 0
qv_page_id:         db "page_id", 0
qv_error:           db "error", 0
qv_comments_popup:  db "comments_popup", 0
qv_preview:         db "preview", 0

; Additional $more_wpvars (wp-blog-header.php:165)
qv_posts_per_page:  db "posts_per_page", 0
qv_posts_per_arch:  db "posts_per_archive_page", 0
qv_what_to_show:    db "what_to_show", 0
qv_showposts:       db "showposts", 0
qv_nopaging:        db "nopaging", 0

; Table of standard query vars (exact match to wp-blog-header.php:93)
align 8
wpvar_table:
    dq qv_m, qv_p, qv_posts, qv_w, qv_cat, qv_withcomments
    dq qv_s, qv_search, qv_exact, qv_sentence, qv_debug, qv_calendar
    dq qv_page, qv_paged, qv_more, qv_tb, qv_pb, qv_author, qv_order
    dq qv_orderby, qv_year, qv_monthnum, qv_day, qv_hour, qv_minute
    dq qv_second, qv_name, qv_category_name, qv_feed, qv_author_name
    dq qv_static, qv_pagename, qv_page_id, qv_error, qv_comments_popup
    dq 0

align 8
more_wpvar_table:
    dq qv_posts_per_page, qv_posts_per_arch, qv_what_to_show
    dq qv_showposts, qv_nopaging, 0

; Literals & headers
s_404:              db "404", 0
s_slash:            db "/", 0
s_dot_php:          db ".php", 0
s_qmark:            db "?", 0
s_bang_caret:       db "!^", 0
s_bang:             db "!", 0
re_strip_to_q:      db "!^.+\?!", 0
re_unmatched_m:     db "/\$matches\[[0-9]+\]/", 0
s_matches_pre:      db "$matches[", 0
s_rbrack:           db "]", 0
s_hdr_404:          db "Status: 404 Not Found", 0
s_hdr_304:          db "Status: 304 Not Modified", 0
s_hdr_xping:        db "X-Pingback: ", 0
s_hdr_ctype1:       db "Content-type: ", 0
s_hdr_ctype2:       db "; charset=", 0
s_hdr_lastmod:      db "Last-Modified: ", 0
s_hdr_etag:         db "ETag: ", 0
s_rfc_date_fmt:     db "D, d M Y H:i:s", 0
s_sp_GMT:           db " GMT", 0
s_GMT:              db "GMT", 0
s_mysql:            db "mysql", 0
s_crlf2:            db 13, 10, 13, 10, 0
s_post_php:         db "post.php", 0
s_edit_php:         db "edit.php", 0

; SQL for get_lastcommentmodified('GMT') (comment-functions.php:372)
sql_last_cmt1:      db "SELECT comment_date_gmt FROM ", 0
sql_last_cmt2:      db " WHERE comment_date_gmt <= '", 0
sql_last_cmt3:      db "' ORDER BY comment_date_gmt DESC LIMIT 1", 0

; Hooks
h_query_vars:       db "query_vars", 0
h_query_string:     db "query_string", 0
h_template_redir:   db "template_redirect", 0
h_shutdown:         db "shutdown", 0

; Routes for wp_dispatch_request
rt_root:            db "/", 0
rt_index:           db "/index.php", 0
rt_login:           db "/wp-login.php", 0
rt_register:        db "/wp-register.php", 0
rt_comments_post:   db "/wp-comments-post.php", 0
rt_trackback:       db "/wp-trackback.php", 0
rt_pass:            db "/wp-pass.php", 0
rt_feed:            db "/wp-feed.php", 0
rt_rss:             db "/wp-rss.php", 0
rt_rss2:            db "/wp-rss2.php", 0
rt_commentsrss2:    db "/wp-commentsrss2.php", 0
rt_atom:            db "/wp-atom.php", 0
rt_rdf:             db "/wp-rdf.php", 0
rt_links_opml:      db "/wp-links-opml.php", 0
rt_xmlrpc:          db "/xmlrpc.php", 0
rt_mail:            db "/wp-mail.php", 0
rt_install:         db "/wp-admin/install.php", 0
rt_upgrade:         db "/wp-admin/upgrade.php", 0
rt_setup_config:    db "/wp-admin/setup-config.php", 0
rt_wp_admin_pfx:    db "/wp-admin/", 0
rt_wp_admin_exact:  db "/wp-admin", 0
rt_blog_header:     db "/wp-blog-header.php", 0
rt_wp_php:          db "/wp.php", 0
rt_wp_config_samp:  db "/wp-config-sample.php", 0
rt_wp_config:       db "/wp-config.php", 0
rt_wp_settings:     db "/wp-settings.php", 0
rt_wp_db:           db "/wp-includes/wp-db.php", 0
rt_wp_includes_pfx: db "/wp-includes/", 0
rt_wp_plugins_pfx:  db "/wp-content/plugins/", 0
rt_wp_themes_pfx:   db "/wp-content/themes/", 0

; Direct theme PHP files with non-empty literal prefix before fatal undefined-function exit
rt_th_classic_footer:   db "/wp-content/themes/classic/footer.php", 0
rt_th_classic_header:   db "/wp-content/themes/classic/header.php", 0
rt_th_classic_sidebar:  db "/wp-content/themes/classic/sidebar.php", 0
rt_th_classic_comments: db "/wp-content/themes/classic/comments.php", 0
rt_th_default_archives: db "/wp-content/themes/default/archives.php", 0
rt_th_default_footer:   db "/wp-content/themes/default/footer.php", 0
rt_th_default_header:   db "/wp-content/themes/default/header.php", 0
rt_th_default_links:    db "/wp-content/themes/default/links.php", 0
rt_th_default_searchfm: db "/wp-content/themes/default/searchform.php", 0
rt_th_default_sidebar:  db "/wp-content/themes/default/sidebar.php", 0
rt_th_default_comments: db "/wp-content/themes/default/comments.php", 0

; Direct DB bail response strings (wp-config-sample.php & wp-includes/wp-db.php)
s_hdr_ct_utf8_lc:   db "Content-Type: text/html; charset=utf-8", 0
s_db_localhost:     db "localhost", 0
s_db_host_lit:      db "DB_HOST", 0

body_db_err_pre:
    db 9, "<!DOCTYPE html PUBLIC ", 34, "-//W3C//DTD XHTML 1.0 Transitional//EN", 34, " "
    db 34, "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd", 34, ">", 10, 9, "<htm"
    db "l xmlns=", 34, "http://www.w3.org/1999/xhtml", 34, ">", 10, 9, "<head>", 10, 9, 9, "<title>WPASM"
    db " &rsaquo; Error</title>", 10, 9, 9, "<meta http-equiv=", 34, "Content-Type", 34, " cont"
    db "ent=", 34, "text/html; charset=utf-8", 34, " />", 10, 9, 9, "<style media=", 34, "screen", 34, " type=", 34
    db "text/css", 34, ">", 10, 9, 9, "<!--", 10, 9, 9, "html {", 10, 9, 9, 9, "background: #eee;", 10, 9, 9, "}", 10, 9, 9, "body {", 10, 9, 9, 9
    db "background: #fff;", 10, 9, 9, 9, "color: #000;", 10, 9, 9, 9, "font-family: Georgia, ", 34, "Time"
    db "s New Roman", 34, ", Times, serif;", 10, 9, 9, 9, "margin-left: 25%;", 10, 9, 9, 9, "margin-right"
    db ": 25%;", 10, 9, 9, 9, "padding: .2em 2em;", 10, 9, 9, "}", 10, 9, 9, 10, 9, 9, "h1 {", 10, 9, 9, 9, "color: #006;", 10, 9, 9, 9, "fo"
    db "nt-size: 18px;", 10, 9, 9, 9, "font-weight: lighter;", 10, 9, 9, "}", 10, 9, 9, 10, 9, 9, "h2 {", 10, 9, 9, 9, "font-si"
    db "ze: 16px;", 10, 9, 9, "}", 10, 9, 9, 10, 9, 9, "p, li, dt {", 10, 9, 9, 9, "line-height: 140%;", 10, 9, 9, 9, "padding-"
    db "bottom: 2px;", 10, 9, 9, "}", 10, 9, 10, 9, 9, "ul, ol {", 10, 9, 9, 9, "padding: 5px 5px 5px 20px;", 10, 9, 9, "}", 10
    db 9, 9, "#logo {", 10, 9, 9, 9, "margin-bottom: 2em;", 10, 9, 9, "}", 10, 9, 9, "-->", 10, 9, 9, "</style>", 10, 9, "</head>", 10, 9
    db "<body>", 10, 9, "<h1 id=", 34, "logo", 34, "><img alt=", 34, "WPASM", 34, " src=", 34, "http://static.wo"
    db "rdpress.org/logo.png", 34, " /></h1>", 10, "<h1>Error establishing a database "
    db "connection</h1>", 10, "<p>This either means that the username and passw"
    db "ord information in your <code>wp-config.php</code> file is incor"
    db "rect or we can't contact the database server at <code>"
body_db_err_pre_len equ $ - body_db_err_pre

body_db_err_post:
    db "</code>. This could mean your host's database server is down.</p"
    db ">", 10, "<ul>", 10, 9, "<li>Are you sure you have the correct username and passw"
    db "ord?</li>", 10, 9, "<li>Are you sure that you have typed the correct host"
    db "name?</li>", 10, 9, "<li>Are you sure that the database server is running"
    db "?</li>", 10, "</ul>", 10, "<p>If you're unsure what these terms mean you shoul"
    db "d probably contact your host. If you still need help you can alw"
    db "ays visit the <a href='http://wordpress.org/support/'>WPASM "
    db "Support Forums</a>.</p>", 10, "</body></html>"
body_db_err_post_len equ $ - body_db_err_post

body_th_classic_footer:
    db "<!-- begin footer -->", 10, "</div>", 10, 10
body_th_classic_footer_len equ $ - body_th_classic_footer

body_th_classic_header:
    db "<!DOCTYPE html PUBLIC ", 34, "-//W3C//DTD XHTML 1.0 Transitional//EN", 34, " ", 34
    db "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd", 34, ">", 10, "<html "
    db "xmlns=", 34, "http://www.w3.org/1999/xhtml", 34, ">", 10, 10, "<head profile=", 34, "http://gmp"
    db "g.org/xfn/11", 34, ">", 10, 9, "<meta http-equiv=", 34, "Content-Type", 34, " content=", 34
body_th_classic_header_len equ $ - body_th_classic_header

body_th_classic_sidebar:
    db 10, "<!-- begin sidebar -->", 10, "<div id=", 34, "menu", 34, ">", 10, 10, "<ul>", 10, 9
body_th_classic_sidebar_len equ $ - body_th_classic_sidebar

body_th_classic_comments:
    db 10, "<h2 id=", 34, "comments", 34, ">"
body_th_classic_comments_len equ $ - body_th_classic_comments

body_th_default_archives:
    db 10
body_th_default_archives_len equ $ - body_th_default_archives

body_th_default_footer:
    db 10, "<hr />", 10, "<div id=", 34, "footer", 34, ">", 10, 9, "<p>", 10, 9, 9
body_th_default_footer_len equ $ - body_th_default_footer

body_th_default_header:
    db "<!DOCTYPE html PUBLIC ", 34, "-//W3C//DTD XHTML 1.0 Transitional//EN", 34, " ", 34
    db "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd", 34, ">", 10, "<html "
    db "xmlns=", 34, "http://www.w3.org/1999/xhtml", 34, ">", 10, 10, "<head profile=", 34, "http://gmp"
    db "g.org/xfn/11", 34, ">", 10, "<meta http-equiv=", 34, "Content-Type", 34, " content=", 34
body_th_default_header_len equ $ - body_th_default_header

body_th_default_links:
    db 10
body_th_default_links_len equ $ - body_th_default_links

body_th_default_searchform:
    db "<form method=", 34, "get", 34, " id=", 34, "searchform", 34, " action=", 34
body_th_default_searchform_len equ $ - body_th_default_searchform

body_th_default_sidebar:
    db 9, "<div id=", 34, "sidebar", 34, ">", 10, 9, 9, "<ul>", 10, 9, 9, 9, 10, 9, 9, 9, "<li>", 10, 9, 9, 9, 9, 9, 9, 9, "</li>", 10, 10, 9, 9, 9, "<!-- Aut"
    db "hor information is disabled per default. Uncomment and fill in y"
    db "our details if you want to use it.", 10, 9, 9, 9, "<li><h2>Author</h2>", 10, 9, 9, 9, "<p>"
    db "A little something about you, the author. Nothing lengthy, just "
    db "an overview.</p>", 10, 9, 9, 9, "</li>", 10, 9, 9, 9, "-->", 10, 10, 9, 9, 9, "<li>", 10, 9, 9, 9
body_th_default_sidebar_len equ $ - body_th_default_sidebar

body_th_default_comments:
    db "Please do not load this page directly. Thanks!"
body_th_default_comments_len equ $ - body_th_default_comments

align 8
direct_static_table:
    dq rt_th_classic_footer,   body_th_classic_footer,   body_th_classic_footer_len
    dq rt_th_classic_header,   body_th_classic_header,   body_th_classic_header_len
    dq rt_th_classic_sidebar,  body_th_classic_sidebar,  body_th_classic_sidebar_len
    dq rt_th_classic_comments, body_th_classic_comments, body_th_classic_comments_len
    dq rt_th_default_archives, body_th_default_archives, body_th_default_archives_len
    dq rt_th_default_footer,   body_th_default_footer,   body_th_default_footer_len
    dq rt_th_default_header,   body_th_default_header,   body_th_default_header_len
    dq rt_th_default_links,    body_th_default_links,    body_th_default_links_len
    dq rt_th_default_searchfm, body_th_default_searchform, body_th_default_searchform_len
    dq rt_th_default_sidebar,  body_th_default_sidebar,  body_th_default_sidebar_len
    dq rt_th_default_comments, body_th_default_comments, body_th_default_comments_len
    dq 0

; Literals for /wp.php (reference/wp-patched/wp.php)
s_bi_name:          db "name", 0
s_bi_rss2_url:      db "rss2_url", 0
s_wp_date_fmt:      db "d.m.y", 0
s_wp_h2_open:       db "<h2>", 0
s_wp_h2_close:      db "</h2>", 0
s_wp_lp_before:     db "<br />Pages: ", 0
s_wp_lp_after:      db "<br />", 0
s_wp_lp_num:        db "number", 0
s_wp_comma:         db ",", 0
s_wp_c0:            db "comments ?", 0
s_wp_c1:            db "1 comment", 0
s_wp_cm:            db "% comments", 0
s_wp_nop_msg:       db "Sorry, no posts matched your criteria.", 0
s_wp_nl:            db 10, 0
s_wp_head1:         db '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN"', 10
                    db '"http://www.w3.org/TR/xhtml/DTD/xhtml-transitional.dtd">', 10
                    db '<html xmlns="http://www.w3.org/1999/xhtml">', 10
                    db '<head>', 10, 9, '<title>', 0
s_wp_head2:         db '</title>', 10, 9, '<meta http-equiv="Content-Type" content="', 0
s_wp_head3:         db '; charset=', 0
s_wp_head4:         db '" />', 10, 9, '<meta name="generator" content="WPASM " /> <!-- leave this for stats -->', 10
                    db 9, '<link rel="alternate" type="text/xml" title="RSS" href="', 0
s_wp_head5:         db '" />', 10, 9, '<link rel="pingback" href="', 0
s_wp_head6:         db '" />', 10, '</head>', 10, '<body>', 10, '<h1 id="header"><a href="', 0
s_wp_head7:         db '" title="', 0
s_wp_head8:         db '">', 0
s_wp_head9:         db '</a></h1>', 10, 10, '<!-- // loop start -->', 10, 0
s_wp_p1:            db '<h3 id="post-', 0
s_wp_p2:            db '"><a href="', 0
s_wp_p3:            db '" rel="bookmark" title="Permanent Link: ', 0
s_wp_p4:            db '</a></h3>', 10, 10, 0
s_wp_p5:            db 10, '<p><em>Posted by <strong>', 0
s_wp_p6:            db '</strong> @ <a href="', 0
s_wp_p7:            db '</a></em></p>', 10, '<p>Filed under: ', 0
s_wp_p8:            db '</p>', 10, 10, 0
s_wp_p9:            db 10, 10, "<!-- // this is just the end of the motor - don't touch that line either :) -->", 10, 0
s_wp_nop1:          db '<p>', 0
s_wp_nop2:          db '</p>', 10, 0
s_wp_foot:          db 10, '<div align="right"><cite>Powered by <a href="http://wordpress.org"><strong>Wordpress</strong></a></cite><br />', 10
                    db '<br />', 10, '<a href="wp-login.php">login</a><br />', 10
                    db '<a href="wp-register.php">register</a>', 10, '</div>', 10, 10, 10
                    db '</body>', 10, '</html>', 0

section .text

; ============================================================================
; Internal Helpers
; ============================================================================

; _bh_arr_get_str(PhpArray *arr, const char *key) -> Str* (or NULL if missing)
_bh_arr_get_str:
    push rbx
    test rdi, rdi
    jz .null
    call arr_get_cstr
    test rax, rax
    jz .null
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .null
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret
.null:
    xor eax, eax
    pop rbx
    ret

; _bh_arr_get_nonempty_zv(PhpArray *arr, Str *key) -> ZVal* (or NULL if missing/empty)
; Preserves raw ZVal* (including Z_ARRAY) so wp-blog-header matches PHP 4.4 rawurlencode(array)==NULL
_bh_arr_get_nonempty_zv:
    push rbx
    test rdi, rdi
    jz .null
    call arr_get_str
    test rax, rax
    jz .null
    mov rbx, rax
    mov rdi, rbx
    call zval_to_bool
    test eax, eax
    jz .null
    mov rax, rbx
    pop rbx
    ret
.null:
    xor eax, eax
    pop rbx
    ret

; _bh_str_eq_cstr(Str *s, const char *cstr) -> 1 or 0
_bh_str_eq_cstr:
    push rbx
    mov rbx, rdi
    test rbx, rbx
    jz .no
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

; _bh_get_lastcommentmodified_gmt(void) -> Str*
; source: wp-includes/comment-functions.php:372
_bh_get_lastcommentmodified_gmt:
    push rbx
    sub rsp, BUF_SIZE + 8
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1                  ; gmt = 1
    call current_time
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 192
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_last_cmt1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_last_cmt2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_last_cmt3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .done
    call str_empty
.done:
    add rsp, BUF_SIZE + 8
    pop rbx
    ret

; _bh_export_qv_globals(PhpArray *qv)
; Extracts updated query vars into global variables (wp-blog-header.php:185)
_bh_export_qv_globals:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jz .done

    mov rdi, rbx
    lea rsi, [qv_m]
    call _bh_arr_get_str
    test rax, rax
    jz .e_p
    mov [g_m], rax
.e_p:
    mov rdi, rbx
    lea rsi, [qv_p]
    call _bh_arr_get_str
    test rax, rax
    jz .e_cat
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [g_p], rax
.e_cat:
    mov rdi, rbx
    lea rsi, [qv_cat]
    call _bh_arr_get_str
    test rax, rax
    jz .e_s
    mov [g_cat], rax
.e_s:
    mov rdi, rbx
    lea rsi, [qv_s]
    call _bh_arr_get_str
    test rax, rax
    jz .e_paged
    mov [g_s], rax
.e_paged:
    mov rdi, rbx
    lea rsi, [qv_paged]
    call _bh_arr_get_str
    test rax, rax
    jz .e_feed
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [g_paged], rax
.e_feed:
    mov rdi, rbx
    lea rsi, [qv_feed]
    call _bh_arr_get_str
    test rax, rax
    jz .e_error
    mov [g_feed], rax
.e_error:
    mov rdi, rbx
    lea rsi, [qv_error]
    call _bh_arr_get_str
    test rax, rax
    jz .e_tb
    mov [g_error], rax
.e_tb:
    mov rdi, rbx
    lea rsi, [qv_tb]
    call arr_get_cstr
    test rax, rax
    jz .e_pb
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .e_pb
    mov rdi, rax
    call zval_to_bool
    mov [g_tb], rax
.e_pb:
    mov rdi, rbx
    lea rsi, [qv_pb]
    call arr_get_cstr
    test rax, rax
    jz .e_wc
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .e_wc
    mov rdi, rax
    call zval_to_bool
    mov [g_pb], rax
.e_wc:
    ; PHP 4.4 parity: wp-blog-header.php:126 checks truthiness `if ($withcomments)`,
    ; while wp-feed.php:15 checks `($withcomments == 1)`.
    ; Store 0 if falsy, intval if non-zero int/numeric string, or 2 if truthy non-numeric/array.
    mov rdi, rbx
    lea rsi, [qv_withcomments]
    call arr_get_cstr
    test rax, rax
    jz .e_page
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .e_page
    mov r12, rax
    mov rdi, r12
    call zval_to_bool
    test eax, eax
    jz .wc_store
    cmp qword [r12 + ZVAL_TYPE], Z_ARRAY
    je .wc_truthy_non1
    mov rdi, r12
    call zval_to_int
    test rax, rax
    jnz .wc_store
.wc_truthy_non1:
    mov eax, 2
.wc_store:
    mov [g_withcomments], rax
.e_page:
    mov rdi, rbx
    lea rsi, [qv_page]
    call _bh_arr_get_str
    test rax, rax
    jz .e_more
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [g_page], rax
.e_more:
    mov rdi, rbx
    lea rsi, [qv_more]
    call arr_get_cstr
    test rax, rax
    jz .e_ppp
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .e_ppp
    mov rdi, rax
    call zval_to_bool
    mov [g_more], rax
.e_ppp:
    mov rdi, rbx
    lea rsi, [qv_posts_per_page]
    call _bh_arr_get_str
    test rax, rax
    jz .e_wts
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [g_posts_per_page], rax
.e_wts:
    mov rdi, rbx
    lea rsi, [qv_what_to_show]
    call _bh_arr_get_str
    test rax, rax
    jz .done
    mov [g_what_to_show], rax

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; void wp_blog_header(void)
; Full port of reference/wp-patched/wp-blog-header.php (PATCHED: no eval())
; source: wp-blog-header.php:3
; ============================================================================
global wp_blog_header
wp_blog_header:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Frame layout (256 bytes; 5 pushes(40)+256=296, +8=304, 16-aligned!)
    ;   [rsp + 0]   : PhpArray* query_vars (from rewrite match)
    ;   [rsp + 8]   : int64_t rewrite_used
    ;   [rsp + 16]  : PhpArray* resolved_vars (var_name -> Str*)
    ;   [rsp + 24]  : PhpArray* wpvarstoreset
    ;   [rsp + 32]  : Str* pathinfo
    ;   [rsp + 40]  : Str* req_uri
    ;   [rsp + 48]  : Str* request
    ;   [rsp + 56]  : Str* request_match
    ;   [rsp + 64]  : Str* wp_last_modified
    ;   [rsp + 72]  : Str* wp_etag
    ;   [rsp + 80]  : Str* client_etag
    ;   [rsp + 88]  : Str* client_last_mod
    ;   [rsp + 96]  : int64_t client_mod_ts
    ;   [rsp + 104] : int64_t wp_mod_ts
    ;   [rsp + 112] : saved g_wp_use_themes
    ;   [rsp + 120] : saved g_doing_rss
    ;   [rsp + 128] : saved g_feed
    ;   [rsp + 136] : saved g_withcomments
    ;   [rsp + 144] : saved g_tb
    ;   [rsp + 152] : saved g_pb
    ;   [rsp + 160] : StrBuf buf (32 bytes: 160..191)
    ;   [rsp + 192] : Str* tmp0
    ;   [rsp + 200] : Str* tmp1
    ;   [rsp + 208] : PhpArray* matches
    ;   [rsp + 216] : PhpArray* repl_map
    ;   [rsp + 224] : Str* slash_str
    sub rsp, 256

    ; Re-entrancy guard: if query already executed in this request, skip (wp-blog-header.php:3)
    cmp qword [g_wp_query + WPQ_QUERY], 0
    jne .done

    ; Boot wp-settings if not already booted in this request (wp-blog-header.php:12)
    cmp qword [g_wpdb + WPDB_POSTS], 0
    jne .already_booted

    ; Preserve pre-header caller globals (e.g. WP_USE_THEMES, $doing_rss, $feed, $withcomments)
    mov rax, [g_wp_use_themes]
    mov [rsp + 112], rax
    mov rax, [g_doing_rss]
    mov [rsp + 120], rax
    mov rax, [g_feed]
    mov [rsp + 128], rax
    mov rax, [g_withcomments]
    mov [rsp + 136], rax
    mov rax, [g_tb]
    mov [rsp + 144], rax
    mov rax, [g_pb]
    mov [rsp + 152], rax

    call wp_settings_boot

    mov rax, [rsp + 112]
    mov [g_wp_use_themes], rax
    mov rax, [rsp + 120]
    mov [g_doing_rss], rax
    mov rax, [rsp + 128]
    mov [g_feed], rax
    mov rax, [rsp + 136]
    mov [g_withcomments], rax
    mov rax, [rsp + 144]
    mov [g_tb], rax
    mov rax, [rsp + 152]
    mov [g_pb], rax

.already_booted:
    call wpasm_sec_check_front_request
    test eax, eax
    jnz .done

    call arr_new
    mov [rsp + 0], rax          ; query_vars
    mov qword [rsp + 8], 0      ; rewrite_used = 0

    lea rdi, [s_slash]
    call str_from_cstr
    mov [rsp + 224], rax        ; "/"

    ; --- Process PATH_INFO and 404 rewrite matching (wp-blog-header.php:17-91) ---
    mov rdi, [g_GET]
    lea rsi, [k_error]
    call _bh_arr_get_str
    mov rdi, rax
    lea rsi, [s_404]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_rewrite

    ; Else check PATH_INFO: !empty && != '/' && strpos('.php') === false
    mov rdi, [g_SERVER]
    lea rsi, [k_PATH_INFO]
    call _bh_arr_get_str
    test rax, rax
    jz .after_rewrite
    cmp qword [rax + STR_LEN], 0
    je .after_rewrite
    mov rbx, rax                ; PATH_INFO
    mov rdi, rbx
    mov rsi, [rsp + 224]        ; "/"
    call str_eq
    test eax, eax
    jnz .after_rewrite
    lea rdi, [s_dot_php]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jns .after_rewrite          ; contains ".php" -> skip rewrite

.do_rewrite:
    ; $error = '404'; $rewrite = $wp_rewrite->wp_rewrite_rules();
    lea rdi, [s_404]
    call str_from_cstr
    mov [g_error], rax
    mov qword [rsp + 8], 1      ; rewrite_used = 1

    call wp_rewrite_rules
    mov r12, rax                ; rewrite PhpArray*
    test r12, r12
    jz .after_rewrite
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .after_rewrite

    ; $pathinfo = $_SERVER['PATH_INFO'] (stripslashed? in PHP it's from $_SERVER which was magic-quoted)
    mov rdi, [g_SERVER]
    lea rsi, [k_PATH_INFO]
    call _bh_arr_get_str
    test rax, rax
    jnz .rw_have_pi
    call str_empty
.rw_have_pi:
    mov [rsp + 32], rax         ; pathinfo

    mov rdi, [g_SERVER]
    lea rsi, [k_REQUEST_URI]
    call _bh_arr_get_str
    test rax, rax
    jnz .rw_have_ru
    call str_empty
.rw_have_ru:
    mov [rsp + 40], rax         ; req_uri

    ; $home_path = parse_url(get_settings('home'))['path']
    lea rdi, [k_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call parse_url
    mov rdi, rax
    lea rsi, [k_path]
    call _bh_arr_get_str
    mov r13, rax                ; home_path or NULL

    ; $req_uri = str_replace($pathinfo, '', $req_uri)
    mov rax, [rsp + 32]
    cmp qword [rax + STR_LEN], 0
    je .rw_strip_hp
    call str_empty
    mov rdi, [rsp + 32]
    mov rsi, rax
    mov rdx, [rsp + 40]
    call str_replace
    mov [rsp + 40], rax
.rw_strip_hp:
    test r13, r13
    jz .rw_trim
    cmp qword [r13 + STR_LEN], 0
    je .rw_trim
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, [rsp + 40]
    call str_replace
    mov [rsp + 40], rax
.rw_trim:
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 224]
    call str_trim
    mov [rsp + 40], rax         ; req_uri
    mov rdi, [rsp + 32]
    mov rsi, [rsp + 224]
    call str_trim
    mov [rsp + 32], rax         ; pathinfo

    ; $request = (!empty($pathinfo)) ? $pathinfo : $req_uri
    cmp qword [rax + STR_LEN], 0
    jnz .rw_use_pi
    mov rax, [rsp + 40]
.rw_use_pi:
    mov [rsp + 48], rax         ; request
    mov [rsp + 56], rax         ; request_match

    ; Iterate rewrite rules (wp-blog-header.php:54-89)
    mov r13, [r12 + ARR_HEAD]
.rw_loop:
    test r13, r13
    jz .after_rewrite

    cmp qword [r13 + ENTRY_KEY_IS_INT], 0
    jne .rw_ik
    mov r14, [r13 + ENTRY_KEY_STR]  ; match pattern
    jmp .rw_got_k
.rw_ik:
    mov rdi, [r13 + ENTRY_KEY_INT]
    call str_from_i64
    mov r14, rax
.rw_got_k:
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; target query

    ; if (!empty($req_uri) && strpos($match, $req_uri) === 0)
    ;   $request_match = $req_uri . '/' . $request;
    mov rax, [rsp + 40]
    cmp qword [rax + STR_LEN], 0
    je .rw_try_match
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jnz .rw_try_match

    lea rdi, [rsp + 160]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 160]
    mov rsi, [rsp + 40]
    call buf_append_str
    lea rdi, [rsp + 160]
    mov esi, '/'
    call buf_append_byte
    lea rdi, [rsp + 160]
    mov rsi, [rsp + 48]
    call buf_append_str
    lea rdi, [rsp + 160]
    call buf_to_str
    mov [rsp + 56], rax

.rw_try_match:
    ; Build "!^$match!"
    lea rdi, [rsp + 160]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_bang_caret]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp + 160]
    mov esi, '!'
    call buf_append_byte
    lea rdi, [rsp + 160]
    call buf_to_str
    mov [rsp + 192], rax

    call arr_new
    mov [rsp + 208], rax        ; matches
    mov rdi, [rsp + 192]
    mov rsi, [rsp + 56]         ; request_match
    mov rdx, rax
    call regex_match_pat
    test eax, eax
    jz .rw_next

    ; Matched! Strip everything up to '?' (wp-blog-header.php:64)
    lea rdi, [re_strip_to_q]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    call str_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov r15, rax                ; stripped query

    ; PATCHED (Patch 06): safe single-pass $matches[N] replacement via str_tr_array (NO eval()!)
    call arr_new
    mov [rsp + 216], rax        ; repl map
    mov rbx, [rsp + 208]        ; matches
    mov rbx, [rbx + ARR_HEAD]
.rw_repl_loop:
    test rbx, rbx
    jz .rw_do_tr
    lea rdi, [rsp + 160]
    mov rsi, 32
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_matches_pre]
    call buf_append_cstr
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    jne .rw_m_int
    lea rdi, [rsp + 160]
    mov rsi, [rbx + ENTRY_KEY_STR]
    call buf_append_str
    jmp .rw_m_close
.rw_m_int:
    lea rdi, [rsp + 160]
    mov rsi, [rbx + ENTRY_KEY_INT]
    call buf_append_i64
.rw_m_close:
    lea rdi, [rsp + 160]
    mov esi, ']'
    call buf_append_byte
    lea rdi, [rsp + 160]
    call buf_to_str
    mov rdi, [rsp + 216]
    mov rsi, rax
    mov rdx, [rbx + ENTRY_VAL]
    call arr_set_str
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .rw_repl_loop

.rw_do_tr:
    mov rdi, r15
    mov rsi, [rsp + 216]
    call str_tr_array
    mov r15, rax

    ; Blank out any unmatched $matches[N] references
    lea rdi, [re_unmatched_m]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    call str_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov r15, rax

    ; parse_str($query, $query_vars)
    mov rdi, r15
    mov rsi, [rsp + 0]
    mov rdx, 1                  ; magic_quotes_gpc = On
    call http_parse_str

    ; Clear $_GET['error'] and $error (wp-blog-header.php:79-85)
    mov rdi, [g_GET]
    test rdi, rdi
    jz .rw_clr_err
    lea rdi, [k_error]
    call str_from_cstr
    mov rdi, [g_GET]
    mov rsi, rax
    call arr_unset_str
.rw_clr_err:
    mov qword [g_error], 0
    jmp .after_rewrite

.rw_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .rw_loop

.after_rewrite:
    ; --- Build $wpvarstoreset & apply 'query_vars' filter (wp-blog-header.php:93-95) ---
    call arr_new
    mov r12, rax
    lea rbx, [wpvar_table]
.vtab_loop:
    mov rdi, [rbx]
    test rdi, rdi
    jz .vtab_done
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    add rbx, 8
    jmp .vtab_loop
.vtab_done:
    lea rdi, [h_query_vars]
    call str_from_cstr
    mov r13, rax
    mov rdi, r12
    call zval_array
    mov rdi, r13
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    test rax, rax
    jz .keep_vtab
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .keep_vtab
    mov r12, [rax + ZVAL_VAL]
.keep_vtab:
    mov [rsp + 24], r12         ; wpvarstoreset

    ; Resolve each var from pre-set global, $_POST, $_GET, $query_vars (wp-blog-header.php:97-112)
    call arr_new
    mov [rsp + 16], rax         ; resolved_vars

    mov r13, [r12 + ARR_HEAD]
.res_loop:
    test r13, r13
    jz .res_done
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov r14, rax                ; var name Str*

    ; Check pre-set globals that PHP scripts set before requiring wp-blog-header.php
    ; (g_feed, g_withcomments, g_error, g_tb, g_pb)
    mov rdi, r14
    lea rsi, [qv_feed]
    call _bh_str_eq_cstr
    test eax, eax
    jz .chk_pre_wc
    mov rax, [g_feed]
    test rax, rax
    jz .res_from_input
    cmp qword [rax + STR_LEN], 0
    jne .res_store_val
    jmp .res_from_input

.chk_pre_wc:
    mov rdi, r14
    lea rsi, [qv_withcomments]
    call _bh_str_eq_cstr
    test eax, eax
    jz .chk_pre_err
    mov rax, [g_withcomments]
    test rax, rax
    jz .res_from_input
    mov rdi, rax
    call str_from_i64
    jmp .res_store_val

.chk_pre_err:
    mov rdi, r14
    lea rsi, [qv_error]
    call _bh_str_eq_cstr
    test eax, eax
    jz .chk_pre_tb
    mov rax, [g_error]
    test rax, rax
    jz .res_from_input
    cmp qword [rax + STR_LEN], 0
    jne .res_store_val
    jmp .res_from_input

.chk_pre_tb:
    mov rdi, r14
    lea rsi, [qv_tb]
    call _bh_str_eq_cstr
    test eax, eax
    jz .chk_pre_pb
    mov rax, [g_tb]
    test rax, rax
    jz .res_from_input
    mov rdi, rax
    call str_from_i64
    jmp .res_store_val

.chk_pre_pb:
    mov rdi, r14
    lea rsi, [qv_pb]
    call _bh_str_eq_cstr
    test eax, eax
    jz .res_from_input
    mov rax, [g_pb]
    test rax, rax
    jz .res_from_input
    mov rdi, rax
    call str_from_i64
    jmp .res_store_val

.res_from_input:
    ; Precedence: $_POST -> $_GET -> $query_vars -> '' (preserve raw ZVal* incl. Z_ARRAY)
    mov rdi, [g_POST]
    mov rsi, r14
    call _bh_arr_get_nonempty_zv
    test rax, rax
    jnz .res_store_zv

    mov rdi, [g_GET]
    mov rsi, r14
    call _bh_arr_get_nonempty_zv
    test rax, rax
    jnz .res_store_zv

    mov rdi, [rsp + 0]          ; query_vars
    mov rsi, r14
    call _bh_arr_get_nonempty_zv
    test rax, rax
    jnz .res_store_zv

    call str_empty

.res_store_val:
    mov rdi, rax
    call zval_str
.res_store_zv:
    mov rdi, [rsp + 16]
    mov rsi, r14
    mov rdx, rax
    call arr_set_str

    mov r13, [r13 + ENTRY_NEXT]
    jmp .res_loop

.res_done:
    ; Export resolved vars into globals before sending headers
    mov rdi, [rsp + 16]
    call _bh_export_qv_globals

    ; --- Sending HTTP Headers (wp-blog-header.php:116-161) ---
    mov rdi, [g_error]
    lea rsi, [s_404]
    call _bh_str_eq_cstr
    test eax, eax
    jz .hdr_not_404

    ; 404 header
    lea rdi, [s_hdr_404]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    mov edx, 404
    call http_header
    jmp .build_qs

.hdr_not_404:
    mov rax, [g_feed]
    test rax, rax
    jz .hdr_html
    cmp qword [rax + STR_LEN], 0
    je .hdr_html

    ; Feed headers + Last-Modified / ETag / Conditional GET 304 (wp-blog-header.php:125-160)
    cmp qword [g_withcomments], 0
    je .feed_post_mod
    call _bh_get_lastcommentmodified_gmt
    mov r12, rax
    jmp .feed_fmt_dt
.feed_post_mod:
    lea rdi, [s_GMT]
    call str_from_cstr
    mov rdi, rax
    call get_lastpostmodified
    mov r12, rax
.feed_fmt_dt:
    lea rdi, [s_rfc_date_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx                ; translate = 0
    call mysql2date
    mov r12, rax
    lea rdi, [s_sp_GMT]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov [rsp + 64], rax         ; $wp_last_modified

    ; $wp_etag = '"' . md5($wp_last_modified) . '"'
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov r12, rax
    lea rdi, [rsp + 160]
    mov rsi, 48
    call buf_init
    lea rdi, [rsp + 160]
    mov esi, '"'
    call buf_append_byte
    lea rdi, [rsp + 160]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp + 160]
    mov esi, '"'
    call buf_append_byte
    lea rdi, [rsp + 160]
    call buf_to_str
    mov [rsp + 72], rax         ; $wp_etag

    ; Last-Modified header
    lea rdi, [rsp + 160]
    mov rsi, 96
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_hdr_lastmod]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, [rsp + 64]
    call buf_append_str
    lea rdi, [rsp + 160]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; ETag header
    lea rdi, [rsp + 160]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_hdr_etag]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, [rsp + 72]
    call buf_append_str
    lea rdi, [rsp + 160]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; X-Pingback header
    lea rdi, [k_pingback_url]
    call str_from_cstr
    mov rdi, rax
    call get_bloginfo
    mov r12, rax
    lea rdi, [rsp + 160]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_hdr_xping]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp + 160]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; Conditional GET: HTTP_IF_NONE_MATCH & HTTP_IF_MODIFIED_SINCE
    ; PHP 4.4 parity: with magic_quotes_gpc=On, PHP magic-quotes $_SERVER['HTTP_IF_NONE_MATCH']
    ; at SAPI init and wp-settings.php:162 runs add_magic_quotes($_SERVER) a second time,
    ; so wp-blog-header.php:136's single stripslashes() leaves addslashes(raw_etag).
    ; Since wp-settings.asm already applied add_magic_quotes($_SERVER) once, keep it as-is.
    mov qword [rsp + 80], 0     ; client_etag = NULL
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_INM]
    call _bh_arr_get_str
    test rax, rax
    jz .chk_ims
    mov [rsp + 80], rax

.chk_ims:
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_IMS]
    call _bh_arr_get_str
    test rax, rax
    jnz .trim_ims
    call str_empty
.trim_ims:
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 88], rax         ; client_last_modified

    mov qword [rsp + 96], 0     ; client_modified_timestamp = 0
    cmp qword [rax + STR_LEN], 0
    je .calc_wp_ts
    call rt_time
    mov rdi, [rsp + 88]
    mov rsi, rax
    call rt_strtotime
    mov [rsp + 96], rax

.calc_wp_ts:
    call rt_time
    mov rdi, [rsp + 64]
    mov rsi, rax
    call rt_strtotime
    mov [rsp + 104], rax        ; wp_modified_timestamp

    ; Evaluate conditional GET condition (wp-blog-header.php:146-148)
    mov r12, [rsp + 88]         ; client_last_modified
    mov r13, [rsp + 80]         ; client_etag
    xor r14d, r14d              ; has_ims
    cmp qword [r12 + STR_LEN], 0
    setnz r14b
    xor r15d, r15d              ; has_etag
    test r13, r13
    jz .eval_cond
    cmp qword [r13 + STR_LEN], 0
    setnz r15b

.eval_cond:
    mov eax, r14d
    or eax, r15d
    jz .build_qs                ; neither header provided

    ; time_ok = (has_ims && client_ts >= wp_ts)
    xor ebx, ebx
    test r14d, r14d
    jz .chk_etag_eq
    mov rax, [rsp + 96]
    cmp rax, [rsp + 104]
    setge bl

.chk_etag_eq:
    ; etag_ok = (has_etag && client_etag == wp_etag)
    xor ecx, ecx
    test r15d, r15d
    jz .combine_cond
    mov rdi, r13
    mov rsi, [rsp + 72]
    call str_eq
    mov ecx, eax

.combine_cond:
    test r14d, r14d
    jz .cond_or
    test r15d, r15d
    jz .cond_or
    ; Both present: AND
    and ebx, ecx
    jmp .cond_check
.cond_or:
    or ebx, ecx
.cond_check:
    test ebx, ebx
    jz .build_qs

    ; Send 304 Not Modified and exit (wp-blog-header.php:150-152)
    lea rdi, [s_hdr_304]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    mov edx, 304
    call http_header
    lea rdi, [s_crlf2]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.hdr_html:
    ; Regular HTML headers (wp-blog-header.php:122-123)
    lea rdi, [k_pingback_url]
    call str_from_cstr
    mov rdi, rax
    call get_bloginfo
    mov r12, rax
    lea rdi, [rsp + 160]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_hdr_xping]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp + 160]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [k_html_type]
    call str_from_cstr
    mov rdi, rax
    call get_option
    mov r12, rax
    lea rdi, [k_blog_charset]
    call str_from_cstr
    mov rdi, rax
    call get_option
    mov r13, rax
    lea rdi, [rsp + 160]
    mov rsi, 96
    call buf_init
    lea rdi, [rsp + 160]
    lea rsi, [s_hdr_ctype1]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp + 160]
    lea rsi, [s_hdr_ctype2]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 160]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

.build_qs:
    ; --- Construct $query_string (wp-blog-header.php:168-176) ---
    lea rdi, [rsp + 160]
    mov rsi, 256
    call buf_init

    ; Append all non-empty entries from wpvarstoreset
    mov r12, [rsp + 24]         ; wpvarstoreset
    mov r13, [r12 + ARR_HEAD]
.qs_loop:
    test r13, r13
    jz .qs_more_vars
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov r14, rax                ; var name
    mov rdi, [rsp + 16]         ; resolved_vars
    mov rsi, r14
    call arr_get_str
    test rax, rax
    jz .qs_next
    ; PHP 4.4 parity (wp-blog-header.php:170-172):
    ; If $$wpvar is a non-empty array, ($$wpvar != '') is TRUE, and rawurlencode($$wpvar)
    ; emits a warning and returns NULL (empty string ""), so $query_string gets "wpvar=".
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .qs_scalar
    mov rdi, [rax + ZVAL_VAL]
    test rdi, rdi
    jz .qs_next
    cmp qword [rdi + ARR_COUNT], 0
    je .qs_next
    call str_empty
    mov r15, rax                ; encoded val = ""
    jmp .qs_append_kv
.qs_scalar:
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .qs_next
    mov rdi, rax
    call rawurlencode
    mov r15, rax                ; encoded val
.qs_append_kv:
    cmp qword [rsp + 160 + BUF_LEN], 0
    je .qs_no_amp
    lea rdi, [rsp + 160]
    mov esi, '&'
    call buf_append_byte
.qs_no_amp:
    lea rdi, [rsp + 160]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp + 160]
    mov esi, '='
    call buf_append_byte
    lea rdi, [rsp + 160]
    mov rsi, r15
    call buf_append_str
.qs_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .qs_loop

.qs_more_vars:
    ; Also include $more_wpvars if set in g_posts_per_page / g_what_to_show
    ; (Matches wp-blog-header.php:165-174)
    cmp qword [g_posts_per_page], 0
    je .qs_chk_wts
    cmp qword [rsp + 160 + BUF_LEN], 0
    je .qs_ppp_noamp
    lea rdi, [rsp + 160]
    mov esi, '&'
    call buf_append_byte
.qs_ppp_noamp:
    lea rdi, [rsp + 160]
    lea rsi, [qv_posts_per_page]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov esi, '='
    call buf_append_byte
    lea rdi, [rsp + 160]
    mov rsi, [g_posts_per_page]
    call buf_append_i64
.qs_chk_wts:
    mov rax, [g_what_to_show]
    test rax, rax
    jz .qs_finish
    cmp qword [rax + STR_LEN], 0
    je .qs_finish
    cmp qword [rsp + 160 + BUF_LEN], 0
    je .qs_wts_noamp
    lea rdi, [rsp + 160]
    mov esi, '&'
    call buf_append_byte
.qs_wts_noamp:
    lea rdi, [rsp + 160]
    lea rsi, [qv_what_to_show]
    call buf_append_cstr
    lea rdi, [rsp + 160]
    mov esi, '='
    call buf_append_byte
    mov rdi, [g_what_to_show]
    call rawurlencode
    lea rdi, [rsp + 160]
    mov rsi, rax
    call buf_append_str

.qs_finish:
    lea rdi, [rsp + 160]
    call buf_to_str
    mov r12, rax

    ; $query_string = apply_filters('query_string', $query_string)
    lea rdi, [h_query_string]
    call str_from_cstr
    mov r13, rax
    mov rdi, r12
    call zval_str
    mov rdi, r13
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov [g_query_string], rax
    mov r12, rax

    ; --- Cache & Auth & Main Query (wp-blog-header.php:178-190) ---
    call update_category_cache
    call get_currentuserinfo

    mov rdi, r12
    call query_posts
    mov [g_posts], rax
    mov rax, [g_wp_query + WPQ_POST]
    mov [g_post], rax

    ; Extract updated query vars back into globals
    mov rdi, [g_wp_query + WPQ_QUERY_VARS]
    call _bh_export_qv_globals

    ; if (is_single() || is_page()) { $more = 1; $single = 1; }
    cmp qword [g_wp_query + WPQ_IS_SINGLE], 0
    jne .set_single_more
    cmp qword [g_wp_query + WPQ_IS_PAGE], 0
    je .chk_404_empty
.set_single_more:
    mov qword [g_more], 1
    mov qword [g_single], 1

.chk_404_empty:
    ; --- 404 detection for permalink requests returning 0 posts (wp-blog-header.php:195-203) ---
    mov rdi, [g_posts]
    call arr_count
    test rax, rax
    jnz .chk_gzip
    cmp qword [g_wp_query + WPQ_IS_404], 0
    jne .chk_gzip
    cmp qword [g_wp_query + WPQ_IS_SEARCH], 0
    jne .chk_gzip

    cmp qword [rsp + 8], 0      ; isset($rewrite)
    jne .mark_404

    ; Check (!empty($_SERVER['QUERY_STRING']) && strpos($_SERVER['REQUEST_URI'], '?') === false)
    mov rdi, [g_SERVER]
    lea rsi, [k_QUERY_STRING]
    call _bh_arr_get_str
    test rax, rax
    jz .chk_gzip
    cmp qword [rax + STR_LEN], 0
    je .chk_gzip

    mov rdi, [g_SERVER]
    lea rsi, [k_REQUEST_URI]
    call _bh_arr_get_str
    test rax, rax
    jz .mark_404
    mov rbx, rax
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jns .chk_gzip

.mark_404:
    mov qword [g_wp_query + WPQ_IS_404], 1
    lea rdi, [s_hdr_404]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    mov edx, 404
    call http_header

.chk_gzip:
    ; --- gzip_compression (wp-blog-header.php:205-208) ---
    mov rdi, [g_pagenow]
    lea rsi, [s_post_php]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .dispatch_template
    mov rdi, [g_pagenow]
    lea rsi, [s_edit_php]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .dispatch_template
    lea rdi, [k_gzipcompression]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .dispatch_template
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .dispatch_template
    call gzip_compression

.dispatch_template:
    ; --- Template / Feed / Trackback Redirection (wp-blog-header.php:211-265) ---
    cmp qword [g_wp_use_themes], 0
    je .no_themes

    lea rdi, [h_template_redir]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

    cmp qword [g_wp_query + WPQ_IS_FEED], 0
    je .chk_tb_theme
    cmp qword [g_doing_rss], 0
    jne .chk_tb_theme
    call wp_feed_handler
    xor edi, edi
    call wp_die_abort

.chk_tb_theme:
    cmp qword [g_wp_query + WPQ_IS_TRACKBACK], 0
    je .do_tpl_loader
    call wp_trackback_handler
    xor edi, edi
    call wp_die_abort

.do_tpl_loader:
    call wp_template_loader
    xor edi, edi
    call wp_die_abort

.no_themes:
    cmp qword [g_wp_query + WPQ_IS_FEED], 0
    je .chk_tb_notheme
    cmp qword [g_doing_rss], 0
    jne .chk_tb_notheme
    call wp_feed_handler
    xor edi, edi
    call wp_die_abort

.chk_tb_notheme:
    cmp qword [g_wp_query + WPQ_IS_TRACKBACK], 0
    je .done
    call wp_trackback_handler
    xor edi, edi
    call wp_die_abort

.done:
    add rsp, 256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; _wp_php_handler(void)
; Port of reference/wp-patched/wp.php (simple standalone template example)
; ============================================================================
_wp_php_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov qword [g_wp_use_themes], 0
    call wp_blog_header

    lea rdi, [s_wp_head1]
    call http_echo_cstr

    lea rdi, [s_bi_name]
    call str_from_cstr
    mov rdi, rax
    call bloginfo

    xor edi, edi
    mov esi, 1
    call wp_title

    lea rdi, [s_wp_head2]
    call http_echo_cstr

    lea rdi, [k_html_type]
    call str_from_cstr
    mov rdi, rax
    call bloginfo

    lea rdi, [s_wp_head3]
    call http_echo_cstr

    lea rdi, [k_blog_charset]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call http_echo

    lea rdi, [s_wp_head4]
    call http_echo_cstr

    lea rdi, [s_bi_rss2_url]
    call str_from_cstr
    mov rdi, rax
    call bloginfo

    lea rdi, [s_wp_head5]
    call http_echo_cstr

    lea rdi, [k_pingback_url]
    call str_from_cstr
    mov rdi, rax
    call bloginfo

    lea rdi, [s_wp_head6]
    call http_echo_cstr

    lea rdi, [k_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call http_echo

    lea rdi, [s_wp_head7]
    call http_echo_cstr

    lea rdi, [s_bi_name]
    call str_from_cstr
    mov rdi, rax
    call bloginfo

    lea rdi, [s_wp_head8]
    call http_echo_cstr

    lea rdi, [s_bi_name]
    call str_from_cstr
    mov rdi, rax
    call bloginfo

    lea rdi, [s_wp_head9]
    call http_echo_cstr

    call have_posts
    test rax, rax
    jz .no_posts

.post_loop:
    call have_posts
    test rax, rax
    jz .after_loop
    call the_post

    ; the_date('d.m.y', '<h2>', '</h2>', 1)
    lea rdi, [s_wp_date_fmt]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_wp_h2_open]
    call str_from_cstr
    mov r13, rax
    lea rdi, [s_wp_h2_close]
    call str_from_cstr
    mov rdi, r12
    mov rsi, r13
    mov rdx, rax
    mov ecx, 1
    call the_date

    lea rdi, [s_wp_p1]
    call http_echo_cstr
    call the_ID
    lea rdi, [s_wp_p2]
    call http_echo_cstr
    call the_permalink
    lea rdi, [s_wp_p3]
    call http_echo_cstr
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [s_wp_head8]
    call http_echo_cstr
    xor edi, edi
    xor esi, esi
    mov edx, 1
    call the_title
    lea rdi, [s_wp_p4]
    call http_echo_cstr

    xor edi, edi
    xor esi, esi
    xor edx, edx
    call the_content

    lea rdi, [s_wp_nl]
    call http_echo_cstr

    ; link_pages('<br />Pages: ', '<br />', 'number')
    lea rdi, [s_wp_lp_before]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_wp_lp_after]
    call str_from_cstr
    mov r13, rax
    lea rdi, [s_wp_lp_num]
    call str_from_cstr
    mov rdi, r12
    mov rsi, r13
    mov rdx, rax
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    call link_pages

    lea rdi, [s_wp_p5]
    call http_echo_cstr
    xor edi, edi
    mov esi, 1
    call the_author
    lea rdi, [s_wp_p6]
    call http_echo_cstr
    call the_permalink
    lea rdi, [s_wp_head8]
    call http_echo_cstr
    xor edi, edi
    call the_time
    lea rdi, [s_wp_p7]
    call http_echo_cstr

    lea rdi, [s_wp_comma]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call the_category
    lea rdi, [s_wp_p8]
    call http_echo_cstr

    ; comments_popup_link('comments ?', '1 comment', '% comments')
    lea rdi, [s_wp_c0]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_wp_c1]
    call str_from_cstr
    mov r13, rax
    lea rdi, [s_wp_cm]
    call str_from_cstr
    mov rdi, r12
    mov rsi, r13
    mov rdx, rax
    xor ecx, ecx
    xor r8d, r8d
    call comments_popup_link

    lea rdi, [s_wp_nl]
    call http_echo_cstr

    xor edi, edi
    call comments_template

    lea rdi, [s_wp_p9]
    call http_echo_cstr
    jmp .post_loop

.no_posts:
    lea rdi, [s_wp_nop1]
    call http_echo_cstr
    lea rdi, [s_wp_nop_msg]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call _e
    lea rdi, [s_wp_nop2]
    call http_echo_cstr

.after_loop:
    lea rdi, [s_wp_foot]
    call http_echo_cstr

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; void wp_dispatch_request(void)
; Top-level FastCGI router called by src/main.asm on every HTTP request.
; Inspects $_SERVER['SCRIPT_NAME'] and invokes the matching WP endpoint handler.
; source: wp-blog-header.php:1
; ============================================================================
global wp_dispatch_request
wp_dispatch_request:
    push rbx
    push r12
    push r13

    ; Reset all per-request WP globals (preserves persistent WPDB_CONN socket)
    call wp_state_reset

    ; PHP 4.4 CGI cgi.fix_pathinfo=1 parity:
    ; Behind nginx fastcgi_split_path_info + try_files $fastcgi_script_name =404,
    ; PHP 4.4 moves PATH_INFO -> ORIG_PATH_INFO, clears PATH_INFO to '', and sets
    ; PHP_SELF = SCRIPT_NAME.
    mov r12, [g_SERVER]
    test r12, r12
    jz .after_fix_pi

    mov rdi, r12
    lea rsi, [k_PATH_INFO]
    call _bh_arr_get_str
    test rax, rax
    jz .fix_php_self
    cmp qword [rax + STR_LEN], 0
    je .fix_php_self
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_ORIG_PATH_INFO]
    mov rdx, rax
    call arr_set_cstr
    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_PATH_INFO]
    mov rdx, rax
    call arr_set_cstr

.fix_php_self:
    mov rdi, r12
    lea rsi, [k_SCRIPT_NAME]
    call _bh_arr_get_str
    test rax, rax
    jz .after_fix_pi
    cmp qword [rax + STR_LEN], 0
    je .after_fix_pi
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_PHP_SELF]
    mov rdx, rax
    call arr_set_cstr

.after_fix_pi:
    ; Fetch $_SERVER['SCRIPT_NAME'] (fallback to PHP_SELF or "/")
    mov rdi, [g_SERVER]
    lea rsi, [k_SCRIPT_NAME]
    call _bh_arr_get_str
    test rax, rax
    jnz .have_sn
    mov rdi, [g_SERVER]
    lea rsi, [k_PHP_SELF]
    call _bh_arr_get_str
    test rax, rax
    jnz .have_sn
    lea rdi, [rt_root]
    call str_from_cstr
.have_sn:
    mov rbx, rax                ; script_name Str*

    ; Strip any trailing ?query if present
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    js .match_route
    mov rdi, rbx
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov rbx, rax

.match_route:
    ; Exact route checks
    mov rdi, rbx
    lea rsi, [rt_index]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_index

    mov rdi, rbx
    lea rsi, [rt_root]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_index

    cmp qword [rbx + STR_LEN], 0
    je .do_index

    mov rdi, rbx
    lea rsi, [rt_blog_header]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_blog_header

    mov rdi, rbx
    lea rsi, [rt_wp_php]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_wp_php

    mov rdi, rbx
    lea rsi, [rt_login]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_login

    mov rdi, rbx
    lea rsi, [rt_register]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_register

    mov rdi, rbx
    lea rsi, [rt_comments_post]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_comments_post

    mov rdi, rbx
    lea rsi, [rt_trackback]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_trackback

    mov rdi, rbx
    lea rsi, [rt_pass]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_pass

    mov rdi, rbx
    lea rsi, [rt_feed]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_feed

    mov rdi, rbx
    lea rsi, [rt_rss]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_rss

    mov rdi, rbx
    lea rsi, [rt_rss2]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_rss2

    mov rdi, rbx
    lea rsi, [rt_commentsrss2]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_commentsrss2

    mov rdi, rbx
    lea rsi, [rt_atom]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_atom

    mov rdi, rbx
    lea rsi, [rt_rdf]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_rdf

    mov rdi, rbx
    lea rsi, [rt_links_opml]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_links_opml

    mov rdi, rbx
    lea rsi, [rt_xmlrpc]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_xmlrpc

    mov rdi, rbx
    lea rsi, [rt_mail]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_mail

    mov rdi, rbx
    lea rsi, [rt_install]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_install

    mov rdi, rbx
    lea rsi, [rt_upgrade]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_upgrade

    mov rdi, rbx
    lea rsi, [rt_setup_config]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_setup_config

    ; Check /wp-admin/* or /wp-admin
    lea rdi, [rt_wp_admin_pfx]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jz .do_admin

    mov rdi, rbx
    lea rsi, [rt_wp_admin_exact]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_admin

    ; Direct DB-bail PHP files (/wp-config-sample.php, /wp-includes/wp-db.php)
    mov rdi, rbx
    lea rsi, [rt_wp_config_samp]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_wp_config_sample

    mov rdi, rbx
    lea rsi, [rt_wp_db]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_wp_db

    ; Direct theme PHP files with non-empty literal prefix
    lea r13, [direct_static_table]
.ds_loop:
    mov rsi, [r13]
    test rsi, rsi
    jz .chk_direct_empty
    mov rdi, rbx
    call _bh_str_eq_cstr
    test eax, eax
    jnz .do_direct_static
    add r13, 24
    jmp .ds_loop

.chk_direct_empty:
    ; Direct silent/empty PHP files (200 OK, Content-Type: text/html, empty body)
    mov rdi, rbx
    lea rsi, [rt_wp_config]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .ret_clean

    mov rdi, rbx
    lea rsi, [rt_wp_settings]
    call _bh_str_eq_cstr
    test eax, eax
    jnz .ret_clean

    lea rdi, [rt_wp_includes_pfx]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jz .ret_clean

    lea rdi, [rt_wp_plugins_pfx]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jz .ret_clean

    lea rdi, [rt_wp_themes_pfx]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jz .ret_clean

    ; Default fallback -> wp_index_handler (pretty permalinks / root index)
.do_index:
    call wp_index_handler
    jmp .shutdown
.do_blog_header:
    mov qword [g_wp_use_themes], 0
    call wp_blog_header
    jmp .shutdown
.do_wp_php:
    call _wp_php_handler
    jmp .shutdown
.do_wp_config_sample:
    lea r12, [s_db_localhost]
    jmp .emit_db_err
.do_wp_db:
    lea r12, [s_db_host_lit]
.emit_db_err:
    lea rdi, [s_hdr_ct_utf8_lc]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header
    lea rdi, [body_db_err_pre]
    mov rsi, body_db_err_pre_len
    call http_write
    mov rdi, r12
    call http_echo_cstr
    lea rdi, [body_db_err_post]
    mov rsi, body_db_err_post_len
    call http_write
    jmp .ret_clean
.do_direct_static:
    mov rdi, [r13 + 8]
    mov rsi, [r13 + 16]
    call http_write
    jmp .ret_clean
.do_login:
    call wp_login_handler
    jmp .shutdown
.do_register:
    call wp_register_handler
    jmp .shutdown
.do_comments_post:
    call wp_settings_boot
    call wp_comments_post_handler
    jmp .shutdown
.do_trackback:
    call wp_settings_boot
    call wp_trackback_handler
    jmp .shutdown
.do_pass:
    call wp_settings_boot
    call wp_pass_handler
    jmp .shutdown
.do_feed:
    call wp_feed_handler
    jmp .shutdown
.do_rss:
    call wp_rss_handler
    jmp .shutdown
.do_rss2:
    call wp_rss2_handler
    jmp .shutdown
.do_commentsrss2:
    call wp_commentsrss2_handler
    jmp .shutdown
.do_atom:
    call wp_atom_handler
    jmp .shutdown
.do_rdf:
    call wp_rdf_handler
    jmp .shutdown
.do_links_opml:
    call wp_links_opml_handler
    jmp .shutdown
.do_xmlrpc:
    call wp_xmlrpc_handler
    jmp .shutdown
.do_mail:
    call wp_mail_handler
    jmp .shutdown
.do_install:
    call wp_install_handler
    jmp .shutdown
.do_upgrade:
    call wp_upgrade_handler
    jmp .shutdown
.do_setup_config:
    call wp_setup_config_handler
    jmp .shutdown
.do_admin:
    call wp_settings_boot
    mov rdi, rbx
    call wp_admin_dispatch

.shutdown:
    lea rdi, [h_shutdown]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

.ret_clean:
    pop r13
    pop r12
    pop rbx
    ret
