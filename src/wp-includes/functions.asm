; ============================================================================
; src/wp-includes/functions.asm
; Port of wp-includes/functions.php + functions-compat.php (PATCHED WP 1.5.2)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_FUNCTIONS
%include "wp_api.inc"

global mysql2date
global current_time
global date_i18n
global number_format_i18n
global get_weekstartend
global maybe_unserialize
global is_serialized
global maybe_serialize
global get_alloptions
global get_settings
global get_option
global get_option_zval
global form_option
global update_option
global update_option_str
global add_option
global delete_option
global get_userdata
global update_user_cache
global user_pass_ok
global get_post
global wp_prime_posts
global get_page
global get_posts
global get_post_meta
global add_post_meta
global update_post_meta
global delete_post_meta
global get_post_custom
global update_post_caches
global update_post_category_cache
global update_category_cache
global get_category
global get_catname
global get_the_category
global get_category_parents
global get_category_children
global get_lastpostdate
global get_lastpostmodified
global get_num_queries
global timer_start
global timer_stop
global add_magic_quotes
global addslashes_gpc
global stripslashes_deep
global status_header
global nocache_headers
global gzip_compression
global make_url_footnote
global xmlrpc_getposttitle
global xmlrpc_getpostcategory
global xmlrpc_removepostdata
global wp_validate_remote_url
global wp_remote_fopen
global wp_get_http_headers
global do_enclose
global do_trackbacks
global trackback
global generic_ping
global weblog_ping
global get_theme_root
global get_theme_root_uri
global get_template
global get_stylesheet
global get_template_directory
global get_stylesheet_directory
global get_template_directory_uri
global get_stylesheet_directory_uri
global get_stylesheet_uri
global get_themes
global get_theme
global get_current_theme
global get_query_template
global get_404_template
global get_archive_template
global get_author_template
global get_category_template
global get_date_template
global get_home_template
global get_page_template
global get_paged_template
global get_search_template
global get_single_template
global get_comments_popup_template
global is_single
global is_page
global is_archive
global is_date
global is_year
global is_month
global is_day
global is_time
global is_author
global is_category
global is_search
global is_feed
global is_trackback
global is_home
global is_404
global is_comments_popup
global is_admin
global is_paged
global is_blog_installed
global url_to_postid
global get_query_var
global wp_parse_str
global get_gmt_from_date
global get_date_from_gmt
global iso8601_timezone_to_offset
global iso8601_to_datetime
global popuplinks
global sanitize_email
global wp_iso_descrambler
global is_email
global get_profile
global get_usernumposts
global get_page_uri
global htmlentities2
global add_query_arg

section .rodata

; Common strings & SQL fragments
s_empty:            db 0
s_space:            db " ", 0
s_slash:            db "/", 0
s_comma:            db ",", 0
s_dot:              db ".", 0
s_nl:               db 10, 0
s_crlf:             db 13, 10, 0
s_crlf2:            db 13, 10, 13, 10, 0
s_colon:            db ":", 0
s_qmark:            db "?", 0
s_amp:              db "&", 0
s_eq:               db "=", 0
s_yes:              db "yes", 0
s_1:                db "1", 0
s_0:                db "0", 0

; Date/time
s_fmt_mysql:        db "Y-m-d H:i:s", 0
s_fmt_m:            db "m", 0
s_fmt_w:            db "w", 0
s_fmt_http_date:    db "D, d M Y H:i:s", 0
s_mysql:            db "mysql", 0
s_timestamp:        db "timestamp", 0
s_gmt_offset:       db "gmt_offset", 0
s_start_of_week:    db "start_of_week", 0
s_start:            db "start", 0
s_end:              db "end", 0
s_pat_D:            db "/([^\\])D/", 0
s_pat_F:            db "/([^\\])F/", 0
s_pat_l:            db "/([^\\])l/", 0
s_pat_M:            db "/([^\\])M/", 0
s_bs1:              db "\1", 0
s_gmt:              db "gmt", 0
s_GMT_upper:        db "GMT", 0
s_USER_upper:       db "USER", 0
s_blog:             db "blog", 0
s_server:           db "server", 0
s_pat_mysql_dt:     db "#([0-9]{1,4})-([0-9]{1,2})-([0-9]{1,2}) ([0-9]{1,2}):([0-9]{1,2}):([0-9]{1,2})#", 0
s_pat_iso8601:      db "#([0-9]{4})([0-9]{2})([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})(Z|[\+|\-][0-9]{2,4}){0,1}#", 0
s_rep_iso8601:      db "$1-$2-$3 $4:$5:$6", 0

; Options / Settings
s_request_uri:      db "REQUEST_URI", 0
s_php_self:         db "PHP_SELF", 0
s_install_path:     db "wp-admin/install.php", 0
s_home:             db "home", 0
s_siteurl:          db "siteurl", 0
s_cat_base:         db "category_base", 0
s_option_pre:       db "option_", 0
s_pre_option:       db "pre_option_", 0
s_all_options:      db "all_options", 0
s_option_name:      db "option_name", 0
s_option_value:     db "option_value", 0
s_pat_trail_sl:     db "|/+$|", 0
s_gzipcomp:         db "gzipcompression", 0
s_wp_admin:         db "wp-admin", 0
s_blogname:         db "blogname", 0
s_blog_charset:     db "blog_charset", 0
s_ping_sites:       db "ping_sites", 0
s_rss2_url:         db "rss2_url", 0
s_template:         db "template", 0
s_stylesheet:       db "stylesheet", 0

; Field names
s_ID:               db "ID", 0
s_user_login:       db "user_login", 0
s_user_pass:        db "user_pass", 0
s_user_nickname:    db "user_nickname", 0
s_user_nicename:    db "user_nicename", 0
s_post_title:       db "post_title", 0
s_post_name:        db "post_name", 0
s_post_parent:      db "post_parent", 0
s_post_content:     db "post_content", 0
s_post_excerpt:     db "post_excerpt", 0
s_cat_ID:           db "cat_ID", 0
s_cat_name:         db "cat_name", 0
s_category_nicename: db "category_nicename", 0
s_category_parent:  db "category_parent", 0
s_post_id:          db "post_id", 0
s_meta_key:         db "meta_key", 0
s_meta_value:       db "meta_value", 0
s_ccount:           db "ccount", 0
s_wp_page_tpl:      db "_wp_page_template", 0
s_default:          db "default", 0
s_classic:          db "classic", 0
s_cat_qvar:         db "cat", 0

; Cache bucket keys stored inside g_cache_userlogins (auto-reset per request)
s_ck_posts:         db "__post_cache", 0
s_ck_pages:         db "__page_cache", 0
s_ck_ccounts:       db "__ccount_cache", 0
s_ck_lpd:           db "__lastpostdate", 0
s_ck_lpm:           db "__lastpostmod", 0

; SQL templates
sql_sel_autoload:   db "SELECT option_name, option_value FROM ", 0
sql_where_autoload: db " WHERE autoload = 'yes'", 0
sql_sel_opt:        db "SELECT option_value FROM ", 0
sql_where_optname:  db " WHERE option_name = '", 0
sql_sel_optname:    db "SELECT option_name FROM ", 0
sql_sel_optid:      db "SELECT option_id FROM ", 0
sql_upd_opt:        db "UPDATE ", 0
sql_set_optval:     db " SET option_value = '", 0
sql_ins_opt:        db "INSERT INTO ", 0
sql_ins_opt_cols:   db " (option_name, option_value, option_description, autoload) VALUES ('", 0
sql_del_from:       db "DELETE FROM ", 0
sql_sel_all_from:   db "SELECT * FROM ", 0
sql_where_id_eq:    db " WHERE ID = ", 0
sql_where_id_in:    db " WHERE ID IN (", 0
sql_where_catid_eq: db " WHERE cat_ID = ", 0
sql_where_ulvl_gt0: db " WHERE user_level > 0", 0
sql_sel_cnt_user:   db "SELECT COUNT(*) FROM ", 0
sql_where_pauth:    db " WHERE post_author = '", 0
sql_and_pub:        db "' AND post_status = 'publish'", 0

; Post meta SQL
sql_sel_mkey:       db "SELECT meta_key FROM ", 0
sql_sel_mid:        db "SELECT meta_id FROM ", 0
sql_sel_mval:       db "SELECT meta_value FROM ", 0
sql_where_mkey:     db " WHERE meta_key = '", 0
sql_and_pid:        db "' AND post_id = '", 0
sql_where_pid:      db " WHERE post_id = '", 0
sql_and_mkey:       db "' AND meta_key = '", 0
sql_and_mval:       db "' AND meta_value = '", 0
sql_ins_pm:         db " (post_id,meta_key,meta_value) VALUES ('", 0
sql_set_mval:       db " SET meta_value = '", 0
sql_sel_pm_all:     db "SELECT post_id, meta_key, meta_value FROM ", 0
sql_order_pm:       db "' ORDER BY post_id, meta_key", 0
sql_where_pid_in:   db " WHERE post_id IN(", 0
sql_order_pm_in:    db ") ORDER BY post_id, meta_key", 0

; Category / post cache SQL
sql_sel_p2c:        db "SELECT DISTINCT post_id, cat_ID FROM ", 0
sql_where_p2c:      db " WHERE category_id = cat_ID AND post_id IN (", 0
sql_sel_ccount:     db "SELECT ID, COUNT( comment_ID ) AS ccount FROM ", 0
sql_lj_comments:    db " LEFT JOIN ", 0
sql_on_comments:    db " ON ( comment_post_ID = ID  AND comment_approved =  '1') WHERE ID IN (", 0
sql_grp_id:         db ") GROUP BY ID", 0

; get_posts SQL & defaults
s_numberposts:      db "numberposts", 0
s_offset:           db "offset", 0
s_category:         db "category", 0
s_orderby:          db "orderby", 0
s_order:            db "order", 0
s_post_date:        db "post_date", 0
s_ASC:              db "ASC", 0
s_DESC:             db "DESC", 0
s_pat_alnum_u:      db "/[^a-zA-Z0-9_]/", 0
sql_gp_sel:         db "SELECT DISTINCT * FROM ", 0
sql_gp_where:       db " WHERE post_date <= '", 0
sql_gp_pub:         db "' AND (post_status = 'publish') ", 0
sql_gp_and:         db "AND ", 0
sql_gp_eq_p2c:      db ".ID = ", 0
sql_gp_cat_eq:      db ".post_id AND ", 0
sql_gp_cat_col:     db ".category_id = ", 0
sql_gp_grp:         db " GROUP BY ", 0
sql_gp_ord:         db ".ID ORDER BY ", 0
sql_gp_lim:         db "  LIMIT ", 0

; get_lastpostdate / get_lastpostmodified SQL
sql_lpd_gmt:        db "SELECT post_date_gmt FROM ", 0
sql_lpd_blog:       db "SELECT post_date FROM ", 0
sql_lpd_srv:        db "SELECT DATE_ADD(post_date_gmt, INTERVAL '0' SECOND) FROM ", 0
sql_lpd_where:      db " WHERE post_date_gmt <= '", 0
sql_lpd_ord:        db "' AND post_status = 'publish' ORDER BY post_date_gmt DESC LIMIT 1", 0
sql_lpm_gmt:        db "SELECT post_modified_gmt FROM ", 0
sql_lpm_blog:       db "SELECT post_modified FROM ", 0
sql_lpm_srv:        db "SELECT DATE_ADD(post_modified_gmt, INTERVAL '0' SECOND) FROM ", 0
sql_lpm_where:      db " WHERE post_modified_gmt <= '", 0
sql_lpm_ord:        db "' AND post_status = 'publish' ORDER BY post_modified_gmt DESC LIMIT 1", 0

; get_profile
s_wpuser_cookie:    db "wordpressuser_", 0
sql_sel_prof1:      db "SELECT ", 0
sql_from:           db " FROM ", 0
sql_where_ulog:     db " WHERE user_login = '", 0

; Status headers
s_st_pre:           db "Status: ", 0
s_st_200:           db "200 OK", 0
s_st_301:           db "301 Moved Permanently", 0
s_st_302:           db "302 Moved Temporarily", 0
s_st_304:           db "304 Not Modified", 0
s_st_400:           db "400 Bad Request", 0
s_st_401:           db "401 Unauthorized", 0
s_st_403:           db "403 Forbidden", 0
s_st_404:           db "404 Not Found", 0
s_st_405:           db "405 Method Not Allowed", 0
s_st_410:           db "410 Gone", 0
s_st_500:           db "500 Internal Server Error", 0
s_st_503:           db "503 Service Unavailable", 0

; Nocache headers
s_nc_exp:           db "Expires: Wed, 11 Jan 1984 05:00:00 GMT", 0
s_nc_lm:            db "Last-Modified: ", 0
s_nc_gmt:           db " GMT", 0
s_nc_cc:            db "Cache-Control: no-cache, must-revalidate, max-age=0", 0
s_nc_pr:            db "Pragma: no-cache", 0

; Formatting-in-functions.asm patterns
s_pat_email:        db "/^([a-z0-9+_]|\-|\.)+@(([a-z0-9_]|\-)+\.)+[a-z]{2,6}$/i", 0
s_pat_san_email:    db "/[^a-z0-9+_.@-]/i", 0
s_pat_popup:        db "/<a (.+?)>/i", 0
s_rep_popup:        db "<a $1 target='_blank' rel='external'>", 0
s_pat_iso_q:        db "#=\?(.+)\?Q\?(.+)\?=#i", 0
s_pat_iso_hex:      db "#=([0-9a-f]{2})#i", 0
s_under:            db "_", 0
s_at:               db "@", 0
s_pat_footnote:     db '/<a(.+?)href="(.+?)"(.*?)>(.+?)<\/a>/', 0
s_http_pre:         db "http://", 0
s_pat_xtitle:       db "/<title>(.+?)<\/title>/is", 0
s_pat_xtitle_o:     db "/<title>/si", 0
s_pat_xtitle_c:     db "/<\/title>/si", 0
s_pat_xcat:         db "/<category>(.+?)<\/category>/is", 0

; url_to_postid
s_pat_u2p_id:       db "#[?&](p|page_id)=(\d+)#", 0
s_pat_qtrim:        db "!^.+\?!", 0
s_pat_unmatched:    db "/\$matches\[[0-9]+\]/", 0
s_matches_pre:      db "$matches[", 0
s_rbrack:           db "]", 0
s_path:             db "path", 0
s_scheme:           db "scheme", 0
s_host:             db "host", 0
s_port:             db "port", 0
s_user:             db "user", 0
s_pass:             db "pass", 0
s_query:            db "query", 0
s_http:             db "http", 0
s_https:            db "https", 0
s_localhost:        db "localhost", 0
s_pat_bad_tld:      db "/\.(local|localhost|internal)$/", 0
s_pat_ipv4:         db "/^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$/", 0
s_etc_hosts:        db "/etc/hosts", 0
s_pat_hdr_line:     db "/(.*?): (.*)\r/", 0
s_pat_http_code:    db "/.*([0-9]{3}).*/", 0
s_response:         db "response", 0
s_pat_enclose_url:  db "{\b http : [\w/#~:.?+=&%@!\-.:\?-] +? (?= [.:?\-] * [^\w/#~:.?+=&%@!\-.:\?-] | $)}x", 0
s_enclosure:        db "enclosure", 0
s_content_len:      db "content-length", 0
s_content_type:     db "content-type", 0
s_video:            db "video", 0
s_audio:            db "audio", 0
s_pat_ws_dedup:     db "|(\s)+|", 0
s_d1:               db "$1", 0

; HTTP request templates
s_get_sp:           db "GET ", 0
s_head_sp:          db "HEAD ", 0
s_post_sp:          db "POST ", 0
s_http10_host:      db " HTTP/1.0", 13, 10, "Host: ", 0
s_http11_host:      db " HTTP/1.1", 13, 10, "HOST: ", 0
s_conn_close:       db 13, 10, "Connection: close", 13, 10, 13, 10, 0
s_tb_ct:            db 13, 10, "Content-Type: application/x-www-form-urlencoded; charset=", 0
s_tb_cl:            db 13, 10, "Content-Length: ", 0
s_tb_ua:            db 13, 10, "User-Agent: WPASM/", 0
s_tb_qs1:           db "title=", 0
s_tb_qs2:           db "&url=", 0
s_tb_qs3:           db "&blog_name=", 0
s_tb_qs4:           db "&excerpt=", 0
s_the_content:      db "the_content", 0
s_the_excerpt:      db "the_excerpt", 0
s_the_title:        db "the_title", 0
s_cdata_end:        db "]]>", 0
s_cdata_esc:        db "]]&gt;", 0
s_dots3:            db "...", 0
sql_tb_upd1:        db " SET pinged = CONCAT(pinged, '\n', '", 0
sql_tb_upd2:        db " SET to_ping = REPLACE(to_ping, '", 0
sql_tb_upd2b:       db "', '') WHERE ID = '", 0
sql_where_id_q:     db "') WHERE ID = '", 0
sql_enc_chk:        db "SELECT post_id FROM ", 0
sql_enc_like:       db "' AND meta_key = 'enclosure' AND meta_value LIKE ('", 0
sql_enc_like_end:   db "%')", 0
sql_enc_ins:        db " (`post_id`, `meta_key`, `meta_value`) VALUES ('", 0
sql_enc_mid:        db "', 'enclosure', '", 0

; Theme metadata & template strings
s_wp_content_themes: db "wp-content/themes", 0
s_sl_wp_c_themes:   db "/wp-content/themes", 0
s_theme_root_tag:   db "theme_root", 0
s_theme_root_uri:   db "theme_root_uri", 0
s_stylesheet_dir:   db "stylesheet_directory", 0
s_stylesheet_duri:  db "stylesheet_directory_uri", 0
s_stylesheet_uri:   db "stylesheet_uri", 0
s_template_dir:     db "template_directory", 0
s_template_duri:    db "template_directory_uri", 0
s_style_css:        db "/style.css", 0
s_php_ext:          db ".php", 0
s_tpl_suffix:       db "_template", 0
s_tpl_404:          db "404", 0
s_tpl_archive:      db "archive", 0
s_tpl_author:       db "author", 0
s_tpl_category:     db "category", 0
s_tpl_cat_pre:      db "/category-", 0
s_tpl_cat_php:      db "/category.php", 0
s_tpl_date:         db "date", 0
s_tpl_home:         db "home", 0
s_tpl_home_php:     db "/home.php", 0
s_tpl_index_php:    db "/index.php", 0
s_tpl_page:         db "page", 0
s_tpl_page_php:     db "/page.php", 0
s_tpl_paged:        db "paged", 0
s_tpl_search:       db "search", 0
s_tpl_single:       db "single", 0
s_tpl_cp_php:       db "/comments-popup.php", 0
s_tpl_cp_def:       db "/default/comments-popup.php", 0
s_tpl_cp_tag:       db "comments_popup_template", 0
s_dotdot:           db "..", 0
s_bslash:           db "\", 0

; Compiled Themes (WPASM Default & WPASM Classic)
s_th_Name:          db "Name", 0
s_th_Title:         db "Title", 0
s_th_Desc:          db "Description", 0
s_th_Author:        db "Author", 0
s_th_Version:       db "Version", 0
s_th_Template:      db "Template", 0
s_th_Stylesheet:    db "Stylesheet", 0
s_th_TplFiles:      db "Template Files", 0
s_th_CssFiles:      db "Stylesheet Files", 0
s_th_TplDir:        db "Template Dir", 0
s_th_CssDir:        db "Stylesheet Dir", 0
s_th_Status:        db "Status", 0
s_th_Parent:        db "Parent Theme", 0
s_publish:          db "publish", 0
s_ver_15:           db " 1.5", 0

s_def_name:         db "WPASM Default", 0
s_def_title:        db '<a href=" http://wordpress.org/" title="Visit theme homepage">WPASM Default</a>', 0
s_def_desc:         db ' The default WPASM theme based on the famous <a href="http://binarybonsai.com/kubrick/">Kubrick</a>.', 0
s_def_author:       db '<a href=" http://binarybonsai.com/" title="Visit author homepage"> Michael Heilemann</a>', 0
s_def_dir:          db "wp-content/themes/default", 0
s_def_css:          db "wp-content/themes/default/style.css", 0

s_cls_name:         db "WPASM Classic", 0
s_cls_title:        db '<a href=" http://wordpress.org/" title="Visit theme homepage">WPASM Classic</a>', 0
s_cls_desc:         db " The original WPASM theme that graced versions 1.2.x and prior.", 0
s_cls_author:       db " Dave Shea", 0
s_cls_dir:          db "wp-content/themes/classic", 0
s_cls_css:          db "wp-content/themes/classic/style.css", 0

; Default theme template files
s_dt_01: db "wp-content/themes/default/404.php", 0
s_dt_02: db "wp-content/themes/default/archive.php", 0
s_dt_03: db "wp-content/themes/default/archives.php", 0
s_dt_04: db "wp-content/themes/default/comments-popup.php", 0
s_dt_05: db "wp-content/themes/default/comments.php", 0
s_dt_06: db "wp-content/themes/default/footer.php", 0
s_dt_07: db "wp-content/themes/default/header.php", 0
s_dt_08: db "wp-content/themes/default/index.php", 0
s_dt_09: db "wp-content/themes/default/links.php", 0
s_dt_10: db "wp-content/themes/default/page.php", 0
s_dt_11: db "wp-content/themes/default/search.php", 0
s_dt_12: db "wp-content/themes/default/searchform.php", 0
s_dt_13: db "wp-content/themes/default/sidebar.php", 0
s_dt_14: db "wp-content/themes/default/single.php", 0

; Classic theme template files
s_ct_01: db "wp-content/themes/classic/comments-popup.php", 0
s_ct_02: db "wp-content/themes/classic/comments.php", 0
s_ct_03: db "wp-content/themes/classic/footer.php", 0
s_ct_04: db "wp-content/themes/classic/header.php", 0
s_ct_05: db "wp-content/themes/classic/index.php", 0
s_ct_06: db "wp-content/themes/classic/sidebar.php", 0

align 8
def_tpl_list:
    dq s_dt_01, s_dt_02, s_dt_03, s_dt_04, s_dt_05, s_dt_06, s_dt_07
    dq s_dt_08, s_dt_09, s_dt_10, s_dt_11, s_dt_12, s_dt_13, s_dt_14, 0
cls_tpl_list:
    dq s_ct_01, s_ct_02, s_ct_03, s_ct_04, s_ct_05, s_ct_06, 0

; Category parents link HTML
s_cat_a1:           db '<a href="', 0
s_cat_a2:           db '" title="', 0
s_cat_title_fmt:    db "View all posts in %s", 0
s_cat_a3:           db '">', 0
s_cat_a4:           db "</a>", 0

; htmlentities2 regex
s_pat_he2:          db "/&(?![A-Za-z]{0,4}\w{2,3};|#[0-9]{2,3};)/", 0
s_amp_ent:          db "&amp;", 0

; Float constants
align 8
c_1e6:              dq 1000000.0

section .text

; ============================================================================
; Internal Helpers
; ============================================================================

; _get_subcache(const char *key) -> PhpArray* (stored inside g_cache_userlogins)
_get_subcache:
    push rbx
    mov rbx, rdi
    cmp qword [g_cache_userlogins], 0
    jne .have_root
    call arr_new
    mov [g_cache_userlogins], rax
.have_root:
    mov rdi, [g_cache_userlogins]
    mov rsi, rbx
    call arr_get_cstr
    test rax, rax
    jnz .ret_arr
    call arr_new
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, [g_cache_userlogins]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_cstr
    pop rax
    pop rbx
    ret
.ret_arr:
    mov rax, [rax + ZVAL_VAL]
    pop rbx
    ret

; _arr_get_str_field(PhpArray *obj, const char *field) -> Str* (empty if missing)
_arr_get_str_field:
    test rdi, rdi
    jz str_empty
    call arr_get_cstr
    test rax, rax
    jz str_empty
    mov rdi, rax
    jmp zval_to_str

; _arr_get_int_field(PhpArray *obj, const char *field) -> int64_t (0 if missing)
_arr_get_int_field:
    test rdi, rdi
    jz .zero
    call arr_get_cstr
    test rax, rax
    jz .zero
    mov rdi, rax
    jmp zval_to_int
.zero:
    xor eax, eax
    ret

; _get_gmt_offset_sec(void) -> int64_t seconds (supports fractional offsets like 5.5 or -3.5)
_get_gmt_offset_sec:
    push rbx
    lea rdi, [s_gmt_offset]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .zero
    mov rbx, [rax + STR_PTR]
    mov rcx, [rax + STR_LEN]
    test rcx, rcx
    jz .zero
    xor r8d, r8d                ; idx
    mov r9d, 1                  ; sign
.skip_ws:
    cmp r8, rcx
    jae .zero
    movzx eax, byte [rbx + r8]
    cmp al, ' '
    je .ws_n
    cmp al, 9
    je .ws_n
    jmp .chk_sign
.ws_n:
    inc r8
    jmp .skip_ws
.chk_sign:
    cmp al, '-'
    jne .chk_plus
    mov r9, -1
    inc r8
    jmp .parse_int
.chk_plus:
    cmp al, '+'
    jne .parse_int
    inc r8
.parse_int:
    xor r10d, r10d              ; int_part
.int_loop:
    cmp r8, rcx
    jae .finish_int
    movzx eax, byte [rbx + r8]
    sub al, '0'
    cmp al, 9
    ja .chk_dot
    imul r10, r10, 10
    movzx eax, al
    add r10, rax
    inc r8
    jmp .int_loop
.chk_dot:
    imul r10, r10, 3600
    cmp byte [rbx + r8], '.'
    jne .apply_sign
    inc r8
    ; fractional hours -> seconds: parse up to 4 digits
    xor r11d, r11d              ; frac num
    mov edx, 1                  ; frac denom
.frac_loop:
    cmp r8, rcx
    jae .add_frac
    cmp edx, 10000
    jae .add_frac
    movzx eax, byte [rbx + r8]
    sub al, '0'
    cmp al, 9
    ja .add_frac
    imul r11, r11, 10
    movzx eax, al
    add r11, rax
    imul rdx, rdx, 10
    inc r8
    jmp .frac_loop
.add_frac:
    imul rax, r11, 3600
    mov rcx, rdx
    xor edx, edx
    div rcx
    add r10, rax
    jmp .apply_sign
.finish_int:
    imul r10, r10, 3600
.apply_sign:
    mov rax, r10
    imul rax, r9
    pop rbx
    ret
.zero:
    xor eax, eax
    pop rbx
    ret

; _apply_date_i18n_fmt(Str *fmt, int64_t ts) -> Str* translated format string
_apply_date_i18n_fmt:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [0]=datemonth, [8]=datemonth_abbrev, [16]=dateweekday, [24]=dateweekday_abbrev

    mov r12, rdi                ; fmt
    mov r13, rsi                ; ts

    ; Lookup g_month[date('m', ts)]
    lea rdi, [s_fmt_m]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    call rt_gmdate
    mov rdi, [g_month]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .m_empty
    mov rdi, rax
    call zval_to_str
    jmp .have_m
.m_empty:
    call str_empty
.have_m:
    mov [rsp + 0], rax          ; datemonth

    mov rdi, [g_month_abbrev]
    test rdi, rdi
    jz .ma_empty
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .ma_empty
    mov rdi, rax
    call zval_to_str
    jmp .have_ma
.ma_empty:
    call str_empty
.have_ma:
    mov [rsp + 8], rax          ; datemonth_abbrev

    ; Lookup g_weekday[date('w', ts)]
    lea rdi, [s_fmt_w]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, [g_weekday]
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .w_empty
    mov rdi, rax
    call zval_to_str
    jmp .have_w
.w_empty:
    call str_empty
.have_w:
    mov [rsp + 16], rax         ; dateweekday

    mov rdi, [g_weekday_abbrev]
    test rdi, rdi
    jz .wa_empty
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .wa_empty
    mov rdi, rax
    call zval_to_str
    jmp .have_wa
.wa_empty:
    call str_empty
.have_wa:
    mov [rsp + 24], rax         ; dateweekday_abbrev

    ; $fmt = ' ' . $fmt;
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov r12, rax

    ; Replace D, F, l, M with \1 + backslashit(...)
    lea rdi, [s_bs1]
    call str_from_cstr
    mov r14, rax                ; "\1"

    ; D -> weekday_abbrev
    mov rdi, [rsp + 24]
    call backslashit
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r15, rax
    lea rdi, [s_pat_D]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax

    ; F -> month
    mov rdi, [rsp + 0]
    call backslashit
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r15, rax
    lea rdi, [s_pat_F]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax

    ; l -> weekday
    mov rdi, [rsp + 16]
    call backslashit
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r15, rax
    lea rdi, [s_pat_l]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax

    ; M -> month_abbrev
    mov rdi, [rsp + 8]
    call backslashit
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r15, rax
    lea rdi, [s_pat_M]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax

    ; substr($fmt, 1, strlen($fmt) - 1)
    mov rdi, r12
    mov rsi, 1
    mov rdx, [r12 + STR_LEN]
    dec rdx
    mov ecx, 1
    call str_substr

    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _parse_substr_int(Str *s, int64_t off, int64_t len) -> int64_t
_parse_substr_int:
    mov ecx, 1
    call str_substr
    mov rdi, rax
    mov rsi, 10
    jmp str_intval

; ============================================================================
; source: wp-includes/functions.php:11 (PATCHED Patch 01)
; Str* get_profile(Str *field, Str *user)
; ============================================================================
get_profile:
    test rdi, rdi
    jz .ret_null
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rsi                ; user

    ; $field = preg_replace('/[^a-zA-Z0-9_]/', '', $field);
    push rdi
    lea rdi, [s_pat_alnum_u]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    call str_empty
    pop rdx
    mov rdi, rbx
    mov rsi, rax
    xor ecx, ecx
    call regex_replace
    mov r13, rax                ; field
    cmp qword [r13 + STR_LEN], 0
    je .fail

    ; if (!$user) $user = $_COOKIE['wordpressuser_' . COOKIEHASH];
    test r12, r12
    jz .from_cookie
    cmp qword [r12 + STR_LEN], 0
    jne .have_user
.from_cookie:
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .empty_user
    lea rdi, [s_wpuser_cookie]
    call str_from_cstr
    mov rbx, rax
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jnz .cat_ch
    call str_empty
    mov rsi, rax
.cat_ch:
    mov rdi, rbx
    call str_concat
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .empty_user
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    jmp .have_user
.empty_user:
    call str_empty
    mov r12, rax

.have_user:
    ; $user = $wpdb->escape(stripslashes($user));
    mov rdi, r12
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r12, rax

    ; SELECT $field FROM $wpdb->users WHERE user_login = '$user'
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_prof1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_ulog]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

.fail:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
.ret_null:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions.php:22
; Str* mysql2date(Str *format, Str *m, int64_t translate_flag)
; ============================================================================
mysql2date:
    test rsi, rsi
    jz .ret_false
    mov rax, [rsi + STR_LEN]
    test rax, rax
    jz .ret_false
    cmp rax, 1
    jne .not_empty
    mov rcx, [rsi + STR_PTR]
    cmp byte [rcx], '0'
    je .ret_false
.not_empty:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                 ; [0]=hr, [8]=min, [16]=sec, [24]=mon, [32]=day, [40]=yr

    mov r12, rdi                ; format
    mov r13, rsi                ; m
    mov r14, rdx                ; translate_flag

    mov rdi, r13
    mov rsi, 11
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 0], rax
    mov rdi, r13
    mov rsi, 14
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 8], rax
    mov rdi, r13
    mov rsi, 17
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 16], rax
    mov rdi, r13
    mov rsi, 5
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 24], rax
    mov rdi, r13
    mov rsi, 8
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 32], rax
    mov rdi, r13
    xor esi, esi
    mov rdx, 4
    call _parse_substr_int
    mov [rsp + 40], rax

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    mov rdx, [rsp + 16]
    mov rcx, [rsp + 24]
    mov r8, [rsp + 32]
    mov r9, [rsp + 40]
    call rt_gmmktime
    mov r15, rax                ; timestamp

    ; if (!empty($month) && !empty($weekday) && $translate)
    test r14, r14
    jz .do_date
    mov rax, [g_month]
    test rax, rax
    jz .do_date
    cmp qword [rax + ARR_COUNT], 0
    je .do_date
    mov rax, [g_weekday]
    test rax, rax
    jz .do_date
    cmp qword [rax + ARR_COUNT], 0
    je .do_date
    mov rdi, r12
    mov rsi, r15
    call _apply_date_i18n_fmt
    mov r12, rax

.do_date:
    mov rdi, r12
    mov rsi, r15
    xor edx, edx
    call rt_date

    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions.php:50
; Str* current_time(Str *type, int64_t gmt)
; ============================================================================
current_time:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi                ; type
    mov rbx, rsi                ; gmt
    call rt_time
    push rax
    test rbx, rbx
    jnz .have_ts
    call _get_gmt_offset_sec
    add [rsp], rax
.have_ts:
    pop rbx                     ; ts

    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_ts
    lea rdi, [s_fmt_mysql]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    jmp .done

.chk_ts:
    lea rdi, [s_timestamp]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .empty
    mov rdi, rbx
    call str_from_i64
    jmp .done

.empty:
    call str_empty
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:65
; Str* date_i18n(Str *format, int64_t unixtimestamp)
; ============================================================================
date_i18n:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    mov rbx, rsi
    mov rax, [g_month]
    test rax, rax
    jz .do_date
    cmp qword [rax + ARR_COUNT], 0
    je .do_date
    mov rax, [g_weekday]
    test rax, rax
    jz .do_date
    cmp qword [rax + ARR_COUNT], 0
    je .do_date
    mov rdi, r12
    mov rsi, rbx
    call _apply_date_i18n_fmt
    mov r12, rax
.do_date:
    mov rdi, r12
    mov rsi, rbx
    call rt_gmdate
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php (i18n helper)
; Str* number_format_i18n(int64_t num, int64_t decimals)
; ============================================================================
number_format_i18n:
    push rbx
    push r12
    sub rsp, 8
    cvtsi2sd xmm0, rdi
    mov rbx, rsi                ; decimals
    movsd [rsp], xmm0
    lea rdi, [s_dot]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_comma]
    call str_from_cstr
    movsd xmm0, [rsp]
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call rt_number_format
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:84
; PhpArray* get_weekstartend(Str *mysqlstring, int64_t start_of_week)
; ============================================================================
get_weekstartend:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32

    mov r12, rdi                ; mysqlstring
    ; my=substr(0,4), mm=substr(8,2) [day], md=substr(5,2) [month]
    mov rdi, r12
    xor esi, esi
    mov rdx, 4
    call _parse_substr_int
    mov [rsp + 0], rax          ; my
    mov rdi, r12
    mov rsi, 8
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 8], rax          ; mm (day)
    mov rdi, r12
    mov rsi, 5
    mov rdx, 2
    call _parse_substr_int
    mov [rsp + 16], rax         ; md (month)

    xor edi, edi
    xor esi, esi
    xor edx, edx
    mov rcx, [rsp + 16]         ; month
    mov r8, [rsp + 8]           ; day
    mov r9, [rsp + 0]           ; year
    call rt_gmmktime
    mov r13, rax                ; $day

    ; get_settings('start_of_week')
    lea rdi, [s_start_of_week]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    xor r14d, r14d
    test rax, rax
    jz .have_sow
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax                ; sow
.have_sow:

    ; $weekday = date('w', $day)
    lea rdi, [s_fmt_w]
    call str_from_cstr
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r13
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r15, rax                ; weekday
    mov qword [rsp + 24], 86400 ; $i = 86400

    cmp r15, r14
    jge .wloop
    mov rax, r14
    sub rax, r15
    mov r15, 7
    sub r15, rax

.wloop:
    cmp r15, r14
    jle .wdone
    mov rdi, rbx
    mov rsi, r13
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r15, rax
    cmp r15, r14
    jge .wsub
    mov rax, r14
    sub rax, r15
    mov r15, 7
    sub r15, rax
.wsub:
    sub r13, 86400
    mov qword [rsp + 24], 0
    jmp .wloop

.wdone:
    ; $week['start'] = $day + 86400 - $i; $week['end'] = start + 604799
    add r13, 86400
    sub r13, [rsp + 24]
    call arr_new
    mov r12, rax
    mov rdi, r13
    call zval_int
    mov rdi, r12
    lea rsi, [s_start]
    mov rdx, rax
    call arr_set_cstr
    lea rdi, [r13 + 604799]
    call zval_int
    mov rdi, r12
    lea rsi, [s_end]
    mov rdx, rax
    call arr_set_cstr
    mov rax, r12

    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php (serialization helpers)
; int64_t is_serialized(Str *data)
; ============================================================================
is_serialized:
    test rdi, rdi
    jz .no
    push rbx
    xor esi, esi
    call str_trim
    mov rbx, rax
    mov rcx, [rbx + STR_LEN]
    mov rdx, [rbx + STR_PTR]
    cmp rcx, 2
    jne .chk_len4
    cmp byte [rdx], 'N'
    jne .no_pop
    cmp byte [rdx + 1], ';'
    je .yes_pop
.no_pop:
    xor eax, eax
    pop rbx
    ret
.yes_pop:
    mov eax, 1
    pop rbx
    ret
.chk_len4:
    cmp rcx, 4
    jb .no_pop
    cmp byte [rdx + 1], ':'
    jne .no_pop
    movzx eax, byte [rdx + rcx - 1]
    cmp al, ';'
    je .chk_tok
    cmp al, '}'
    jne .no_pop
.chk_tok:
    movzx eax, byte [rdx]
    cmp al, 's'
    je .yes_pop
    cmp al, 'a'
    je .yes_pop
    cmp al, 'O'
    je .yes_pop
    cmp al, 'b'
    je .yes_pop
    cmp al, 'i'
    je .yes_pop
    cmp al, 'd'
    je .yes_pop
    jmp .no_pop
.no:
    xor eax, eax
    ret

; source: wp-includes/functions.php (serialization helpers)
; ZVal* maybe_unserialize(Str *original)
maybe_unserialize:
    test rdi, rdi
    jnz .go
    call str_empty
    mov rdi, rax
    jmp zval_str
.go:
    push rbx
    mov rbx, rdi
    call is_serialized
    test rax, rax
    jz .as_str
    mov rdi, rbx
    call php_unserialize
    test rax, rax
    jnz .done
.as_str:
    mov rdi, rbx
    call zval_str
.done:
    pop rbx
    ret

; source: wp-includes/functions.php (serialization helpers)
; Str* maybe_serialize(ZVal *data)
maybe_serialize:
    test rdi, rdi
    jz str_empty
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_ARRAY
    je .do_ser
    cmp rax, Z_OBJ
    je .do_ser
    cmp rax, Z_STR
    jne .to_str
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + ZVAL_VAL]
    call is_serialized
    test rax, rax
    jz .str_raw
    mov rdi, rbx
    pop rbx
    jmp php_serialize
.str_raw:
    mov rax, [rbx + ZVAL_VAL]
    pop rbx
    ret
.do_ser:
    jmp php_serialize
.to_str:
    jmp zval_to_str

; ============================================================================
; source: wp-includes/functions.php:290
; PhpArray* get_alloptions(void)
; ============================================================================
get_alloptions:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    call wpdb_hide_errors

    ; SELECT option_name, option_value FROM $wpdb->options WHERE autoload = 'yes'
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_autoload]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_autoload]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jnz .have_opts

    ; Fallback: SELECT option_name, option_value FROM $wpdb->options
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_sel_autoload]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
.have_opts:
    mov r12, rax                ; options PhpArray*
    call wpdb_show_errors

    call arr_new
    mov r13, rax                ; all_options PhpArray*
    test r12, r12
    jz .apply_all

    ; Compile trailing-slash regex once
    lea rdi, [s_pat_trail_sl]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 32], rax         ; re_trail_sl
    call str_empty
    mov [rsp + 40], rax         ; empty Str*

    mov r14, [r12 + ARR_HEAD]
.opt_loop:
    test r14, r14
    jz .apply_all
    mov rax, [r14 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]   ; row PhpArray*

    mov rdi, rbx
    lea rsi, [s_option_name]
    call _arr_get_str_field
    mov r15, rax                ; opt_name

    mov rdi, rbx
    lea rsi, [s_option_value]
    call _arr_get_str_field
    mov rbx, rax                ; opt_val Str*

    ; Strip trailing slashes for siteurl, home, category_base
    lea rdi, [s_siteurl]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .strip_sl
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .strip_sl
    lea rdi, [s_cat_base]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .unser
.strip_sl:
    mov rdi, [rsp + 32]
    mov rsi, [rsp + 40]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax

.unser:
    ; @ $value = unserialize($option->option_value); if ($value === FALSE) $value = $option->option_value;
    mov rdi, rbx
    call php_unserialize
    test rax, rax
    jnz .have_zv
    mov rdi, rbx
    call zval_str
.have_zv:
    mov rbx, rax                ; ZVal*

    ; apply_filters('pre_option_' . $name, $value)
    lea rdi, [s_pre_option]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    call str_concat
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters

    mov rdi, r13
    mov rsi, r15
    mov rdx, rax
    call arr_set_str

    mov r14, [r14 + ENTRY_NEXT]
    jmp .opt_loop

.apply_all:
    mov rdi, r13
    call zval_array
    mov rbx, rax
    lea rdi, [s_all_options]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rax, [rax + ZVAL_VAL]

    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:246 (PATCHED Patch 01)
; ZVal* get_option_zval(Str *setting)
; ============================================================================
get_option_zval:
    test rdi, rdi
    jz .ret_null
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; setting

    ; Check if REQUEST_URI contains wp-admin/install.php
    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .chk_cache
    lea rsi, [s_request_uri]
    call arr_get_cstr
    test rax, rax
    jz .chk_cache
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    lea rdi, [s_install_path]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .fail

.chk_cache:
    cmp qword [g_cache_settings], 0
    jne .have_cs
    call get_alloptions
    mov [g_cache_settings], rax
.have_cs:
    cmp qword [g_cache_nonexistent_opts], 0
    jne .have_ne
    call arr_new
    mov [g_cache_nonexistent_opts], rax
.have_ne:

    ; Special case: if ('home' == $setting && '' == $cache_settings->home) return option_home(siteurl)
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .check_cached
    mov rdi, [g_cache_settings]
    lea rsi, [s_home]
    call arr_get_cstr
    test rax, rax
    jz .use_siteurl
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    jne .check_cached
.use_siteurl:
    mov rdi, [g_cache_settings]
    lea rsi, [s_siteurl]
    call arr_get_cstr
    test rax, rax
    jnz .filter_and_ret
    call str_empty
    mov rdi, rax
    call zval_str
    jmp .filter_and_ret

.check_cached:
    mov rdi, [g_cache_settings]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jnz .filter_and_ret

    ; Check nonexistent cache
    mov rdi, [g_cache_nonexistent_opts]
    mov rsi, r12
    call arr_isset_str
    test rax, rax
    jnz .fail

    ; Query DB: SELECT option_value FROM $wpdb->options WHERE option_name = '$setting_sql'
    mov rdi, r12
    call wpdb_escape
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .mark_missing
    cmp qword [rax + STR_LEN], 0
    je .mark_missing
    mov rbx, rax

    ; Unserialize if possible
    mov rdi, rbx
    call php_unserialize
    test rax, rax
    jnz .filter_and_ret
    mov rdi, rbx
    call zval_str
    jmp .filter_and_ret

.mark_missing:
    mov rdi, 1
    call zval_bool
    mov rdi, [g_cache_nonexistent_opts]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
.fail:
    add rsp, BUF_SIZE + 8
    pop r13
    pop r12
    pop rbx
.ret_null:
    xor eax, eax
    ret

.filter_and_ret:
    mov rbx, rax                ; ZVal*
    lea rdi, [s_option_pre]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    add rsp, BUF_SIZE + 8
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:246
; Str* get_settings(Str *setting)
; ============================================================================
get_settings:
    call get_option_zval
    test rax, rax
    jz .ret_null
    cmp qword [rax + ZVAL_TYPE], Z_BOOL
    jne .to_s
    cmp qword [rax + ZVAL_VAL], 0
    je .ret_null
.to_s:
    mov rdi, rax
    jmp zval_to_str
.ret_null:
    xor eax, eax
    ret

; source: wp-includes/functions.php:282
; Str* get_option(Str *setting)
get_option:
    jmp get_settings

; source: wp-includes/functions.php:286
; void form_option(Str *option)
form_option:
    call get_option
    test rax, rax
    jnz .have
    call str_empty
.have:
    mov rdi, rax
    mov rsi, ENT_QUOTES
    call htmlspecialchars
    mov rdi, rax
    jmp http_echo

; ============================================================================
; source: wp-includes/functions.php:312 (PATCHED Patch 01)
; int64_t update_option(Str *option_name, ZVal *newvalue)
; ============================================================================
update_option:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; option_name
    mov r13, rsi                ; ZVal* newvalue

    ; Serialize if array or object
    test r13, r13
    jnz .has_nv
    call str_empty
    jmp .trim_nv
.has_nv:
    mov rax, [r13 + ZVAL_TYPE]
    cmp rax, Z_ARRAY
    je .ser_nv
    cmp rax, Z_OBJ
    je .ser_nv
    mov rdi, r13
    call zval_to_str
    jmp .trim_nv
.ser_nv:
    mov rdi, r13
    call php_serialize
.trim_nv:
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r13, rax                ; Str* newvalue

    ; If new and old are the same, return true
    mov rdi, r12
    call get_option
    test rax, rax
    jz .check_exists
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ret_one

.check_exists:
    mov rdi, r12
    call wpdb_escape
    mov r14, rax                ; option_name_sql

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .do_update
    mov rdi, r12
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    call add_option

.do_update:
    mov rdi, r13
    call wpdb_escape
    mov rbx, rax                ; newvalue_sql

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_upd_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_set_optval]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    lea rsi, [sql_where_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Re-cache settings & remove from nonexistent cache
    call get_alloptions
    mov [g_cache_settings], rax
    cmp qword [g_cache_nonexistent_opts], 0
    je .ret_one
    mov rdi, [g_cache_nonexistent_opts]
    mov rsi, r12
    call arr_unset_str

.ret_one:
    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_zero:
    xor eax, eax
    ret

; source: wp-includes/functions.php:312 (Str* convenience)
; int64_t update_option_str(Str *option_name, Str *newvalue)
update_option_str:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    test rdi, rdi
    jnz .wrap
    call str_empty
    mov rdi, rax
.wrap:
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call update_option
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:337 (PATCHED Patch 01)
; void add_option(Str *name, Str *value, Str *descr, Str *autoload)
; ============================================================================
add_option:
    test rdi, rdi
    jz .ret_void
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16
    mov r12, rdi                ; name
    mov r13, rsi                ; value
    mov r14, rdx                ; descr
    mov r15, rcx                ; autoload

    test r13, r13
    jnz .v_ok
    call str_empty
    mov r13, rax
.v_ok:
    test r14, r14
    jnz .d_ok
    call str_empty
    mov r14, rax
.d_ok:
    test r15, r15
    jnz .a_ok
    lea rdi, [s_yes]
    call str_from_cstr
    mov r15, rax
.a_ok:
    mov [rsp + 32], r13         ; original value

    mov rdi, r12
    call wpdb_escape
    mov rbx, rax                ; name_sql

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .done

    mov rdi, r13
    call wpdb_escape
    mov r13, rax
    mov rdi, r14
    call wpdb_escape
    mov r14, rax
    mov rdi, r15
    call wpdb_escape
    mov r15, rax

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_ins_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_ins_opt_cols]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    cmp qword [g_wpdb + WPDB_INSERT_ID], 0
    je .done
    cmp qword [g_cache_settings], 0
    je .done
    mov rdi, [rsp + 32]
    call zval_str
    mov rdi, [g_cache_settings]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    cmp qword [g_cache_nonexistent_opts], 0
    je .done
    mov rdi, [g_cache_nonexistent_opts]
    mov rsi, r12
    call arr_unset_str

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_void:
    ret

; ============================================================================
; source: wp-includes/functions.php:358 (PATCHED Patch 01)
; int64_t delete_option(Str *name)
; ============================================================================
delete_option:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    call wpdb_escape
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_optid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .fail

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_OPTIONS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_optname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    cmp qword [g_cache_settings], 0
    je .ok
    mov rdi, [g_cache_settings]
    mov rsi, r12
    call arr_unset_str
.ok:
    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.fail:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
.ret_zero:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/pluggable-functions.php:50
; PhpArray* get_userdata(int64_t userid)
; ============================================================================
get_userdata:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    test r12, r12
    jz .ret_null

    cmp qword [g_cache_userdata], 0
    jne .have_cu
    call arr_new
    mov [g_cache_userdata], rax
.have_cu:
    mov rdi, [g_cache_userdata]
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .fetch_db
    mov rax, [rax + ZVAL_VAL]
    test rax, rax
    jnz .done

.fetch_db:
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .ret_null
    mov rbx, rax

    mov rdi, rbx
    call zval_array
    push rax
    mov rdi, [g_cache_userdata]
    mov rsi, r12
    mov rdx, rax
    call arr_set_int

    mov rdi, rbx
    lea rsi, [s_user_login]
    call _arr_get_str_field
    pop rdx                     ; ZVal*
    cmp qword [rax + STR_LEN], 0
    je .ret_rbx
    mov rdi, [g_cache_userdata]
    mov rsi, rax
    call arr_set_str
.ret_rbx:
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1214
; int64_t/void update_user_cache(void)
; ============================================================================
update_user_cache:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    cmp qword [g_cache_userdata], 0
    jne .have_cu
    call arr_new
    mov [g_cache_userdata], rax
.have_cu:
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_ulvl_gt0]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .ret_false
    cmp qword [rax + ARR_COUNT], 0
    je .ret_false

    mov r12, [rax + ARR_HEAD]
.loop:
    test r12, r12
    jz .ret_true
    mov rbx, [r12 + ENTRY_VAL]
    mov r13, [rbx + ZVAL_VAL]   ; user PhpArray*
    mov rdi, r13
    lea rsi, [s_ID]
    call _arr_get_int_field
    mov rdi, [g_cache_userdata]
    mov rsi, rax
    mov rdx, rbx
    call arr_set_int

    mov rdi, r13
    lea rsi, [s_user_login]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .next
    mov rdi, [g_cache_userdata]
    mov rsi, rax
    mov rdx, rbx
    call arr_set_str
.next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop

.ret_true:
    mov eax, 1
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:161 (PATCHED Patch 02)
; int64_t user_pass_ok(Str *user_login, Str *user_pass)
; ============================================================================
user_pass_ok:
    test rdi, rdi
    jz .no
    test rsi, rsi
    jz .no
    cmp qword [rdi + STR_LEN], 0
    je .no
    cmp qword [rsi + STR_LEN], 0
    je .no
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi                ; user_login
    mov rbx, rsi                ; user_pass

    ; Check cache_userdata[user_login] else get_userdatabylogin
    mov rdi, [g_cache_userdata]
    test rdi, rdi
    jz .by_login
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .by_login
    mov rax, [rax + ZVAL_VAL]
    test rax, rax
    jnz .have_ud
.by_login:
    mov rdi, r12
    call get_userdatabylogin
    test rax, rax
    jz .fail
.have_ud:
    mov rdi, rax
    lea rsi, [s_user_pass]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .fail
    mov r12, rax                ; db user_pass

    mov rdi, [rbx + STR_PTR]
    mov rsi, [rbx + STR_LEN]
    call md5_hex
    mov rdi, rax
    mov rsi, r12
    call str_eq
    add rsp, 8
    pop r12
    pop rbx
    ret
.fail:
    add rsp, 8
    pop r12
    pop rbx
.no:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions.php:176 (PATCHED Patch 02)
; int64_t get_usernumposts(int64_t userid)
; ============================================================================
get_usernumposts:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_cnt_user]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pauth]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_and_pub]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .zero
    mov rdi, rax
    mov rsi, 10
    call str_intval
    add rsp, BUF_SIZE
    pop rbx
    ret
.zero:
    xor eax, eax
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:502 (PATCHED Patch 01)
; PhpArray* get_post(int64_t post_id)
; ============================================================================
get_post:
    test rdi, rdi
    jnz .by_id
    mov rax, [g_post]
    ret
.by_id:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    lea rdi, [s_ck_posts]
    call _get_subcache
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .fetch
    mov rax, [rax + ZVAL_VAL]
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.fetch:
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .done
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_int
    pop rax
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; wpasm extension (no PHP counterpart)
; void wp_prime_posts(PhpArray* ids) -- ids: values are int (or numeric) ZVals.
; Loads every id not already in the post cache with ONE "SELECT * ... WHERE ID IN (...)"
; and caches the rows exactly as get_post() would, so later get_post()/get_permalink()
; calls for them cost no queries. Plugins use it to avoid N+1 lookups.
; ============================================================================
wp_prime_posts:
    test rdi, rdi
    jz .rv
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8       ; [0..31] sql buf, [32] scratch id
    mov r12, rdi
    lea rdi, [s_ck_posts]
    call _get_subcache
    mov r13, rax                ; post_cache
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_in]
    call buf_append_cstr
    xor ebx, ebx                ; ids appended
    mov r14, [r12 + ARR_HEAD]
.id_loop:
    test r14, r14
    jz .ids_done
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_int
    mov [rsp + BUF_SIZE], rax
    test rax, rax
    jle .id_next
    mov rdi, r13
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jnz .id_next                ; already cached
    test ebx, ebx
    jz .id_first
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
.id_first:
    lea rdi, [rsp]
    mov rsi, [rsp + BUF_SIZE]
    call buf_append_i64
    inc ebx
.id_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .id_loop
.ids_done:
    test ebx, ebx
    jz .out
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .out
    mov r14, [rax + ARR_HEAD]
.row_loop:
    test r14, r14
    jz .out
    mov rbx, [r14 + ENTRY_VAL]  ; ZVal* row
    mov rdi, [rbx + ZVAL_VAL]
    lea rsi, [s_ID]
    call _arr_get_int_field
    mov rdi, r13
    mov rsi, rax
    mov rdx, rbx
    call arr_set_int
    mov r14, [r14 + ENTRY_NEXT]
    jmp .row_loop
.out:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
.rv:
    ret

; ============================================================================
; source: wp-includes/functions.php:538 (PATCHED Patch 01)
; PhpArray* get_page(int64_t page_id)
; ============================================================================
get_page:
    test rdi, rdi
    jnz .by_id
    mov rax, [g_post]
    ret
.by_id:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    lea rdi, [s_ck_pages]
    call _get_subcache
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .fetch
    mov rax, [rax + ZVAL_VAL]
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.fetch:
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .done
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_int
    pop rax
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1059
; Str* get_page_uri(int64_t page_id)
; ============================================================================
get_page_uri:
    push rbx
    push r12
    push r13
    call get_page
    test rax, rax
    jz .empty
    mov r12, rax                ; page
    mov rdi, r12
    lea rsi, [s_post_name]
    call _arr_get_str_field
    mov rdi, rax
    call urldecode
    mov r13, rax                ; uri

    mov rdi, r12
    lea rsi, [s_post_parent]
    call _arr_get_int_field
    mov rbx, rax
    mov rdi, r12
    lea rsi, [s_ID]
    call _arr_get_int_field
    cmp rbx, rax
    je .done

.ploop:
    test rbx, rbx
    jz .done
    mov rdi, rbx
    call get_page
    test rax, rax
    jz .done
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_post_name]
    call _arr_get_str_field
    mov rdi, rax
    call urldecode
    push rax
    lea rdi, [s_slash]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov r13, rax

    mov rdi, r12
    lea rsi, [s_post_parent]
    call _arr_get_int_field
    cmp rax, rbx                ; guard against cycle
    je .done
    mov rbx, rax
    jmp .ploop

.done:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.empty:
    call str_empty
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1076 (PATCHED Patch 01)
; PhpArray* get_posts(Str *args_query)
; ============================================================================
get_posts:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [0..31]=buf, [32]=numberposts, [40]=offset, [48]=category, [56]=orderby, [64]=order

    mov r12, rdi
    call arr_new
    mov r13, rax                ; $r
    test r12, r12
    jz .defaults
    mov rdi, r12
    mov rsi, r13
    xor edx, edx
    call http_parse_str

.defaults:
    ; numberposts (default 5)
    mov rdi, r13
    lea rsi, [s_numberposts]
    call arr_get_cstr
    mov qword [rsp + 32], 5
    test rax, rax
    jz .def_off
    mov rdi, rax
    call zval_to_int
    mov [rsp + 32], rax
.def_off:
    mov rdi, r13
    lea rsi, [s_offset]
    call arr_get_cstr
    mov qword [rsp + 40], 0
    test rax, rax
    jz .def_cat
    mov rdi, rax
    call zval_to_int
    mov [rsp + 40], rax
.def_cat:
    mov rdi, r13
    lea rsi, [s_category]
    call arr_get_cstr
    mov qword [rsp + 48], 0
    test rax, rax
    jz .def_ob
    mov rdi, rax
    call zval_to_int
    mov [rsp + 48], rax
.def_ob:
    mov rdi, r13
    lea rsi, [s_orderby]
    call arr_get_cstr
    test rax, rax
    jz .use_def_ob
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    lea rdi, [s_pat_alnum_u]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r14, rax
    call str_empty
    mov rdi, r14
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    cmp qword [rax + STR_LEN], 0
    jne .set_ob
.use_def_ob:
    lea rdi, [s_post_date]
    call str_from_cstr
.set_ob:
    mov [rsp + 56], rax

    ; order: ASC or DESC
    mov rdi, r13
    lea rsi, [s_order]
    call arr_get_cstr
    test rax, rax
    jz .use_desc
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_toupper
    mov rbx, rax
    lea rdi, [s_ASC]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .use_desc
    lea rdi, [s_ASC]
    call str_from_cstr
    jmp .set_ord
.use_desc:
    lea rdi, [s_DESC]
    call str_from_cstr
.set_ord:
    mov [rsp + 64], rax

    ; $now = current_time('mysql')
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov r14, rax

    ; Build SQL
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_gp_sel]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    cmp qword [rsp + 48], 0
    je .no_p2c_from
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
.no_p2c_from:
    lea rdi, [rsp]
    lea rsi, [sql_gp_where]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gp_pub]
    call buf_append_cstr
    cmp qword [rsp + 48], 0
    je .no_p2c_where
    lea rdi, [rsp]
    lea rsi, [sql_gp_and]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gp_eq_p2c]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gp_cat_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gp_cat_col]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 48]
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
.no_p2c_where:
    lea rdi, [rsp]
    lea rsi, [sql_gp_grp]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gp_ord]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [rsp + 64]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gp_lim]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 40]
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r15, rax
    mov rdi, r15
    call update_post_caches
    mov rax, r15

    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:368 (PATCHED Patch 01)
; int64_t add_post_meta(int64_t post_id, Str *key, Str *value, int64_t unique)
; ============================================================================
add_post_meta:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; post_id
    mov r14, rcx                ; unique
    mov rdi, rsi
    test rdi, rdi
    jnz .k_ok
    call str_empty
    mov rdi, rax
.k_ok:
    call wpdb_escape
    mov r13, rax                ; key_sql
    mov rdi, rdx
    test rdi, rdi
    jnz .v_ok
    call str_empty
    mov rdi, rax
.v_ok:
    call wpdb_escape
    mov rbx, rax                ; val_sql

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init

    test r14, r14
    jz .do_ins
    lea rdi, [rsp]
    lea rsi, [sql_sel_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_and_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .ret_false

.do_ins:
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_ins_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_ins_pm]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:390 (PATCHED Patch 01)
; int64_t delete_post_meta(int64_t post_id, Str *key, Str *value)
; ============================================================================
delete_post_meta:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; post_id
    mov rdi, rsi
    test rdi, rdi
    jnz .k_ok
    call str_empty
    mov rdi, rax
.k_ok:
    call wpdb_escape
    mov r13, rax                ; key_sql
    xor r14d, r14d              ; val_sql (NULL if empty)
    test rdx, rdx
    jz .val_done
    cmp qword [rdx + STR_LEN], 0
    je .val_done
    mov rdi, rdx
    call wpdb_escape
    mov r14, rax
.val_done:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_mid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_and_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    test r14, r14
    jz .sel_end
    lea rdi, [rsp]
    lea rsi, [sql_and_mval]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
.sel_end:
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .ret_false

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_and_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    test r14, r14
    jz .del_end
    lea rdi, [rsp]
    lea rsi, [sql_and_mval]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
.del_end:
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:418 (PATCHED Patch 01)
; ZVal* get_post_meta(int64_t post_id, Str *key, int64_t single)
; ============================================================================
get_post_meta:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; post_id
    mov r13, rsi                ; key
    mov r14, rdx                ; single
    test r13, r13
    jnz .k_ok
    call str_empty
    mov r13, rax
.k_ok:
    ; Check g_cache_postmeta[post_id][key]
    mov rdi, [g_cache_postmeta]
    test rdi, rdi
    jz .fetch_db
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .fetch_db
    mov rdi, [rax + ZVAL_VAL]
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jz .fetch_db
    mov rbx, [rax + ZVAL_VAL]   ; list PhpArray*
    test r14, r14
    jz .ret_arr_zv
    mov rdi, rbx
    xor esi, esi
    call arr_get_int
    test rax, rax
    jnz .done
    call str_empty
    mov rdi, rax
    call zval_str
    jmp .done
.ret_arr_zv:
    mov rdi, rbx
    call zval_array
    jmp .done

.fetch_db:
    mov rdi, r13
    call wpdb_escape
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_mval]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_and_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_N
    call wpdb_get_results
    mov r13, rax

    call arr_new
    mov rbx, rax                ; values
    test r13, r13
    jz .ret_vals
    mov r12, [r13 + ARR_HEAD]
.mloop:
    test r12, r12
    jz .ret_vals
    mov rax, [r12 + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .mnext
    mov rdi, rbx
    mov rsi, rax
    call arr_push
.mnext:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .mloop

.ret_vals:
    test r14, r14
    jz .ret_arr_zv
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .ret_empty_str
    mov rdi, rbx
    xor esi, esi
    call arr_get_int
    jmp .done
.ret_empty_str:
    call str_empty
    mov rdi, rax
    call zval_str
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:452 (PATCHED Patch 01)
; int64_t update_post_meta(int64_t post_id, Str *key, Str *value, Str *prev_val)
; ============================================================================
update_post_meta:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16
    mov r12, rdi                ; post_id
    mov rdi, rsi
    test rdi, rdi
    jnz .k_ok
    call str_empty
    mov rdi, rax
.k_ok:
    call wpdb_escape
    mov r13, rax                ; key_sql
    mov rdi, rdx
    test rdi, rdi
    jnz .v_ok
    call str_empty
    mov rdi, rax
.v_ok:
    call wpdb_escape
    mov r14, rax                ; val_sql
    xor r15d, r15d              ; prev_sql
    test rcx, rcx
    jz .p_done
    cmp qword [rcx + STR_LEN], 0
    je .p_done
    mov rdi, rcx
    call wpdb_escape
    mov r15, rax
.p_done:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_and_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .ret_false

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_upd_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_set_mval]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    lea rsi, [sql_where_mkey]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_and_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    test r15, r15
    jz .upd_end
    lea rdi, [rsp]
    lea rsi, [sql_and_mval]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_str
.upd_end:
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov eax, 1
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _populate_postmeta_cache(PhpArray *meta_list)
_populate_postmeta_cache:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    call arr_new
    mov [g_cache_postmeta], rax
    test r12, r12
    jz .done
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    mov rax, [r13 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]   ; row PhpArray*

    mov rdi, rbx
    lea rsi, [s_post_id]
    call _arr_get_int_field
    mov r14, rax                ; mpid

    mov rdi, rbx
    lea rsi, [s_meta_key]
    call _arr_get_str_field
    mov r15, rax                ; mkey

    mov rdi, rbx
    lea rsi, [s_meta_value]
    call arr_get_cstr
    push rax                    ; mval ZVal*

    ; Ensure g_cache_postmeta[mpid] exists
    mov rdi, [g_cache_postmeta]
    mov rsi, r14
    call arr_get_int
    test rax, rax
    jnz .have_pid
    call arr_new
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, [g_cache_postmeta]
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    pop rbx                     ; pid_map
    jmp .chk_key
.have_pid:
    mov rbx, [rax + ZVAL_VAL]

.chk_key:
    mov rdi, rbx
    mov rsi, r15
    call arr_get_str
    test rax, rax
    jnz .have_k
    call arr_new
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, r15
    mov rdx, rax
    call arr_set_str
    pop rbx                     ; val_list
    jmp .push_val
.have_k:
    mov rbx, [rax + ZVAL_VAL]
.push_val:
    pop rsi                     ; mval ZVal*
    test rsi, rsi
    jz .next
    mov rdi, rbx
    call arr_push
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/template-functions-post.php:180
; PhpArray* get_post_custom(int64_t post_id)
; ============================================================================
get_post_custom:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    test r12, r12
    jnz .have_id
    mov r12, [g_id]
.have_id:
    mov rdi, [g_cache_postmeta]
    test rdi, rdi
    jz .fetch
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .fetch
    mov rax, [rax + ZVAL_VAL]
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.fetch:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_pm_all]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_order_pm]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jz .ret_null
    mov rdi, rax
    call _populate_postmeta_cache
    mov rdi, [g_cache_postmeta]
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .ret_null
    mov rax, [rax + ZVAL_VAL]
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1207
; void update_category_cache(void)
; ============================================================================
update_category_cache:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    call arr_new
    mov [g_cache_categories], rax

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .done

    mov r12, [rax + ARR_HEAD]
.loop:
    test r12, r12
    jz .done
    mov rbx, [r12 + ENTRY_VAL]
    mov rdi, [rbx + ZVAL_VAL]
    lea rsi, [s_cat_ID]
    call _arr_get_int_field
    mov rdi, [g_cache_categories]
    mov rsi, rax
    mov rdx, rbx
    call arr_set_int
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1133
; void update_post_category_cache(Str *post_ids_csv)
; ============================================================================
update_post_category_cache:
    test rdi, rdi
    jz .ret_void
    cmp qword [rdi + STR_LEN], 0
    je .ret_void
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; post_ids csv Str*

    cmp qword [g_cache_postcats], 0
    jne .have_pc
    call arr_new
    mov [g_cache_postcats], rax
.have_pc:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_p2c]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_p2c]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax

    cmp qword [g_cache_categories], 0
    jne .have_cc
    call update_category_cache
.have_cc:
    test r12, r12
    jz .done
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    mov rax, [r13 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    lea rsi, [s_post_id]
    call _arr_get_int_field
    mov r14, rax                ; post_id
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _arr_get_int_field
    mov rbx, rax                ; cat_ID

    ; Ensure g_cache_postcats[post_id] exists
    mov rdi, [g_cache_postcats]
    mov rsi, r14
    call arr_get_int
    test rax, rax
    jnz .have_p
    call arr_new
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, [g_cache_postcats]
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    pop r14                     ; pcat_arr
    jmp .set_cat
.have_p:
    mov r14, [rax + ZVAL_VAL]
.set_cat:
    mov rdi, [g_cache_categories]
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jz .next
    mov rdi, r14
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_void:
    ret

; ============================================================================
; source: wp-includes/functions.php:1156
; void update_post_caches(PhpArray *posts)
; ============================================================================
update_post_caches:
    test rdi, rdi
    jz .ret_void
    cmp qword [rdi + ARR_COUNT], 0
    je .ret_void
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 16      ; [0..31]=sql buf, [32]=post_id_list Str*

    mov r12, rdi
    lea rdi, [s_ck_posts]
    call _get_subcache
    mov r13, rax                ; post_cache

    ; Build comma-separated post_id_list and populate post_cache
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    mov r14, [r12 + ARR_HEAD]
    xor ebx, ebx
.id_loop:
    test r14, r14
    jz .ids_done
    mov rax, [r14 + ENTRY_VAL]
    push rax
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_ID]
    call _arr_get_int_field
    pop rdx                     ; ZVal* post
    push rax
    mov rdi, r13
    mov rsi, rax
    call arr_set_int
    pop rax
    test ebx, ebx
    jz .no_c
    push rax
    lea rdi, [rsp + 8]
    mov esi, ','
    call buf_append_byte
    pop rax
.no_c:
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_i64
    inc ebx
    mov r14, [r14 + ENTRY_NEXT]
    jmp .id_loop

.ids_done:
    lea rdi, [rsp]
    call buf_to_str
    mov [rsp + 32], rax         ; post_id_list

    mov rdi, rax
    call update_post_category_cache

    ; Comment counts (use a fresh StrBuf so post_id_list in [rsp+32] is NOT overwritten!)
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_ccount]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_lj_comments]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_on_comments]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_grp_id]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .do_meta
    mov r12, rax
    lea rdi, [s_ck_ccounts]
    call _get_subcache
    mov r13, rax
    mov r14, [r12 + ARR_HEAD]
.cc_loop:
    test r14, r14
    jz .do_meta
    mov rax, [r14 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    lea rsi, [s_ID]
    call _arr_get_int_field
    push rax
    mov rdi, rbx
    lea rsi, [s_ccount]
    call arr_get_cstr
    pop rsi
    test rax, rax
    jz .cc_next
    mov rdi, r13
    mov rdx, rax
    call arr_set_int
.cc_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .cc_loop

.do_meta:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_pm_all]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pid_in]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_order_pm_in]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jz .done
    mov rdi, rax
    call _populate_postmeta_cache

.done:
    add rsp, BUF_SIZE + 16
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_void:
    ret

; ============================================================================
; source: wp-includes/functions.php:576
; PhpArray* get_category(int64_t cat_id)
; ============================================================================
get_category:
    test rdi, rdi
    jz .ret_null
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    cmp qword [g_cache_categories], 0
    jne .have_cc
    call update_category_cache
.have_cc:
    mov rdi, [g_cache_categories]
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .fetch
    mov rax, [rax + ZVAL_VAL]
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.fetch:
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_catid_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .done
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, [g_cache_categories]
    mov rsi, r12
    mov rdx, rax
    call arr_set_int
    pop rax
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    ret

; source: wp-includes/functions.php:611
; Str* get_catname(int64_t cat_id)
get_catname:
    call get_category
    test rax, rax
    jz str_empty
    mov rdi, rax
    lea rsi, [s_cat_name]
    jmp _arr_get_str_field

; ============================================================================
; source: wp-includes/template-functions-category.php:3
; PhpArray* get_the_category(int64_t post_id_or_0)
; ============================================================================
get_the_category:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jnz .have_id
    mov rdi, [g_post]
    lea rsi, [s_ID]
    call _arr_get_int_field
    mov r12, rax
.have_id:
    test r12, r12
    jz .empty_arr
    mov rdi, [g_cache_postcats]
    test rdi, rdi
    jz .load
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jnz .have_list
.load:
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call update_post_category_cache
    mov rdi, [g_cache_postcats]
    test rdi, rdi
    jz .empty_arr
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .empty_arr
.have_list:
    mov rdi, [rax + ZVAL_VAL]
    call arr_values
    add rsp, 8
    pop r12
    pop rbx
    ret
.empty_arr:
    call arr_new
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/template-functions-category.php:109
; Str* get_category_parents(int64_t id, int64_t link, Str *sep, int64_t nicename)
; ============================================================================
get_category_parents:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32]=nicename, [40]=sprintf arg

    mov r12, rdi                ; id
    mov r13, rsi                ; link
    mov r14, rdx                ; sep
    mov [rsp + 32], rcx         ; nicename
    test r14, r14
    jnz .sep_ok
    lea rdi, [s_slash]
    call str_from_cstr
    mov r14, rax
.sep_ok:
    mov rdi, r12
    call get_category
    test rax, rax
    jz .empty
    mov r15, rax                ; parent cat

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init

    ; Recurse on category_parent if non-zero
    mov rdi, r15
    lea rsi, [s_category_parent]
    call _arr_get_int_field
    test rax, rax
    jz .no_par
    cmp rax, r12
    je .no_par
    mov rdi, rax
    mov rsi, r13
    mov rdx, r14
    mov rcx, [rsp + 32]
    call get_category_parents
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.no_par:
    ; name = nicename ? category_nicename : cat_name
    mov rdi, r15
    cmp qword [rsp + 32], 0
    jne .use_nice
    lea rsi, [s_cat_name]
    jmp .get_nm
.use_nice:
    lea rsi, [s_category_nicename]
.get_nm:
    call _arr_get_str_field
    mov rbx, rax                ; name

    test r13, r13
    jz .no_link
    ; '<a href="' . get_category_link(0, cat_ID, 0) . '" title="' . sprintf(__("View all posts in %s"), cat_name) . '">' . name . '</a>' . sep
    lea rdi, [rsp]
    lea rsi, [s_cat_a1]
    call buf_append_cstr
    mov rdi, r15
    lea rsi, [s_cat_ID]
    call _arr_get_int_field
    xor edi, edi
    mov rsi, rax
    xor edx, edx
    call get_category_link
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_cat_a2]
    call buf_append_cstr
    mov rdi, r15
    lea rsi, [s_cat_name]
    call _arr_get_str_field
    mov rdi, rax
    call zval_str
    mov [rsp + 40], rax
    lea rdi, [s_cat_title_fmt]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp + 40]
    mov rdx, 1
    call rt_sprintf
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_cat_a3]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_cat_a4]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    jmp .done

.no_link:
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str

.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.empty:
    call str_empty
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/template-functions-category.php:126
; Str* get_category_children(int64_t id, Str *before, Str *after)
; ============================================================================
get_category_children:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    mov r12, rdi                ; id
    mov r13, rsi                ; before
    mov r14, rdx                ; after
    test r13, r13
    jnz .b_ok
    lea rdi, [s_slash]
    call str_from_cstr
    mov r13, rax
.b_ok:
    test r14, r14
    jnz .a_ok
    call str_empty
    mov r14, rax
.a_ok:
    cmp qword [g_cache_categories], 0
    jne .have_cc
    call update_category_cache
.have_cc:
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init

    mov rax, [g_cache_categories]
    test rax, rax
    jz .done
    mov r15, [rax + ARR_HEAD]
.loop:
    test r15, r15
    jz .done
    mov rax, [r15 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    lea rsi, [s_category_parent]
    call _arr_get_int_field
    cmp rax, r12
    jne .next
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _arr_get_int_field
    mov rbx, rax
    cmp rbx, r12
    je .next
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, r14
    call get_category_children
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .loop
.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:109
; Str* get_lastpostdate(Str *timezone)
; ============================================================================
get_lastpostdate:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    test r12, r12
    jnz .tz_ok
    lea rdi, [s_server]
    call str_from_cstr
    mov r12, rax
.tz_ok:
    lea rdi, [s_ck_lpd]
    call _get_subcache
    mov r13, rax
    mov rdi, r13
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .fetch
    mov rdi, rax
    call zval_to_str
    jmp .done
.fetch:
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1                  ; gmt = 1
    call current_time
    mov r14, rax                ; $now

    mov rdi, r12
    call str_tolower
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init

    lea rdi, [s_gmt]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_blog
    lea rsi, [sql_lpd_gmt]
    jmp .build_sql
.chk_blog:
    lea rdi, [s_blog]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .use_srv
    lea rsi, [sql_lpd_blog]
    jmp .build_sql
.use_srv:
    lea rsi, [sql_lpd_srv]
.build_sql:
    lea rdi, [rsp]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_lpd_where]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_lpd_ord]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .cache_it
    call str_empty
.cache_it:
    mov rbx, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r13
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:133
; Str* get_lastpostmodified(Str *timezone)
; ============================================================================
get_lastpostmodified:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    test r12, r12
    jnz .tz_ok
    lea rdi, [s_server]
    call str_from_cstr
    mov r12, rax
.tz_ok:
    lea rdi, [s_ck_lpm]
    call _get_subcache
    mov r13, rax
    mov rdi, r13
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .fetch
    mov rdi, rax
    call zval_to_str
    jmp .done
.fetch:
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    call current_time
    mov r14, rax

    mov rdi, r12
    call str_tolower
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init

    lea rdi, [s_gmt]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_blog
    lea rsi, [sql_lpm_gmt]
    jmp .build_sql
.chk_blog:
    lea rdi, [s_blog]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .use_srv
    lea rsi, [sql_lpm_blog]
    jmp .build_sql
.use_srv:
    lea rsi, [sql_lpm_srv]
.build_sql:
    lea rdi, [rsp]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_lpm_where]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_lpm_ord]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .cmp_lpd
    call str_empty
.cmp_lpd:
    mov rbx, rax                ; lastpostmodified
    mov rdi, r12
    call get_lastpostdate
    mov r14, rax                ; lastpostdate
    mov rdi, r14
    mov rsi, rbx
    call str_cmp
    cmp rax, 0
    jle .cache_it
    mov rbx, r14
.cache_it:
    mov rdi, rbx
    call zval_str
    mov rdi, r13
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-settings.php:42 & wp-includes/functions.php:629
; Queries & timers
; ============================================================================
get_num_queries:
    mov rax, [g_wpdb + WPDB_NUM_QUERIES]
    ret

timer_start:
    lea rdi, [g_timestart_sec]
    xor esi, esi
    jmp sys_gettimeofday

timer_stop:
    push rbx
    push r12
    push r13
    sub rsp, 32                 ; [0]=end_sec, [8]=end_usec, [16]=double elapsed
    mov r12, rdi                ; display
    mov r13, rsi                ; precision
    test r13, r13
    jnz .prec_ok
    mov r13, 3
.prec_ok:
    lea rdi, [rsp]
    xor esi, esi
    call sys_gettimeofday
    mov rax, [rsp]
    sub rax, [g_timestart_sec]
    cvtsi2sd xmm0, rax
    mov rax, [rsp + 8]
    sub rax, [g_timestart_usec]
    cvtsi2sd xmm1, rax
    divsd xmm1, [c_1e6]
    addsd xmm0, xmm1
    movsd [rsp + 16], xmm0

    lea rdi, [s_dot]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_comma]
    call str_from_cstr
    movsd xmm0, [rsp + 16]
    mov rdi, r13
    mov rsi, rbx
    mov rdx, rax
    call rt_number_format
    mov rbx, rax
    test r12, r12
    jz .done
    mov rdi, rbx
    call http_echo
.done:
    mov rax, rbx
    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1868 & functions-formatting.php:521
; Quoting & slash helpers
; ============================================================================
add_magic_quotes:
    test rdi, rdi
    jz .ret_null
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    mov rbx, [r13 + ENTRY_VAL]
    test rbx, rbx
    jz .next
    mov rax, [rbx + ZVAL_TYPE]
    cmp rax, Z_ARRAY
    je .rec_arr
    cmp rax, Z_STR
    jne .next
    mov rdi, [rbx + ZVAL_VAL]
    call str_addslashes
    mov [rbx + ZVAL_VAL], rax
    jmp .next
.rec_arr:
    mov rdi, [rbx + ZVAL_VAL]
    call add_magic_quotes
    mov [rbx + ZVAL_VAL], rax
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    ret

; source: wp-includes/functions-formatting.php:521
; Str* addslashes_gpc(Str *gpc) — magic_quotes_gpc = On -> returns unchanged
addslashes_gpc:
    mov rax, rdi
    ret

; source: wp-includes/functions.php (recursive stripslashes)
; ZVal* stripslashes_deep(ZVal *value)
stripslashes_deep:
    test rdi, rdi
    jz .ret_null
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_STR
    je .do_str
    cmp rax, Z_ARRAY
    je .do_arr
    mov rax, rdi
    ret
.do_str:
    push rbx
    mov rdi, [rdi + ZVAL_VAL]
    call str_stripslashes
    mov rdi, rax
    call zval_str
    pop rbx
    ret
.do_arr:
    push rbx
    push r12
    push r13
    mov r12, [rdi + ZVAL_VAL]
    call arr_new
    mov r13, rax
    mov rbx, [r12 + ARR_HEAD]
.aloop:
    test rbx, rbx
    jz .adone
    mov rdi, [rbx + ENTRY_VAL]
    call stripslashes_deep
    mov rdx, rax
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    je .set_s
    mov rdi, r13
    mov rsi, [rbx + ENTRY_KEY_INT]
    call arr_set_int
    jmp .anext
.set_s:
    mov rdi, r13
    mov rsi, [rbx + ENTRY_KEY_STR]
    call arr_set_str
.anext:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .aloop
.adone:
    mov rdi, r13
    call zval_array
    pop r13
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    ret

; ============================================================================
; source: wp-blog-header.php & wp-includes/functions.php:616
; HTTP Status, Nocache & Gzip
; ============================================================================
status_header:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi

    lea rbx, [s_st_200]
    cmp r12, 200
    je .emit
    lea rbx, [s_st_301]
    cmp r12, 301
    je .emit
    lea rbx, [s_st_302]
    cmp r12, 302
    je .emit
    lea rbx, [s_st_304]
    cmp r12, 304
    je .emit
    lea rbx, [s_st_400]
    cmp r12, 400
    je .emit
    lea rbx, [s_st_401]
    cmp r12, 401
    je .emit
    lea rbx, [s_st_403]
    cmp r12, 403
    je .emit
    lea rbx, [s_st_404]
    cmp r12, 404
    je .emit
    lea rbx, [s_st_405]
    cmp r12, 405
    je .emit
    lea rbx, [s_st_410]
    cmp r12, 410
    je .emit
    lea rbx, [s_st_500]
    cmp r12, 500
    je .emit
    lea rbx, [s_st_503]
    cmp r12, 503
    je .emit
    ; Unknown code: emit "Status: <code>"
    lea rdi, [rsp]
    mov rsi, 32
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_st_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    mov rdx, r12
    call http_header
    jmp .done

.emit:
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_st_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    mov rdx, r12
    call http_header
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

nocache_headers:
    sub rsp, BUF_SIZE + 8
    lea rdi, [s_nc_exp]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_nc_lm]
    call buf_append_cstr
    call rt_time
    push rax
    lea rdi, [s_fmt_http_date]
    call str_from_cstr
    mov rdi, rax
    pop rsi
    call rt_gmdate
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_nc_gmt]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_nc_cc]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_nc_pr]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    add rsp, BUF_SIZE + 8
    ret

; source: wp-includes/functions.php:616
gzip_compression:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions.php:715-763
; Footnote & XML-RPC post metadata helpers
; ============================================================================
make_url_footnote:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [0..31]=links_summary buf, [32]=matches0, [40]=matches2, [48]=matches4, [56]=i, [64]=tmp_buf(16B)

    mov r12, rdi                ; content
    call arr_new
    mov r13, rax                ; matches
    lea rdi, [s_pat_footnote]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    test rax, rax
    jle .strip_only

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte

    mov rdi, r13
    xor esi, esi
    call arr_get_int
    mov rax, [rax + ZVAL_VAL]
    mov r14, [rax + ARR_HEAD]   ; m[0]
    mov rdi, r13
    mov rsi, 2
    call arr_get_int
    mov rax, [rax + ZVAL_VAL]
    mov r15, [rax + ARR_HEAD]   ; m[2]
    mov rdi, r13
    mov rsi, 4
    call arr_get_int
    mov rax, [rax + ZVAL_VAL]
    mov rbx, [rax + ARR_HEAD]   ; m[4]
    mov qword [rsp + 56], 0

.floop:
    test r14, r14
    jz .fdone
    inc qword [rsp + 56]
    ; link_number = "[" . i . "]"
    sub rsp, BUF_SIZE
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, '['
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [rsp + BUF_SIZE + 56]
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, ']'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE
    push rax                    ; repl = link_text . ' [' . i . ']'
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    pop rsi
    mov rdx, r12
    call str_replace
    mov r12, rax

    ; link_url: if strtolower(substr(url,0,7)) != 'http://' prepend home
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    mov [rsp + 32], rax
    mov rdi, rax
    xor esi, esi
    mov rdx, 7
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call str_tolower
    push rax
    lea rdi, [s_http_pre]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .app_sum
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .app_sum
    mov rdi, rax
    mov rsi, [rsp + 32]
    call str_concat
    mov [rsp + 32], rax

.app_sum:
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, '['
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [rsp + 56]
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, ']'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str

    mov r14, [r14 + ENTRY_NEXT]
    mov r15, [r15 + ENTRY_NEXT]
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .floop

.fdone:
    mov rdi, r12
    xor esi, esi
    call str_strip_tags
    mov r12, rax
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, r12
    mov rsi, rax
    call str_concat
    jmp .ret
.strip_only:
    mov rdi, r12
    xor esi, esi
    call str_strip_tags
.ret:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:735
xmlrpc_getposttitle:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    call arr_new
    mov rbx, rax
    lea rdi, [s_pat_xtitle]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .empty
    mov rdi, rbx
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    call str_empty
    mov rbx, rax
    lea rdi, [s_pat_xtitle_o]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
    lea rdi, [s_pat_xtitle_c]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret
.empty:
    call str_empty
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:747
xmlrpc_getpostcategory:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jz .empty
    call arr_new
    mov rbx, rax
    lea rdi, [s_pat_xcat]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .empty
    mov rdi, rbx
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    lea rdi, [s_comma]
    call str_from_cstr
    mov rbx, rax
    mov rdi, r12
    mov rsi, rbx
    call str_trim
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_explode
    add rsp, 8
    pop r12
    pop rbx
    ret
.empty:
    call arr_new
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:758
xmlrpc_removepostdata:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    call str_empty
    mov rbx, rax
    lea rdi, [s_pat_xtitle]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
    lea rdi, [s_pat_xcat]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    xor esi, esi
    call str_trim
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1879 (PATCHED Patch 04 — SSRF Protection)
; int64_t wp_validate_remote_url(Str *uri)
; Helper _resolve_ipv4(Str *host) -> uint32_t net-order IPv4, or 0 if unresolvable
; ============================================================================
_resolve_ipv4:
    test rdi, rdi
    jz .fail
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24
    mov r12, rdi

    ; Try literal IPv4 a.b.c.d
    call arr_new
    mov r13, rax
    lea rdi, [s_pat_ipv4]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call regex_match_pat
    test rax, rax
    jz .try_hosts

    xor r14d, r14d              ; result net-order
    mov rbx, 1
.oct_loop:
    cmp rbx, 5
    je .ret_ip
    mov rdi, r13
    mov rsi, rbx
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    cmp rax, 255
    ja .fail_pop
    mov ecx, ebx
    dec ecx
    shl ecx, 3
    shl eax, cl
    or r14d, eax
    inc rbx
    jmp .oct_loop
.ret_ip:
    mov eax, r14d
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.try_hosts:
    ; Check /etc/hosts for host -> IPv4
    lea rdi, [s_etc_hosts]
    call sys_read_file_all
    test rax, rax
    jz .fail_pop
    mov r13, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov r13, [rax + ARR_HEAD]
.hline:
    test r13, r13
    jz .fail_pop
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .hnext
    mov rcx, [rax + STR_PTR]
    cmp byte [rcx], '#'
    je .hnext
    ; Split by space/tab: token 0 is IP, rest are hostnames
    mov rbx, rax
    lea rdi, [s_pat_ws_dedup]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, -1
    mov rcx, PREG_SPLIT_NO_EMPTY
    call regex_split
    mov r14, [rax + ARR_HEAD]
    test r14, r14
    jz .hnext
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov [rsp], rax              ; candidate IP Str*
    mov r14, [r14 + ENTRY_NEXT]
.htok:
    test r14, r14
    jz .hnext
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    mov rsi, r12
    call str_ieq
    test rax, rax
    jnz .found_host
    mov r14, [r14 + ENTRY_NEXT]
    jmp .htok
.hnext:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .hline
.found_host:
    mov rdi, [rsp]
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ; Parse IPv4 literal only (no recursion into /etc/hosts)
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24
    mov r12, rdi
    call arr_new
    mov r13, rax
    lea rdi, [s_pat_ipv4]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call regex_match_pat
    test rax, rax
    jz .fail_pop
    xor r14d, r14d
    mov rbx, 1
    jmp .oct_loop

.fail_pop:
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
.fail:
    xor eax, eax
    ret

wp_validate_remote_url:
    test rdi, rdi
    jz .no
    cmp qword [rdi + STR_LEN], 0
    je .no
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov r12, rdi

    ; Reject \r, \n, \0 anywhere in uri
    mov rcx, [r12 + STR_LEN]
    mov rdx, [r12 + STR_PTR]
    xor eax, eax
.ctrl_chk:
    cmp rax, rcx
    jae .do_parse
    movzx ebx, byte [rdx + rax]
    cmp bl, 13
    je .fail
    cmp bl, 10
    je .fail
    test bl, bl
    jz .fail
    inc rax
    jmp .ctrl_chk

.do_parse:
    mov rdi, r12
    call parse_url
    test rax, rax
    jz .fail
    mov r13, rax

    ; scheme must be http or https
    mov rdi, r13
    lea rsi, [s_scheme]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .fail
    mov rdi, rax
    call str_tolower
    mov rbx, rax
    lea rdi, [s_http]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .scheme_ok
    lea rdi, [s_https]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .fail
.scheme_ok:

    ; Reject user or pass
    mov rdi, r13
    lea rsi, [s_user]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    jne .fail
    mov rdi, r13
    lea rsi, [s_pass]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    jne .fail

    ; If port is set, must be 80 or 443
    mov rdi, r13
    lea rsi, [s_port]
    call arr_get_cstr
    test rax, rax
    jz .port_ok
    mov rdi, rax
    call zval_to_int
    cmp rax, 80
    je .port_ok
    cmp rax, 443
    jne .fail
.port_ok:

    ; Host checks
    mov rdi, r13
    lea rsi, [s_host]
    call _arr_get_str_field
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call str_tolower
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .fail

    ; Reject localhost, ':', leading '['
    lea rdi, [s_localhost]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .fail
    mov rax, [rbx + STR_PTR]
    cmp byte [rax], '['
    je .fail
    lea rdi, [s_colon]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .fail

    ; Reject .local, .localhost, .internal
    lea rdi, [s_pat_bad_tld]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .fail

    ; Resolve IPv4 and check RFC1918 / reserved blocks
    mov rdi, rbx
    call _resolve_ipv4
    test eax, eax
    jz .fail
    ; eax = a | (b<<8) | (c<<16) | (d<<24)
    movzx ecx, al               ; a
    movzx edx, ah               ; b
    test ecx, ecx
    jz .fail
    cmp ecx, 10
    je .fail
    cmp ecx, 127
    je .fail
    cmp ecx, 224
    jae .fail
    cmp ecx, 100
    jne .chk_169
    cmp edx, 64
    jb .ok
    cmp edx, 127
    jbe .fail
.chk_169:
    cmp ecx, 169
    jne .chk_172
    cmp edx, 254
    je .fail
.chk_172:
    cmp ecx, 172
    jne .chk_192
    cmp edx, 16
    jb .ok
    cmp edx, 31
    jbe .fail
.chk_192:
    cmp ecx, 192
    jne .ok
    cmp edx, 168
    je .fail

.ok:
    mov eax, 1
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
.no:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions.php:1924 (PATCHED Patch 04)
; Str* wp_remote_fopen(Str *uri)
; ============================================================================
wp_remote_fopen:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [0..31]=buf, [32]=timeval(16B), [48]=parts

    mov r12, rdi
    call wp_validate_remote_url
    test rax, rax
    jz .fail

    mov rdi, r12
    call parse_url
    test rax, rax
    jz .fail
    mov [rsp + 48], rax
    mov r13, rax

    mov rdi, r13
    lea rsi, [s_host]
    call _arr_get_str_field
    mov r14, rax                ; host
    mov rdi, r14
    call _resolve_ipv4
    test eax, eax
    jz .fail
    mov r15d, eax               ; ipv4

    mov rdi, r13
    lea rsi, [s_port]
    call _arr_get_int_field
    test rax, rax
    jnz .have_port
    mov eax, 80
.have_port:
    mov edi, r15d
    mov rsi, rax
    call tcp_connect_ipv4
    test rax, rax
    js .fail
    mov rbx, rax                ; sockfd

    ; Set 5s rcv/snd timeout
    mov qword [rsp + 32], 5
    mov qword [rsp + 40], 0
    mov rdi, rbx
    mov rsi, SOL_SOCKET
    mov rdx, SO_RCVTIMEO
    lea rcx, [rsp + 32]
    mov r8, 16
    call sys_setsockopt
    mov rdi, rbx
    mov rsi, SOL_SOCKET
    mov rdx, SO_SNDTIMEO
    lea rcx, [rsp + 32]
    mov r8, 16
    call sys_setsockopt

    ; Build GET request
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_get_sp]
    call buf_append_cstr
    mov rdi, r13
    lea rsi, [s_path]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    jne .app_path
    lea rdi, [s_slash]
    call str_from_cstr
.app_path:
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    mov rdi, r13
    lea rsi, [s_query]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .no_q
    push rax
    lea rdi, [rsp + 8]
    mov esi, '?'
    call buf_append_byte
    pop rsi
    lea rdi, [rsp]
    call buf_append_str
.no_q:
    lea rdi, [rsp]
    lea rsi, [s_http10_host]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_conn_close]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str

    mov rdi, rbx
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all
    test rax, rax
    js .close_fail

    ; Read up to 153600 + 8192 bytes (headers + max 150 KiB body)
    lea rdi, [rsp]
    call buf_clear
    mov rdi, 4096
    call req_alloc
    mov r14, rax                ; tmp read buf
.rloop:
    cmp qword [rsp + BUF_LEN], 161792
    jae .rdone
    mov rdi, rbx
    mov rsi, r14
    mov rdx, 4096
    call sys_read
    cmp rax, 0
    jle .rdone
    lea rdi, [rsp]
    mov rsi, r14
    mov rdx, rax
    call buf_append
    jmp .rloop
.rdone:
    mov rdi, rbx
    call sys_close

    lea rdi, [rsp]
    call buf_to_str
    mov r12, rax
    ; Strip HTTP headers up to \r\n\r\n
    lea rdi, [s_crlf2]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .cap_body
    lea rsi, [rax + 4]
    mov rdi, r12
    mov rdx, 153600
    mov ecx, 1
    call str_substr
    jmp .done
.cap_body:
    mov rdi, r12
    xor esi, esi
    mov rdx, 153600
    mov ecx, 1
    call str_substr
.done:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.close_fail:
    mov rdi, rbx
    call sys_close
.fail:
    xor eax, eax
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:837 (PATCHED Patch 04)
; PhpArray* wp_get_http_headers(Str *url, int64_t red)
; ============================================================================
wp_get_http_headers:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48

    mov r12, rdi
    call wp_validate_remote_url
    test rax, rax
    jz .fail
    mov rdi, r12
    call parse_url
    test rax, rax
    jz .fail
    mov r13, rax

    mov rdi, r13
    lea rsi, [s_host]
    call _arr_get_str_field
    mov r14, rax
    mov rdi, r14
    call _resolve_ipv4
    test eax, eax
    jz .fail
    mov r15d, eax

    mov rdi, r13
    lea rsi, [s_port]
    call _arr_get_int_field
    test rax, rax
    jnz .have_p
    mov eax, 80
.have_p:
    mov edi, r15d
    mov rsi, rax
    call tcp_connect_ipv4
    test rax, rax
    js .fail
    mov rbx, rax

    mov qword [rsp + 32], 3
    mov qword [rsp + 40], 0
    mov rdi, rbx
    mov rsi, SOL_SOCKET
    mov rdx, SO_RCVTIMEO
    lea rcx, [rsp + 32]
    mov r8, 16
    call sys_setsockopt

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_head_sp]
    call buf_append_cstr
    mov rdi, r13
    lea rsi, [s_path]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    jne .hp
    lea rdi, [s_slash]
    call str_from_cstr
.hp:
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    mov rdi, r13
    lea rsi, [s_query]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .hq_done
    push rax
    lea rdi, [rsp + 8]
    mov esi, '?'
    call buf_append_byte
    pop rsi
    lea rdi, [rsp]
    call buf_append_str
.hq_done:
    lea rdi, [rsp]
    lea rsi, [s_http11_host]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rbx
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all

    lea rdi, [rsp]
    call buf_clear
    mov rdi, 2048
    call req_alloc
    mov r14, rax
.hrloop:
    cmp qword [rsp + BUF_LEN], 16384
    jae .hrdone
    mov rdi, rbx
    mov rsi, r14
    mov rdx, 2048
    call sys_read
    cmp rax, 0
    jle .hrdone
    lea rdi, [rsp]
    mov rsi, r14
    mov rdx, rax
    call buf_append
    lea rdi, [rsp]
    call buf_to_str
    push rax
    lea rdi, [s_crlf2]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .hrdone
    jmp .hrloop
.hrdone:
    mov rdi, rbx
    call sys_close

    lea rdi, [rsp]
    call buf_to_str
    mov r12, rax                ; response

    call arr_new
    mov r13, rax                ; headers
    call arr_new
    mov r14, rax                ; matches
    lea rdi, [s_pat_hdr_line]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r12
    mov rdx, r14
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    test rax, rax
    jle .parse_code

    mov rdi, r14
    mov rsi, 1
    call arr_get_int
    mov rbx, [rax + ZVAL_VAL]
    mov rbx, [rbx + ARR_HEAD]
    mov rdi, r14
    mov rsi, 2
    call arr_get_int
    mov r15, [rax + ZVAL_VAL]
    mov r15, [r15 + ARR_HEAD]
.hmloop:
    test rbx, rbx
    jz .parse_code
    test r15, r15
    jz .parse_code
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    call str_tolower
    mov rdi, r13
    mov rsi, rax
    mov rdx, [r15 + ENTRY_VAL]
    call arr_set_str
    mov rbx, [rbx + ENTRY_NEXT]
    mov r15, [r15 + ENTRY_NEXT]
    jmp .hmloop

.parse_code:
    call arr_new
    mov r14, rax
    lea rdi, [s_pat_http_code]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r14
    call regex_match_pat
    test rax, rax
    jz .ret_hdrs
    mov rdi, r14
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .ret_hdrs
    mov rdi, r13
    lea rsi, [s_response]
    mov rdx, rax
    call arr_set_cstr
.ret_hdrs:
    mov rax, r13
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:789 (PATCHED Patch 01)
; void do_enclose(Str *content, int64_t post_ID)
; ============================================================================
do_enclose:
    test rdi, rdi
    jz .ret_void
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; [0..31]=buf, [32]=pung, [40]=post_links

    mov r12, rdi                ; content
    mov r13, rsi                ; post_ID

    mov rdi, r13
    call get_enclosed
    mov [rsp + 32], rax         ; pung

    call arr_new
    mov r14, rax                ; matches
    lea rdi, [s_pat_enclose_url]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .done
    mov rdi, rax
    mov rsi, r12
    mov rdx, r14
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    test rax, rax
    jle .done

    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov r15, [rax + ZVAL_VAL]
    mov r15, [r15 + ARR_HEAD]
.eloop:
    test r15, r15
    jz .done
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax                ; url
    cmp qword [rbx + STR_LEN], 0
    je .enext

    ; Check not in pung
    mov rdi, [r15 + ENTRY_VAL]
    mov rsi, [rsp + 32]
    xor edx, edx
    call arr_in_array
    test rax, rax
    jnz .enext

    ; parse_url: must have query OR path not '/' and not ''
    mov rdi, rbx
    call parse_url
    test rax, rax
    jz .enext
    push rax
    mov rdi, rax
    lea rsi, [s_query]
    call arr_get_cstr
    pop rdi
    test rax, rax
    jnz .check_db
    lea rsi, [s_path]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .enext
    cmp qword [rax + STR_LEN], 1
    jne .check_db
    mov rcx, [rax + STR_PTR]
    cmp byte [rcx], '/'
    je .enext

.check_db:
    mov rdi, rbx
    call wpdb_escape
    mov r14, rax                ; url_sql
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_enc_chk]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_enc_like]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_enc_like_end]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .enext

    ; Fetch headers (SSRF-safe)
    mov rdi, rbx
    xor esi, esi
    call wp_get_http_headers
    test rax, rax
    jz .enext
    mov r14, rax
    mov rdi, r14
    lea rsi, [s_content_type]
    call _arr_get_str_field
    mov [rsp + 48], rax         ; content-type
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, [rsp + 48]
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jle .enext
    mov rdi, [rsp + 48]
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov [rsp + 56], rax         ; prefix type
    lea rdi, [s_video]
    call str_from_cstr
    mov rdi, [rsp + 56]
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_enc_ins
    lea rdi, [s_audio]
    call str_from_cstr
    mov rdi, [rsp + 56]
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .enext

.do_enc_ins:
    mov rdi, r14
    lea rsi, [s_content_len]
    call _arr_get_int_field
    mov r14, rax                ; len
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, [rsp + 48]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_escape
    mov r14, rax

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_ins_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_enc_ins]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_enc_mid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.enext:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .eloop
.done:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_void:
    ret

; ============================================================================
; source: wp-includes/functions-post.php:553
; void do_trackbacks(int64_t post_id)
; ============================================================================
do_trackbacks:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [0]=excerpt, [8]=post_title

    mov r12, rdi                ; post_id
    call get_post
    test rax, rax
    jz .done
    mov r13, rax                ; post

    mov rdi, r12
    call get_to_ping
    test rax, rax
    jz .done
    cmp qword [rax + ARR_COUNT], 0
    je .done
    mov r14, rax                ; to_ping

    mov rdi, r12
    call get_pung
    mov r15, rax                ; pinged

    ; excerpt
    mov rdi, r13
    lea rsi, [s_post_excerpt]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    jne .flt_exc
    mov rdi, r13
    lea rsi, [s_post_content]
    call _arr_get_str_field
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_the_content]
    call str_from_cstr
    jmp .do_exc_flt
.flt_exc:
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_the_excerpt]
    call str_from_cstr
.do_exc_flt:
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    lea rdi, [s_cdata_end]
    call str_from_cstr
    push rax
    lea rdi, [s_cdata_esc]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    xor esi, esi
    mov rdx, 252
    mov ecx, 1
    call str_substr
    mov rbx, rax
    lea rdi, [s_dots3]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov [rsp + 0], rax          ; excerpt

    ; post_title
    mov rdi, r13
    lea rsi, [s_post_title]
    call _arr_get_str_field
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_the_title]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov [rsp + 8], rax          ; post_title

    mov r14, [r14 + ARR_HEAD]
.tloop:
    test r14, r14
    jz .done
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rbx, rax
    mov rdi, rbx
    call zval_str
    mov rdi, rax
    mov rsi, r15
    xor edx, edx
    call arr_in_array
    test rax, rax
    jnz .tnext
    mov rdi, rbx
    mov rsi, [rsp + 8]
    mov rdx, [rsp + 0]
    mov rcx, r12
    call trackback
.tnext:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .tloop
.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:672 (PATCHED Patch 01 & Patch 04)
; int64_t trackback(Str *tb_url, Str *title, Str *excerpt, int64_t id)
; ============================================================================
trackback:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [0..31]=buf, [32]=tb_url, [40]=id, [48]=qs, [56]=parts, [64]=tv(16B)

    mov [rsp + 32], rdi         ; tb_url
    mov [rsp + 40], rcx         ; id
    mov r12, rsi                ; title
    mov r13, rdx                ; excerpt

    test rdi, rdi
    jz .ret_zero
    cmp qword [rdi + STR_LEN], 0
    je .ret_zero
    call wp_validate_remote_url
    test rax, rax
    jz .ret_zero

    ; Build query_string: title=...&url=...&blog_name=...&excerpt=...
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_tb_qs1]
    call buf_append_cstr
    mov rdi, r12
    call urlencode
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_tb_qs2]
    call buf_append_cstr
    mov rdi, [rsp + 40]
    call get_permalink
    mov rdi, rax
    call urlencode
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_tb_qs3]
    call buf_append_cstr
    lea rdi, [s_blogname]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call urlencode
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_tb_qs4]
    call buf_append_cstr
    mov rdi, r13
    call urlencode
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov [rsp + 48], rax         ; qs

    mov rdi, [rsp + 32]
    call parse_url
    test rax, rax
    jz .update_db
    mov [rsp + 56], rax
    mov r14, rax

    mov rdi, r14
    lea rsi, [s_host]
    call _arr_get_str_field
    mov r15, rax                ; host
    mov rdi, r15
    call _resolve_ipv4
    test eax, eax
    jz .update_db
    mov rbx, rax
    mov rdi, r14
    lea rsi, [s_port]
    call _arr_get_int_field
    test rax, rax
    jnz .tb_port
    mov eax, 80
.tb_port:
    mov edi, ebx
    mov rsi, rax
    call tcp_connect_ipv4
    test rax, rax
    js .update_db
    mov rbx, rax

    ; Build POST request
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [s_post_sp]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_path]
    call _arr_get_str_field
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    mov rdi, r14
    lea rsi, [s_query]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .tb_noq
    push rax
    lea rdi, [rsp + 8]
    mov esi, '?'
    call buf_append_byte
    pop rsi
    lea rdi, [rsp]
    call buf_append_str
.tb_noq:
    lea rdi, [rsp]
    lea rsi, [s_http10_host]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_tb_ct]
    call buf_append_cstr
    lea rdi, [s_blog_charset]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_tb_cl]
    call buf_append_cstr
    mov rax, [rsp + 48]
    lea rdi, [rsp]
    mov rsi, [rax + STR_LEN]
    call buf_append_u64
    lea rdi, [rsp]
    lea rsi, [s_tb_ua]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wp_version]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_crlf2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 48]
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str

    mov rdi, rbx
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all
    mov rdi, rbx
    call sys_close

.update_db:
    mov rdi, [rsp + 32]
    call wpdb_escape
    mov r14, rax                ; tb_url_sql

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_upd_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_tb_upd1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 40]
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_upd_opt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_tb_upd2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_tb_upd2b]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 40]
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.ret_zero:
    xor eax, eax
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:641 & 657
; weblog_ping & generic_ping
; ============================================================================
weblog_ping:
    test rdi, rdi
    jz .ret_void
    cmp qword [rdi + STR_LEN], 0
    je .ret_void
    push rbx
    ; Validate remote ping URL before making any outbound connection
    call wp_validate_remote_url
    pop rbx
.ret_void:
    ret

generic_ping:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; post_id
    lea rdi, [s_ping_sites]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .done
    mov rbx, rax
    lea rdi, [s_pat_ws_dedup]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r13, rax
    lea rdi, [s_d1]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .done
    mov rbx, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r13, [rax + ARR_HEAD]
.ploop:
    test r13, r13
    jz .done
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call weblog_ping
    mov r13, [r13 + ENTRY_NEXT]
    jmp .ploop
.done:
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1436-1770 (Themes & Templates, PATCHED)
; ============================================================================
get_theme_root:
    push rbx
    mov rbx, [g_abspath]
    test rbx, rbx
    jnz .have_abs
    call str_empty
    mov rbx, rax
.have_abs:
    lea rdi, [s_wp_content_themes]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_theme_root_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret

get_theme_root_uri:
    push rbx
    sub rsp, 16
    lea rdi, [s_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_su
    call str_empty
.have_su:
    mov rbx, rax
    mov rdi, rbx
    call zval_str
    mov [rsp], rax              ; extra arg: siteurl
    lea rdi, [s_sl_wp_c_themes]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_theme_root_uri]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [rsp]
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 16
    pop rbx
    ret

get_stylesheet:
    push rbx
    lea rdi, [s_stylesheet]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .ok
    lea rdi, [s_default]
    call str_from_cstr
.ok:
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_stylesheet]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret

get_stylesheet_directory:
    push rbx
    push r12
    sub rsp, 24
    call get_stylesheet
    mov r12, rax
    mov rdi, r12
    call zval_str
    mov [rsp], rax
    call get_theme_root
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_stylesheet_dir]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [rsp]
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 24
    pop r12
    pop rbx
    ret

get_stylesheet_directory_uri:
    push rbx
    push r12
    sub rsp, 24
    call get_stylesheet
    mov r12, rax
    mov rdi, r12
    call zval_str
    mov [rsp], rax
    call get_theme_root_uri
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_stylesheet_duri]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [rsp]
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 24
    pop r12
    pop rbx
    ret

get_stylesheet_uri:
    push rbx
    sub rsp, 16
    call get_stylesheet_directory_uri
    mov rbx, rax
    mov rdi, rbx
    call zval_str
    mov [rsp], rax
    lea rdi, [s_style_css]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_stylesheet_uri]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [rsp]
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 16
    pop rbx
    ret

get_template:
    push rbx
    lea rdi, [s_template]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .ok
    lea rdi, [s_default]
    call str_from_cstr
.ok:
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_template]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret

get_template_directory:
    push rbx
    push r12
    sub rsp, 24
    call get_template
    mov r12, rax
    mov rdi, r12
    call zval_str
    mov [rsp], rax
    call get_theme_root
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_template_dir]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [rsp]
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 24
    pop r12
    pop rbx
    ret

get_template_directory_uri:
    push rbx
    push r12
    sub rsp, 24
    call get_template
    mov r12, rax
    mov rdi, r12
    call zval_str
    mov [rsp], rax
    call get_theme_root_uri
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_template_duri]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    lea rdx, [rsp]
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 24
    pop r12
    pop rbx
    ret

; Helper: _set_cstr_prop(PhpArray *arr, const char *key, const char *val)
_set_cstr_prop:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, rdx
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_cstr
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: _build_str_list(const char **ptrs) -> PhpArray*
_build_str_list:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    call arr_new
    mov rbx, rax
.loop:
    mov rdi, [r12]
    test rdi, rdi
    jz .done
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    add r12, 8
    jmp .loop
.done:
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:1517 (Compiled Default + Classic themes)
; PhpArray* get_themes(void)
get_themes:
    push rbx
    push r12
    push r13
    call arr_new
    mov r12, rax                ; themes map

    ; --- WPASM Classic (sorted first because "classic/style.css" < "default/style.css") ---
    call arr_new
    mov r13, rax
    mov rdi, r13
    lea rsi, [s_th_Name]
    lea rdx, [s_cls_name]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Title]
    lea rdx, [s_cls_title]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Desc]
    lea rdx, [s_cls_desc]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Author]
    lea rdx, [s_cls_author]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Version]
    lea rdx, [s_ver_15]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Template]
    lea rdx, [s_classic]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Stylesheet]
    lea rdx, [s_classic]
    call _set_cstr_prop
    lea rdi, [cls_tpl_list]
    call _build_str_list
    mov rdi, rax
    call zval_array
    mov rdi, r13
    lea rsi, [s_th_TplFiles]
    mov rdx, rax
    call arr_set_cstr
    call arr_new
    mov rbx, rax
    lea rdi, [s_cls_css]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    mov rdi, rbx
    call zval_array
    mov rdi, r13
    lea rsi, [s_th_CssFiles]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r13
    lea rsi, [s_th_TplDir]
    lea rdx, [s_cls_dir]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_CssDir]
    lea rdx, [s_cls_dir]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Status]
    lea rdx, [s_publish]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Parent]
    lea rdx, [s_empty]
    call _set_cstr_prop

    mov rdi, r13
    call zval_array
    mov rdi, r12
    lea rsi, [s_cls_name]
    mov rdx, rax
    call arr_set_cstr

    ; --- WPASM Default ---
    call arr_new
    mov r13, rax
    mov rdi, r13
    lea rsi, [s_th_Name]
    lea rdx, [s_def_name]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Title]
    lea rdx, [s_def_title]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Desc]
    lea rdx, [s_def_desc]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Author]
    lea rdx, [s_def_author]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Version]
    lea rdx, [s_ver_15]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Template]
    lea rdx, [s_default]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Stylesheet]
    lea rdx, [s_default]
    call _set_cstr_prop
    lea rdi, [def_tpl_list]
    call _build_str_list
    mov rdi, rax
    call zval_array
    mov rdi, r13
    lea rsi, [s_th_TplFiles]
    mov rdx, rax
    call arr_set_cstr
    call arr_new
    mov rbx, rax
    lea rdi, [s_def_css]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    mov rdi, rbx
    call zval_array
    mov rdi, r13
    lea rsi, [s_th_CssFiles]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r13
    lea rsi, [s_th_TplDir]
    lea rdx, [s_def_dir]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_CssDir]
    lea rdx, [s_def_dir]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Status]
    lea rdx, [s_publish]
    call _set_cstr_prop
    mov rdi, r13
    lea rsi, [s_th_Parent]
    lea rdx, [s_empty]
    call _set_cstr_prop

    mov rdi, r13
    call zval_array
    mov rdi, r12
    lea rsi, [s_def_name]
    mov rdx, rax
    call arr_set_cstr

    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:1656
; PhpArray* get_theme(Str *theme_name)
get_theme:
    test rdi, rdi
    jz .ret_null
    push rbx
    mov rbx, rdi
    call get_themes
    mov rdi, rax
    mov rsi, rbx
    call arr_get_str
    test rax, rax
    jz .none
    mov rax, [rax + ZVAL_VAL]
    pop rbx
    ret
.none:
    pop rbx
.ret_null:
    xor eax, eax
    ret

; source: wp-includes/functions.php:1666
; Str* get_current_theme(void)
get_current_theme:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    call get_themes
    mov r12, rax
    lea rdi, [s_template]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov r13, rax                ; current_template
    lea rdi, [s_stylesheet]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov r14, rax                ; current_stylesheet

    mov rbx, [r12 + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .default_ret
    mov rax, [rbx + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]
    push rdi
    lea rsi, [s_th_Stylesheet]
    call _arr_get_str_field
    mov rdi, rax
    mov rsi, r14
    call str_eq
    pop rdi
    test rax, rax
    jz .next
    push rdi
    lea rsi, [s_th_Template]
    call _arr_get_str_field
    mov rdi, rax
    mov rsi, r13
    call str_eq
    pop rdi
    test rax, rax
    jz .next
    lea rsi, [s_th_Name]
    call _arr_get_str_field
    jmp .done
.next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop

.default_ret:
    lea rdi, [s_def_name]
    call str_from_cstr
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _template_file_exists(Str *full_path, Str *rel_name) -> 1/0
; Checks compiled theme template availability first (for default/classic), then filesystem F_OK
_template_file_exists:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi                ; full_path
    mov rbx, rsi                ; rel_name (e.g. "single.php")

    ; Check filesystem first
    mov rdi, [r12 + STR_PTR]
    xor esi, esi                ; F_OK
    call sys_access
    test rax, rax
    jz .yes

    ; Check compiled theme template list for current template
    call get_template
    mov r12, rax                ; "default" or "classic"
    lea rdi, [s_default]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .chk_def

    lea rdi, [s_classic]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .no
    lea r12, [cls_tpl_list]
    jmp .scan_list
.chk_def:
    lea r12, [def_tpl_list]
.scan_list:
    mov rdi, [r12]
    test rdi, rdi
    jz .no
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call str_basename
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .yes
    add r12, 8
    jmp .scan_list
.yes:
    mov eax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:1686
; Str* get_query_template(Str *type)
get_query_template:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi                ; type

    ; rel = type . ".php"
    lea rdi, [s_php_ext]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov r13, rax                ; rel

    ; full = get_template_directory() . "/" . rel
    call get_template_directory
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, '/'
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov rbx, rax                ; full_path

    mov rdi, rbx
    mov rsi, r13
    call _template_file_exists
    test rax, rax
    jnz .have_tpl
    call str_empty
    mov rbx, rax
.have_tpl:
    mov rdi, rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_tpl_suffix]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:1694-1761
get_404_template:
    lea rdi, [s_tpl_404]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

get_archive_template:
    lea rdi, [s_tpl_archive]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

get_author_template:
    lea rdi, [s_tpl_author]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

; source: wp-includes/functions.php:1706 (PATCHED Patch 01)
get_category_template:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    lea rdi, [s_cat_qvar]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    xor r12d, r12d
    test rax, rax
    jz .have_cat
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r12, rax                ; (int) cat
.have_cat:
    call get_template_directory
    mov r13, rax

    ; Try category-$cat.php
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_tpl_cat_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [s_php_ext]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rbx, rax
    mov rdi, [rbx + STR_PTR]
    xor esi, esi
    call sys_access
    test rax, rax
    jz .apply_flt

    ; Try category.php
    lea rdi, [s_tpl_cat_php]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, [rbx + STR_PTR]
    xor esi, esi
    call sys_access
    test rax, rax
    jz .apply_flt
    call str_empty
    mov rbx, rax

.apply_flt:
    mov rdi, rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_tpl_category]
    call str_from_cstr
    push rax
    lea rdi, [s_tpl_suffix]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

get_date_template:
    lea rdi, [s_tpl_date]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

; source: wp-includes/functions.php:1721
get_home_template:
    push rbx
    push r12
    sub rsp, 8
    call get_template_directory
    mov r12, rax

    lea rdi, [s_tpl_home_php]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, [rbx + STR_PTR]
    xor esi, esi
    call sys_access
    test rax, rax
    jz .apply_flt

    lea rdi, [s_tpl_index_php]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rbx, rax
    lea rdi, [s_tpl_index_php + 1] ; "index.php"
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call _template_file_exists
    test rax, rax
    jnz .apply_flt
    call str_empty
    mov rbx, rax

.apply_flt:
    mov rdi, rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_tpl_home]
    call str_from_cstr
    push rax
    lea rdi, [s_tpl_suffix]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions.php:1732 (PATCHED Patch 01 — CVE-2005-1810)
get_page_template:
    push rbx
    push r12
    push r13
    mov rdi, [g_wp_query + WPQ_POST]
    lea rsi, [s_ID]
    call _arr_get_int_field
    mov r12, rax

    lea rdi, [s_wp_page_tpl]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, 1                  ; single = true
    call get_post_meta
    test rax, rax
    jz .empty_tpl
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    jmp .validate_tpl
.empty_tpl:
    call str_empty
    mov r12, rax

.validate_tpl:
    ; Reject 'default', '..', '/', '\', '\0'
    cmp qword [r12 + STR_LEN], 0
    je .fallback_page
    lea rdi, [s_default]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .clear_tpl

    ; Check embedded NUL, '/', '\', '..'
    mov rcx, [r12 + STR_LEN]
    mov rdx, [r12 + STR_PTR]
    xor eax, eax
.scan_bad:
    cmp rax, rcx
    jae .chk_dotdot
    movzx ebx, byte [rdx + rax]
    test bl, bl
    jz .clear_tpl
    cmp bl, '/'
    je .clear_tpl
    cmp bl, '\'
    je .clear_tpl
    inc rax
    jmp .scan_bad
.chk_dotdot:
    lea rdi, [s_dotdot]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .clear_tpl

    ; Check TEMPLATEPATH . "/" . $template
    call get_template_directory
    mov r13, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call _template_file_exists
    test rax, rax
    jnz .apply_flt
    jmp .fallback_page

.clear_tpl:
    call str_empty
    mov r12, rax
.fallback_page:
    call get_template_directory
    mov r13, rax
    lea rdi, [s_tpl_page_php]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_concat
    mov rbx, rax
    lea rdi, [s_tpl_page_php + 1]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call _template_file_exists
    test rax, rax
    jnz .apply_flt
    call str_empty
    mov rbx, rax

.apply_flt:
    mov rdi, rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_tpl_page]
    call str_from_cstr
    push rax
    lea rdi, [s_tpl_suffix]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop r13
    pop r12
    pop rbx
    ret

get_paged_template:
    lea rdi, [s_tpl_paged]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

get_search_template:
    lea rdi, [s_tpl_search]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

get_single_template:
    lea rdi, [s_tpl_single]
    call str_from_cstr
    mov rdi, rax
    jmp get_query_template

; source: wp-includes/functions.php:1763
get_comments_popup_template:
    push rbx
    push r12
    sub rsp, 8
    call get_template_directory
    mov r12, rax
    lea rdi, [s_tpl_cp_php]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rbx, rax
    lea rdi, [s_tpl_cp_php + 1]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call _template_file_exists
    test rax, rax
    jnz .apply_flt

    call get_theme_root
    mov r12, rax
    lea rdi, [s_tpl_cp_def]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rbx, rax

.apply_flt:
    mov rdi, rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_tpl_cp_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1236-1417
; Conditional Tags & Query Var
; ============================================================================
; Helper: _zval_is_empty(ZVal *z) -> 1 if NULL/empty/false/0, else 0
_zval_is_empty:
    test rdi, rdi
    jz .yes
    call zval_to_bool
    test rax, rax
    jz .yes
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

; Helper: _match_obj_fields(ZVal *target, PhpArray *obj, const char *f1, const char *f2, const char *f3) -> 1/0
_match_obj_fields:
    test rsi, rsi
    jz .no
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; target ZVal*
    mov r13, rsi                ; obj
    mov r14, rdx                ; f1
    mov r15, rcx                ; f2
    mov rbx, r8                 ; f3

    mov rdi, r13
    mov rsi, r14
    call arr_get_cstr
    test rax, rax
    jz .try2
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call zval_eq
    test rax, rax
    jnz .yes
.try2:
    mov rdi, r13
    mov rsi, r15
    call arr_get_cstr
    test rax, rax
    jz .try3
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call zval_eq
    test rax, rax
    jnz .yes
.try3:
    mov rdi, r13
    mov rsi, rbx
    call arr_get_cstr
    test rax, rax
    jz .no_pop
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call zval_eq
    test rax, rax
    jnz .yes
.no_pop:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.yes:
    mov eax, 1
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    ret

is_single:
    cmp qword [g_wp_query + WPQ_IS_SINGLE], 0
    je .false
    push rbx
    mov rbx, rdi
    call _zval_is_empty
    test rax, rax
    jnz .true
    lea rdi, [g_wp_query]
    call wp_query_get_queried_object
    mov rdi, rbx
    mov rsi, rax
    lea rdx, [s_ID]
    lea rcx, [s_post_title]
    lea r8, [s_post_name]
    call _match_obj_fields
    pop rbx
    ret
.true:
    mov eax, 1
    pop rbx
    ret
.false:
    xor eax, eax
    ret

is_page:
    cmp qword [g_wp_query + WPQ_IS_PAGE], 0
    je .false
    push rbx
    mov rbx, rdi
    call _zval_is_empty
    test rax, rax
    jnz .true
    lea rdi, [g_wp_query]
    call wp_query_get_queried_object
    mov rdi, rbx
    mov rsi, rax
    lea rdx, [s_ID]
    lea rcx, [s_post_title]
    lea r8, [s_post_name]
    call _match_obj_fields
    pop rbx
    ret
.true:
    mov eax, 1
    pop rbx
    ret
.false:
    xor eax, eax
    ret

is_archive:
    mov rax, [g_wp_query + WPQ_IS_ARCHIVE]
    ret

is_date:
    mov rax, [g_wp_query + WPQ_IS_DATE]
    ret

is_year:
    mov rax, [g_wp_query + WPQ_IS_YEAR]
    ret

is_month:
    mov rax, [g_wp_query + WPQ_IS_MONTH]
    ret

is_day:
    mov rax, [g_wp_query + WPQ_IS_DAY]
    ret

is_time:
    mov rax, [g_wp_query + WPQ_IS_TIME]
    ret

is_author:
    cmp qword [g_wp_query + WPQ_IS_AUTHOR], 0
    je .false
    push rbx
    mov rbx, rdi
    call _zval_is_empty
    test rax, rax
    jnz .true
    lea rdi, [g_wp_query]
    call wp_query_get_queried_object
    mov rdi, rbx
    mov rsi, rax
    lea rdx, [s_ID]
    lea rcx, [s_user_nickname]
    lea r8, [s_user_nicename]
    call _match_obj_fields
    pop rbx
    ret
.true:
    mov eax, 1
    pop rbx
    ret
.false:
    xor eax, eax
    ret

is_category:
    cmp qword [g_wp_query + WPQ_IS_CATEGORY], 0
    je .false
    push rbx
    mov rbx, rdi
    call _zval_is_empty
    test rax, rax
    jnz .true
    lea rdi, [g_wp_query]
    call wp_query_get_queried_object
    mov rdi, rbx
    mov rsi, rax
    lea rdx, [s_cat_ID]
    lea rcx, [s_cat_name]
    lea r8, [s_category_nicename]
    call _match_obj_fields
    pop rbx
    ret
.true:
    mov eax, 1
    pop rbx
    ret
.false:
    xor eax, eax
    ret

is_search:
    mov rax, [g_wp_query + WPQ_IS_SEARCH]
    ret

is_feed:
    mov rax, [g_wp_query + WPQ_IS_FEED]
    ret

is_trackback:
    mov rax, [g_wp_query + WPQ_IS_TRACKBACK]
    ret

is_home:
    mov rax, [g_wp_query + WPQ_IS_HOME]
    ret

is_404:
    mov rax, [g_wp_query + WPQ_IS_404]
    ret

is_comments_popup:
    mov rax, [g_wp_query + WPQ_IS_COMMENTS_POP]
    ret

is_admin:
    mov rax, [g_wp_query + WPQ_IS_ADMIN]
    ret

is_paged:
    mov rax, [g_wp_query + WPQ_IS_PAGED]
    ret

is_blog_installed:
    push rbx
    call wpdb_hide_errors
    call get_alloptions
    mov rbx, rax
    call wpdb_show_errors
    test rbx, rbx
    jz .no
    cmp qword [rbx + ARR_COUNT], 0
    je .no
    mov eax, 1
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/functions.php:1413
get_query_var:
    mov rsi, rdi
    lea rdi, [g_wp_query]
    jmp wp_query_get

; source: wp-includes/functions.php (parse_str wrapper)
wp_parse_str:
    xor edx, edx
    jmp http_parse_str

; ============================================================================
; source: wp-includes/functions.php:184 (PATCHED Patch 06 — no eval!)
; int64_t url_to_postid(Str *url)
; ============================================================================
url_to_postid:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, WPQ_SIZE + BUF_SIZE + 48 ; [0..287]=temp WpQuery, [288..319]=buf, [320]=req_uri, [328]=request, [336]=re_qtrim, [344]=re_unm

    mov r12, rdi                ; url

    ; Check ?p=N or &page_id=N
    call arr_new
    mov rbx, rax
    lea rdi, [s_pat_u2p_id]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .try_rewrite
    mov rdi, rbx
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .try_rewrite
    mov rdi, rax
    call zval_to_int
    test rax, rax
    jnz .done

.try_rewrite:
    call wp_rewrite_rules
    test rax, rax
    jz .fail
    cmp qword [rax + ARR_COUNT], 0
    je .fail
    mov r13, rax                ; rewrite PhpArray*

    ; Strip home URL or home path
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rbx, rax                ; home
    test rbx, rbx
    jz .trim_req
    mov rdi, r12
    mov rsi, rbx
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .strip_home_path
    call str_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call str_replace
    mov r12, rax
    jmp .trim_req
.strip_home_path:
    mov rdi, rbx
    call parse_url
    test rax, rax
    jz .trim_req
    mov rdi, rax
    lea rsi, [s_path]
    call _arr_get_str_field
    cmp qword [rax + STR_LEN], 0
    je .trim_req
    mov rbx, rax
    call str_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call str_replace
    mov r12, rax

.trim_req:
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_trim
    mov [rsp + 320], rax        ; req_uri
    mov [rsp + 328], rax        ; request

    ; Precompile helper regexes
    lea rdi, [s_pat_qtrim]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 336], rax
    lea rdi, [s_pat_unmatched]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 344], rax

    mov r14, [r13 + ARR_HEAD]
.rw_loop:
    test r14, r14
    jz .fail
    mov r15, [r14 + ENTRY_KEY_STR] ; $match
    test r15, r15
    jz .rw_next

    mov rbx, [rsp + 328]        ; request_match = request
    mov rax, [rsp + 320]        ; req_uri
    cmp qword [rax + STR_LEN], 0
    je .do_match
    mov rdi, r15
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jnz .do_match
    ; request_match = req_uri . '/' . request
    lea rdi, [rsp + 288]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 288]
    mov rsi, [rsp + 320]
    call buf_append_str
    lea rdi, [rsp + 288]
    mov esi, '/'
    call buf_append_byte
    lea rdi, [rsp + 288]
    mov rsi, [rsp + 328]
    call buf_append_str
    lea rdi, [rsp + 288]
    call buf_to_str
    mov rbx, rax

.do_match:
    ; Pattern: "!^" . $match . "!"
    lea rdi, [rsp + 288]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 288]
    mov esi, '!'
    call buf_append_byte
    lea rdi, [rsp + 288]
    mov esi, '^'
    call buf_append_byte
    lea rdi, [rsp + 288]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 288]
    mov esi, '!'
    call buf_append_byte
    lea rdi, [rsp + 288]
    call buf_to_str
    push rax
    call arr_new
    mov r12, rax                ; $matches
    pop rdi
    mov rsi, rbx
    mov rdx, r12
    call regex_match_pat
    test rax, rax
    jz .rw_next

    ; Got match! Trim query up to '?'
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax
    call str_empty
    mov rdi, [rsp + 336]
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax                ; $query

    ; Patch 06: single-pass strtr substituting $matches[N] -> matches[N]
    call arr_new
    mov r15, rax                ; $repl
    mov r14, [r12 + ARR_HEAD]
.sub_loop:
    test r14, r14
    jz .sub_apply
    lea rdi, [rsp + 288]
    mov rsi, 32
    call buf_init
    lea rdi, [rsp + 288]
    lea rsi, [s_matches_pre]
    call buf_append_cstr
    lea rdi, [rsp + 288]
    mov rsi, [r14 + ENTRY_KEY_INT]
    call buf_append_i64
    lea rdi, [rsp + 288]
    mov esi, ']'
    call buf_append_byte
    lea rdi, [rsp + 288]
    call buf_to_str
    mov rdi, r15
    mov rsi, rax
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_str
    mov r14, [r14 + ENTRY_NEXT]
    jmp .sub_loop

.sub_apply:
    mov rdi, rbx
    mov rsi, r15
    call str_tr_array
    mov rbx, rax
    call str_empty
    mov rdi, [rsp + 344]
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax                ; final query string

    ; Execute temporary WP_Query on stack [rsp..rsp+WPQ_SIZE]
    lea rdi, [rsp]
    call wp_query_init
    lea rdi, [rsp]
    mov rsi, rbx
    call wp_query_query
    mov rdi, [rsp + WPQ_POST]
    test rdi, rdi
    jz .fail
    lea rsi, [s_ID]
    call _arr_get_int_field
    jmp .done

.rw_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .rw_loop

.fail:
    xor eax, eax
.done:
    add rsp, WPQ_SIZE + BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_zero:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:581-680
; Date GMT, ISO8601, popuplinks, sanitize_email, wp_iso_descrambler, is_email
; ============================================================================

; Helper: _parse_mysql_dt_ts(Str *s) -> int64_t timestamp
_parse_mysql_dt_ts:
    push rbx
    push r12
    sub rsp, 56
    mov r12, rdi
    call arr_new
    mov rbx, rax
    lea rdi, [s_pat_mysql_dt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .zero
    mov rdi, rbx
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 0], rax          ; yr
    mov rdi, rbx
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 8], rax          ; mon
    mov rdi, rbx
    mov rsi, 3
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 16], rax         ; day
    mov rdi, rbx
    mov rsi, 4
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 24], rax         ; hr
    mov rdi, rbx
    mov rsi, 5
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 32], rax         ; min
    mov rdi, rbx
    mov rsi, 6
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 40], rax         ; sec

    mov rdi, [rsp + 24]
    mov rsi, [rsp + 32]
    mov rdx, [rsp + 40]
    mov rcx, [rsp + 8]
    mov r8, [rsp + 16]
    mov r9, [rsp + 0]
    call rt_gmmktime
    add rsp, 56
    pop r12
    pop rbx
    ret
.zero:
    xor eax, eax
    add rsp, 56
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:622
get_gmt_from_date:
    test rdi, rdi
    jz str_empty
    push rbx
    call _parse_mysql_dt_ts
    mov rbx, rax
    call _get_gmt_offset_sec
    sub rbx, rax
    lea rdi, [s_fmt_mysql]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:631
get_date_from_gmt:
    test rdi, rdi
    jz str_empty
    push rbx
    call _parse_mysql_dt_ts
    mov rbx, rax
    call _get_gmt_offset_sec
    add rbx, rax
    lea rdi, [s_fmt_mysql]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:640
; int64_t iso8601_timezone_to_offset(Str *tz)
iso8601_timezone_to_offset:
    test rdi, rdi
    jz .zero
    cmp qword [rdi + STR_LEN], 0
    je .zero
    mov rax, [rdi + STR_PTR]
    cmp qword [rdi + STR_LEN], 1
    jne .not_z
    cmp byte [rax], 'Z'
    je .zero
.not_z:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, -1
    mov rax, [r12 + STR_PTR]
    cmp byte [rax], '+'
    jne .parse_hm
    mov r13, 1
.parse_hm:
    mov rdi, r12
    mov rsi, 1
    mov rdx, 2
    call _parse_substr_int
    imul rbx, rax, 3600
    mov rdi, r12
    mov rsi, 3
    mov rdx, 4
    call _parse_substr_int
    imul rax, rax, 60
    add rax, rbx
    imul rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.zero:
    xor eax, eax
    ret

; source: wp-includes/functions-formatting.php:654
; Str* iso8601_to_datetime(Str *date_string, Str *timezone)
iso8601_to_datetime:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 56
    mov r12, rdi                ; date_string
    mov r13, rsi                ; timezone

    ; Check if timezone == 'GMT'
    test r13, r13
    jz .user_mode
    lea rdi, [s_GMT_upper]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .user_mode

    ; GMT mode
    call arr_new
    mov r14, rax                ; date_bits
    lea rdi, [s_pat_iso8601]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r14
    call regex_match_pat
    test rax, rax
    jz .empty_ret

    ; Offset from group 7 or gmt_offset
    mov rdi, r14
    mov rsi, 7
    call arr_get_int
    test rax, rax
    jz .def_off
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .def_off
    mov rdi, rax
    call iso8601_timezone_to_offset
    mov rbx, rax
    jmp .mk_ts
.def_off:
    call _get_gmt_offset_sec
    mov rbx, rax

.mk_ts:
    mov rdi, r14
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 0], rax
    mov rdi, r14
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 8], rax
    mov rdi, r14
    mov rsi, 3
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 16], rax
    mov rdi, r14
    mov rsi, 4
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 24], rax
    mov rdi, r14
    mov rsi, 5
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 32], rax
    mov rdi, r14
    mov rsi, 6
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 40], rax

    mov rdi, [rsp + 24]
    mov rsi, [rsp + 32]
    mov rdx, [rsp + 40]
    mov rcx, [rsp + 8]
    mov r8, [rsp + 16]
    mov r9, [rsp + 0]
    call rt_gmmktime
    sub rax, rbx
    push rax
    lea rdi, [s_fmt_mysql]
    call str_from_cstr
    mov rdi, rax
    pop rsi
    call rt_gmdate
    jmp .done

.user_mode:
    lea rdi, [s_pat_iso8601]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    lea rdi, [s_rep_iso8601]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    jmp .done

.empty_ret:
    call str_empty
.done:
    add rsp, 56
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:670
popuplinks:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    lea rdi, [s_pat_popup]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    lea rdi, [s_rep_popup]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:678
sanitize_email:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    lea rdi, [s_pat_san_email]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    call str_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:609
_iso_hex_cb:
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz str_empty
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    call str_hexdec
    mov rdi, rax
    jmp str_chr

wp_iso_descrambler:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    call arr_new
    mov rbx, rax
    lea rdi, [s_pat_iso_q]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .ret_orig
    mov rdi, rbx
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    lea rdi, [s_under]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call str_replace
    mov r12, rax
    lea rdi, [s_pat_iso_hex]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    lea rsi, [_iso_hex_cb]
    xor edx, edx
    mov rcx, r12
    xor r8d, r8d
    call regex_replace_cb
    add rsp, 8
    pop r12
    pop rbx
    ret
.ret_orig:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-formatting.php:581
is_email:
    test rdi, rdi
    jz .no
    push rbx
    mov rbx, rdi
    lea rdi, [s_at]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .fail
    lea rdi, [s_dot]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .fail
    lea rdi, [s_pat_email]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    pop rbx
    ret
.fail:
    pop rbx
.no:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions.php:1774 & 1801
; htmlentities2 & add_query_arg
; ============================================================================
htmlentities2:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    mov rdi, HTML_ENTITIES
    mov rsi, ENT_QUOTES
    call get_html_translation_table
    mov rbx, rax
    ; $translation_table['&'] = '&'
    lea rdi, [s_amp]
    call str_from_cstr
    push rax
    mov rdi, rax
    call zval_str
    pop rsi
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str
    mov rdi, r12
    mov rsi, rbx
    call str_tr_array
    mov r12, rax
    lea rdi, [s_pat_he2]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    lea rdi, [s_amp_ent]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret

; Str* add_query_arg(Str *key, Str *val, Str *uri_or_null)
add_query_arg:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32]=base, [40]=query

    mov r12, rdi                ; key
    mov r13, rsi                ; val
    mov r14, rdx                ; uri

    test r14, r14
    jnz .have_uri
    mov rdi, [g_SERVER]
    lea rsi, [s_request_uri]
    call _arr_get_str_field
    mov r14, rax
.have_uri:
    ; Split base & query on '?'
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rbx, rax
    mov rdi, r14
    mov rsi, rbx
    call str_strstr
    test rax, rax
    jz .no_qmark
    mov rdi, rbx
    mov rsi, r14
    mov rdx, 2
    call str_explode
    mov r15, rax
    mov rdi, r15
    call arr_count
    cmp rax, 1
    jne .two_parts
    mov [rsp + 32], rbx         ; base = "?"
    mov rdi, r15
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov [rsp + 40], rax
    jmp .do_qs
.two_parts:
    mov rdi, r15
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov [rsp + 32], rax
    mov rdi, r15
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov [rsp + 40], rax
    jmp .do_qs

.no_qmark:
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .no_slash
    mov rdi, r14
    mov rsi, rbx
    call str_concat
    mov [rsp + 32], rax
    call str_empty
    mov [rsp + 40], rax
    jmp .do_qs
.no_slash:
    call str_empty
    mov [rsp + 32], rax
    mov [rsp + 40], r14

.do_qs:
    call arr_new
    mov r15, rax                ; $qs
    mov rdi, [rsp + 40]
    mov rsi, r15
    xor edx, edx
    call http_parse_str

    ; Set $qs[$key] = $val
    test r13, r13
    jnz .v_ok
    call str_empty
    mov r13, rax
.v_ok:
    mov rdi, r13
    call zval_str
    mov rdi, r15
    mov rsi, r12
    mov rdx, rax
    call arr_set_str

    ; Rebuild query string
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str

    mov r14, [r15 + ARR_HEAD]
    xor ebx, ebx                ; count emitted
.qloop:
    test r14, r14
    jz .qdone
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .qnext
    push rax
    test ebx, ebx
    jz .no_amp
    lea rdi, [rsp + 8]
    mov esi, '&'
    call buf_append_byte
.no_amp:
    cmp qword [r14 + ENTRY_KEY_IS_INT], 0
    je .k_str
    lea rdi, [rsp + 8]
    mov rsi, [r14 + ENTRY_KEY_INT]
    call buf_append_i64
    jmp .k_done
.k_str:
    lea rdi, [rsp + 8]
    mov rsi, [r14 + ENTRY_KEY_STR]
    call buf_append_str
.k_done:
    lea rdi, [rsp + 8]
    mov esi, '='
    call buf_append_byte
    pop rsi
    lea rdi, [rsp]
    call buf_append_str
    inc ebx
.qnext:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .qloop

.qdone:
    lea rdi, [rsp]
    call buf_to_str
    mov rbx, rax
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_trim

    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
