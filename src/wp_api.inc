; ============================================================================
; src/wp_api.inc — Frozen Inter-Module ABI Contract for WP 1.5.2 Phase 1 (A1-A7)
; Every function keeps its PHP function name as its asm label.
; System V AMD64 ABI: args in rdi, rsi, rdx, rcx, r8, r9; return in rax.
; Default/omitted optional arguments pass 0 (NULL / integer 0).
; ============================================================================
%ifndef WP_API_INC
%define WP_API_INC

%include "wp_state.inc"

; ============================================================================
; MODULE A1 — Core Functions, Formatting, Post/Links/L10n/Pluggable/Filters/Vars
; Owned by Agent A1:
;   src/wp-includes/functions.asm
;   src/wp-includes/functions-formatting.asm
;   src/wp-includes/functions-post.asm
;   src/wp-includes/links.asm
;   src/wp-includes/default-filters.asm
;   src/wp-includes/vars.asm
;   src/wp-includes/wp-l10n.asm
;   src/wp-includes/pluggable-functions.asm
; ============================================================================

; --- wp-includes/vars.asm ---
%ifndef WP_IMPL_VARS
extern wp_vars_init                  ; void (void) — browser sniff, $pagenow, $wpsmiliestrans, COOKIEPATH
extern wp_locale_init                ; void (void) — populates g_month, g_weekday, etc.
%endif
%ifndef WP_IMPL_DEFAULT_FILTERS
extern wp_default_filters_init       ; void (void) — registers all filters/actions from default-filters.php
%endif

; --- wp-includes/wp-l10n.asm ---
%ifndef WP_IMPL_L10N
extern get_locale                    ; Str* (void)
extern translate                     ; Str* (Str* text, Str* domain_or_null)
extern __                            ; Str* (Str* text, Str* domain_or_null)
extern _e                            ; void (Str* text, Str* domain_or_null)
extern __ngettext                    ; Str* (Str* single, Str* plural, int64_t number, Str* domain_or_null)
extern load_textdomain               ; void (Str* domain, Str* mofile)
extern load_default_textdomain       ; void (void)
%endif

; --- wp-includes/functions.asm ---
%ifndef WP_IMPL_FUNCTIONS
extern mysql2date                    ; Str* (Str* format, Str* m, int64_t translate_flag)
extern current_time                  ; Str* (Str* type, int64_t gmt) — type="mysql" or "timestamp"
extern date_i18n                     ; Str* (Str* format, int64_t unixtimestamp)
extern number_format_i18n            ; Str* (double/int64_t num, int64_t decimals)
extern get_weekstartend              ; PhpArray* (Str* mysqlstring, int64_t start_of_week)
extern maybe_unserialize             ; ZVal* (Str* original)
extern is_serialized                 ; int64_t (Str* data)
extern maybe_serialize               ; Str* (ZVal* data)
extern get_alloptions                ; PhpArray* (void)
extern get_settings                  ; Str* (Str* setting) — returns Str* (or empty Str* / NULL if missing)
extern get_option                    ; Str* (Str* setting) — alias of get_settings
extern get_option_zval               ; ZVal* (Str* setting) — unserialized ZVal*
extern form_option                   ; void (Str* option)
extern update_option                 ; int64_t (Str* option_name, ZVal* newvalue)
extern update_option_str             ; int64_t (Str* option_name, Str* newvalue)
extern add_option                    ; void (Str* name, Str* value, Str* descr, Str* autoload)
extern delete_option                 ; int64_t (Str* name)
extern get_userdata                  ; PhpArray* (int64_t userid)
extern update_user_cache             ; void (void)
extern user_pass_ok                  ; int64_t (Str* user_login, Str* user_pass)
extern get_post                      ; PhpArray* (int64_t post_id)
extern get_page                      ; PhpArray* (int64_t page_id)
extern get_posts                     ; PhpArray* (Str* args_query)
extern get_post_meta                 ; ZVal* (int64_t post_id, Str* key, int64_t single)
extern add_post_meta                 ; int64_t (int64_t post_id, Str* key, Str* value, int64_t unique)
extern update_post_meta              ; int64_t (int64_t post_id, Str* key, Str* value, Str* prev_val)
extern delete_post_meta              ; int64_t (int64_t post_id, Str* key, Str* value)
extern get_post_custom               ; PhpArray* (int64_t post_id)
extern update_post_caches            ; void (PhpArray* posts)
extern update_category_cache         ; void (void)
extern get_category                  ; PhpArray* (int64_t cat_id)
extern get_catname                   ; Str* (int64_t cat_id)
extern get_the_category              ; PhpArray* (int64_t post_id_or_0)
extern get_category_parents          ; Str* (int64_t id, int64_t link, Str* sep, int64_t nicename)
extern get_category_children         ; Str* (int64_t id, Str* before, Str* after)
extern get_lastpostdate              ; Str* (Str* timezone)
extern get_lastpostmodified          ; Str* (Str* timezone)
extern get_num_queries               ; int64_t (void)
extern timer_start                   ; void (void)
extern timer_stop                    ; Str* (int64_t display, int64_t precision)
extern add_magic_quotes              ; PhpArray* (PhpArray* arr)
extern addslashes_gpc                ; Str* (Str* gpc)
extern stripslashes_deep             ; ZVal* (ZVal* value)
extern status_header                 ; void (int64_t header_code)
extern nocache_headers               ; void (void)
extern gzip_compression              ; int64_t (void)
extern make_url_footnote             ; Str* (Str* content)
extern xmlrpc_getposttitle           ; Str* (Str* content)
extern xmlrpc_getpostcategory        ; PhpArray* (Str* content)
extern xmlrpc_removepostdata         ; Str* (Str* content)
extern wp_remote_fopen               ; Str* (Str* uri)
extern wp_get_http_headers           ; PhpArray* (Str* url, int64_t red)
extern do_enclose                    ; void (Str* content, int64_t post_ID)
extern do_trackbacks                 ; void (int64_t post_id)
extern trackback                     ; int64_t (Str* tb_url, Str* title, Str* excerpt, int64_t id)
extern generic_ping                  ; void (int64_t post_id)
extern weblog_ping                   ; void (Str* server, Str* path)
extern get_template                  ; Str* (void)
extern get_stylesheet                ; Str* (void)
extern get_template_directory        ; Str* (void)
extern get_stylesheet_directory      ; Str* (void)
extern get_template_directory_uri    ; Str* (void)
extern get_stylesheet_directory_uri  ; Str* (void)
extern get_themes                    ; PhpArray* (void)
extern get_theme                     ; PhpArray* (Str* theme_name)
extern get_current_theme             ; Str* (void)
extern get_query_template            ; Str* (Str* type)
extern get_404_template              ; Str* (void)
extern get_archive_template          ; Str* (void)
extern get_author_template           ; Str* (void)
extern get_category_template         ; Str* (void)
extern get_date_template             ; Str* (void)
extern get_home_template             ; Str* (void)
extern get_page_template             ; Str* (void)
extern get_paged_template            ; Str* (void)
extern get_search_template           ; Str* (void)
extern get_single_template           ; Str* (void)
extern get_comments_popup_template   ; Str* (void)
extern is_single                     ; int64_t (ZVal* post_or_null)
extern is_page                       ; int64_t (ZVal* page_or_null)
extern is_archive                    ; int64_t (void)
extern is_date                       ; int64_t (void)
extern is_year                       ; int64_t (void)
extern is_month                      ; int64_t (void)
extern is_day                        ; int64_t (void)
extern is_time                       ; int64_t (void)
extern is_author                     ; int64_t (ZVal* author_or_null)
extern is_category                   ; int64_t (ZVal* cat_or_null)
extern is_search                     ; int64_t (void)
extern is_feed                       ; int64_t (void)
extern is_trackback                  ; int64_t (void)
extern is_home                       ; int64_t (void)
extern is_404                        ; int64_t (void)
extern is_comments_popup             ; int64_t (void)
extern is_admin                      ; int64_t (void)
extern is_paged                      ; int64_t (void)
extern is_blog_installed             ; int64_t (void)
extern url_to_postid                 ; int64_t (Str* url)
extern get_query_var                 ; Str* (Str* var)
extern wp_parse_str                  ; void (Str* str, PhpArray* out_arr)
extern get_gmt_from_date             ; Str* (Str* string)
extern get_date_from_gmt             ; Str* (Str* string)
extern iso8601_timezone_to_offset    ; int64_t (Str* tz)
extern iso8601_to_datetime           ; Str* (Str* date_string, Str* timezone)
extern popuplinks                    ; Str* (Str* text)
extern sanitize_email                ; Str* (Str* email)
extern wp_iso_descrambler            ; Str* (Str* string)
extern is_email                      ; int64_t (Str* user_email)
extern get_profile                   ; Str* (Str* field, Str* user)
%endif

; --- wp-includes/functions-formatting.asm ---
%ifndef WP_IMPL_FORMATTING
extern wptexturize                   ; Str* (Str* text)
extern clean_pre                     ; Str* (Str* text)
extern wpautop                       ; Str* (Str* pee, int64_t br)
extern seems_utf8                    ; int64_t (Str* str)
extern wp_specialchars               ; Str* (Str* text, int64_t quotes)
extern utf8_uri_encode               ; Str* (Str* utf8_string)
extern remove_accents                ; Str* (Str* string)
extern sanitize_title                ; Str* (Str* title, Str* fallback_title)
extern sanitize_title_with_dashes    ; Str* (Str* title)
extern convert_chars                 ; Str* (Str* content, Str* flag)
extern funky_javascript_fix          ; Str* (Str* text)
extern balanceTags                   ; Str* (Str* text, int64_t is_comment)
extern format_to_edit                ; Str* (Str* content)
extern format_to_post                ; Str* (Str* content)
extern zeroise                       ; Str* (int64_t number, int64_t threshold)
extern backslashit                   ; Str* (Str* string)
extern trailingslashit               ; Str* (Str* string)
extern addslashes_gpc_arr            ; PhpArray* (PhpArray* arr)
extern antispambot                   ; Str* (Str* emailaddy, int64_t mailto)
extern make_clickable                ; Str* (Str* ret)
extern wp_rel_nofollow               ; Str* (Str* text)
extern convert_smilies               ; Str* (Str* text)
extern ent2ncr                       ; Str* (Str* text)
extern wp_trim_excerpt               ; Str* (Str* text)
%endif

; --- wp-includes/functions-post.asm ---
%ifndef WP_IMPL_FUNCTIONS_POST
extern wp_insert_post                ; int64_t (PhpArray* postarr)
extern wp_update_post                ; int64_t (PhpArray* postarr)
extern wp_delete_post                ; PhpArray* (int64_t postid)
extern wp_get_single_post            ; PhpArray* (int64_t postid)
extern wp_get_recent_posts           ; PhpArray* (int64_t num)
extern wp_get_post_cats              ; PhpArray* (int64_t blog_id, int64_t post_ID)
extern wp_set_post_cats              ; int64_t (int64_t blog_id, int64_t post_ID, PhpArray* post_categories)
extern get_extended                  ; PhpArray* (Str* post)
extern wp_new_comment                ; int64_t (PhpArray* commentdata)
extern wp_allow_comment              ; ZVal* (PhpArray* commentdata) — returns int 1/0 or Str* "spam"
extern wp_blacklist_check            ; int64_t (Str* author, Str* email, Str* url, Str* comment, Str* ip, Str* ua)
extern wp_set_comment_status         ; int64_t (int64_t comment_id, Str* comment_status)
extern wp_delete_comment             ; int64_t (int64_t comment_id)
extern get_commentdata               ; PhpArray* (int64_t comment_ID, int64_t no_cache, int64_t include_unapproved)
extern get_pung                      ; PhpArray* (int64_t post_id)
extern get_enclosed                  ; PhpArray* (int64_t post_id)
extern get_to_ping                   ; PhpArray* (int64_t post_id)
extern add_ping                      ; int64_t (int64_t post_ID, Str* uri)
extern user_can_create_post          ; int64_t (int64_t user_id, int64_t blog_id, int64_t category_id)
extern user_can_create_draft         ; int64_t (int64_t user_id, int64_t blog_id, int64_t category_id)
extern user_can_edit_post            ; int64_t (int64_t user_id, int64_t post_id, int64_t blog_id)
extern user_can_delete_post          ; int64_t (int64_t user_id, int64_t post_id, int64_t blog_id)
extern user_can_set_post_date        ; int64_t (int64_t user_id, int64_t blog_id, int64_t category_id)
extern user_can_edit_post_date       ; int64_t (int64_t user_id, int64_t post_id, int64_t blog_id)
extern user_can_edit_post_comments   ; int64_t (int64_t user_id, int64_t post_id, int64_t blog_id)
extern user_can_delete_post_comments ; int64_t (int64_t user_id, int64_t post_id, int64_t blog_id)
extern user_can_edit_user            ; int64_t (int64_t user_id, int64_t other_user)
%endif

; --- wp-includes/links.asm ---
%ifndef WP_IMPL_LINKS
extern get_links                     ; void (int64_t cat, Str* before, Str* after, Str* between, int64_t show_images, Str* orderby, int64_t show_desc, int64_t show_rating, int64_t limit, int64_t show_updated, int64_t echo)
extern get_links_list                ; void (Str* order)
extern wp_get_links                  ; void (Str* args)
extern wp_get_linksbyname            ; void (Str* category, Str* args)
extern get_linksbyname               ; void (Str* cat_name, Str* before, Str* after, Str* between, int64_t show_images, Str* orderby, int64_t show_desc, int64_t show_rating, int64_t limit, int64_t show_updated)
extern get_linkobjects               ; PhpArray* (int64_t category, Str* orderby, int64_t limit)
extern get_linkcatname               ; Str* (int64_t id)
%endif

; --- wp-includes/pluggable-functions.asm ---
%ifndef WP_IMPL_PLUGGABLE
extern get_currentuserinfo           ; int64_t (void) — PATCHED: verifies both USER_COOKIE and PASS_COOKIE
extern get_userdatabylogin           ; PhpArray* (Str* user_login)
extern wp_mail                       ; int64_t (Str* to, Str* subject, Str* message, Str* headers)
extern auth_redirect                 ; void (void)
extern wp_login                      ; int64_t (Str* username, Str* password, int64_t already_md5)
extern wp_redirect                   ; void (Str* location) — PATCHED: strips CRLF, enforces same-origin
extern wp_setcookie                  ; void (Str* username, Str* password, int64_t already_md5, Str* home, Str* siteurl)
extern wp_clearcookie                ; void (void)
extern wp_notify_postauthor          ; int64_t (int64_t comment_id, Str* comment_type)
extern wp_notify_moderator           ; int64_t (int64_t comment_id)
%endif

; ============================================================================
; MODULE A2 — wpdb, WP_Query, WP_Rewrite, wp-settings, wp-blog-header, Router
; Owned by Agent A2:
;   src/wp-includes/wp-db.asm
;   src/wp-includes/classes.asm
;   src/wp-settings.asm
;   src/wp-blog-header.asm
; ============================================================================

; --- wp-includes/wp-db.asm ---
%ifndef WP_IMPL_WPDB
extern wpdb_init                     ; int64_t (void) — connects MySQL, sets prefix & table names
extern wpdb_set_prefix               ; void (Str* prefix)
extern wpdb_flush                    ; void (void)
extern wpdb_show_errors              ; void (void)
extern wpdb_hide_errors              ; void (void)
extern wpdb_print_error              ; void (Str* str_or_null) — PATCHED: htmlspecialchars
extern wpdb_escape                   ; Str* (Str* str) — PATCHED: mysql_escape_string
extern wpdb_query                    ; int64_t (Str* query)
extern wpdb_get_var                  ; Str* (Str* query_or_null, int64_t x, int64_t y)
extern wpdb_get_row                  ; PhpArray* (Str* query_or_null, int64_t output_type, int64_t y)
extern wpdb_get_col                  ; PhpArray* (Str* query_or_null, int64_t x)
extern wpdb_get_results              ; PhpArray* (Str* query_or_null, int64_t output_type)
%endif

; --- wp-includes/classes.asm ---
%ifndef WP_IMPL_CLASSES
extern wp_query_init                 ; void (WpQuery* q)
extern wp_query_parse_query          ; void (WpQuery* q, Str* query_str)
extern wp_query_get_posts            ; PhpArray* (WpQuery* q)
extern wp_query_query                ; PhpArray* (WpQuery* q, Str* query_str)
extern wp_query_next_post            ; PhpArray* (WpQuery* q)
extern wp_query_the_post             ; void (WpQuery* q)
extern wp_query_have_posts           ; int64_t (WpQuery* q)
extern wp_query_rewind_posts         ; void (WpQuery* q)
extern wp_query_get_queried_object   ; PhpArray* (WpQuery* q)
extern wp_query_get_queried_object_id ; int64_t (WpQuery* q)
extern wp_query_get                  ; Str* (WpQuery* q, Str* query_var)
extern wp_query_set                  ; void (WpQuery* q, Str* query_var, Str* val)
extern have_posts                    ; int64_t (void)
extern the_post                      ; void (void)
extern rewind_posts                  ; void (void)
extern query_posts                   ; PhpArray* (Str* query)
extern setup_postdata                ; void (PhpArray* post)
extern wp_rewrite_init               ; void (void)
extern wp_rewrite_using_permalinks   ; int64_t (void)
extern wp_rewrite_using_index_permalinks ; int64_t (void)
extern wp_rewrite_using_mod_rewrite_permalinks ; int64_t (void)
extern wp_rewrite_rules              ; PhpArray* (void)
extern wp_rewrite_get_date_permastruct ; Str* (void)
extern wp_rewrite_get_year_permastruct ; Str* (void)
extern wp_rewrite_get_month_permastruct ; Str* (void)
extern wp_rewrite_get_day_permastruct ; Str* (void)
extern wp_rewrite_get_category_permastruct ; Str* (void)
extern wp_rewrite_get_author_permastruct ; Str* (void)
extern wp_rewrite_get_search_permastruct ; Str* (void)
extern wp_rewrite_get_page_permastruct ; Str* (void)
extern wp_rewrite_get_feed_permastruct ; Str* (void)
extern wp_rewrite_mod_rewrite_rules  ; Str* (void)
extern retrospam_move_spam           ; int64_t (Str* ids)
%endif

; --- wp-settings.asm & wp-blog-header.asm ---
%ifndef WP_IMPL_SETTINGS
extern wp_settings_boot              ; int64_t (void) — runs wp-settings.php bootstrap
%endif
%ifndef WP_IMPL_BLOG_HEADER
extern wp_blog_header                ; void (void) — runs wp-blog-header.php query/headers/template
extern wp_dispatch_request           ; void (void) — top-level FastCGI router called by src/main.asm
%endif

; ============================================================================
; MODULE A3 — Template Functions & Compiled Default (Kubrick) + Classic Themes
; Owned by Agent A3:
;   src/wp-includes/template-functions-general.asm
;   src/wp-includes/template-functions-links.asm
;   src/wp-includes/template-functions-post.asm
;   src/wp-includes/template-functions-category.asm
;   src/wp-includes/template-functions-author.asm
;   src/wp-content/themes/default/*.asm
;   src/wp-content/themes/classic/*.asm
;   src/index.asm
; ============================================================================

; --- Template Dispatcher & Theme Render Entrypoints ---
%ifndef WP_IMPL_INDEX
extern wp_index_handler              ; void (void) — index.php
extern wp_template_loader            ; void (void) — resolves template hierarchy & calls theme_*
extern get_header                    ; void (void)
extern get_sidebar                   ; void (void)
extern get_footer                    ; void (void)
extern load_template                 ; void (Str* template_file)
%endif

; --- template-functions-general.asm ---
%ifndef WP_IMPL_TF_GENERAL
extern bloginfo                      ; void (Str* show)
extern get_bloginfo                  ; Str* (Str* show)
extern wp_title                      ; void (Str* sep, int64_t display)
extern single_post_title             ; void (Str* prefix, int64_t display)
extern single_cat_title              ; void (Str* prefix, int64_t display)
extern single_month_title            ; void (Str* prefix, int64_t display)
extern get_archives                  ; void (Str* type, Str* limit, Str* format, Str* before, Str* after, int64_t show_post_count)
extern wp_get_archives               ; void (Str* args)
extern get_calendar                  ; void (int64_t daylength)
extern the_date                      ; void (Str* d, Str* before, Str* after, int64_t echo)
extern the_date_xml                  ; void (void)
extern the_time                      ; void (Str* d)
extern get_the_time                  ; Str* (Str* d)
extern the_weekday                   ; void (void)
extern the_weekday_date              ; void (Str* before, Str* after)
extern wp_head                       ; void (void)
extern wp_footer                     ; void (void)
extern wp_meta                       ; void (void)
extern wp_register                   ; void (Str* before, Str* after)
extern wp_loginout                   ; void (void)
extern the_generator                 ; void (Str* type)
extern get_the_generator             ; Str* (Str* type)
extern language_attributes           ; void (void)
extern bloginfo_rss                  ; void (Str* show)
extern get_bloginfo_rss              ; Str* (Str* show)
extern rsd_link                      ; void (void)
%endif

; --- template-functions-links.asm ---
%ifndef WP_IMPL_TF_LINKS
extern the_permalink                 ; void (void)
extern permalink_link                ; void (void)
extern get_permalink                 ; Str* (int64_t id_or_0)
extern get_page_link                 ; Str* (int64_t id_or_0)
extern get_year_link                 ; Str* (int64_t year)
extern get_month_link                ; Str* (int64_t year, int64_t month)
extern get_day_link                  ; Str* (int64_t year, int64_t month, int64_t day)
extern get_feed_link                 ; Str* (Str* feed)
extern get_category_link             ; Str* (int64_t echo, int64_t cat_id, Str* cat_nicename)
extern get_category_rss_link         ; Str* (int64_t echo, int64_t cat_id, Str* cat_nicename)
extern get_author_link               ; Str* (int64_t echo, int64_t author_id, Str* author_nicename)
extern get_author_rss_link           ; Str* (int64_t echo, int64_t author_id, Str* author_nicename)
extern edit_post_link                ; void (Str* link, Str* before, Str* after)
extern edit_comment_link             ; void (Str* link, Str* before, Str* after)
extern get_edit_post_link            ; Str* (int64_t id)
extern previous_post                 ; void (Str* fmt, Str* prev, Str* title, Str* in_same_cat, int64_t limitprev, Str* excl)
extern next_post                     ; void (Str* fmt, Str* next, Str* title, Str* in_same_cat, int64_t limitnext, Str* excl)
extern previous_post_link            ; void (Str* fmt, Str* link, int64_t in_same_cat, Str* excl)
extern next_post_link                ; void (Str* fmt, Str* link, int64_t in_same_cat, Str* excl)
extern get_pagenum_link              ; Str* (int64_t pagenum)
extern next_posts_link               ; void (Str* label, int64_t max_page)
extern previous_posts_link           ; void (Str* label)
extern posts_nav_link                ; void (Str* sep, Str* prelabel, Str* nxtlabel)
%endif

; --- template-functions-post.asm ---
%ifndef WP_IMPL_TF_POST
extern the_ID                        ; void (void)
extern get_the_ID                    ; int64_t (void)
extern the_title                     ; void (Str* before, Str* after, int64_t echo)
extern get_the_title                 ; Str* (int64_t id_or_0)
extern the_title_rss                 ; void (void)
extern get_the_title_rss             ; Str* (void)
extern the_content                   ; void (Str* more_link_text, int64_t stripteaser, Str* more_file)
extern get_the_content               ; Str* (Str* more_link_text, int64_t stripteaser, Str* more_file)
extern the_content_rss               ; void (Str* more_link_text, int64_t stripteaser, Str* more_file, int64_t cut, int64_t encode_html)
extern the_excerpt                   ; void (void)
extern get_the_excerpt               ; Str* (int64_t fakeit)
extern the_excerpt_rss               ; void (void)
extern link_pages                    ; void (Str* before, Str* after, Str* next_or_num, Str* nextpagelink, Str* prevpagelink, Str* pagelink)
extern wp_list_pages                 ; void (Str* args)
extern get_pages                     ; PhpArray* (Str* args)
extern the_meta                      ; void (void)
extern post_password_required        ; int64_t (void)
extern get_the_password_form         ; Str* (void)
extern the_guid                      ; void (int64_t id_or_0)
extern get_the_guid                  ; Str* (int64_t id_or_0)
%endif

; --- template-functions-category.asm ---
%ifndef WP_IMPL_TF_CATEGORY
extern the_category                  ; void (Str* separator, Str* parents)
extern get_the_category_list         ; Str* (Str* separator, Str* parents)
extern the_category_rss              ; void (Str* type)
extern get_the_category_rss          ; Str* (Str* type)
extern wp_list_cats                  ; void (Str* args)
extern list_cats                     ; void (int64_t optionall, Str* all, Str* sort_col, Str* sort_ord, Str* file, int64_t list, int64_t optiondates, int64_t optioncount, int64_t hide_empty, int64_t use_desc, int64_t children, int64_t child_of, int64_t categories, int64_t recurse, Str* feed, Str* feed_img, Str* exclude, int64_t hierarchical)
extern category_description          ; Str* (int64_t cat_id)
extern in_category                   ; int64_t (int64_t cat_id)
%endif

; --- template-functions-author.asm ---
%ifndef WP_IMPL_TF_AUTHOR
extern the_author                    ; void (Str* idmode, int64_t echo)
extern get_the_author                ; Str* (Str* idmode)
extern the_author_description        ; void (void)
extern the_author_login              ; void (void)
extern the_author_firstname          ; void (void)
extern the_author_lastname           ; void (void)
extern the_author_nickname           ; void (void)
extern the_author_ID                 ; void (void)
extern the_author_email              ; void (void)
extern the_author_url                ; void (void)
extern the_author_icq                ; void (void)
extern the_author_aim                ; void (void)
extern the_author_yim                ; void (void)
extern the_author_msn                ; void (void)
extern the_author_posts              ; void (void)
extern the_author_posts_link         ; void (Str* idmode)
extern wp_list_authors               ; void (Str* args)
extern list_authors                  ; void (int64_t optioncount, int64_t exclude_admin, int64_t show_fullname, int64_t hide_empty)
%endif

; --- Compiled Theme Render Modules ---
%ifndef WP_IMPL_THEMES
extern theme_default_header          ; void (void)
extern theme_default_footer          ; void (void)
extern theme_default_sidebar         ; void (void)
extern theme_default_index           ; void (void)
extern theme_default_single          ; void (void)
extern theme_default_page            ; void (void)
extern theme_default_archive         ; void (void)
extern theme_default_archives        ; void (void)
extern theme_default_search          ; void (void)
extern theme_default_searchform      ; void (void)
extern theme_default_links           ; void (void)
extern theme_default_404             ; void (void)
extern theme_default_comments        ; void (void)
extern theme_default_comments_popup  ; void (void)
extern theme_classic_header          ; void (void)
extern theme_classic_footer          ; void (void)
extern theme_classic_sidebar         ; void (void)
extern theme_classic_index           ; void (void)
extern theme_classic_comments        ; void (void)
extern theme_classic_comments_popup  ; void (void)
%endif

; ============================================================================
; MODULE A4 — Comments, Pingbacks, Trackbacks, KSES, wp-pass
; Owned by Agent A4:
;   src/wp-includes/kses.asm
;   src/wp-includes/comment-functions.asm
;   src/wp-comments-post.asm
;   src/wp-trackback.asm
;   src/wp-pass.asm
; ============================================================================

; --- wp-includes/kses.asm ---
%ifndef WP_IMPL_KSES
extern wp_kses_init                  ; void (void) — initializes g_allowedposttags, g_allowedtags
extern wp_kses                       ; Str* (Str* string, PhpArray* allowed_html, PhpArray* allowed_protocols)
extern wp_filter_kses                ; Str* (Str* data)
extern wp_filter_post_kses           ; Str* (Str* data)
extern wp_kses_no_null               ; Str* (Str* string)
extern wp_kses_normalize_entities    ; Str* (Str* string)
extern wp_kses_bad_protocol          ; Str* (Str* string, PhpArray* allowed_protocols)
extern wp_kses_decode_entities       ; Str* (Str* string)
extern kses_init_filters             ; void (void)
extern kses_remove_filters           ; void (void)
%endif

; --- wp-includes/comment-functions.asm ---
%ifndef WP_IMPL_COMMENTS
extern clean_url                     ; Str* (Str* url) — PATCHED: protocol whitelist
extern check_comment                 ; int64_t (Str* author, Str* email, Str* url, Str* comment, Str* user_ip, Str* user_agent, Str* comment_type)
extern comments_open                 ; int64_t (int64_t post_id_or_0)
extern pings_open                    ; int64_t (int64_t post_id_or_0)
extern comments_template             ; void (Str* file_or_null)
extern comments_number               ; void (Str* zero, Str* one, Str* more, Str* number)
extern get_comments_number           ; int64_t (int64_t post_id_or_0)
extern comments_link                 ; void (Str* file, int64_t echo)
extern comments_popup_script         ; void (int64_t width, int64_t height, Str* file)
extern comments_popup_link           ; void (Str* zero, Str* one, Str* more, Str* css_class, Str* none)
extern comments_rss_link             ; void (Str* link_text, Str* file)
extern comment_ID                    ; void (void)
extern comment_author                ; void (void)
extern get_comment_author            ; Str* (void)
extern comment_author_link           ; void (void)
extern get_comment_author_link       ; Str* (void)
extern comment_author_email          ; void (void)
extern comment_author_email_link     ; void (Str* linktext, Str* before, Str* after)
extern comment_author_url            ; void (void)
extern comment_author_url_link       ; void (Str* linktext, Str* before, Str* after)
extern comment_author_IP             ; void (void)
extern comment_type                  ; void (Str* commenttxt, Str* trackbacktxt, Str* pingbacktxt)
extern comment_text                  ; void (void)
extern get_comment_text              ; Str* (void)
extern comment_excerpt               ; void (void)
extern comment_date                  ; void (Str* d)
extern comment_time                  ; void (Str* d)
extern comment_author_rss            ; void (void)
extern comment_text_rss              ; void (void)
extern comment_link                  ; void (void)
extern comment_guid                  ; void (void)
extern trackback_url                 ; Str* (int64_t display)
extern trackback_rdf                 ; void (int64_t timezone)
extern pingback                      ; void (Str* content, int64_t post_ID)
extern discover_pingback_server_uri  ; Str* (Str* url, int64_t timeout_bytes)
%endif

; --- Root comment/trackback/pass handlers ---
%ifndef WP_IMPL_COMMENTS_ROOT
extern wp_comments_post_handler      ; void (void) — wp-comments-post.php
extern wp_trackback_handler          ; void (void) — wp-trackback.php
extern wp_pass_handler               ; void (void) — wp-pass.php
%endif

; ============================================================================
; MODULE A5 — wp-admin (All Screens, Forms, Helpers, Importers, Snoopy, Magpie)
; Owned by Agent A5:
;   src/wp-admin/*.asm
;   src/wp-includes/class-snoopy.asm
;   src/wp-includes/rss-functions.asm
; ============================================================================
%ifndef WP_IMPL_ADMIN
extern wp_admin_dispatch             ; int64_t (Str* script_name) — routes /wp-admin/*.php, returns 1 if handled
extern check_admin_referer           ; void (void) — PATCHED: strict prefix match
extern validate_file                 ; int64_t (Str* file, PhpArray* allowed_files) — PATCHED
extern user_can_access_admin_page    ; int64_t (void)
%endif

; ============================================================================
; MODULE A6 — Feeds, XML-RPC (+ IXR), Login, Register, Mail (+ POP3)
; Owned by Agent A6:
;   src/wp-includes/feed-functions.asm
;   src/wp-feed.asm, src/wp-rss.asm, src/wp-rss2.asm, src/wp-commentsrss2.asm
;   src/wp-atom.asm, src/wp-rdf.asm, src/wp-links-opml.asm
;   src/wp-includes/class-IXR.asm, src/xmlrpc.asm
;   src/wp-login.asm, src/wp-register.asm
;   src/wp-includes/class-pop3.asm, src/wp-mail.asm
; ============================================================================
%ifndef WP_IMPL_FEEDS_A6
extern wp_feed_handler               ; void (void) — wp-feed.php
extern wp_rss_handler                ; void (void) — wp-rss.php
extern wp_rss2_handler               ; void (void) — wp-rss2.php
extern wp_commentsrss2_handler       ; void (void) — wp-commentsrss2.php
extern wp_atom_handler               ; void (void) — wp-atom.php
extern wp_rdf_handler                ; void (void) — wp-rdf.php
extern wp_links_opml_handler         ; void (void) — wp-links-opml.php
extern wp_xmlrpc_handler             ; void (void) — xmlrpc.php
extern wp_login_handler              ; void (void) — wp-login.php
extern wp_register_handler           ; void (void) — wp-register.php
extern wp_mail_handler               ; void (void) — wp-mail.php
extern rss_enclosure                 ; void (void)
%endif

; ============================================================================
; MODULE A7 — Install & Upgrade Scripts
; Owned by Agent A7:
;   src/wp-admin/upgrade-schema.asm
;   src/wp-admin/upgrade-functions.asm
;   src/wp-admin/install-helper.asm
;   src/wp-admin/install.asm
;   src/wp-admin/upgrade.asm
;   src/wp-admin/setup-config.asm
; ============================================================================
%ifndef WP_IMPL_INSTALL_A7
extern wp_install_handler            ; void (void) — wp-admin/install.php
extern wp_upgrade_handler            ; void (void) — wp-admin/upgrade.php
extern wp_setup_config_handler       ; void (void) — wp-admin/setup-config.php
extern dbDelta                       ; PhpArray* (Str* queries, int64_t execute)
extern make_db_current               ; void (void)
extern upgrade_all                   ; void (void)
extern populate_options              ; void (void)
%endif

%endif ; WP_API_INC
