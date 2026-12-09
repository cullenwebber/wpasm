; ============================================================================
; src/wp-admin/admin_internal.inc — Shared Intra-A5 ABI, Macros & Structs
; Included by all Agent A5 files (src/wp-admin/*.asm, class-snoopy, rss-functions)
; ============================================================================
%ifndef WP_ADMIN_INTERNAL_INC
%define WP_ADMIN_INTERNAL_INC

%define WP_IMPL_ADMIN
%include "wp_api.inc"

; ----------------------------------------------------------------------------
; NASM Helper Macros for Static Strings & Output
; ----------------------------------------------------------------------------

; Define a static binary-safe Str struct inside section .rodata
%macro DEFSTR 2+
%1_bytes: db %2, 0
%1_len equ $ - %1_bytes - 1
align 8
%1: dq %1_len, %1_bytes
%endmacro

; Emit a DEFSTR literal directly to HTTP output
%macro ECHO_LIT 1
    lea rdi, [%1_bytes]
    mov rsi, %1_len
    call http_write
%endmacro

; Emit a translated DEFSTR via _e(str, NULL)
%macro ECHO_E 1
    lea rdi, [%1]
    xor esi, esi
    call _e
%endmacro

; Append a DEFSTR literal to StrBuf* in %1
%macro BUF_LIT 2
    mov rdi, %1
    lea rsi, [%2_bytes]
    mov rdx, %2_len
    call buf_append
%endmacro

; Append a Str* (%2) to StrBuf* (%1) (NULL-safe via adm_buf_str)
%macro BUF_STR 2
    mov rdi, %1
    mov rsi, %2
    call adm_buf_str
%endmacro

; Append an int64_t (%2) to StrBuf* (%1)
%macro BUF_I64 2
    mov rdi, %1
    mov rsi, %2
    call buf_append_i64
%endmacro

; Append wpdb_escape(Str* %2) to StrBuf* (%1)
%macro BUF_ESC 2
    mov rdi, %1
    mov rsi, %2
    call adm_buf_sql_esc
%endmacro

; ----------------------------------------------------------------------------
; Snoopy Struct Offsets (256 bytes) — mirrors wp-includes/class-snoopy.php
; ----------------------------------------------------------------------------
%define SNOOPY_HOST             0       ; Str*
%define SNOOPY_PORT             8       ; int64_t (default 80)
%define SNOOPY_PROXY_HOST       16      ; Str*
%define SNOOPY_PROXY_PORT       24      ; int64_t
%define SNOOPY_AGENT            32      ; Str* ("Snoopy v1.0")
%define SNOOPY_REFERER          40      ; Str*
%define SNOOPY_COOKIES          48      ; PhpArray*
%define SNOOPY_RAWHEADERS       56      ; PhpArray*
%define SNOOPY_MAXREDIRS        64      ; int64_t (default 5)
%define SNOOPY_LASTREDIRECT     72      ; Str*
%define SNOOPY_OFFSITEOK        80      ; int64_t (default 1)
%define SNOOPY_MAXFRAMES        88      ; int64_t (default 0)
%define SNOOPY_EXPANDLINKS      96      ; int64_t (default 1)
%define SNOOPY_PASSCOOKIES      104     ; int64_t (default 1)
%define SNOOPY_USER             112     ; Str*
%define SNOOPY_PASS             120     ; Str*
%define SNOOPY_ACCEPT           128     ; Str*
%define SNOOPY_RESULTS          136     ; Str*
%define SNOOPY_ERROR            144     ; Str*
%define SNOOPY_RESPONSE_CODE    152     ; Str*
%define SNOOPY_HEADERS          160     ; PhpArray*
%define SNOOPY_MAXLENGTH        168     ; int64_t (default 500000)
%define SNOOPY_READ_TIMEOUT     176     ; int64_t (default 0)
%define SNOOPY_TIMED_OUT        184     ; int64_t
%define SNOOPY_STATUS           192     ; int64_t
%define SNOOPY_USE_GZIP         200     ; int64_t (default 1)
%define SNOOPY_HTTPMETHOD       208     ; Str* ("GET")
%define SNOOPY_HTTPVERSION      216     ; Str* ("HTTP/1.0")
%define SNOOPY_SUBMIT_TYPE      224     ; Str*
%define SNOOPY_MIME_BOUNDARY    232     ; Str*
%define SNOOPY_REDIRECTADDR     240     ; Str* (NULL if none)
%define SNOOPY_REDIRECTDEPTH    248     ; int64_t
%define SNOOPY_ISPROXY          256     ; int64_t
%define SNOOPY_FP_TIMEOUT       264     ; int64_t (default 30)
%define SNOOPY_SIZE             272

; ----------------------------------------------------------------------------
; Shared Admin Globals (defined in src/wp-admin/admin.asm)
; ----------------------------------------------------------------------------
%ifndef WP_IMPL_A5_ADMIN
extern wp_admin_dispatch
extern wp_admin_reset_globals
extern wp_admin_boot                 ; void (void) — runs admin.php
extern wp_admin_menu                 ; void (void) — runs menu.php
extern wp_admin_menu_header          ; void (void) — runs menu-header.php
extern wp_admin_header               ; void (void) — runs admin-header.php
extern wp_admin_footer               ; void (void) — runs admin-footer.php
extern wp_admin_options_head         ; void (void) — runs options-head.php
extern wp_admin_page_handler         ; void (void) — runs wp-admin/admin.php directly

extern g_adm_post_ID
extern g_adm_postdata
extern g_adm_commentdata
extern g_adm_plugin_page
extern g_adm_admin_page_hooks
extern g_adm_wp_plugins
extern g_adm_wp_broken_themes
extern g_adm_xfn
extern g_adm_class
extern g_adm_date_format
extern g_adm_time_format
extern g_adm_header_sent
extern g_adm_admin_booted
extern g_adm_mode
extern g_adm_editing
extern g_adm_standalone
extern g_adm_action
extern g_adm_redirect
extern g_adm_redirect_url
extern g_adm_profile
extern g_adm_a
extern g_adm_popuptitle
extern g_adm_popupurl
extern g_adm_text
extern g_adm_trackback
extern g_adm_pingback
%endif

; ----------------------------------------------------------------------------
; Admin Functions & Internal Helpers (src/wp-admin/admin-functions.asm)
; ----------------------------------------------------------------------------
%ifndef WP_IMPL_A5_ADMIN_FUNCTIONS
; Public WP 1.5.2 admin-functions.php API
extern url_shorten                   ; Str* (Str* url)
extern selected                      ; void (Str* selected, Str* current)
extern checked                       ; void (Str* checked, Str* current)
extern selected_int                  ; void (int64_t selected, int64_t current)
extern checked_int                   ; void (int64_t checked, int64_t current)
extern return_categories_list        ; PhpArray* (int64_t parent, int64_t sortbyname)
extern get_nested_categories         ; PhpArray* (int64_t default_cat, int64_t parent)
extern write_nested_categories       ; void (PhpArray* categories)
extern dropdown_categories           ; void (int64_t default_cat)
extern cat_rows                      ; int64_t (int64_t parent, int64_t level, PhpArray* categories)
extern page_rows                     ; int64_t (int64_t parent, int64_t level, PhpArray* pages)
extern wp_dropdown_cats              ; int64_t (int64_t currentcat, int64_t currentparent, int64_t parent, int64_t level, PhpArray* categories)
extern wp_create_thumbnail           ; ZVal* (Str* file, int64_t max_side, Str* effect)
extern has_meta                      ; PhpArray* (int64_t postid)
extern list_meta                     ; void (PhpArray* meta)
extern get_meta_keys                 ; PhpArray* (void)
extern meta_form                     ; void (void)
extern add_meta                      ; void (int64_t post_ID)
extern delete_meta                   ; void (int64_t mid, int64_t post_id)
extern update_meta                   ; int64_t (int64_t mid, Str* mkey, Str* mvalue, int64_t post_id)
extern touch_time                    ; void (int64_t edit, int64_t for_post)
extern check_admin_referer           ; void (void) — PATCHED
extern insert_with_markers           ; int64_t (Str* filename, Str* marker, PhpArray* insertion)
extern extract_from_markers          ; PhpArray* (Str* filename, Str* marker)
extern save_mod_rewrite_rules        ; void (void)
extern generate_page_rewrite_rules   ; void (void)
extern the_quicktags                 ; void (void)
extern validate_current_theme        ; int64_t (void)
extern get_broken_themes             ; PhpArray* (void)
extern get_page_templates            ; PhpArray* (void)
extern page_template_dropdown        ; void (Str* default_tpl)
extern parent_dropdown               ; int64_t (int64_t default_id, int64_t parent, int64_t level)
extern user_can_access_admin_page    ; int64_t (void)
extern get_admin_page_title          ; Str* (void)
extern get_admin_page_parent         ; Str* (void)
extern plugin_basename               ; Str* (Str* file)
extern add_menu_page                 ; Str* (Str* page_title, Str* menu_title, int64_t access_level, Str* file, void* fn)
extern add_submenu_page              ; Str* (Str* parent, Str* page_title, Str* menu_title, int64_t access_level, Str* file, void* fn)
extern add_options_page              ; Str* (Str* page_title, Str* menu_title, int64_t access_level, Str* file, void* fn)
extern add_management_page           ; Str* (Str* page_title, Str* menu_title, int64_t access_level, Str* file, void* fn)
extern validate_file                 ; int64_t (Str* file, PhpArray* allowed_files) — PATCHED
extern validate_file_to_edit         ; Str* (Str* file, PhpArray* allowed_files)
extern get_home_path                 ; Str* (void)
extern get_real_file_to_edit         ; Str* (Str* file)
extern get_file_description          ; Str* (Str* file)
extern update_recently_edited        ; void (Str* file)
extern get_plugin_data               ; PhpArray* (Str* plugin_file)
extern get_plugins                   ; PhpArray* (void)
extern get_plugin_page_hookname      ; Str* (Str* plugin_page, Str* parent_page)
extern get_plugin_page_hook          ; Str* (Str* plugin_page, Str* parent_page)
extern pimp_firefox                  ; void (void)
extern adm_get_page_uri              ; Str* (int64_t page_id)

; Internal ergonomics helpers for all A5 screens
extern adm_echo_s                    ; void (Str* s)
extern adm_echo_esc                  ; void (Str* s) — wp_specialchars(s, 1) + echo
extern adm_echo_esc0                 ; void (Str* s) — wp_specialchars(s, 0) + echo
extern adm_echo_int                  ; void (int64_t v)
extern adm_echo_tr                   ; void (Str* s) — __(s) + echo
extern adm_buf_str                   ; void (StrBuf* b, Str* s)
extern adm_buf_sql_esc               ; void (StrBuf* b, Str* s)
extern adm_arr_str                   ; Str* (PhpArray* arr, char* key_cstr) — never NULL
extern adm_arr_int                   ; int64_t (PhpArray* arr, char* key_cstr)
extern adm_arr_isset                 ; int64_t (PhpArray* arr, char* key_cstr)
extern adm_get_str                   ; Str* (char* key_cstr)
extern adm_post_str                  ; Str* (char* key_cstr)
extern adm_req_str                   ; Str* (char* key_cstr) — POST else GET else ""
extern adm_cookie_str                ; Str* (char* key_cstr)
extern adm_server_str                ; Str* (char* key_cstr)
extern adm_get_int                   ; int64_t (char* key_cstr)
extern adm_post_int                  ; int64_t (char* key_cstr)
extern adm_req_int                   ; int64_t (char* key_cstr)
extern adm_opt_str                   ; Str* (char* key_cstr) — get_settings, never NULL
extern adm_opt_int                   ; int64_t (char* key_cstr)
extern adm_die                       ; void (Str* msg) — echoes msg & wp_die_abort(0)
extern adm_die_cstr                  ; void (char* msg)
extern adm_die_tr                    ; void (Str* msg) — translates, echoes, aborts
extern adm_redirect                  ; void (Str* url) — wp_redirect(url) + wp_die_abort(0)
extern adm_header_loc                ; void (Str* url) — Location header 302 + wp_die_abort(0)
extern adm_file_exists               ; int64_t (Str* path)
extern adm_is_writable               ; int64_t (Str* path)
extern adm_is_dir                    ; int64_t (Str* path)
extern adm_file_mtime                ; int64_t (Str* path)
extern adm_readdir_list              ; PhpArray* (Str* dirpath) — returns array of entry name Str*
extern adm_sprintf1                  ; Str* (Str* fmt, Str* a1)
extern adm_sprintf2                  ; Str* (Str* fmt, Str* a1, Str* a2)
extern adm_sprintf3                  ; Str* (Str* fmt, Str* a1, Str* a2, Str* a3)
extern adm_echo_sprintf1             ; void (Str* fmt, Str* a1)
extern adm_echo_sprintf2             ; void (Str* fmt, Str* a1, Str* a2)
extern adm_echo_sprintf3             ; void (Str* fmt, Str* a1, Str* a2, Str* a3)
extern adm_str_cat2                  ; Str* (Str* a, Str* b)
extern adm_str_cat3                  ; Str* (Str* a, Str* b, Str* c)
extern adm_str_cat4                  ; Str* (Str* a, Str* b, Str* c, Str* d)
extern adm_new_buf                   ; StrBuf* (int64_t cap)
%endif

; ----------------------------------------------------------------------------
; Snoopy & MagpieRSS (src/wp-includes/class-snoopy.asm, rss-functions.asm)
; ----------------------------------------------------------------------------
%ifndef WP_IMPL_A5_SNOOPY
extern snoopy_new                    ; Snoopy* (void)
extern snoopy_fetch                  ; int64_t (Snoopy* s, Str* uri)
extern snoopy_striplinks             ; PhpArray* (Snoopy* s, Str* document)
extern snoopy_stripform              ; Str* (Snoopy* s, Str* document)
extern snoopy_striptext              ; Str* (Snoopy* s, Str* document)
extern snoopy_expandlinks            ; Str* (Snoopy* s, Str* link, Str* uri)
extern snoopy_httprequest            ; int64_t (Snoopy* s, Str* url, int64_t fd, Str* uri, Str* method, Str* ct, Str* body)
extern snoopy_setcookies             ; void (Snoopy* s)
extern snoopy_connect                ; int64_t (Snoopy* s) — returns fd or -1
extern snoopy_disconnect             ; void (int64_t fd)
extern snoopy_prepare_post_body      ; Str* (Snoopy* s, PhpArray* formvars, PhpArray* formfiles)
%endif

%ifndef WP_IMPL_A5_RSS
extern magpie_rss_parse              ; PhpArray* (Str* xml_source) — returns MagpieRSS object PhpArray*
extern fetch_rss                     ; PhpArray* (Str* url) — returns MagpieRSS object or NULL
extern _fetch_remote_file            ; Snoopy* (Str* url, PhpArray* headers)
extern _response_to_rss              ; PhpArray* (Snoopy* resp)
extern rss_cache_set                 ; Str* (Str* url, PhpArray* rss)
extern rss_cache_get                 ; PhpArray* (Str* url)
extern rss_cache_check               ; Str* (Str* url, int64_t max_age) — "HIT"/"STALE"/"MISS"
extern parse_w3cdtf                  ; int64_t (Str* date_str)
extern wp_rss                        ; void (Str* url, int64_t num)
extern get_rss                       ; PhpArray* (Str* uri, int64_t num)
%endif

; ----------------------------------------------------------------------------
; Screen Entrypoints (called by wp_admin_dispatch in src/wp-admin/admin.asm)
; ----------------------------------------------------------------------------
%ifndef WP_IMPL_A5_INDEX
extern wp_admin_index_handler        ; void (void) — wp-admin/index.php
%endif

%ifndef WP_IMPL_A5_POST
extern wp_admin_post_handler         ; void (void) — wp-admin/post.php
extern wp_admin_page_new_handler     ; void (void) — wp-admin/page-new.php
extern wp_admin_bookmarklet_handler  ; void (void) — wp-admin/bookmarklet.php
extern wp_admin_sidebar_handler      ; void (void) — wp-admin/sidebar.php
extern wp_admin_edit_form            ; void (void) — wp-admin/edit-form.php
extern wp_admin_edit_form_advanced   ; void (void) — wp-admin/edit-form-advanced.php
extern wp_admin_edit_page_form       ; void (void) — wp-admin/edit-page-form.php
extern wp_admin_edit_form_comment    ; void (void) — wp-admin/edit-form-comment.php
%endif

%ifndef WP_IMPL_A5_EDIT
extern wp_admin_edit_handler         ; void (void) — wp-admin/edit.php
extern wp_admin_edit_pages_handler   ; void (void) — wp-admin/edit-pages.php
extern wp_admin_edit_comments_handler; void (void) — wp-admin/edit-comments.php
extern wp_admin_moderation_handler   ; void (void) — wp-admin/moderation.php
%endif

%ifndef WP_IMPL_A5_CATEGORIES
extern wp_admin_categories_handler   ; void (void) — wp-admin/categories.php
%endif

%ifndef WP_IMPL_A5_LINKS
extern wp_admin_link_manager_handler ; void (void) — wp-admin/link-manager.php
extern wp_admin_link_add_handler     ; void (void) — wp-admin/link-add.php
extern wp_admin_link_cats_handler    ; void (void) — wp-admin/link-categories.php
extern wp_admin_link_import_handler  ; void (void) — wp-admin/link-import.php
extern wp_admin_update_links_handler ; void (void) — wp-admin/update-links.php
extern wp_admin_parse_opml           ; PhpArray* (Str* opml_xml) — wp-admin/link-parse-opml.php
%endif

%ifndef WP_IMPL_A5_USERS
extern wp_admin_users_handler        ; void (void) — wp-admin/users.php
extern wp_admin_user_edit_handler    ; void (void) — wp-admin/user-edit.php
extern wp_admin_profile_handler      ; void (void) — wp-admin/profile.php
%endif

%ifndef WP_IMPL_A5_OPTIONS
extern wp_admin_options_handler      ; void (void) — wp-admin/options.php
extern wp_admin_opt_general_handler  ; void (void) — wp-admin/options-general.php
extern wp_admin_opt_writing_handler  ; void (void) — wp-admin/options-writing.php
extern wp_admin_opt_reading_handler  ; void (void) — wp-admin/options-reading.php
extern wp_admin_opt_discuss_handler  ; void (void) — wp-admin/options-discussion.php
extern wp_admin_opt_misc_handler     ; void (void) — wp-admin/options-misc.php
extern wp_admin_opt_permalink_handler; void (void) — wp-admin/options-permalink.php
%endif

%ifndef WP_IMPL_A5_THEMES_EDITORS
extern wp_admin_themes_handler       ; void (void) — wp-admin/themes.php
extern wp_admin_theme_editor_handler ; void (void) — wp-admin/theme-editor.php
extern wp_admin_templates_handler    ; void (void) — wp-admin/templates.php
extern wp_admin_plugins_handler      ; void (void) — wp-admin/plugins.php
extern wp_admin_plugin_editor_handler; void (void) — wp-admin/plugin-editor.php
extern wp_admin_upload_handler       ; void (void) — wp-admin/upload.php
%endif

%ifndef WP_IMPL_A5_IMPORTERS
extern wp_admin_import_mt_handler    ; void (void) — wp-admin/import-mt.php
extern wp_admin_import_rss_handler   ; void (void) — wp-admin/import-rss.php
extern wp_admin_import_lj_handler    ; void (void) — wp-admin/import-livejournal.php
extern wp_admin_import_blog_handler  ; void (void) — wp-admin/import-blogger.php
extern wp_admin_import_b2_handler    ; void (void) — wp-admin/import-b2.php
extern wp_admin_import_gm_handler    ; void (void) — wp-admin/import-greymatter.php
extern wp_admin_import_txp_handler   ; void (void) — wp-admin/import-textpattern.php
%endif

%endif ; WP_ADMIN_INTERNAL_INC
