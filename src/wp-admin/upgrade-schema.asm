; ============================================================================
; src/wp-admin/upgrade-schema.asm — Port of wp-admin/upgrade-schema.php (WP 1.5.2)
; System V AMD64 ABI | NASM 64-bit | Zero libc
; ============================================================================
bits 64
default rel

%define WP_IMPL_INSTALL_A7
%define WP_IMPL_A7_SCHEMA
%include "wp_api.inc"
%include "a7_internal.inc"

section .rodata

; Default fallback prefix & table suffixes
s_wp_pfx_def:       db "wp_", 0
s_tbl_categories:   db "categories", 0
s_tbl_comments:     db "comments", 0
s_tbl_linkcats:     db "linkcategories", 0
s_tbl_links:        db "links", 0
s_tbl_options:      db "options", 0
s_tbl_post2cat:     db "post2cat", 0
s_tbl_postmeta:     db "postmeta", 0
s_tbl_posts:        db "posts", 0
s_tbl_users:        db "users", 0

; Exact $wp_queries DDL fragments (wp-admin/upgrade-schema.php:4-149)
s_ddl_create:       db "CREATE TABLE ", 0

s_ddl_categories:
    db " (", 10
    db "  cat_ID bigint(20) NOT NULL auto_increment,", 10
    db "  cat_name varchar(55) NOT NULL default '',", 10
    db "  category_nicename varchar(200) NOT NULL default '',", 10
    db "  category_description longtext NOT NULL,", 10
    db "  category_parent int(4) NOT NULL default '0',", 10
    db "  PRIMARY KEY  (cat_ID),", 10
    db "  KEY category_nicename (category_nicename)", 10
    db ");", 10, 0

s_ddl_comments:
    db " (", 10
    db "  comment_ID bigint(20) unsigned NOT NULL auto_increment,", 10
    db "  comment_post_ID int(11) NOT NULL default '0',", 10
    db "  comment_author tinytext NOT NULL,", 10
    db "  comment_author_email varchar(100) NOT NULL default '',", 10
    db "  comment_author_url varchar(200) NOT NULL default '',", 10
    db "  comment_author_IP varchar(100) NOT NULL default '',", 10
    db "  comment_date datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  comment_date_gmt datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  comment_content text NOT NULL,", 10
    db "  comment_karma int(11) NOT NULL default '0',", 10
    db "  comment_approved enum('0','1','spam') NOT NULL default '1',", 10
    db "  comment_agent varchar(255) NOT NULL default '',", 10
    db "  comment_type varchar(20) NOT NULL default '',", 10
    db "  comment_parent int(11) NOT NULL default '0',", 10
    db "  user_id int(11) NOT NULL default '0',", 10
    db "  PRIMARY KEY  (comment_ID),", 10
    db "  KEY comment_approved (comment_approved),", 10
    db "  KEY comment_post_ID (comment_post_ID)", 10
    db ");", 10, 0

s_ddl_linkcategories:
    db " (", 10
    db "  cat_id bigint(20) NOT NULL auto_increment,", 10
    db "  cat_name tinytext NOT NULL,", 10
    db "  auto_toggle enum('Y','N') NOT NULL default 'N',", 10
    db "  show_images enum('Y','N') NOT NULL default 'Y',", 10
    db "  show_description enum('Y','N') NOT NULL default 'N',", 10
    db "  show_rating enum('Y','N') NOT NULL default 'Y',", 10
    db "  show_updated enum('Y','N') NOT NULL default 'Y',", 10
    db "  sort_order varchar(64) NOT NULL default 'rand',", 10
    db "  sort_desc enum('Y','N') NOT NULL default 'N',", 10
    db "  text_before_link varchar(128) NOT NULL default '<li>',", 10
    db "  text_after_link varchar(128) NOT NULL default '<br />',", 10
    db "  text_after_all varchar(128) NOT NULL default '</li>',", 10
    db "  list_limit int(11) NOT NULL default '-1',", 10
    db "  PRIMARY KEY  (cat_id)", 10
    db ");", 10, 0

s_ddl_links:
    db " (", 10
    db "  link_id bigint(20) NOT NULL auto_increment,", 10
    db "  link_url varchar(255) NOT NULL default '',", 10
    db "  link_name varchar(255) NOT NULL default '',", 10
    db "  link_image varchar(255) NOT NULL default '',", 10
    db "  link_target varchar(25) NOT NULL default '',", 10
    db "  link_category int(11) NOT NULL default '0',", 10
    db "  link_description varchar(255) NOT NULL default '',", 10
    db "  link_visible enum('Y','N') NOT NULL default 'Y',", 10
    db "  link_owner int(11) NOT NULL default '1',", 10
    db "  link_rating int(11) NOT NULL default '0',", 10
    db "  link_updated datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  link_rel varchar(255) NOT NULL default '',", 10
    db "  link_notes mediumtext NOT NULL,", 10
    db "  link_rss varchar(255) NOT NULL default '',", 10
    db "  PRIMARY KEY  (link_id),", 10
    db "  KEY link_category (link_category),", 10
    db "  KEY link_visible (link_visible)", 10
    db ");", 10, 0

s_ddl_options:
    db " (", 10
    db "  option_id bigint(20) NOT NULL auto_increment,", 10
    db "  blog_id int(11) NOT NULL default '0',", 10
    db "  option_name varchar(64) NOT NULL default '',", 10
    db "  option_can_override enum('Y','N') NOT NULL default 'Y',", 10
    db "  option_type int(11) NOT NULL default '1',", 10
    db "  option_value longtext NOT NULL,", 10
    db "  option_width int(11) NOT NULL default '20',", 10
    db "  option_height int(11) NOT NULL default '8',", 10
    db "  option_description tinytext NOT NULL,", 10
    db "  option_admin_level int(11) NOT NULL default '1',", 10
    db "  autoload enum('yes','no') NOT NULL default 'yes',", 10
    db "  PRIMARY KEY  (option_id,blog_id,option_name),", 10
    db "  KEY option_name (option_name)", 10
    db ");", 10, 0

s_ddl_post2cat:
    db " (", 10
    db "  rel_id bigint(20) NOT NULL auto_increment,", 10
    db "  post_id bigint(20) NOT NULL default '0',", 10
    db "  category_id bigint(20) NOT NULL default '0',", 10
    db "  PRIMARY KEY  (rel_id),", 10
    db "  KEY post_id (post_id,category_id)", 10
    db ");", 10, 0

s_ddl_postmeta:
    db " (", 10
    db "  meta_id bigint(20) NOT NULL auto_increment,", 10
    db "  post_id bigint(20) NOT NULL default '0',", 10
    db "  meta_key varchar(255) default NULL,", 10
    db "  meta_value text,", 10
    db "  PRIMARY KEY  (meta_id),", 10
    db "  KEY post_id (post_id),", 10
    db "  KEY meta_key (meta_key)", 10
    db ");", 10, 0

s_ddl_posts:
    db " (", 10
    db "  ID bigint(20) unsigned NOT NULL auto_increment,", 10
    db "  post_author int(4) NOT NULL default '0',", 10
    db "  post_date datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  post_date_gmt datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  post_content longtext NOT NULL,", 10
    db "  post_title text NOT NULL,", 10
    db "  post_category int(4) NOT NULL default '0',", 10
    db "  post_excerpt text NOT NULL,", 10
    db "  post_status enum('publish','draft','private','static','object') NOT NULL default 'publish',", 10
    db "  comment_status enum('open','closed','registered_only') NOT NULL default 'open',", 10
    db "  ping_status enum('open','closed') NOT NULL default 'open',", 10
    db "  post_password varchar(20) NOT NULL default '',", 10
    db "  post_name varchar(200) NOT NULL default '',", 10
    db "  to_ping text NOT NULL,", 10
    db "  pinged text NOT NULL,", 10
    db "  post_modified datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  post_modified_gmt datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  post_content_filtered text NOT NULL,", 10
    db "  post_parent int(11) NOT NULL default '0',", 10
    db "  guid varchar(255) NOT NULL default '',", 10
    db "  menu_order int(11) NOT NULL default '0',", 10
    db "  PRIMARY KEY  (ID),", 10
    db "  KEY post_name (post_name)", 10
    db ");", 10, 0

s_ddl_users:
    db " (", 10
    db "  ID bigint(20) unsigned NOT NULL auto_increment,", 10
    db "  user_login varchar(60) NOT NULL default '',", 10
    db "  user_pass varchar(64) NOT NULL default '',", 10
    db "  user_firstname varchar(50) NOT NULL default '',", 10
    db "  user_lastname varchar(50) NOT NULL default '',", 10
    db "  user_nickname varchar(50) NOT NULL default '',", 10
    db "  user_nicename varchar(50) NOT NULL default '',", 10
    db "  user_icq int(10) unsigned NOT NULL default '0',", 10
    db "  user_email varchar(100) NOT NULL default '',", 10
    db "  user_url varchar(100) NOT NULL default '',", 10
    db "  user_ip varchar(15) NOT NULL default '',", 10
    db "  user_domain varchar(200) NOT NULL default '',", 10
    db "  user_browser varchar(200) NOT NULL default '',", 10
    db "  user_registered datetime NOT NULL default '0000-00-00 00:00:00',", 10
    db "  user_level int(2) unsigned NOT NULL default '0',", 10
    db "  user_aim varchar(50) NOT NULL default '',", 10
    db "  user_msn varchar(100) NOT NULL default '',", 10
    db "  user_yim varchar(50) NOT NULL default '',", 10
    db "  user_idmode varchar(20) NOT NULL default '',", 10
    db "  user_activation_key varchar(60) NOT NULL default '',", 10
    db "  user_status int(11) NOT NULL default '0',", 10
    db "  user_description longtext NOT NULL default '',", 10
    db "  PRIMARY KEY  (ID),", 10
    db "  UNIQUE KEY user_login (user_login)", 10
    db ");", 0

; Strings for populate_options
s_http_pfx:         db "http://", 0
s_srv_http_host:    db "HTTP_HOST", 0
s_srv_req_uri:      db "REQUEST_URI", 0
s_re_wpadmin:       db "|/wp-admin/.*|i", 0
s_yes:              db "yes", 0
s_empty:            db "", 0
s_wp_content:       db "wp-content", 0
s_slash_wp_content: db "/wp-content", 0

; Option names, values, descriptions
s_o_siteurl:                        db "siteurl", 0
s_d_siteurl:                        db "WPASM web address", 0
s_o_blogname:                       db "blogname", 0
s_v_blogname:                       db "My Weblog", 0
s_d_blogname:                       db "Blog title", 0
s_o_blogdescription:                db "blogdescription", 0
s_v_blogdescription:                db "Just another WPASM weblog", 0
s_d_blogdescription:                db "Short tagline", 0
s_o_new_users_can_blog:             db "new_users_can_blog", 0
s_o_users_can_register:             db "users_can_register", 0
s_o_admin_email:                    db "admin_email", 0
s_v_admin_email:                    db "you@example.com", 0
s_o_start_of_week:                  db "start_of_week", 0
s_o_use_balanceTags:                db "use_balanceTags", 0
s_o_use_smilies:                    db "use_smilies", 0
s_o_require_name_email:             db "require_name_email", 0
s_o_comments_notify:                db "comments_notify", 0
s_o_posts_per_rss:                  db "posts_per_rss", 0
s_o_rss_excerpt_length:             db "rss_excerpt_length", 0
s_o_rss_use_excerpt:                db "rss_use_excerpt", 0
s_o_use_fileupload:                 db "use_fileupload", 0
s_o_fileupload_realpath:            db "fileupload_realpath", 0
s_o_fileupload_url:                 db "fileupload_url", 0
s_o_fileupload_allowedtypes:        db "fileupload_allowedtypes", 0
s_v_fileupload_allowedtypes:        db "jpg jpeg gif png", 0
s_o_fileupload_maxk:                db "fileupload_maxk", 0
s_o_fileupload_minlevel:            db "fileupload_minlevel", 0
s_o_mailserver_url:                 db "mailserver_url", 0
s_v_mailserver_url:                 db "mail.example.com", 0
s_o_mailserver_login:               db "mailserver_login", 0
s_v_mailserver_login:               db "login@example.com", 0
s_o_mailserver_pass:                db "mailserver_pass", 0
s_v_mailserver_pass:                db "password", 0
s_o_mailserver_port:                db "mailserver_port", 0
s_o_default_category:               db "default_category", 0
s_o_default_comment_status:         db "default_comment_status", 0
s_o_default_ping_status:            db "default_ping_status", 0
s_o_default_pingback_flag:          db "default_pingback_flag", 0
s_o_default_post_edit_rows:         db "default_post_edit_rows", 0
s_o_posts_per_page:                 db "posts_per_page", 0
s_o_what_to_show:                   db "what_to_show", 0
s_v_what_to_show:                   db "posts", 0
s_o_date_format:                    db "date_format", 0
s_v_date_format:                    db "F j, Y", 0
s_o_time_format:                    db "time_format", 0
s_v_time_format:                    db "g:i a", 0
s_o_links_updated_date_format:      db "links_updated_date_format", 0
s_v_links_updated_date_format:      db "F j, Y g:i a", 0
s_o_links_recently_updated_prepend: db "links_recently_updated_prepend", 0
s_v_links_recently_updated_prepend: db "<em>", 0
s_o_links_recently_updated_append:  db "links_recently_updated_append", 0
s_v_links_recently_updated_append:  db "</em>", 0
s_o_links_recently_updated_time:    db "links_recently_updated_time", 0
s_o_comment_moderation:             db "comment_moderation", 0
s_o_moderation_notify:              db "moderation_notify", 0
s_o_permalink_structure:            db "permalink_structure", 0
s_o_gzipcompression:                db "gzipcompression", 0
s_o_hack_file:                      db "hack_file", 0
s_o_blog_charset:                   db "blog_charset", 0
s_v_blog_charset:                   db "UTF-8", 0
s_o_moderation_keys:                db "moderation_keys", 0
s_o_active_plugins:                 db "active_plugins", 0
s_o_home:                           db "home", 0
s_o_category_base:                  db "category_base", 0
s_o_ping_sites:                     db "ping_sites", 0
s_v_ping_sites:                     db "http://rpc.pingomatic.com/", 0
s_o_advanced_edit:                  db "advanced_edit", 0
s_o_comment_max_links:              db "comment_max_links", 0
s_o_default_email_category:         db "default_email_category", 0
s_d_default_email_category:         db "Posts by email go to this category", 0
s_o_recently_edited:                db "recently_edited", 0
s_o_use_linksupdate:                db "use_linksupdate", 0
s_o_template:                       db "template", 0
s_o_stylesheet:                     db "stylesheet", 0
s_v_default:                        db "default", 0
s_o_comment_whitelist:              db "comment_whitelist", 0
s_o_page_uris:                      db "page_uris", 0
s_o_blacklist_keys:                 db "blacklist_keys", 0
s_o_comment_registration:           db "comment_registration", 0
s_o_open_proxy_check:               db "open_proxy_check", 0
s_o_rss_language:                   db "rss_language", 0
s_v_en:                             db "en", 0
s_o_html_type:                      db "html_type", 0
s_v_text_html:                      db "text/html", 0
s_o_use_trackback:                  db "use_trackback", 0

s_v_0:      db "0", 0
s_v_1:      db "1", 0
s_v_2:      db "2", 0
s_v_6:      db "6", 0
s_v_9:      db "9", 0
s_v_10:     db "10", 0
s_v_50:     db "50", 0
s_v_110:    db "110", 0
s_v_120:    db "120", 0
s_v_300:    db "300", 0
s_v_open:   db "open", 0

; Unused options list (upgrade-schema.php:222)
u_00: db "blodotgsping_url", 0
u_01: db "bodyterminator", 0
u_02: db "emailtestonly", 0
u_03: db "phoneemail_separator", 0
u_04: db "smilies_directory", 0
u_05: db "subjectprefix", 0
u_06: db "use_bbcode", 0
u_07: db "use_blodotgsping", 0
u_08: db "use_phoneemail", 0
u_09: db "use_quicktags", 0
u_10: db "use_weblogsping", 0
u_11: db "weblogs_cache_file", 0
u_12: db "use_preview", 0
u_13: db "use_htmltrans", 0
u_14: db "smilies_directory", 0
u_15: db "fileupload_allowedusers", 0
u_16: db "use_phoneemail", 0
u_17: db "default_post_status", 0
u_18: db "default_post_category", 0
u_19: db "archive_mode", 0
u_20: db "time_difference", 0
u_21: db "links_minadminlevel", 0
u_22: db "links_use_adminlevels", 0
u_23: db "links_rating_type", 0
u_24: db "links_rating_char", 0
u_25: db "links_rating_ignore_zero", 0
u_26: db "links_rating_single_image", 0
u_27: db "links_rating_image0", 0
u_28: db "links_rating_image1", 0
u_29: db "links_rating_image2", 0
u_30: db "links_rating_image3", 0
u_31: db "links_rating_image4", 0
u_32: db "links_rating_image5", 0
u_33: db "links_rating_image6", 0
u_34: db "links_rating_image7", 0
u_35: db "links_rating_image8", 0
u_36: db "links_rating_image9", 0
u_37: db "weblogs_cacheminutes", 0
u_38: db "comment_allowed_tags", 0
u_39: db "search_engine_friendly_urls", 0
u_40: db "default_geourl_lat", 0
u_41: db "default_geourl_lon", 0
u_42: db "use_default_geourl", 0
u_43: db "weblogs_xml_url", 0

align 8
unused_options_tbl:
    dq u_00, u_01, u_02, u_03, u_04, u_05, u_06, u_07
    dq u_08, u_09, u_10, u_11, u_12, u_13, u_14, u_15
    dq u_16, u_17, u_18, u_19, u_20, u_21, u_22, u_23
    dq u_24, u_25, u_26, u_27, u_28, u_29, u_30, u_31
    dq u_32, u_33, u_34, u_35, u_36, u_37, u_38, u_39
    dq u_40, u_41, u_42, u_43, 0

align 8
fat_options_tbl:
    dq s_o_moderation_keys, s_o_recently_edited, s_o_blacklist_keys, 0

s_upd_autoload_1:   db "UPDATE ", 0
s_upd_autoload_2:   db " SET `autoload` = 'no' WHERE option_name = '", 0
s_upd_autoload_3:   db "'", 0

; Static options table: { name_cstr, val_cstr, desc_cstr_or_0, translate_val_flag }
; Handles the simple static entries cleanly; dynamic entries (siteurl, fileupload_realpath,
; fileupload_url) are called explicitly in exact PHP order.
section .text

; Internal helper: _schema_table_name(int64_t wpdb_off, const char *suffix) -> Str*
_schema_table_name:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    lea rax, [g_wpdb]
    mov rax, [rax + rbx]
    test rax, rax
    jnz .done
    ; Fallback: g_table_prefix (or "wp_") + suffix
    mov r13, [g_table_prefix]
    test r13, r13
    jnz .have_pfx
    lea rdi, [s_wp_pfx_def]
    call str_from_cstr
    mov r13, rax
.have_pfx:
    mov rdi, r12
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_concat
.done:
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: _append_table_ddl(StrBuf *buf, int64_t wpdb_off, const char *suffix, const char *ddl_body)
_append_table_ddl:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi        ; buf
    mov r12, rsi        ; wpdb_off
    mov r13, rdx        ; suffix
    mov r14, rcx        ; ddl_body

    mov rdi, rbx
    lea rsi, [s_ddl_create]
    call buf_append_cstr

    mov rdi, r12
    mov rsi, r13
    call _schema_table_name
    mov rdi, rbx
    mov rsi, rax
    call buf_append_str

    mov rdi, rbx
    mov rsi, r14
    call buf_append_cstr

    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: _add_opt_cstr(const char *name, const char *val, const char *desc_or_null, int64_t tr_val, int64_t tr_desc)
_add_opt_cstr:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi        ; name
    mov r12, rsi        ; val
    mov r13, rdx        ; desc
    mov r14, rcx        ; tr_val
    mov r15, r8         ; tr_desc

    mov rdi, rbx
    call str_from_cstr
    mov rbx, rax        ; Str* name

    test r12, r12
    jz .val_empty
    mov rdi, r12
    call str_from_cstr
    mov r12, rax
    test r14, r14
    jz .val_ready
    mov rdi, r12
    xor esi, esi
    call __
    mov r12, rax
    jmp .val_ready
.val_empty:
    call str_empty
    mov r12, rax
.val_ready:

    test r13, r13
    jz .desc_empty
    mov rdi, r13
    call str_from_cstr
    mov r13, rax
    test r15, r15
    jz .desc_ready
    mov rdi, r13
    xor esi, esi
    call __
    mov r13, rax
    jmp .desc_ready
.desc_empty:
    call str_empty
    mov r13, rax
.desc_ready:

    lea rdi, [s_yes]
    call str_from_cstr
    mov rcx, rax        ; autoload = "yes"
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call add_option

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; get_wp_queries() -> Str*
; source: wp-admin/upgrade-schema.php:4
; Builds exact $wp_queries DDL for all 9 WP 1.5.2 tables using $wpdb table names.
; ============================================================================
global get_wp_queries
get_wp_queries:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rsp

    mov rdi, rbx
    mov rsi, 8192
    call buf_init

    ; 1. categories
    mov rdi, rbx
    mov rsi, WPDB_CATEGORIES
    lea rdx, [s_tbl_categories]
    lea rcx, [s_ddl_categories]
    call _append_table_ddl

    ; 2. comments
    mov rdi, rbx
    mov rsi, WPDB_COMMENTS
    lea rdx, [s_tbl_comments]
    lea rcx, [s_ddl_comments]
    call _append_table_ddl

    ; 3. linkcategories
    mov rdi, rbx
    mov rsi, WPDB_LINKCATEGORIES
    lea rdx, [s_tbl_linkcats]
    lea rcx, [s_ddl_linkcategories]
    call _append_table_ddl

    ; 4. links
    mov rdi, rbx
    mov rsi, WPDB_LINKS
    lea rdx, [s_tbl_links]
    lea rcx, [s_ddl_links]
    call _append_table_ddl

    ; 5. options
    mov rdi, rbx
    mov rsi, WPDB_OPTIONS
    lea rdx, [s_tbl_options]
    lea rcx, [s_ddl_options]
    call _append_table_ddl

    ; 6. post2cat
    mov rdi, rbx
    mov rsi, WPDB_POST2CAT
    lea rdx, [s_tbl_post2cat]
    lea rcx, [s_ddl_post2cat]
    call _append_table_ddl

    ; 7. postmeta
    mov rdi, rbx
    mov rsi, WPDB_POSTMETA
    lea rdx, [s_tbl_postmeta]
    lea rcx, [s_ddl_postmeta]
    call _append_table_ddl

    ; 8. posts
    mov rdi, rbx
    mov rsi, WPDB_POSTS
    lea rdx, [s_tbl_posts]
    lea rcx, [s_ddl_posts]
    call _append_table_ddl

    ; 9. users
    mov rdi, rbx
    mov rsi, WPDB_USERS
    lea rdx, [s_tbl_users]
    lea rcx, [s_ddl_users]
    call _append_table_ddl

    mov rdi, rbx
    call buf_to_str

    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; populate_options() -> void
; source: wp-admin/upgrade-schema.php:151
; Populates all default WP 1.5.2 options, deletes unused options, sets autoload='no'
; on fat options.
; ============================================================================
global populate_options
populate_options:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    ; $guessurl = preg_replace('|/wp-admin/.*|i', '', 'http://' . $_SERVER['HTTP_HOST'] . $_SERVER['REQUEST_URI']);
    mov rbx, rsp
    mov rdi, rbx
    mov rsi, 256
    call buf_init

    mov rdi, rbx
    lea rsi, [s_http_pfx]
    call buf_append_cstr

    mov rdi, [g_SERVER]
    lea rsi, [s_srv_http_host]
    call arr_get_cstr
    test rax, rax
    jz .no_host
    mov rdi, rax
    call zval_to_str
    mov rdi, rbx
    mov rsi, rax
    call buf_append_str
.no_host:
    mov rdi, [g_SERVER]
    lea rsi, [s_srv_req_uri]
    call arr_get_cstr
    test rax, rax
    jz .no_uri
    mov rdi, rax
    call zval_to_str
    mov rdi, rbx
    mov rsi, rax
    call buf_append_str
.no_uri:
    mov rdi, rbx
    call buf_to_str
    mov r12, rax                ; raw url

    lea rdi, [s_re_wpadmin]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .guess_ready
    mov r13, rax                ; Regex*
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax                ; $guessurl
.guess_ready:

    ; 1. add_option('siteurl', $guessurl, __('WPASM web address'))
    lea rdi, [s_d_siteurl]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r13, rax
    lea rdi, [s_o_siteurl]
    call str_from_cstr
    mov r14, rax
    lea rdi, [s_yes]
    call str_from_cstr
    mov rcx, rax
    mov rdi, r14
    mov rsi, r12
    mov rdx, r13
    call add_option

    ; 2. blogname
    lea rdi, [s_o_blogname]
    lea rsi, [s_v_blogname]
    lea rdx, [s_d_blogname]
    mov ecx, 1
    mov r8d, 1
    call _add_opt_cstr

    ; 3. blogdescription
    lea rdi, [s_o_blogdescription]
    lea rsi, [s_v_blogdescription]
    lea rdx, [s_d_blogdescription]
    mov ecx, 1
    mov r8d, 1
    call _add_opt_cstr

    ; 4-15
    lea rdi, [s_o_new_users_can_blog]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_users_can_register]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_admin_email]
    lea rsi, [s_v_admin_email]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_start_of_week]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_use_balanceTags]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_use_smilies]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_require_name_email]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_comments_notify]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_posts_per_rss]
    lea rsi, [s_v_10]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_rss_excerpt_length]
    lea rsi, [s_v_50]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_rss_use_excerpt]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_use_fileupload]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    ; 16. add_option('fileupload_realpath', ABSPATH . 'wp-content')
    mov r12, [g_abspath]
    test r12, r12
    jnz .have_abs
    call str_empty
    mov r12, rax
.have_abs:
    lea rdi, [s_wp_content]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov r12, rax
    lea rdi, [s_o_fileupload_realpath]
    call str_from_cstr
    mov r13, rax
    call str_empty
    mov r14, rax
    lea rdi, [s_yes]
    call str_from_cstr
    mov rcx, rax
    mov rdi, r13
    mov rsi, r12
    mov rdx, r14
    call add_option

    ; 17. add_option('fileupload_url', get_option('siteurl') . '/wp-content')
    lea rdi, [s_o_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_option
    mov r12, rax
    test r12, r12
    jnz .have_siteurl
    call str_empty
    mov r12, rax
.have_siteurl:
    lea rdi, [s_slash_wp_content]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov r12, rax
    lea rdi, [s_o_fileupload_url]
    call str_from_cstr
    mov r13, rax
    call str_empty
    mov r14, rax
    lea rdi, [s_yes]
    call str_from_cstr
    mov rcx, rax
    mov rdi, r13
    mov rsi, r12
    mov rdx, r14
    call add_option

    ; 18-50
    lea rdi, [s_o_fileupload_allowedtypes]
    lea rsi, [s_v_fileupload_allowedtypes]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_fileupload_maxk]
    lea rsi, [s_v_300]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_fileupload_minlevel]
    lea rsi, [s_v_6]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_mailserver_url]
    lea rsi, [s_v_mailserver_url]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_mailserver_login]
    lea rsi, [s_v_mailserver_login]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_mailserver_pass]
    lea rsi, [s_v_mailserver_pass]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_mailserver_port]
    lea rsi, [s_v_110]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_default_category]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_default_comment_status]
    lea rsi, [s_v_open]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_default_ping_status]
    lea rsi, [s_v_open]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_default_pingback_flag]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_default_post_edit_rows]
    lea rsi, [s_v_9]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_posts_per_page]
    lea rsi, [s_v_10]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_what_to_show]
    lea rsi, [s_v_what_to_show]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_date_format]
    lea rsi, [s_v_date_format]
    xor edx, edx
    mov ecx, 1
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_time_format]
    lea rsi, [s_v_time_format]
    xor edx, edx
    mov ecx, 1
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_links_updated_date_format]
    lea rsi, [s_v_links_updated_date_format]
    xor edx, edx
    mov ecx, 1
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_links_recently_updated_prepend]
    lea rsi, [s_v_links_recently_updated_prepend]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_links_recently_updated_append]
    lea rsi, [s_v_links_recently_updated_append]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_links_recently_updated_time]
    lea rsi, [s_v_120]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_comment_moderation]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_moderation_notify]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_permalink_structure]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_gzipcompression]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_hack_file]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_blog_charset]
    lea rsi, [s_v_blog_charset]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_moderation_keys]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_active_plugins]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_home]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_category_base]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_ping_sites]
    lea rsi, [s_v_ping_sites]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_advanced_edit]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_comment_max_links]
    lea rsi, [s_v_2]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    ; 1.5 options (51-62)
    lea rdi, [s_o_default_email_category]
    lea rsi, [s_v_1]
    lea rdx, [s_d_default_email_category]
    xor ecx, ecx
    mov r8d, 1
    call _add_opt_cstr

    lea rdi, [s_o_recently_edited]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_use_linksupdate]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_template]
    lea rsi, [s_v_default]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_stylesheet]
    lea rsi, [s_v_default]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_comment_whitelist]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_page_uris]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_blacklist_keys]
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_comment_registration]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_open_proxy_check]
    lea rsi, [s_v_1]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_rss_language]
    lea rsi, [s_v_en]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    lea rdi, [s_o_html_type]
    lea rsi, [s_v_text_html]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    ; 1.5.1 option (63)
    lea rdi, [s_o_use_trackback]
    lea rsi, [s_v_0]
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _add_opt_cstr

    ; Delete unused options (upgrade-schema.php:222-225)
    lea r12, [unused_options_tbl]
.unused_loop:
    mov rdi, [r12]
    test rdi, rdi
    jz .unused_done
    call str_from_cstr
    mov rdi, rax
    call delete_option
    add r12, 8
    jmp .unused_loop
.unused_done:

    ; Set up fat options not to autoload (upgrade-schema.php:228-231)
    mov rdi, WPDB_OPTIONS
    lea rsi, [s_tbl_options]
    call _schema_table_name
    mov r13, rax                ; $wpdb->options

    lea r12, [fat_options_tbl]
.fat_loop:
    mov r14, [r12]
    test r14, r14
    jz .fat_done

    mov rdi, rbx
    mov rsi, 256
    call buf_init
    mov rdi, rbx
    lea rsi, [s_upd_autoload_1]
    call buf_append_cstr
    mov rdi, rbx
    mov rsi, r13
    call buf_append_str
    mov rdi, rbx
    lea rsi, [s_upd_autoload_2]
    call buf_append_cstr
    mov rdi, rbx
    mov rsi, r14
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_upd_autoload_3]
    call buf_append_cstr
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    add r12, 8
    jmp .fat_loop
.fat_done:

    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
