; ============================================================================
; src/wp-admin/a7_internal.inc — Intra-Module Declarations for Agent A7
; Install & Upgrade Scripts (WP 1.5.2 patched)
; ============================================================================
%ifndef A7_INTERNAL_INC
%define A7_INTERNAL_INC

; --- upgrade-schema.asm ---
%ifndef WP_IMPL_A7_SCHEMA
extern get_wp_queries                  ; Str* (void) — builds $wp_queries DDL for all 9 tables
extern populate_options                ; void (void)
%endif

; --- install-helper.asm (canonical definitions; do NOT duplicate in upgrade-functions.asm) ---
%ifndef WP_IMPL_A7_INSTALL_HELPER
extern maybe_create_table              ; int64_t (Str* table_name, Str* create_ddl)
extern maybe_add_column                ; int64_t (Str* table_name, Str* column_name, Str* create_ddl)
extern maybe_drop_column               ; int64_t (Str* table_name, Str* column_name, Str* drop_ddl)
extern check_column                    ; int64_t (Str* table_name, Str* col_name, Str* col_type, Str* is_null, Str* key, Str* default_val, Str* extra)
%endif

; --- upgrade-functions.asm ---
%ifndef WP_IMPL_A7_UPGRADE_FUNCTIONS
extern dbDelta                         ; PhpArray* (Str* queries, int64_t execute)
extern make_db_current                 ; void (void)
extern make_db_current_silent          ; void (void)
extern upgrade_all                     ; void (void)
extern upgrade_100                     ; void (void)
extern upgrade_101                     ; void (void)
extern upgrade_110                     ; void (void)
extern upgrade_130                     ; void (void)
extern drop_index                      ; int64_t (Str* table, Str* index)
extern add_clean_index                 ; int64_t (Str* table, Str* index)
extern get_alloptions_110              ; PhpArray* (void)
extern __get_option                    ; ZVal* (Str* setting)
extern deslash                         ; Str* (Str* content)
extern make_site_theme_from_oldschool  ; int64_t (Str* theme_name, Str* template)
extern make_site_theme_from_default    ; int64_t (Str* theme_name, Str* template)
extern make_site_theme                 ; Str* (void)
extern wp_install                      ; Str* (Str* weblog_title, Str* admin_email, Str* guessurl)
extern wp_upgrade                      ; void (void)
%endif

; --- install.asm ---
%ifndef WP_IMPL_A7_INSTALL
extern wp_install_handler              ; void (void)
%endif

; --- upgrade.asm ---
%ifndef WP_IMPL_A7_UPGRADE
extern wp_upgrade_handler              ; void (void)
%endif

; --- setup-config.asm ---
%ifndef WP_IMPL_A7_SETUP_CONFIG
extern wp_setup_config_handler            ; void (void)
extern wp_setup_config_validate_prefix    ; int64_t (Str* prefix)
extern wp_setup_config_escape_php_single  ; Str* (Str* val)
extern wp_setup_config_rewrite_lines      ; Str* (Str* sample, Str* dbname, Str* uname, Str* passwrd, Str* dbhost, Str* prefix)
%endif

%endif ; A7_INTERNAL_INC
