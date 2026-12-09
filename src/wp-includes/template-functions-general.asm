; ============================================================================
; src/wp-includes/template-functions-general.asm
; WPASM 1.5.2 Template Functions — General
; Source: reference/wp-patched/wp-includes/template-functions-general.php
;         reference/wp-patched/wp-includes/feed-functions.php (bloginfo_rss)
;         reference/wp-patched/wp-includes/functions.php (wp_head, wp_footer)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_TF_GENERAL
%include "wp_api.inc"

; Also declare internal/additional helpers defined in this file
; (get_header, get_sidebar, get_footer live in src/index.asm)

section .rodata
; Bloginfo keys
s_url:                  db "url", 0
s_home:                 db "home", 0
s_siteurl:              db "siteurl", 0
s_wpurl:                db "wpurl", 0
s_description:          db "description", 0
s_blogdescription:      db "blogdescription", 0
s_rdf_url:              db "rdf_url", 0
s_rss_url:              db "rss_url", 0
s_rss2_url:             db "rss2_url", 0
s_atom_url:             db "atom_url", 0
s_comments_rss2_url:    db "comments_rss2_url", 0
s_pingback_url:         db "pingback_url", 0
s_stylesheet_url:       db "stylesheet_url", 0
s_stylesheet_directory: db "stylesheet_directory", 0
s_template_directory:   db "template_directory", 0
s_template_url:         db "template_url", 0
s_admin_email:          db "admin_email", 0
s_charset:              db "charset", 0
s_blog_charset:         db "blog_charset", 0
s_utf8:                 db "UTF-8", 0
s_html_type:            db "html_type", 0
s_version:              db "version", 0
s_wp_ver_fallback:      db "1.5.2", 0
s_name:                 db "name", 0
s_blogname:             db "blogname", 0
s_rdf:                  db "rdf", 0
s_rss:                  db "rss", 0
s_rss2:                 db "rss2", 0
s_atom:                 db "atom", 0
s_comments_rss2:        db "comments_rss2", 0
s_xmlrpc_path:          db "/xmlrpc.php", 0
s_style_css_path:       db "/style.css", 0
s_stylesheet_uri_flt:   db "stylesheet_uri", 0
s_bloginfo_flt:         db "bloginfo", 0

; Loginout / register
s_loginout_flt:         db "loginout", 0
s_register_flt:         db "register", 0
s_a_href_open:          db '<a href="', 0
s_wp_login_php:         db '/wp-login.php">', 0
s_wp_logout_php:        db '/wp-login.php?action=logout">', 0
s_wp_register_php:      db '/wp-register.php">', 0
s_wp_admin_slash:       db '/wp-admin/">', 0
s_a_close:              db "</a>", 0
s_Login:                db "Login", 0
s_Logout:               db "Logout", 0
s_Register:             db "Register", 0
s_Site_Admin:           db "Site Admin", 0
s_users_can_register:   db "users_can_register", 0
s_li_open:              db "<li>", 0
s_li_close:             db "</li>", 0

; Hooks / actions
s_wp_meta:              db "wp_meta", 0
s_wp_head:              db "wp_head", 0
s_wp_footer:            db "wp_footer", 0
s_single_post_title:    db "single_post_title", 0
s_the_date:             db "the_date", 0
s_the_time:             db "the_time", 0
s_get_the_time:         db "get_the_time", 0
s_the_weekday:          db "the_weekday", 0
s_the_weekday_date:     db "the_weekday_date", 0
s_the_generator_flt:    db "the_generator", 0

; wp_title / single_*
s_raquo:                db "&raquo;", 0
s_cat:                  db "cat", 0
s_p:                    db "p", 0
s_category_name:        db "category_name", 0
s_m:                    db "m", 0
s_year:                 db "year", 0
s_monthnum:             db "monthnum", 0
s_day:                  db "day", 0
s_dash:                 db "-", 0
s_slash:                db "/", 0
s_space:                db " ", 0
s_ALL:                  db "ALL", 0
s_0:                    db "0", 0
s_post_title:           db "post_title", 0
s_post_date:            db "post_date", 0
s_post_date_gmt:        db "post_date_gmt", 0
s_ID:                   db "ID", 0
s_sql_catname_1:        db "SELECT cat_name FROM ", 0
s_sql_catname_2:        db " WHERE category_nicename = '", 0
s_sql_quote:            db "'", 0
s_sql_postid_1:         db "SELECT ID FROM ", 0
s_sql_postid_2:         db " WHERE post_name = '", 0

; Archives
s_type:                 db "type", 0
s_limit:                db "limit", 0
s_format:               db "format", 0
s_before:               db "before", 0
s_after:                db "after", 0
s_show_post_count:      db "show_post_count", 0
s_html:                 db "html", 0
s_link:                 db "link", 0
s_option:               db "option", 0
s_monthly:              db "monthly", 0
s_daily:                db "daily", 0
s_weekly:               db "weekly", 0
s_postbypost:           db "postbypost", 0
s_date_format:          db "date_format", 0
s_time_format:          db "time_format", 0
s_gmt_offset:           db "gmt_offset", 0
s_start_of_week:        db "start_of_week", 0
s_mysql:                db "mysql", 0
s_timestamp:            db "timestamp", 0
s_LIMIT_pfx:            db " LIMIT ", 0
s_week_sep:             db "&#8211;", 0
s_nbsp_lparen:          db "&nbsp;(", 0
s_rparen:               db ")", 0
s_zero_date:            db "0000-00-00 00:00:00", 0
s_month_col:            db "month", 0
s_posts_col:            db "posts", 0
s_dayofmonth_col:       db "dayofmonth", 0
s_week_col:             db "week", 0
s_yr_col:               db "yr", 0
s_yyyymmdd_col:         db "yyyymmdd", 0
s_start_col:            db "start", 0
s_end_col:              db "end", 0
s_dom_col:              db "dom", 0

; get_archives_link fragments
s_al_link_1:            db 9, "<link rel='archives' title='", 0
s_al_link_2:            db "' href='", 0
s_al_link_3:            db "' />", 10, 0
s_al_opt_1:             db 9, "<option value='", 0
s_al_opt_2:             db "'>", 0
s_al_opt_3:             db "</option>", 10, 0
s_al_html_1:            db 9, "<li>", 0
s_al_a_1:               db "<a href='", 0
s_al_a_2:               db "' title='", 0
s_al_a_3:               db "'>", 0
s_al_a_4:               db "</a>", 0
s_al_html_end:          db "</li>", 10, 0
s_tab:                  db 9, 0
s_nl:                   db 10, 0

; Archives SQL queries
s_sql_arc_mo_1:         db "SELECT DISTINCT YEAR(post_date) AS `year`, MONTH(post_date) AS `month`, count(ID) as posts FROM ", 0
s_sql_arc_mo_2:         db " WHERE post_date < '", 0
s_sql_arc_mo_3:         db "' AND post_status = 'publish' GROUP BY YEAR(post_date), MONTH(post_date) ORDER BY post_date DESC", 0

s_sql_arc_day_1:        db "SELECT DISTINCT YEAR(post_date) AS `year`, MONTH(post_date) AS `month`, DAYOFMONTH(post_date) AS `dayofmonth` FROM ", 0
s_sql_arc_day_3:        db "' AND post_status = 'publish' ORDER BY post_date DESC", 0

s_sql_arc_wk_1:         db "SELECT DISTINCT WEEK(post_date, ", 0
s_sql_arc_wk_2:         db ") AS `week`, YEAR(post_date) AS yr, DATE_FORMAT(post_date, '%Y-%m-%d') AS yyyymmdd FROM ", 0

s_sql_arc_pbp_1:        db "SELECT * FROM ", 0

s_fmt_date_midnight:    db "%d-%02d-%02d 00:00:00", 0
s_fmt_s_d:              db "%s %d", 0
s_fmt_wk_url_1:         db "/?m=", 0
s_fmt_wk_url_2:         db "&amp;w=", 0

; Calendar
s_w:                    db "w", 0
s_Y:                    db "Y", 0
s_m_fmt:                db "m", 0
s_j:                    db "j", 0
s_t_fmt:                db "t", 0
s_U_fmt:                db "U", 0
s_Ymd_fmt:              db "Y-m-d", 0
s_01:                   db "01", 0
s_HTTP_USER_AGENT:      db "HTTP_USER_AGENT", 0
s_MSIE:                 db "MSIE", 0
s_camino:               db "camino", 0
s_safari:               db "safari", 0
s_comma_sp:             db ", ", 0
s_dquote:               db '"', 0
s_quot_ent:             db "&quot;", 0

s_sql_cal_any_1:        db "SELECT ID from ", 0
s_sql_cal_any_2:        db " WHERE post_status = 'publish' ORDER BY post_date DESC LIMIT 1", 0
s_sql_cal_wk_1:         db "SELECT DATE_FORMAT((DATE_ADD('", 0
s_sql_cal_wk_2:         db "0101', INTERVAL ", 0
s_sql_cal_wk_3:         db " DAY) ), '%m')", 0
s_sql_cal_prev_1:       db "SELECT DISTINCT MONTH(post_date) AS month, YEAR(post_date) AS year", 10, "            FROM ", 0
s_sql_cal_prev_2:       db 10, "            WHERE post_date < '", 0
s_sql_cal_prev_3:       db "-01'", 10, "            AND post_status = 'publish'", 10, "                              ORDER BY post_date DESC", 10, "                              LIMIT 1", 0
s_sql_cal_next_1:       db "SELECT  DISTINCT MONTH(post_date) AS month, YEAR(post_date) AS year", 10, "            FROM ", 0
s_sql_cal_next_2:       db 10, "            WHERE post_date >  '", 0
s_sql_cal_next_3:       db "-01'", 10, "            AND MONTH( post_date ) != MONTH( '", 0
s_sql_cal_next_4:       db "-01' )", 10, "            AND post_status = 'publish'", 10, "                              ORDER  BY post_date ASC", 10, "                              LIMIT 1", 0
s_sql_cal_days_1:       db "SELECT DISTINCT DAYOFMONTH(post_date)", 10, "            FROM ", 0
s_sql_cal_days_2:       db " WHERE MONTH(post_date) = ", 0
s_sql_cal_days_3:       db 10, "            AND YEAR(post_date) = ", 0
s_sql_cal_days_4:       db 10, "            AND post_status = 'publish'", 10, "            AND post_date < '", 0
s_sql_cal_titles_1:     db "SELECT post_title, DAYOFMONTH(post_date) as dom FROM ", 0
s_sql_cal_titles_2:     db " WHERE YEAR(post_date) = '", 0
s_sql_cal_titles_3:     db "' AND MONTH(post_date) = '", 0
s_sql_cal_titles_4:     db "' AND post_date < '", 0
s_sql_cal_titles_5:     db "' AND post_status = 'publish'", 0

s_cal_tbl_1:            db '<table id="wp-calendar">', 10, "    <caption>", 0
s_cal_tbl_2:            db "</caption>", 10, "    <thead>", 10, "    <tr>", 0
s_cal_th_1:             db 10, 9, 9, '<th abbr="', 0
s_cal_th_2:             db '" scope="col" title="', 0
s_cal_th_3:             db '">', 0
s_cal_th_4:             db "</th>", 0
s_cal_thead_end:        db 10, "    </tr>", 10, "    </thead>", 10, 10, "    <tfoot>", 10, "    <tr>", 0
s_cal_prev_1:           db 10, 9, 9, '<td abbr="', 0
s_cal_prev_2:           db '" colspan="3" id="prev"><a href="', 0
s_cal_prev_3:           db '" title="', 0
s_cal_prev_4:           db '">&laquo; ', 0
s_cal_prev_5:           db "</a></td>", 0
s_cal_prev_fmt:         db "View posts for %1$s %2$s", 0
s_cal_prev_pad:         db 10, 9, 9, '<td colspan="3" id="prev" class="pad">&nbsp;</td>', 0
s_cal_mid_pad:          db 10, 9, 9, '<td class="pad">&nbsp;</td>', 0
s_cal_next_2:           db '" colspan="3" id="next"><a href="', 0
s_cal_next_3:           db '" title="View posts for ', 0
s_cal_next_4:           db '">', 0
s_cal_next_5:           db " &raquo;</a></td>", 0
s_cal_next_pad:         db 10, 9, 9, '<td colspan="3" id="next" class="pad">&nbsp;</td>', 0
s_cal_tfoot_end:        db 10, "    </tr>", 10, "    </tfoot>", 10, 10, "    <tbody>", 10, "    <tr>", 0
s_cal_pad_pre_1:        db 10, 9, 9, '<td colspan="', 0
s_cal_pad_pre_2:        db '" class="pad">&nbsp;</td>', 0
s_cal_newrow:           db 10, 9, "</tr>", 10, 9, "<tr>", 10, 9, 9, 0
s_cal_td_today:         db '<td id="today">', 0
s_cal_td:               db "<td>", 0
s_cal_td_end:           db "</td>", 0
s_cal_day_a_1:          db '<a href="', 0
s_cal_day_a_2:          db '" title="', 0
s_cal_day_a_3:          db '">', 0
s_cal_pad_post_1:       db 10, 9, 9, '<td class="pad" colspan="', 0
s_cal_pad_post_2:       db '">&nbsp;</td>', 0
s_cal_tbl_end:          db 10, 9, "</tr>", 10, 9, "</tbody>", 10, 9, "</table>", 0

; allowed_tags
s_attr_eq:              db '=""', 0
s_tag_end_sp:           db "> ", 0

; generator / language_attributes / rsd_link
s_gen_xhtml:            db "xhtml", 0
s_gen_html:             db "html", 0
s_gen_atom:             db "atom", 0
s_gen_rss2:             db "rss2", 0
s_gen_rdf:              db "rdf", 0
s_gen_comment:          db "comment", 0
s_gen_html_1:           db '<meta name="generator" content="WPASM ', 0
s_gen_html_2:           db '" />', 0
s_gen_atom_1:           db '<generator url="http://wordpress.org/" version="', 0
s_gen_atom_2:           db '">WPASM</generator>', 0
s_gen_rss2_1:           db "<generator>http://wordpress.org/?v=", 0
s_gen_rss2_2:           db "</generator>", 0
s_gen_rdf_1:            db '<admin:generatorAgent rdf:resource="http://wordpress.org/?v=', 0
s_gen_rdf_2:            db '" />', 0
s_gen_cmt_1:            db '<!-- generator="wordpress/', 0
s_gen_cmt_2:            db '" -->', 0
s_lang_attrs:           db 'dir="ltr" lang="en-US"', 0
s_rsd_1:                db 9, '<link rel="EditURI" type="application/rsd+xml" title="RSD" href="', 0
s_rsd_2:                db '/xmlrpc.php?rsd" />', 10, 0

section .text

; ----------------------------------------------------------------------------
; Local helpers
; ----------------------------------------------------------------------------

; _tfg_opt(const char *name_cstr) -> Str* (never NULL)
_tfg_opt:
    push rbx
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .ok
    call str_empty
.ok:
    pop rbx
    ret

; _tfg_obj_str(PhpArray *obj, const char *key_cstr) -> Str* (empty if missing)
_tfg_obj_str:
    push rbx
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jnz .done
.empty:
    call str_empty
.done:
    pop rbx
    ret

; _tfg_obj_int(PhpArray *obj, const char *key_cstr) -> int64_t (0 if missing)
_tfg_obj_int:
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

; _tfg_arr_str_key(PhpArray *arr, Str *key) -> Str* (empty if missing)
_tfg_arr_str_key:
    push rbx
    test rdi, rdi
    jz .empty
    test rsi, rsi
    jz .empty
    call arr_get_str
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jnz .done
.empty:
    call str_empty
.done:
    pop rbx
    ret

; _tfg_str_is_empty(Str *s) -> 1 if NULL or len==0 else 0
_tfg_str_is_empty:
    test rdi, rdi
    jz .yes
    cmp qword [rdi + STR_LEN], 0
    je .yes
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

; _tfg_str_is_truthy(Str *s) -> 1 if non-empty and not "0"
_tfg_str_is_truthy:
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

; _tfg_filter1(const char *tag_cstr, Str *val) -> Str*
_tfg_filter1:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    test r12, r12
    jnz .vok
    call str_empty
    mov r12, rax
.vok:
    mov rdi, rbx
    call str_from_cstr
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; _tfg_filter2(const char *tag_cstr, Str *val, Str *arg1) -> Str*
_tfg_filter2:
    push rbx
    push r12
    push r13
    sub rsp, 16                 ; [rsp]=extra[0]
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    test r12, r12
    jnz .vok
    call str_empty
    mov r12, rax
.vok:
    test r13, r13
    jnz .aok
    call str_empty
    mov r13, rax
.aok:
    mov rdi, r13
    call zval_str
    mov [rsp], rax
    mov rdi, rbx
    call str_from_cstr
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    mov rdx, rsp
    mov rcx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; _tfg_str_eq_cstr(Str *s, const char *cstr) -> 1/0
_tfg_str_eq_cstr:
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

; _tfg_translate_cstr(const char *cstr) -> Str*
_tfg_translate_cstr:
    push rbx
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    pop rbx
    ret

; _tfg_echo_str(Str *s)
_tfg_echo_str:
    test rdi, rdi
    jz .ret
    jmp http_echo
.ret:
    ret

; _tfg_gmt_offset_sec() -> int64_t seconds (int(gmt_offset * 3600))
_tfg_gmt_offset_sec:
    push rbx
    lea rdi, [s_gmt_offset]
    call _tfg_opt
    mov rdi, rax
    mov rsi, 10
    call str_intval
    imul rax, rax, 3600
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:27
; void wp_loginout(void)
; ============================================================================
global wp_loginout
wp_loginout:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8       ; rsp+0 = StrBuf

    call get_currentuserinfo

    mov rdi, rsp
    mov rsi, 128
    call buf_init

    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr

    lea rdi, [s_siteurl]
    call _tfg_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    cmp qword [g_user_ID], 0
    jne .logged_in

    mov rdi, rsp
    lea rsi, [s_wp_login_php]
    call buf_append_cstr
    lea rdi, [s_Login]
    call _tfg_translate_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    jmp .close_a

.logged_in:
    mov rdi, rsp
    lea rsi, [s_wp_logout_php]
    call buf_append_cstr
    lea rdi, [s_Logout]
    call _tfg_translate_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.close_a:
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr

    mov rdi, rsp
    call buf_to_str
    lea rdi, [s_loginout_flt]
    mov rsi, rax
    call _tfg_filter1
    mov rdi, rax
    call _tfg_echo_str

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:40
; void wp_register(Str *before, Str *after)
; ============================================================================
global wp_register
wp_register:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rdi                ; before
    mov r13, rsi                ; after
    test r12, r12
    jnz .b_ok
    lea rdi, [s_li_open]
    call str_from_cstr
    mov r12, rax
.b_ok:
    test r13, r13
    jnz .a_ok
    lea rdi, [s_li_close]
    call str_from_cstr
    mov r13, rax
.a_ok:

    call get_currentuserinfo

    cmp qword [g_user_ID], 0
    jne .site_admin

    lea rdi, [s_users_can_register]
    call _tfg_opt
    mov rdi, rax
    call _tfg_str_is_truthy
    test rax, rax
    jz .empty_link

    ; Register link
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call _tfg_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_wp_register_php]
    call buf_append_cstr
    lea rdi, [s_Register]
    call _tfg_translate_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    jmp .apply

.empty_link:
    call str_empty
    jmp .apply

.site_admin:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call _tfg_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_wp_admin_slash]
    call buf_append_cstr
    lea rdi, [s_Site_Admin]
    call _tfg_translate_cstr
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

.apply:
    lea rdi, [s_register_flt]
    mov rsi, rax
    call _tfg_filter1
    mov rdi, rax
    call _tfg_echo_str

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:56
; void wp_meta(void)
; ============================================================================
global wp_meta
wp_meta:
    push rbx
    lea rdi, [s_wp_meta]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1228
; void wp_head(void)
; ============================================================================
global wp_head
wp_head:
    push rbx
    lea rdi, [s_wp_head]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1232
; void wp_footer(void)
; ============================================================================
global wp_footer
wp_footer:
    push rbx
    lea rdi, [s_wp_footer]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:60
; void bloginfo(Str *show)
; ============================================================================
global bloginfo
bloginfo:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi                ; show
    call get_bloginfo
    lea rdi, [s_bloginfo_flt]
    mov rsi, rax
    mov rdx, r12
    call _tfg_filter2
    mov rdi, rax
    xor esi, esi
    call convert_chars
    mov rdi, rax
    call _tfg_echo_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:66
; Str* get_bloginfo(Str *show)
; ============================================================================
global get_bloginfo
get_bloginfo:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi                ; show
    test r12, r12
    jz .case_name
    cmp qword [r12 + STR_LEN], 0
    je .case_name

    ; 'url', 'home', 'siteurl'
    mov rdi, r12
    lea rsi, [s_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_home
    mov rdi, r12
    lea rsi, [s_home]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_home
    mov rdi, r12
    lea rsi, [s_siteurl]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_home

    ; 'wpurl'
    mov rdi, r12
    lea rsi, [s_wpurl]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_wpurl

    ; 'description'
    mov rdi, r12
    lea rsi, [s_description]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_desc

    ; 'rdf_url'
    mov rdi, r12
    lea rsi, [s_rdf_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_rdf

    ; 'rss_url'
    mov rdi, r12
    lea rsi, [s_rss_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_rss

    ; 'rss2_url'
    mov rdi, r12
    lea rsi, [s_rss2_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_rss2

    ; 'atom_url'
    mov rdi, r12
    lea rsi, [s_atom_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_atom

    ; 'comments_rss2_url'
    mov rdi, r12
    lea rsi, [s_comments_rss2_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_comments_rss2

    ; 'pingback_url'
    mov rdi, r12
    lea rsi, [s_pingback_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_pingback

    ; 'stylesheet_url'
    mov rdi, r12
    lea rsi, [s_stylesheet_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_stylesheet_url

    ; 'stylesheet_directory'
    mov rdi, r12
    lea rsi, [s_stylesheet_directory]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_stylesheet_dir

    ; 'template_directory', 'template_url'
    mov rdi, r12
    lea rsi, [s_template_directory]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_template_dir
    mov rdi, r12
    lea rsi, [s_template_url]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_template_dir

    ; 'admin_email'
    mov rdi, r12
    lea rsi, [s_admin_email]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_admin_email

    ; 'charset'
    mov rdi, r12
    lea rsi, [s_charset]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_charset

    ; 'html_type'
    mov rdi, r12
    lea rsi, [s_html_type]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_html_type

    ; 'version'
    mov rdi, r12
    lea rsi, [s_version]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .case_version

    jmp .case_name

.case_home:
    lea rdi, [s_home]
    call _tfg_opt
    jmp .done

.case_wpurl:
    lea rdi, [s_siteurl]
    call _tfg_opt
    jmp .done

.case_desc:
    lea rdi, [s_blogdescription]
    call _tfg_opt
    jmp .done

.case_rdf:
    lea rdi, [s_rdf]
    call str_from_cstr
    mov rdi, rax
    call get_feed_link
    jmp .done

.case_rss:
    lea rdi, [s_rss]
    call str_from_cstr
    mov rdi, rax
    call get_feed_link
    jmp .done

.case_rss2:
    lea rdi, [s_rss2]
    call str_from_cstr
    mov rdi, rax
    call get_feed_link
    jmp .done

.case_atom:
    lea rdi, [s_atom]
    call str_from_cstr
    mov rdi, rax
    call get_feed_link
    jmp .done

.case_comments_rss2:
    lea rdi, [s_comments_rss2]
    call str_from_cstr
    mov rdi, rax
    call get_feed_link
    jmp .done

.case_pingback:
    lea rdi, [s_siteurl]
    call _tfg_opt
    mov rbx, rax
    lea rdi, [s_xmlrpc_path]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    jmp .done

.case_stylesheet_url:
    ; source: functions.php:1460 get_stylesheet_uri()
    call get_stylesheet_directory_uri
    mov rbx, rax                ; dir_uri
    lea rdi, [s_style_css_path]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    lea rdi, [s_stylesheet_uri_flt]
    mov rsi, rax
    mov rdx, rbx
    call _tfg_filter2
    jmp .done

.case_stylesheet_dir:
    call get_stylesheet_directory_uri
    jmp .done

.case_template_dir:
    call get_template_directory_uri
    jmp .done

.case_admin_email:
    lea rdi, [s_admin_email]
    call _tfg_opt
    jmp .done

.case_charset:
    lea rdi, [s_blog_charset]
    call _tfg_opt
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_empty
    test rax, rax
    jz .ret_rbx
    lea rdi, [s_utf8]
    call str_from_cstr
    jmp .done
.ret_rbx:
    mov rax, rbx
    jmp .done

.case_html_type:
    lea rdi, [s_html_type]
    call str_from_cstr
    mov rdi, rax
    call get_option
    test rax, rax
    jnz .done
    call str_empty
    jmp .done

.case_version:
    mov rax, [g_wp_version]
    test rax, rax
    jnz .done
    lea rdi, [s_wp_ver_fallback]
    call str_from_cstr
    jmp .done

.case_name:
    lea rdi, [s_blogname]
    call _tfg_opt

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:3
; Str* get_bloginfo_rss(Str *show)
; ============================================================================
global get_bloginfo_rss
get_bloginfo_rss:
    push rbx
    call get_bloginfo
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    xor esi, esi
    call convert_chars
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:8
; void bloginfo_rss(Str *show)
; ============================================================================
global bloginfo_rss
bloginfo_rss:
    push rbx
    call get_bloginfo_rss
    mov rdi, rax
    call _tfg_echo_str
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:130
; Str*/void wp_title(Str *sep, int64_t display)
; ============================================================================
global wp_title
wp_title:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [rsp]=buf, [rsp+32]=title Str* (0=unset)

    mov r12, rdi                ; sep
    mov r13, rsi                ; display
    mov qword [rsp + BUF_SIZE], 0 ; title = NULL (unset)

    test r12, r12
    jnz .sep_ok
    lea rdi, [s_raquo]
    call str_from_cstr
    mov r12, rax
.sep_ok:

    ; $cat = get_query_var('cat')
    lea rdi, [s_cat]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jz .chk_catname
    ; if (!stristr($cat, '-'))
    lea rdi, [s_dash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_istr
    test rax, rax
    jnz .chk_catname
    mov rdi, rbx
    mov rsi, 10
    call str_intval
    mov rdi, rax
    call get_catname
    test rax, rax
    jz .cat_unset
    cmp qword [rax + STR_LEN], 0
    je .cat_unset
    mov [rsp + BUF_SIZE], rax
    jmp .chk_catname
.cat_unset:
    mov qword [rsp + BUF_SIZE], 0

.chk_catname:
    lea rdi, [s_category_name]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jz .chk_m

    ; if (stristr($category_name, '/'))
    lea rdi, [s_slash]
    call str_from_cstr
    mov r14, rax
    mov rdi, rbx
    mov rsi, r14
    call str_istr
    test rax, rax
    jz .catname_query
    mov rdi, r14
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r15, rax                ; PhpArray*
    mov rdi, r15
    call arr_count
    test rax, rax
    jz .catname_query
    dec rax
    mov rdi, r15
    mov rsi, rax
    push rax
    call arr_get_int
    pop rcx
    test rax, rax
    jz .catname_prev
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jnz .catname_query
.catname_prev:
    test rcx, rcx
    jz .catname_query
    dec rcx
    mov rdi, r15
    mov rsi, rcx
    call arr_get_int
    test rax, rax
    jz .catname_query
    mov rdi, rax
    call zval_to_str
    mov rbx, rax

.catname_query:
    mov rdi, rbx
    call wpdb_escape
    mov rbx, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_catname_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_catname_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_quote]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov [rsp + BUF_SIZE], rax

.chk_m:
    mov rbx, [g_m]
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jnz .have_m
    lea rdi, [s_m]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jz .chk_year
.have_m:
    ; $my_year = substr($m, 0, 4); $my_month = $month[substr($m, 4, 2)]
    mov rdi, rbx
    xor esi, esi
    mov edx, 4
    mov ecx, 1
    call str_substr
    mov r14, rax                ; my_year
    mov rdi, rbx
    mov esi, 4
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov r15, rax                ; my_month
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov [rsp + BUF_SIZE], rax

.chk_year:
    lea rdi, [s_year]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jz .chk_single

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str

    lea rdi, [s_monthnum]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r14, rax
    mov rdi, r14
    call _tfg_str_is_truthy
    test rax, rax
    jz .chk_day
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    lea rdi, [s_0]
    call str_from_cstr
    mov rdi, r14
    mov esi, 2
    mov rdx, rax
    mov ecx, STR_PAD_LEFT
    call str_pad
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.chk_day:
    lea rdi, [s_day]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r14, rax
    mov rdi, r14
    call _tfg_str_is_truthy
    test rax, rax
    jz .year_done
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    lea rdi, [s_0]
    call str_from_cstr
    mov rdi, r14
    mov esi, 2
    mov rdx, rax
    mov ecx, STR_PAD_LEFT
    call str_pad
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.year_done:
    mov rdi, rsp
    call buf_to_str
    mov [rsp + BUF_SIZE], rax

.chk_single:
    xor edi, edi
    call is_single
    test rax, rax
    jnz .do_single
    xor edi, edi
    call is_page
    test rax, rax
    jz .emit
.do_single:
    mov rdi, [g_posts]
    test rdi, rdi
    jz .try_gpost
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .try_gpost
    mov rdi, [rax + ZVAL_VAL]
    jmp .have_post0
.try_gpost:
    mov rdi, [g_post]
.have_post0:
    lea rsi, [s_post_title]
    call _tfg_obj_str
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    lea rdi, [s_single_post_title]
    mov rsi, rax
    call _tfg_filter1
    mov [rsp + BUF_SIZE], rax

.emit:
    mov r14, [rsp + BUF_SIZE]
    test r14, r14
    jz .ret_null

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r15, rax

    test r13, r13
    jz .ret_str
    mov rdi, r15
    call _tfg_echo_str
    xor eax, eax
    jmp .done
.ret_str:
    mov rax, r15
    jmp .done
.ret_null:
    xor eax, eax
.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:188
; Str*/void single_post_title(Str *prefix, int64_t display)
; ============================================================================
global single_post_title
single_post_title:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE

    mov r12, rdi                ; prefix
    mov r13, rsi                ; display
    test r12, r12
    jnz .p_ok
    call str_empty
    mov r12, rax
.p_ok:
    lea rdi, [s_p]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r14, rax                ; p Str*
    lea rdi, [s_name]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r15, rax                ; name Str*

    xor ebx, ebx                ; p_id
    test r14, r14
    jz .chk_name
    mov rdi, r14
    mov rsi, 10
    call str_intval
    mov rbx, rax
    test rbx, rbx
    jnz .have_pid

.chk_name:
    mov rdi, r15
    call _tfg_str_is_empty
    test rax, rax
    jnz .ret_null
    ; SELECT ID FROM wp_posts WHERE post_name = '$name'
    mov rdi, r15
    call wpdb_escape
    mov r15, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_postid_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_postid_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_quote]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .ret_null
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rbx, rax

.have_pid:
    mov rdi, rbx
    call get_post
    mov rdi, rax
    lea rsi, [s_post_title]
    call _tfg_obj_str
    lea rdi, [s_single_post_title]
    mov rsi, rax
    call _tfg_filter1
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov r14, rax

    test r13, r13
    jz .ret_str
    mov rdi, r12
    mov rsi, r14
    call str_concat
    mov rdi, rax
    call _tfg_echo_str
    xor eax, eax
    jmp .done
.ret_str:
    mov rax, r14
    jmp .done
.ret_null:
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:207
; Str*/void single_cat_title(Str *prefix, int64_t display)
; ============================================================================
global single_cat_title
single_cat_title:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; prefix
    mov r13, rsi                ; display
    test r12, r12
    jnz .p_ok
    call str_empty
    mov r12, rax
.p_ok:
    lea rdi, [s_cat]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    test rax, rax
    jz .ret_null
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .ret_null

    mov rdi, rax
    call get_catname
    mov rbx, rax
    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jz .ret_null

    mov rdi, rbx
    xor esi, esi
    call str_strip_tags
    mov rbx, rax
    test r13, r13
    jz .ret_str
    mov rdi, r12
    mov rsi, rbx
    call str_concat
    mov rdi, rax
    call _tfg_echo_str
    xor eax, eax
    jmp .done
.ret_str:
    mov rax, rbx
    jmp .done
.ret_null:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:220
; Str*/void single_month_title(Str *prefix, int64_t display)
; ============================================================================
global single_month_title
single_month_title:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE

    mov r12, rdi                ; prefix
    mov r13, rsi                ; display
    test r12, r12
    jnz .p_ok
    call str_empty
    mov r12, rax
.p_ok:
    xor r14d, r14d              ; my_year
    xor r15d, r15d              ; my_month

    lea rdi, [s_monthnum]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rbx, rax                ; monthnum
    lea rdi, [s_year]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r14, rax                ; year

    mov rdi, rbx
    call _tfg_str_is_truthy
    test rax, rax
    jz .try_m
    mov rdi, r14
    call _tfg_str_is_truthy
    test rax, rax
    jz .try_m

    ; str_pad($monthnum, 2, '0', STR_PAD_LEFT)
    lea rdi, [s_0]
    call str_from_cstr
    mov rdi, rbx
    mov esi, 2
    mov rdx, rax
    mov ecx, STR_PAD_LEFT
    call str_pad
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov r15, rax
    jmp .check_out

.try_m:
    mov rcx, [g_m]
    mov rdi, rcx
    call _tfg_str_is_truthy
    test rax, rax
    jz .check_out
    push rcx
    mov rdi, rcx
    xor esi, esi
    mov edx, 4
    mov ecx, 1
    call str_substr
    mov r14, rax
    pop rcx
    mov rdi, rcx
    mov esi, 4
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov r15, rax

.check_out:
    mov rdi, r15
    call _tfg_str_is_truthy
    test rax, rax
    jz .ret_monthnum
    test r13, r13
    jz .ret_monthnum

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call _tfg_echo_str
    xor eax, eax
    jmp .done

.ret_monthnum:
    mov rax, rbx
.done:
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:238
; Str* get_archives_link(Str *url, Str *text, Str *format, Str *before, Str *after)
; ============================================================================
global get_archives_link
get_archives_link:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [rsp]=buf, [rsp+32]=text, [rsp+40]=title_text

    mov r12, rdi                ; url
    mov r13, rdx                ; format
    mov r14, rcx                ; before
    mov r15, r8                 ; after
    mov rbx, rsi                ; text

    test r12, r12
    jnz .u_ok
    call str_empty
    mov r12, rax
.u_ok:
    test rbx, rbx
    jnz .t_ok
    call str_empty
    mov rbx, rax
.t_ok:
    test r13, r13
    jnz .f_ok
    lea rdi, [s_html]
    call str_from_cstr
    mov r13, rax
.f_ok:
    test r14, r14
    jnz .b_ok
    call str_empty
    mov r14, rax
.b_ok:
    test r15, r15
    jnz .a_ok
    call str_empty
    mov r15, rax
.a_ok:

    mov rdi, rbx
    call wptexturize
    mov [rsp + BUF_SIZE], rax       ; text
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov [rsp + BUF_SIZE + 8], rax   ; title_text

    mov rdi, rsp
    mov rsi, 160
    call buf_init

    ; 'link'
    mov rdi, r13
    lea rsi, [s_link]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .fmt_link

    ; 'option'
    mov rdi, r13
    lea rsi, [s_option]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .fmt_option

    ; 'html'
    mov rdi, r13
    lea rsi, [s_html]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .fmt_html

    ; custom: "\t$before<a href='$url' title='$title_text'>$text</a>$after\n"
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + BUF_SIZE + 8]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + BUF_SIZE]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    mov esi, 10
    call buf_append_byte
    jmp .finish

.fmt_link:
    ; "\t<link rel='archives' title='$title_text' href='$url' />\n"
    mov rdi, rsp
    lea rsi, [s_al_link_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + BUF_SIZE + 8]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_link_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_link_3]
    call buf_append_cstr
    jmp .finish

.fmt_option:
    ; "\t<option value='$url'>$before $text $after</option>\n"
    mov rdi, rsp
    lea rsi, [s_al_opt_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_opt_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + BUF_SIZE]
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_opt_3]
    call buf_append_cstr
    jmp .finish

.fmt_html:
    ; "\t<li>$before<a href='$url' title='$title_text'>$text</a>$after</li>\n"
    mov rdi, rsp
    lea rsi, [s_al_html_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + BUF_SIZE + 8]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + BUF_SIZE]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_a_4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_al_html_end]
    call buf_append_cstr

.finish:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:253
; void wp_get_archives(Str *args)
; ============================================================================
global wp_get_archives
wp_get_archives:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                 ; [0]=before, [8]=after, [16]=show_post_count

    mov rbx, rdi
    call arr_new
    mov r12, rax                ; $r
    test rbx, rbx
    jz .parsed
    mov rdi, rbx
    mov rsi, r12
    call wp_parse_str
.parsed:
    ; type (default '')
    mov rdi, r12
    lea rsi, [s_type]
    call _tfg_obj_str
    mov r13, rax

    ; limit (default '')
    mov rdi, r12
    lea rsi, [s_limit]
    call _tfg_obj_str
    mov r14, rax

    ; format (default 'html')
    mov rdi, r12
    lea rsi, [s_format]
    call arr_get_cstr
    test rax, rax
    jz .def_fmt
    mov rdi, rax
    call zval_to_str
    mov r15, rax
    jmp .got_fmt
.def_fmt:
    lea rdi, [s_html]
    call str_from_cstr
    mov r15, rax
.got_fmt:

    ; before (default '')
    mov rdi, r12
    lea rsi, [s_before]
    call _tfg_obj_str
    mov [rsp + 0], rax

    ; after (default '')
    mov rdi, r12
    lea rsi, [s_after]
    call _tfg_obj_str
    mov [rsp + 8], rax

    ; show_post_count (default false)
    mov rdi, r12
    lea rsi, [s_show_post_count]
    call arr_get_cstr
    xor ebx, ebx
    test rax, rax
    jz .got_cnt
    mov rdi, rax
    call zval_to_bool
    mov rbx, rax
.got_cnt:
    mov rdi, r13                ; type
    mov rsi, r14                ; limit
    mov rdx, r15                ; format
    mov rcx, [rsp + 0]          ; before
    mov r8, [rsp + 8]           ; after
    mov r9, rbx                 ; show_post_count
    call get_archives

    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:264
; void get_archives(Str *type, Str *limit, Str *format, Str *before, Str *after, int64_t show_post_count)
; ============================================================================
global get_archives
get_archives:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 80
    ; Stack layout:
    ; [rsp + 0..31]  = StrBuf
    ; [rsp + 32]     = type
    ; [rsp + 40]     = limit_sql Str*
    ; [rsp + 48]     = format
    ; [rsp + 56]     = before
    ; [rsp + 64]     = after
    ; [rsp + 72]     = show_post_count
    ; [rsp + 80]     = now Str*
    ; [rsp + 88]     = date_format Str*
    ; [rsp + 96]     = scratch / arc_w_last
    ; [rsp + 104]    = afterafter

    mov [rsp + 32], rdi
    mov r12, rsi                ; raw limit
    mov [rsp + 48], rdx
    mov [rsp + 56], rcx
    mov [rsp + 64], r8
    mov [rsp + 72], r9

    ; Default type = 'monthly'
    mov rdi, [rsp + 32]
    call _tfg_str_is_empty
    test rax, rax
    jz .t_ok
    lea rdi, [s_monthly]
    call str_from_cstr
    mov [rsp + 32], rax
.t_ok:
    ; Default format = 'html'
    cmp qword [rsp + 48], 0
    jne .f_ok
    lea rdi, [s_html]
    call str_from_cstr
    mov [rsp + 48], rax
.f_ok:
    cmp qword [rsp + 56], 0
    jne .b_ok
    call str_empty
    mov [rsp + 56], rax
.b_ok:
    cmp qword [rsp + 64], 0
    jne .a_ok
    call str_empty
    mov [rsp + 64], rax
.a_ok:

    ; Build limit_sql
    mov rdi, r12
    call _tfg_str_is_empty
    test rax, rax
    jz .has_limit
    call str_empty
    mov [rsp + 40], rax
    jmp .lim_ok
.has_limit:
    mov rdi, r12
    mov rsi, 10
    call str_intval
    mov rbx, rax
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    lea rsi, [s_LIMIT_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov [rsp + 40], rax
.lim_ok:

    lea rdi, [s_date_format]
    call _tfg_opt
    mov [rsp + 88], rax

    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov [rsp + 80], rax

    ; Dispatch on type
    mov rdi, [rsp + 32]
    lea rsi, [s_monthly]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .do_monthly

    mov rdi, [rsp + 32]
    lea rsi, [s_daily]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .do_daily

    mov rdi, [rsp + 32]
    lea rsi, [s_weekly]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .do_weekly

    mov rdi, [rsp + 32]
    lea rsi, [s_postbypost]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .do_postbypost
    jmp .done

; ---- MONTHLY ----
.do_monthly:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_arc_mo_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_mo_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_mo_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .done

    mov r12, [rax + ARR_HEAD]
    mov rax, [rsp + 64]
    mov [rsp + 104], rax        ; afterafter
.mo_loop:
    test r12, r12
    jz .done
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]   ; row PhpArray*

    mov rdi, r13
    lea rsi, [s_year]
    call _tfg_obj_int
    mov r14, rax                ; year
    mov rdi, r13
    lea rsi, [s_month_col]
    call _tfg_obj_int
    mov r15, rax                ; month

    mov rdi, r14
    mov rsi, r15
    call get_month_link
    mov rbx, rax                ; url

    ; text = "$month[zeroise(month,2)] $year"
    mov rdi, r15
    mov esi, 2
    call zeroise
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov [rsp + 96], rax         ; month_name

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, [rsp + 96]
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r14
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov r14, rax                ; text

    mov r8, [rsp + 64]          ; after
    cmp qword [rsp + 72], 0
    je .mo_emit
    ; after = '&nbsp;(' . posts . ')' . afterafter
    mov rdi, r13
    lea rsi, [s_posts_col]
    call _tfg_obj_str
    mov r15, rax
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_nbsp_lparen]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_rparen]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 104]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov [rsp + 64], rax
    mov r8, rax

.mo_emit:
    mov rdi, rbx                ; url
    mov rsi, r14                ; text
    mov rdx, [rsp + 48]         ; format
    mov rcx, [rsp + 56]         ; before
    ; r8 already = after
    call get_archives_link
    mov rdi, rax
    call _tfg_echo_str

    mov r12, [r12 + ENTRY_NEXT]
    jmp .mo_loop

; ---- DAILY ----
.do_daily:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_arc_day_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_mo_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_day_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .done
    mov r12, [rax + ARR_HEAD]
.day_loop:
    test r12, r12
    jz .done
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]
    mov rdi, r13
    lea rsi, [s_year]
    call _tfg_obj_int
    mov r14, rax
    mov rdi, r13
    lea rsi, [s_month_col]
    call _tfg_obj_int
    mov r15, rax
    mov rdi, r13
    lea rsi, [s_dayofmonth_col]
    call _tfg_obj_int
    mov [rsp + 96], rax         ; dom

    mov rdi, r14
    mov rsi, r15
    mov rdx, rax
    call get_day_link
    mov rbx, rax                ; url

    ; Build "YYYY-MM-DD 00:00:00"
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    mov rsi, r14
    call buf_append_i64
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    mov rdi, r15
    mov esi, 2
    call zeroise
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    mov rdi, [rsp + 96]
    mov esi, 2
    call zeroise
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_zero_date + 10] ; " 00:00:00"
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    mov rdi, [rsp + 88]
    mov rsi, rax
    mov edx, 1
    call mysql2date

    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp + 48]
    mov rcx, [rsp + 56]
    mov r8, [rsp + 64]
    call get_archives_link
    mov rdi, rax
    call _tfg_echo_str

    mov r12, [r12 + ENTRY_NEXT]
    jmp .day_loop

; ---- WEEKLY ----
.do_weekly:
    lea rdi, [s_start_of_week]
    call _tfg_opt
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 104], rax        ; start_of_week int

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_arc_wk_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 104]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_arc_wk_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_mo_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_day_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .done
    mov r12, [rax + ARR_HEAD]
    call str_empty
    mov [rsp + 96], rax         ; arc_w_last = ""
.wk_loop:
    test r12, r12
    jz .done
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]
    mov rdi, r13
    lea rsi, [s_week_col]
    call _tfg_obj_str
    mov r14, rax                ; week str
    mov rdi, r14
    mov rsi, [rsp + 96]
    call str_eq
    test rax, rax
    jnz .wk_next
    mov [rsp + 96], r14

    mov rdi, r13
    lea rsi, [s_yyyymmdd_col]
    call _tfg_obj_str
    mov rdi, rax
    mov rsi, [rsp + 104]
    call get_weekstartend
    mov r15, rax                ; array('start'=>..., 'end'=>...)

    mov rdi, r15
    lea rsi, [s_start_col]
    call _tfg_obj_int
    mov rdi, [rsp + 88]
    mov rsi, rax
    call date_i18n
    mov rbx, rax                ; start_str

    mov rdi, r15
    lea rsi, [s_end_col]
    call _tfg_obj_int
    mov rdi, [rsp + 88]
    mov rsi, rax
    call date_i18n
    mov r15, rax                ; end_str

    ; text = start_str . '&#8211;' . end_str
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_week_sep]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax                ; text

    ; url = home . '/?m=' . yr . '&amp;w=' . intval(week)
    mov rdi, r13
    lea rsi, [s_yr_col]
    call _tfg_obj_str
    mov r15, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfg_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_fmt_wk_url_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_fmt_wk_url_2]
    call buf_append_cstr
    mov rdi, r14
    mov rsi, 10
    call str_intval
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, rbx
    mov rdx, [rsp + 48]
    mov rcx, [rsp + 56]
    mov r8, [rsp + 64]
    call get_archives_link
    mov rdi, rax
    call _tfg_echo_str

.wk_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .wk_loop

; ---- POSTBYPOST ----
.do_postbypost:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_arc_pbp_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_mo_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_arc_day_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .done
    mov r12, [rax + ARR_HEAD]
.pbp_loop:
    test r12, r12
    jz .done
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]
    mov rdi, r13
    lea rsi, [s_post_date]
    call _tfg_obj_str
    mov rdi, rax
    lea rsi, [s_zero_date]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .pbp_next

    mov rdi, r13
    lea rsi, [s_ID]
    call _tfg_obj_int
    mov rdi, rax
    call get_permalink
    mov rbx, rax                ; url

    mov rdi, r13
    lea rsi, [s_post_title]
    call _tfg_obj_str
    mov r14, rax
    mov rdi, r14
    call _tfg_str_is_truthy
    test rax, rax
    jz .pbp_id_title
    mov rdi, r14
    xor esi, esi
    call str_strip_tags
    mov r14, rax
    jmp .pbp_emit
.pbp_id_title:
    mov rdi, r13
    lea rsi, [s_ID]
    call _tfg_obj_str
    mov r14, rax
.pbp_emit:
    mov rdi, rbx
    mov rsi, r14
    mov rdx, [rsp + 48]
    mov rcx, [rsp + 56]
    mov r8, [rsp + 64]
    call get_archives_link
    mov rdi, rax
    call _tfg_echo_str

.pbp_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .pbp_loop

.done:
    add rsp, BUF_SIZE + 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:364
; int64_t calendar_week_mod(int64_t num) -> ((num % 7) + 7) % 7
; ============================================================================
global calendar_week_mod
calendar_week_mod:
    mov rax, rdi
    cqo
    mov rcx, 7
    idiv rcx                    ; rdx = remainder in [-6..6]
    test rdx, rdx
    jns .ok
    add rdx, 7
.ok:
    mov rax, rdx
    ret

; ============================================================================
; source: template-functions-general.php:369
; void get_calendar(int64_t daylength)
; ============================================================================
global get_calendar
get_calendar:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 160
    ; Stack layout:
    ; [rsp + 0..31]   = StrBuf
    ; [rsp + 32]      = daylength
    ; [rsp + 40]      = week_begins (int)
    ; [rsp + 48]      = thismonth Str* ("01".."12")
    ; [rsp + 56]      = thisyear Str* ("2005")
    ; [rsp + 64]      = thismonth_int
    ; [rsp + 72]      = thisyear_int
    ; [rsp + 80]      = unixmonth (ts)
    ; [rsp + 88]      = previous row PhpArray*
    ; [rsp + 96]      = next row PhpArray*
    ; [rsp + 104]     = daywithpost PhpArray* (set of day ints)
    ; [rsp + 112]     = ak_titles_for_day PhpArray* (day int -> Str*)
    ; [rsp + 120]     = daysinmonth (int)
    ; [rsp + 128]     = newrow flag
    ; [rsp + 136]     = today_day (int)
    ; [rsp + 144]     = today_month Str*
    ; [rsp + 152]     = today_year Str*
    ; [rsp + 160]     = ak_title_separator Str*
    ; [rsp + 168]     = gmt_off_sec

    test rdi, rdi
    jnz .dl_ok
    mov edi, 1
.dl_ok:
    mov [rsp + 32], rdi

    ; Quick check: if (!$posts) check DB for any published post
    mov rdi, [g_posts]
    test rdi, rdi
    jz .chk_db_posts
    call arr_count
    test rax, rax
    jnz .have_some_posts
.chk_db_posts:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cal_any_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_any_2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .done
    mov rdi, rax
    call _tfg_str_is_truthy
    test rax, rax
    jz .done

.have_some_posts:
    ; week_begins
    lea rdi, [s_start_of_week]
    call _tfg_opt
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 40], rax

    call _tfg_gmt_offset_sec
    mov [rsp + 168], rax

    ; Determine thismonth / thisyear
    lea rdi, [s_monthnum]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r12, rax                ; monthnum
    lea rdi, [s_year]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov r13, rax                ; year

    mov rdi, r12
    call _tfg_str_is_truthy
    test rax, rax
    jz .cal_chk_w
    mov rdi, r13
    call _tfg_str_is_truthy
    test rax, rax
    jz .cal_chk_w

    mov rdi, r12
    mov rsi, 10
    call str_intval
    mov [rsp + 64], rax
    mov rdi, rax
    mov esi, 2
    call zeroise
    mov [rsp + 48], rax
    mov rdi, r13
    mov rsi, 10
    call str_intval
    mov [rsp + 72], rax
    mov rdi, rax
    call str_from_i64
    mov [rsp + 56], rax
    jmp .cal_have_ym

.cal_chk_w:
    mov rdi, [g_GET]
    lea rsi, [s_w]
    call _tfg_obj_int
    mov r14, rax                ; $w int
    test r14, r14
    jz .cal_chk_m
    ; $thisyear = intval(substr($m, 0, 4))
    mov rdi, [g_m]
    test rdi, rdi
    jz .w_yr_0
    xor esi, esi
    mov edx, 4
    mov ecx, 1
    call str_substr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    jmp .w_yr_ok
.w_yr_0:
    xor eax, eax
.w_yr_ok:
    mov [rsp + 72], rax
    mov rdi, rax
    call str_from_i64
    mov [rsp + 56], rax
    ; $d = (($w - 1) * 7) + 6
    dec r14
    imul r14, r14, 7
    add r14, 6
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cal_wk_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_wk_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_cal_wk_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .w_mo_ok
    lea rdi, [s_01]
    call str_from_cstr
.w_mo_ok:
    mov [rsp + 48], rax
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 64], rax
    jmp .cal_have_ym

.cal_chk_m:
    mov r14, [g_m]
    mov rdi, r14
    call _tfg_str_is_truthy
    test rax, rax
    jz .cal_default_now
    mov rdi, r14
    xor esi, esi
    mov edx, 4
    mov ecx, 1
    call str_substr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 72], rax
    mov rdi, rax
    call str_from_i64
    mov [rsp + 56], rax
    cmp qword [r14 + STR_LEN], 6
    jb .cal_m_01
    mov rdi, r14
    mov esi, 4
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 64], rax
    mov rdi, rax
    mov esi, 2
    call zeroise
    mov [rsp + 48], rax
    jmp .cal_have_ym
.cal_m_01:
    mov qword [rsp + 64], 1
    lea rdi, [s_01]
    call str_from_cstr
    mov [rsp + 48], rax
    jmp .cal_have_ym

.cal_default_now:
    lea rdi, [s_timestamp]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov rdi, rax
    mov rsi, 10
    call str_intval
    add rax, [rsp + 168]
    mov r14, rax                ; adjusted ts
    lea rdi, [s_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    call rt_gmdate
    mov [rsp + 56], rax
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 72], rax
    lea rdi, [s_m_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    call rt_gmdate
    mov [rsp + 48], rax
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 64], rax

.cal_have_ym:
    ; unixmonth = rt_gmmktime(0, 0, 0, thismonth_int, 1, thisyear_int)
    xor edi, edi
    xor esi, esi
    xor edx, edx
    mov rcx, [rsp + 64]
    mov r8d, 1
    mov r9, [rsp + 72]
    call rt_gmmktime
    mov [rsp + 80], rax

    ; Query $previous
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cal_prev_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_prev_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_prev_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov [rsp + 88], rax

    ; Query $next
    mov rdi, rsp
    mov rsi, 320
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cal_next_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_next_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_next_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_next_4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov [rsp + 96], rax

    ; Emit table header + caption
    lea rdi, [s_cal_tbl_1]
    call http_echo_cstr
    mov rdi, [rsp + 64]
    mov esi, 2
    call zeroise
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_space]
    call http_echo_cstr
    lea rdi, [s_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 80]
    call rt_gmdate
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_tbl_2]
    call http_echo_cstr

    ; day_abbrev = (daylength > 1) ? g_weekday_abbrev : g_weekday_initial
    mov r13, [g_weekday_initial]
    cmp qword [rsp + 32], 1
    jle .abbr_ok
    mov r13, [g_weekday_abbrev]
.abbr_ok:

    xor r12d, r12d              ; wdcount = 0..6
.wd_loop:
    cmp r12, 7
    jge .wd_done
    mov rax, r12
    add rax, [rsp + 40]
    xor edx, edx
    mov rcx, 7
    div rcx                     ; rdx = (wdcount + week_begins) % 7
    mov rdi, [g_weekday]
    test rdi, rdi
    jz .wd_empty
    mov rsi, rdx
    call arr_get_int
    test rax, rax
    jz .wd_empty
    mov rdi, rax
    call zval_to_str
    mov r14, rax
    jmp .wd_have
.wd_empty:
    call str_empty
    mov r14, rax
.wd_have:
    lea rdi, [s_cal_th_1]
    call http_echo_cstr
    mov rdi, r14
    call _tfg_echo_str
    lea rdi, [s_cal_th_2]
    call http_echo_cstr
    mov rdi, r14
    call _tfg_echo_str
    lea rdi, [s_cal_th_3]
    call http_echo_cstr
    mov rdi, r13
    mov rsi, r14
    call _tfg_arr_str_key
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_th_4]
    call http_echo_cstr
    inc r12
    jmp .wd_loop

.wd_done:
    lea rdi, [s_cal_thead_end]
    call http_echo_cstr

    ; tfoot: previous
    mov r12, [rsp + 88]
    test r12, r12
    jz .no_prev
    mov rdi, r12
    lea rsi, [s_month_col]
    call _tfg_obj_int
    mov r13, rax                ; prev_mo
    mov rdi, r12
    lea rsi, [s_year]
    call _tfg_obj_int
    mov r14, rax                ; prev_yr
    mov rdi, r13
    mov esi, 2
    call zeroise
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov r15, rax                ; prev_month_name

    lea rdi, [s_cal_prev_1]
    call http_echo_cstr
    mov rdi, r15
    call _tfg_echo_str
    lea rdi, [s_cal_prev_2]
    call http_echo_cstr
    mov rdi, r14
    mov rsi, r13
    call get_month_link
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_prev_3]
    call http_echo_cstr

    ; sprintf(__('View posts for %1$s %2$s'), prev_month_name, prev_year_str)
    lea rdi, [s_cal_prev_fmt]
    call _tfg_translate_cstr
    mov rbx, rax
    mov rdi, r15
    call zval_str
    push rax
    mov rdi, r14
    call str_from_i64
    mov rdi, rax
    call zval_str
    push rax
    ; args array on stack: [rsp+8]=arg0, [rsp+0]=arg1 -> swap so [0]=arg0, [8]=arg1
    pop rcx
    pop rax
    push rcx
    push rax
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 2
    call rt_sprintf
    add rsp, 16
    mov rdi, rax
    call _tfg_echo_str

    lea rdi, [s_cal_prev_4]
    call http_echo_cstr
    mov rdi, [g_month_abbrev]
    mov rsi, r15
    call _tfg_arr_str_key
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_prev_5]
    call http_echo_cstr
    jmp .mid_pad

.no_prev:
    lea rdi, [s_cal_prev_pad]
    call http_echo_cstr

.mid_pad:
    lea rdi, [s_cal_mid_pad]
    call http_echo_cstr

    ; tfoot: next
    mov r12, [rsp + 96]
    test r12, r12
    jz .no_next
    mov rdi, r12
    lea rsi, [s_month_col]
    call _tfg_obj_int
    mov r13, rax
    mov rdi, r12
    lea rsi, [s_year]
    call _tfg_obj_int
    mov r14, rax
    mov rdi, r13
    mov esi, 2
    call zeroise
    mov rdi, [g_month]
    mov rsi, rax
    call _tfg_arr_str_key
    mov r15, rax

    lea rdi, [s_cal_prev_1]
    call http_echo_cstr
    mov rdi, r15
    call _tfg_echo_str
    lea rdi, [s_cal_next_2]
    call http_echo_cstr
    mov rdi, r14
    mov rsi, r13
    call get_month_link
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_next_3]
    call http_echo_cstr
    mov rdi, r15
    call _tfg_echo_str
    lea rdi, [s_space]
    call http_echo_cstr
    mov rdi, r14
    call str_from_i64
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_next_4]
    call http_echo_cstr
    mov rdi, [g_month_abbrev]
    mov rsi, r15
    call _tfg_arr_str_key
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_next_5]
    call http_echo_cstr
    jmp .tbody_start

.no_next:
    lea rdi, [s_cal_next_pad]
    call http_echo_cstr

.tbody_start:
    lea rdi, [s_cal_tfoot_end]
    call http_echo_cstr

    ; Get dayswithposts
    call arr_new
    mov [rsp + 104], rax
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov rbx, rax                ; now_mysql

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cal_days_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_days_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_days_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_days_4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_quote]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_ARRAY_N
    call wpdb_get_results
    test rax, rax
    jz .titles_step
    mov r12, [rax + ARR_HEAD]
.dwp_loop:
    test r12, r12
    jz .titles_step
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]
    mov rdi, r13
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .dwp_next
    mov rdi, rax
    call zval_to_int
    mov r14, rax
    mov edi, 1
    call zval_int
    mov rdi, [rsp + 104]
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
.dwp_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .dwp_loop

.titles_step:
    ; Determine ak_title_separator based on HTTP_USER_AGENT
    mov rdi, [g_SERVER]
    lea rsi, [s_HTTP_USER_AGENT]
    call _tfg_obj_str
    mov r12, rax
    lea rdi, [s_MSIE]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .sep_nl
    mov rdi, r12
    call str_tolower
    mov r12, rax
    lea rdi, [s_camino]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .sep_nl
    lea rdi, [s_safari]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .sep_nl
    lea rdi, [s_comma_sp]
    call str_from_cstr
    mov [rsp + 160], rax
    jmp .query_titles
.sep_nl:
    lea rdi, [s_nl]
    call str_from_cstr
    mov [rsp + 160], rax

.query_titles:
    call arr_new
    mov [rsp + 112], rax
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cal_titles_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_titles_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_titles_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_titles_4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cal_titles_5]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .pad_start
    mov r12, [rax + ARR_HEAD]
.t_loop:
    test r12, r12
    jz .pad_start
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]
    mov rdi, r13
    lea rsi, [s_dom_col]
    call _tfg_obj_int
    mov r14, rax                ; dom
    mov rdi, r13
    lea rsi, [s_post_title]
    call _tfg_obj_str
    mov rdi, rax
    call wptexturize
    mov r15, rax
    lea rdi, [s_dquote]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_quot_ent]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r15
    call str_replace
    mov r15, rax                ; escaped title

    mov rdi, [rsp + 112]
    mov rsi, r14
    call arr_get_int
    test rax, rax
    jz .t_first
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, rbx
    mov rsi, [rsp + 160]
    call str_concat
    mov rdi, rax
    mov rsi, r15
    call str_concat
    mov r15, rax
.t_first:
    mov rdi, r15
    call zval_str
    mov rdi, [rsp + 112]
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    mov r12, [r12 + ENTRY_NEXT]
    jmp .t_loop

.pad_start:
    ; pad = calendar_week_mod(date('w', unixmonth) - week_begins)
    lea rdi, [s_w]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 80]
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    sub rax, [rsp + 40]
    mov rdi, rax
    call calendar_week_mod
    test rax, rax
    jz .prep_days
    mov r12, rax
    lea rdi, [s_cal_pad_pre_1]
    call http_echo_cstr
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_pad_pre_2]
    call http_echo_cstr

.prep_days:
    ; daysinmonth = intval(date('t', unixmonth))
    lea rdi, [s_t_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 80]
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 120], rax

    ; Compute today_day / today_month / today_year
    call rt_time
    add rax, [rsp + 168]
    mov r12, rax
    lea rdi, [s_j]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 136], rax
    lea rdi, [s_m_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call rt_gmdate
    mov [rsp + 144], rax
    lea rdi, [s_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call rt_gmdate
    mov [rsp + 152], rax

    mov qword [rsp + 128], 0    ; newrow = false
    mov r12, 1                  ; day = 1..daysinmonth
.cal_day_loop:
    cmp r12, [rsp + 120]
    jg .cal_day_done
    cmp qword [rsp + 128], 0
    je .no_newrow
    lea rdi, [s_cal_newrow]
    call http_echo_cstr
.no_newrow:
    mov qword [rsp + 128], 0

    ; Check today
    cmp r12, [rsp + 136]
    jne .not_today
    mov rdi, [rsp + 48]
    mov rsi, [rsp + 144]
    call str_eq
    test rax, rax
    jz .not_today
    mov rdi, [rsp + 56]
    mov rsi, [rsp + 152]
    call str_eq
    test rax, rax
    jz .not_today
    lea rdi, [s_cal_td_today]
    call http_echo_cstr
    jmp .day_body
.not_today:
    lea rdi, [s_cal_td]
    call http_echo_cstr

.day_body:
    mov rdi, [rsp + 104]
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .day_plain

    lea rdi, [s_cal_day_a_1]
    call http_echo_cstr
    mov rdi, [rsp + 72]
    mov rsi, [rsp + 64]
    mov rdx, r12
    call get_day_link
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_day_a_2]
    call http_echo_cstr
    mov rdi, [rsp + 112]
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .day_no_title
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call _tfg_echo_str
.day_no_title:
    lea rdi, [s_cal_day_a_3]
    call http_echo_cstr
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_a_close]
    call http_echo_cstr
    jmp .day_td_close

.day_plain:
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call _tfg_echo_str

.day_td_close:
    lea rdi, [s_cal_td_end]
    call http_echo_cstr

    ; Check if end of week row: 6 == calendar_week_mod(w - week_begins)
    xor edi, edi
    xor esi, esi
    xor edx, edx
    mov rcx, [rsp + 64]
    mov r8, r12
    mov r9, [rsp + 72]
    call rt_gmmktime
    mov r13, rax
    lea rdi, [s_w]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    sub rax, [rsp + 40]
    mov rdi, rax
    call calendar_week_mod
    cmp rax, 6
    jne .day_inc
    mov qword [rsp + 128], 1
.day_inc:
    inc r12
    jmp .cal_day_loop

.cal_day_done:
    ; Trailing pad (note: r12 == daysinmonth + 1, exact PHP loop-exit $day!)
    xor edi, edi
    xor esi, esi
    xor edx, edx
    mov rcx, [rsp + 64]
    mov r8, r12
    mov r9, [rsp + 72]
    call rt_gmmktime
    mov r13, rax
    lea rdi, [s_w]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    sub rax, [rsp + 40]
    mov rdi, rax
    call calendar_week_mod
    mov r13, 7
    sub r13, rax
    cmp r13, 0
    je .tbl_close
    cmp r13, 7
    je .tbl_close
    lea rdi, [s_cal_pad_post_1]
    call http_echo_cstr
    mov rdi, r13
    call str_from_i64
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_cal_pad_post_2]
    call http_echo_cstr

.tbl_close:
    lea rdi, [s_cal_tbl_end]
    call http_echo_cstr

.done:
    add rsp, BUF_SIZE + 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:557
; Str* allowed_tags(void)
; ============================================================================
global allowed_tags
allowed_tags:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov rdi, rsp
    mov rsi, 256
    call buf_init

    mov rax, [g_allowedtags]
    test rax, rax
    jz .finish
    mov r12, [rax + ARR_HEAD]
.tag_loop:
    test r12, r12
    jz .finish
    mov rdi, rsp
    mov esi, '<'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [r12 + ENTRY_KEY_STR]
    test rsi, rsi
    jz .tag_next
    call buf_append_str

    mov rax, [r12 + ENTRY_VAL]
    test rax, rax
    jz .tag_close
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .tag_close
    mov rbx, [rax + ZVAL_VAL]
    test rbx, rbx
    jz .tag_close
    mov r13, [rbx + ARR_HEAD]
.attr_loop:
    test r13, r13
    jz .tag_close
    mov rsi, [r13 + ENTRY_KEY_STR]
    test rsi, rsi
    jz .attr_next
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [r13 + ENTRY_KEY_STR]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_attr_eq]
    call buf_append_cstr
.attr_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .attr_loop

.tag_close:
    mov rdi, rsp
    lea rsi, [s_tag_end_sp]
    call buf_append_cstr
.tag_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .tag_loop

.finish:
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, ENT_COMPAT
    call htmlentities

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:574
; void the_date_xml(void)
; ============================================================================
global the_date_xml
the_date_xml:
    push rbx
    mov rdi, [g_post]
    lea rsi, [s_post_date]
    call _tfg_obj_str
    mov rbx, rax
    lea rdi, [s_Ymd_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    mov edx, 1
    call mysql2date
    mov rdi, rax
    call _tfg_echo_str
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:580
; Str*/void the_date(Str *d, Str *before, Str *after, int64_t echo)
; ============================================================================
global the_date
the_date:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; [rsp+32]=extra[0..2] (24B)

    mov r12, rdi                ; d
    mov r13, rsi                ; before
    mov r14, rdx                ; after
    mov r15, rcx                ; echo
    test r12, r12
    jnz .d_ok
    call str_empty
    mov r12, rax
.d_ok:
    test r13, r13
    jnz .b_ok
    call str_empty
    mov r13, rax
.b_ok:
    test r14, r14
    jnz .a_ok
    call str_empty
    mov r14, rax
.a_ok:

    mov rdi, rsp
    mov rsi, 64
    call buf_init

    ; if ($day != $previousday)
    mov rdi, [g_currentday]
    mov rsi, [g_previousday]
    test rdi, rdi
    jz .same_day
    test rsi, rsi
    jz .diff_day
    call str_eq
    test rax, rax
    jnz .same_day

.diff_day:
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str

    mov rdi, r12
    call _tfg_str_is_empty
    test rax, rax
    jz .use_d
    lea rdi, [s_date_format]
    call _tfg_opt
    mov rbx, rax
    jmp .fmt_date
.use_d:
    mov rbx, r12
.fmt_date:
    mov rdi, [g_post]
    lea rsi, [s_post_date]
    call _tfg_obj_str
    mov rdi, rbx
    mov rsi, rax
    mov edx, 1
    call mysql2date
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str

    mov rax, [g_currentday]
    mov [g_previousday], rax

.same_day:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax                ; $the_date

    ; apply_filters('the_date', $the_date, $d, $before, $after)
    mov rdi, r12
    call zval_str
    mov [rsp + BUF_SIZE + 0], rax
    mov rdi, r13
    call zval_str
    mov [rsp + BUF_SIZE + 8], rax
    mov rdi, r14
    call zval_str
    mov [rsp + BUF_SIZE + 16], rax

    lea rdi, [s_the_date]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    lea rdx, [rsp + BUF_SIZE]
    mov rcx, 3
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rbx, rax

    test r15, r15
    jz .ret_str
    mov rdi, rbx
    call _tfg_echo_str
    xor eax, eax
    jmp .done
.ret_str:
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:601
; void the_time(Str *d)
; ============================================================================
global the_time
the_time:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jnz .d_ok
    call str_empty
    mov r12, rax
.d_ok:
    mov rdi, r12
    call get_the_time
    lea rdi, [s_the_time]
    mov rsi, rax
    mov rdx, r12
    call _tfg_filter2
    mov rdi, rax
    call _tfg_echo_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:605
; Str* get_the_time(Str *d)
; ============================================================================
global get_the_time
get_the_time:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jnz .d_ok
    call str_empty
    mov r12, rax
.d_ok:
    mov rdi, r12
    call _tfg_str_is_empty
    test rax, rax
    jz .use_d
    lea rdi, [s_time_format]
    call _tfg_opt
    mov rdi, rax
    xor esi, esi
    call get_post_time
    jmp .flt
.use_d:
    mov rdi, r12
    xor esi, esi
    call get_post_time
.flt:
    lea rdi, [s_get_the_time]
    mov rsi, rax
    mov rdx, r12
    call _tfg_filter2
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:613
; Str* get_post_time(Str *d, int64_t gmt)
; ============================================================================
global get_post_time
get_post_time:
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov r12, rdi                ; d
    mov r13, rsi                ; gmt
    test r12, r12
    jnz .d_ok
    lea rdi, [s_U_fmt]
    call str_from_cstr
    mov r12, rax
.d_ok:
    mov rdi, [g_post]
    test r13, r13
    jnz .use_gmt
    lea rsi, [s_post_date]
    jmp .get_dt
.use_gmt:
    lea rsi, [s_post_date_gmt]
.get_dt:
    call _tfg_obj_str
    mov rdi, r12
    mov rsi, rax
    mov edx, 1
    call mysql2date
    mov rbx, rax

    ; apply_filters('get_the_time', $time, $d, $gmt)
    mov rdi, r12
    call zval_str
    mov [rsp + 0], rax
    mov rdi, r13
    call zval_bool
    mov [rsp + 8], rax
    lea rdi, [s_get_the_time]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    mov rdx, rsp
    mov rcx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:624
; void the_weekday(void)
; ============================================================================
global the_weekday
the_weekday:
    push rbx
    mov rdi, [g_post]
    lea rsi, [s_post_date]
    call _tfg_obj_str
    mov rbx, rax
    lea rdi, [s_w]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    mov edx, 1
    call mysql2date
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, [g_weekday]
    test rdi, rdi
    jz .empty
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    jmp .flt
.empty:
    call str_empty
.flt:
    lea rdi, [s_the_weekday]
    mov rsi, rax
    call _tfg_filter1
    mov rdi, rax
    call _tfg_echo_str
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php:631
; void the_weekday_date(Str *before, Str *after)
; ============================================================================
global the_weekday_date
the_weekday_date:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; [rsp+32]=extra[0..1]

    mov r12, rdi
    mov r13, rsi
    test r12, r12
    jnz .b_ok
    call str_empty
    mov r12, rax
.b_ok:
    test r13, r13
    jnz .a_ok
    call str_empty
    mov r13, rax
.a_ok:
    mov rdi, rsp
    mov rsi, 64
    call buf_init

    mov rdi, [g_currentday]
    mov rsi, [g_previousweekday]
    test rdi, rdi
    jz .same
    test rsi, rsi
    jz .diff
    call str_eq
    test rax, rax
    jnz .same
.diff:
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, [g_post]
    lea rsi, [s_post_date]
    call _tfg_obj_str
    mov rbx, rax
    lea rdi, [s_w]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    mov edx, 1
    call mysql2date
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, [g_weekday]
    test rdi, rdi
    jz .wd_done
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .wd_done
    mov rdi, rax
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.wd_done:
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rax, [g_currentday]
    mov [g_previousweekday], rax

.same:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov [rsp + BUF_SIZE + 0], rax
    mov rdi, r13
    call zval_str
    mov [rsp + BUF_SIZE + 8], rax
    lea rdi, [s_the_weekday_date]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    lea rdx, [rsp + BUF_SIZE]
    mov rcx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call _tfg_echo_str

    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php (API compat)
; Str* get_the_generator(Str *type)
; ============================================================================
global get_the_generator
get_the_generator:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rdi
    test r12, r12
    jnz .t_ok
    lea rdi, [s_gen_xhtml]
    call str_from_cstr
    mov r12, rax
.t_ok:
    mov r13, [g_wp_version]
    test r13, r13
    jnz .v_ok
    lea rdi, [s_wp_ver_fallback]
    call str_from_cstr
    mov r13, rax
.v_ok:
    mov rdi, rsp
    mov rsi, 128
    call buf_init

    mov rdi, r12
    lea rsi, [s_gen_atom]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .atom
    mov rdi, r12
    lea rsi, [s_gen_rss2]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .rss2
    mov rdi, r12
    lea rsi, [s_gen_rdf]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .rdf
    mov rdi, r12
    lea rsi, [s_gen_comment]
    call _tfg_str_eq_cstr
    test rax, rax
    jnz .cmt

    ; default html/xhtml
    mov rdi, rsp
    lea rsi, [s_gen_html_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_gen_html_2]
    call buf_append_cstr
    jmp .flt
.atom:
    mov rdi, rsp
    lea rsi, [s_gen_atom_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_gen_atom_2]
    call buf_append_cstr
    jmp .flt
.rss2:
    mov rdi, rsp
    lea rsi, [s_gen_rss2_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_gen_rss2_2]
    call buf_append_cstr
    jmp .flt
.rdf:
    mov rdi, rsp
    lea rsi, [s_gen_rdf_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_gen_rdf_2]
    call buf_append_cstr
    jmp .flt
.cmt:
    mov rdi, rsp
    lea rsi, [s_gen_cmt_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_gen_cmt_2]
    call buf_append_cstr
.flt:
    mov rdi, rsp
    call buf_to_str
    lea rdi, [s_the_generator_flt]
    mov rsi, rax
    mov rdx, r12
    call _tfg_filter2

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php (API compat)
; void the_generator(Str *type)
; ============================================================================
global the_generator
the_generator:
    push rbx
    call get_the_generator
    mov rdi, rax
    call _tfg_echo_str
    pop rbx
    ret

; ============================================================================
; source: template-functions-general.php (API compat)
; void language_attributes(void)
; ============================================================================
global language_attributes
language_attributes:
    lea rdi, [s_lang_attrs]
    jmp http_echo_cstr

; ============================================================================
; source: template-functions-general.php (API compat)
; void rsd_link(void)
; ============================================================================
global rsd_link
rsd_link:
    push rbx
    lea rdi, [s_rsd_1]
    call http_echo_cstr
    lea rdi, [s_siteurl]
    call _tfg_opt
    mov rdi, rax
    call _tfg_echo_str
    lea rdi, [s_rsd_2]
    call http_echo_cstr
    pop rbx
    ret
