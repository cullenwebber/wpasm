; ============================================================================
; src/wp_state.inc — WPASM 1.5.2 Shared Global State & Core Structs
; Included by all Phase 1 modules (A1-A7). Owned by Lead Orchestrator.
; ============================================================================
%ifndef WP_STATE_INC
%define WP_STATE_INC

%include "runtime_api.inc"

; ----------------------------------------------------------------------------
; Wpdb Struct (256 bytes) — mirrors wp-includes/wp-db.php class wpdb
; ----------------------------------------------------------------------------
%define WPDB_CONN           0       ; MysqlConn* (live connection, process-cached or per-req)
%define WPDB_SHOW_ERRORS    8       ; int64_t (1 = print errors)
%define WPDB_NUM_QUERIES    16      ; int64_t
%define WPDB_LAST_QUERY     24      ; Str*
%define WPDB_COL_INFO       32      ; PhpArray* (array of col info objects)
%define WPDB_LAST_RESULT    40      ; PhpArray* (array of row PhpArray* objects)
%define WPDB_LAST_ERROR     48      ; Str*
%define WPDB_ROWS_AFFECTED  56      ; int64_t
%define WPDB_INSERT_ID      64      ; int64_t
%define WPDB_NUM_ROWS       72      ; int64_t
%define WPDB_PREFIX         80      ; Str* ($table_prefix, e.g. "wp_")
; Table name Str* fields (initialized by wp_settings_boot / wpdb_set_prefix)
%define WPDB_POSTS          88      ; Str* "wp_posts"
%define WPDB_USERS          96      ; Str* "wp_users"
%define WPDB_CATEGORIES     104     ; Str* "wp_categories"
%define WPDB_POST2CAT       112     ; Str* "wp_post2cat"
%define WPDB_COMMENTS       120     ; Str* "wp_comments"
%define WPDB_LINKS          128     ; Str* "wp_links"
%define WPDB_LINKCATEGORIES 136     ; Str* "wp_linkcategories"
%define WPDB_OPTIONS        144     ; Str* "wp_options"
%define WPDB_POSTMETA       152     ; Str* "wp_postmeta"
%define WPDB_DBH_READY      160     ; int64_t (1 if connected & db selected)
%define WPDB_DBHOST         168     ; Str*
%define WPDB_DBUSER         176     ; Str*
%define WPDB_DBPASS         184     ; Str*
%define WPDB_DBNAME         192     ; Str*
%define WPDB_SIZE           256

; ----------------------------------------------------------------------------
; WpQuery Struct (288 bytes) — mirrors wp-includes/classes.php class WP_Query
; ----------------------------------------------------------------------------
%define WPQ_QUERY           0       ; Str* raw query string
%define WPQ_QUERY_VARS      8       ; PhpArray* parsed query vars
%define WPQ_QUERIED_OBJ     16      ; PhpArray* queried object (post/cat/author)
%define WPQ_QUERIED_OBJ_ID  24      ; int64_t
%define WPQ_REQUEST         32      ; Str* SQL request string
%define WPQ_POSTS           40      ; PhpArray* list of post PhpArray* objects
%define WPQ_POST_COUNT      48      ; int64_t
%define WPQ_CURRENT_POST    56      ; int64_t (-1 before loop)
%define WPQ_POST            64      ; PhpArray* current post object
%define WPQ_IS_SINGLE       72      ; int64_t
%define WPQ_IS_PAGE         80      ; int64_t
%define WPQ_IS_ARCHIVE      88      ; int64_t
%define WPQ_IS_DATE         96      ; int64_t
%define WPQ_IS_YEAR         104     ; int64_t
%define WPQ_IS_MONTH        112     ; int64_t
%define WPQ_IS_DAY          120     ; int64_t
%define WPQ_IS_TIME         128     ; int64_t
%define WPQ_IS_AUTHOR       136     ; int64_t
%define WPQ_IS_CATEGORY     144     ; int64_t
%define WPQ_IS_SEARCH       152     ; int64_t
%define WPQ_IS_FEED         160     ; int64_t
%define WPQ_IS_COMMENT_FEED 168     ; int64_t
%define WPQ_IS_TRACKBACK    176     ; int64_t
%define WPQ_IS_HOME         184     ; int64_t
%define WPQ_IS_404          192     ; int64_t
%define WPQ_IS_COMMENTS_POP 200     ; int64_t
%define WPQ_IS_ADMIN        208     ; int64_t
%define WPQ_IS_PAGED        216     ; int64_t
%define WPQ_IS_POSTS_PAGE   224     ; int64_t
%define WPQ_IN_THE_LOOP     232     ; int64_t
%define WPQ_COMMENT_COUNT   240     ; int64_t
%define WPQ_CURRENT_COMMENT 248     ; int64_t
%define WPQ_COMMENTS        256     ; PhpArray*
%define WPQ_SIZE            288

; ----------------------------------------------------------------------------
; WpRewrite Struct (192 bytes) — mirrors wp-includes/classes.php class WP_Rewrite
; ----------------------------------------------------------------------------
%define WPR_PERMALINK_STRUCT 0      ; Str*
%define WPR_USE_TRAILING_SL  8      ; int64_t
%define WPR_AUTHOR_BASE      16     ; Str* "author"
%define WPR_AUTHOR_STRUCT    24     ; Str*
%define WPR_DATE_STRUCT      32     ; Str*
%define WPR_PAGE_STRUCT      40     ; Str*
%define WPR_SEARCH_BASE      48     ; Str* "search"
%define WPR_SEARCH_STRUCT    56     ; Str*
%define WPR_COMMENTS_BASE    64     ; Str* "comments"
%define WPR_FEED_BASE        72     ; Str* "feed"
%define WPR_COMMENTS_FEED_ST 80     ; Str*
%define WPR_FEED_STRUCT      88     ; Str*
%define WPR_FRONT            96     ; Str*
%define WPR_ROOT             104    ; Str*
%define WPR_INDEX            112    ; Str* "index.php"
%define WPR_MATCHES          120    ; Str* "$matches"
%define WPR_RULES            128    ; PhpArray* rewrite rules map
%define WPR_CATEGORY_BASE    136    ; Str*
%define WPR_CATEGORY_STRUCT  144    ; Str*
%define WPR_USE_VERBOSE_PGS  152    ; int64_t
%define WPR_SIZE             192

; wpdb::get_results / get_row output types
%define WPDB_OBJECT          0
%define WPDB_ARRAY_A         1
%define WPDB_ARRAY_N         2

; ----------------------------------------------------------------------------
; Shared Global Variables (defined in src/wp_state.asm)
; ----------------------------------------------------------------------------
%ifndef WP_STATE_IMPL
extern wp_state_reset
extern wp_config_load_env

; Core objects & config
extern g_wpdb                   ; Wpdb struct (static storage, 256B)
extern g_wp_query               ; WpQuery struct (static storage, 288B)
extern g_wp_rewrite             ; WpRewrite struct (static storage, 192B)
extern g_table_prefix           ; Str*
extern g_abspath                ; Str* (e.g. "/var/www/wordpress/")
extern g_cookiehash             ; Str* (md5 of siteurl)
extern g_cookiepath             ; Str*
extern g_sitecookiepath         ; Str*
extern g_wp_version             ; Str* "1.5.2"
extern g_wp_db_version          ; int64_t 2541
extern g_db_host                ; Str*
extern g_db_user                ; Str*
extern g_db_pass                ; Str*
extern g_db_name                ; Str*
extern g_db_port                ; int64_t (default 3306)
extern g_fcgi_children          ; int64_t (default 1, from WP_FCGI_CHILDREN)
extern g_fcgi_port              ; int64_t (default 9000, from WP_FCGI_PORT)
extern g_wp_turbo               ; int64_t (default 0, from WP_TURBO)
extern g_http_port              ; int64_t (default 0, from WP_HTTP_PORT)
extern g_wp_use_themes          ; int64_t
extern g_doing_rss              ; int64_t
extern g_timestart_sec          ; int64_t
extern g_timestart_usec         ; int64_t

; The Loop & Query globals
extern g_posts                  ; PhpArray*
extern g_post                   ; PhpArray*
extern g_comments               ; PhpArray*
extern g_comment                ; PhpArray*
extern g_id                     ; int64_t
extern g_authordata             ; PhpArray*
extern g_currentday             ; Str*
extern g_currentmonth           ; Str*
extern g_previousday            ; Str*
extern g_previousweekday        ; Str*
extern g_page                   ; int64_t
extern g_pages                  ; PhpArray*
extern g_multipage              ; int64_t
extern g_more                   ; int64_t
extern g_numpages               ; int64_t
extern g_single                 ; int64_t
extern g_withcomments           ; int64_t
extern g_preview                ; int64_t
extern g_request                ; Str*
extern g_posts_per_page         ; int64_t
extern g_what_to_show           ; Str*
extern g_query_string           ; Str*
extern g_m                      ; Str*
extern g_p                      ; int64_t
extern g_cat                    ; Str*
extern g_s                      ; Str*
extern g_paged                  ; int64_t
extern g_feed                   ; Str*
extern g_error                  ; Str*
extern g_tb                     ; int64_t
extern g_pb                     ; int64_t
extern g_c                      ; int64_t

; User / Auth / Commenter globals
extern g_user_login             ; Str*
extern g_user_pass_md5          ; Str*
extern g_user_ID                ; int64_t
extern g_user_level             ; int64_t
extern g_user_email             ; Str*
extern g_user_url               ; Str*
extern g_user_identity          ; Str*
extern g_userdata               ; PhpArray*
extern g_comment_author         ; Str*
extern g_comment_author_email   ; Str*
extern g_comment_author_url     ; Str*

; Caches (per-request PhpArray*)
extern g_cache_settings         ; PhpArray*
extern g_cache_categories       ; PhpArray*
extern g_cache_postcats         ; PhpArray*
extern g_cache_postmeta         ; PhpArray*
extern g_cache_userdata         ; PhpArray*
extern g_cache_userlogins       ; PhpArray*
extern g_cache_nonexistent_opts ; PhpArray*

; Locale & Smilies & KSES globals
extern g_month                  ; PhpArray*
extern g_month_abbrev           ; PhpArray*
extern g_weekday                ; PhpArray*
extern g_weekday_initial        ; PhpArray*
extern g_weekday_abbrev         ; PhpArray*
extern g_wpsmiliestrans         ; PhpArray*
extern g_allowedposttags        ; PhpArray*
extern g_allowedtags            ; PhpArray*
extern g_l10n                   ; PhpArray* (MoFile* map by domain)

; Admin & Browser Detection globals
extern g_pagenow                ; Str*
extern g_parent_file            ; Str*
extern g_submenu_file           ; Str*
extern g_title                  ; Str*
extern g_menu                   ; PhpArray*
extern g_submenu                ; PhpArray*
extern g_is_lynx                ; int64_t
extern g_is_gecko               ; int64_t
extern g_is_winIE               ; int64_t
extern g_is_macIE               ; int64_t
extern g_is_opera               ; int64_t
extern g_is_NS4                 ; int64_t
extern g_is_IE                  ; int64_t
extern g_is_apache              ; int64_t
extern g_is_IIS                 ; int64_t
extern g_blog_id                ; int64_t
%endif ; WP_STATE_IMPL

%endif ; WP_STATE_INC
