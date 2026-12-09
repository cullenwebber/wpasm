; ============================================================================
; src/wp-admin/upgrade-functions.asm — Port of wp-admin/upgrade-functions.php (WP 1.5.2)
; Note: maybe_create_table and maybe_add_column are canonically defined in
; src/wp-admin/install-helper.asm to avoid duplicate symbols.
; System V AMD64 ABI | NASM 64-bit | Zero libc
; ============================================================================
bits 64
default rel

%define WP_IMPL_INSTALL_A7
%define WP_IMPL_A7_UPGRADE_FUNCTIONS
%include "wp_api.inc"
%include "a7_internal.inc"

section .rodata

; Fallback table names
s_uf_pfx_def:       db "wp_", 0
s_uf_t_posts:       db "posts", 0
s_uf_t_cats:        db "categories", 0
s_uf_t_opts:        db "options", 0
s_uf_t_p2c:         db "post2cat", 0
s_uf_t_comments:    db "comments", 0
s_uf_t_links:       db "links", 0
s_uf_t_linkcats:    db "linkcategories", 0
s_uf_t_users:       db "users", 0

; Column names
s_c_ID:                 db "ID", 0
s_c_post_title:         db "post_title", 0
s_c_post_name:          db "post_name", 0
s_c_post_category:      db "post_category", 0
s_c_post_content:       db "post_content", 0
s_c_post_excerpt:       db "post_excerpt", 0
s_c_guid:               db "guid", 0
s_c_post_id:            db "post_id", 0
s_c_cat_ID:             db "cat_ID", 0
s_c_cat_name:           db "cat_name", 0
s_c_category_nicename:  db "category_nicename", 0
s_c_user_nickname:      db "user_nickname", 0
s_c_user_nicename:      db "user_nicename", 0
s_c_user_pass:          db "user_pass", 0
s_c_comment_ID:         db "comment_ID", 0
s_c_comment_author:     db "comment_author", 0
s_c_comment_content:    db "comment_content", 0
s_c_link_id:            db "link_id", 0
s_c_link_name:          db "link_name", 0
s_c_link_description:   db "link_description", 0
s_c_option_name:        db "option_name", 0
s_c_option_value:       db "option_value", 0
s_c_dupes:              db "dupes", 0
s_c_time_difference:    db "time_difference", 0
s_c_Field:              db "Field", 0
s_c_Type:               db "Type", 0
s_c_Default:            db "Default", 0
s_c_Key_name:           db "Key_name", 0
s_c_Column_name:        db "Column_name", 0
s_c_Sub_part:           db "Sub_part", 0
s_c_Non_unique:         db "Non_unique", 0
s_c_columns:            db "columns", 0
s_c_unique:             db "unique", 0
s_c_fieldname:          db "fieldname", 0
s_c_subpart:            db "subpart", 0

; Index names for upgrade_101
s_idx_post_name:        db "post_name", 0
s_idx_post_status:      db "post_status", 0
s_idx_cat_nicename:     db "category_nicename", 0
s_idx_comm_approved:    db "comment_approved", 0
s_idx_comm_post_id:     db "comment_post_ID", 0
s_idx_link_cat:         db "link_category", 0
s_idx_link_vis:         db "link_visible", 0

; SQL strings for upgrade_100
s_u100_sel_posts:       db "SELECT ID, post_title, post_name FROM ", 0
s_u100_where_pname:     db " WHERE post_name = ''", 0
s_u100_upd_pname1:      db "UPDATE ", 0
s_u100_upd_pname2:      db " SET post_name = '", 0
s_u100_where_id1:       db "' WHERE ID = '", 0
s_u100_qend:            db "'", 0
s_u100_sel_cats:        db "SELECT cat_ID, cat_name, category_nicename FROM ", 0
s_u100_upd_cat2:        db " SET category_nicename = '", 0
s_u100_where_catid:     db "' WHERE cat_ID = '", 0
s_u100_upd_links_img:
    db " SET option_value = REPLACE(option_value, 'wp-links/links-images/', 'wp-images/links/')", 10
    db 9, "WHERE option_name LIKE 'links_rating_image%'", 10
    db 9, "AND option_value LIKE 'wp-links/links-images/%'", 0
s_u100_sel_p2c_dist:    db "SELECT DISTINCT post_id FROM ", 0
s_u100_and_notin1:      db " AND ID NOT IN (", 0
s_u100_and_notin2:      db ")", 0
s_u100_sel_allposts1:   db "SELECT ID, post_category FROM ", 0
s_u100_sel_allposts2:   db " WHERE post_category != '0' ", 0
s_u100_chk_p2c1:        db "SELECT * FROM ", 0
s_u100_chk_p2c2:        db " WHERE post_id = ", 0
s_u100_chk_p2c3:        db " AND category_id = ", 0
s_u100_ins_p2c1:        db 10, 9, 9, 9, 9, 9, "INSERT INTO ", 0
s_u100_ins_p2c2:        db 10, 9, 9, 9, 9, 9, "(post_id, category_id)", 10, 9, 9, 9, 9, 9, "VALUES", 10, 9, 9, 9, 9, 9, "('", 0
s_u100_ins_p2c3:        db "', '", 0
s_u100_ins_p2c4:        db "')", 10, 9, 9, 9, 9, 9, 0

; SQL & regex strings for upgrade_110
s_u110_sel_users1:      db "SELECT ID, user_nickname, user_nicename FROM ", 0
s_u110_upd_unice:       db " SET user_nicename = '", 0
s_u110_sel_users2:      db "SELECT ID, user_pass from ", 0
s_u110_re_md5:          db "/^[A-Fa-f0-9]{32}$/", 0
s_u110_upd_pass:        db " SET user_pass = MD5('", 0
s_u110_upd_pass_w:      db "') WHERE ID = '", 0
s_u110_gmt_offset:      db "gmt_offset", 0
s_u110_yes:             db "yes", 0
s_u110_sel_maxgmt:      db "SELECT MAX(post_date_gmt) FROM ", 0
s_u110_zero_date:       db "0000-00-00 00:00:00", 0
s_u110_da_p1:           db " SET post_date_gmt = DATE_ADD(post_date, INTERVAL '", 0
s_u110_da_mid:          db ":", 0
s_u110_da_end:          db "' HOUR_MINUTE)", 0
s_u110_da_p2:           db " SET post_modified = post_date", 0
s_u110_da_p3:           db " SET post_modified_gmt = DATE_ADD(post_modified, INTERVAL '", 0
s_u110_da_p3_end:       db "' HOUR_MINUTE) WHERE post_modified != '0000-00-00 00:00:00'", 0
s_u110_da_c1:           db " SET comment_date_gmt = DATE_ADD(comment_date, INTERVAL '", 0
s_u110_da_u1:           db " SET user_registered = DATE_ADD(user_registered, INTERVAL '", 0

; SQL strings for upgrade_130
s_u130_sel_posts:       db "SELECT ID, post_title, post_content, post_excerpt, guid, post_date, post_name, post_status, post_author FROM ", 0
s_u130_upd_p1:          db " SET post_title = '", 0
s_u130_upd_p2:          db "', post_content = '", 0
s_u130_upd_p3:          db "', post_excerpt = '", 0
s_u130_upd_p4:          db "', guid = '", 0
s_u130_sel_comm:        db "SELECT comment_ID, comment_author, comment_content FROM ", 0
s_u130_upd_c1:          db " SET comment_content = '", 0
s_u130_upd_c2:          db "', comment_author = '", 0
s_u130_upd_c3:          db "' WHERE comment_ID = '", 0
s_u130_sel_links:       db "SELECT link_id, link_name, link_description FROM ", 0
s_u130_upd_l1:          db " SET link_name = '", 0
s_u130_upd_l2:          db "', link_description = '", 0
s_u130_upd_l3:          db "' WHERE link_id = '", 0
s_u130_sel_wts1:        db "SELECT option_value FROM ", 0
s_u130_sel_wts2:        db " WHERE option_name = 'what_to_show'", 0
s_u130_paged:           db "paged", 0
s_u130_upd_wts:         db " SET option_value = 'posts' WHERE option_name = 'what_to_show'", 0
s_u130_active_plugins:  db "active_plugins", 0
s_u130_drop_if:         db "DROP TABLE IF EXISTS ", 0
s_u130_obs1:            db "optionvalues", 0
s_u130_obs2:            db "optiontypes", 0
s_u130_obs3:            db "optiongroups", 0
s_u130_obs4:            db "optiongroup_options", 0
s_u130_upd_tb:          db " SET comment_type='trackback', comment_content = REPLACE(comment_content, '<trackback />', '') WHERE comment_content LIKE '<trackback />%'", 0
s_u130_upd_pb:          db " SET comment_type='pingback', comment_content = REPLACE(comment_content, '<pingback />', '') WHERE comment_content LIKE '<pingback />%'", 0
s_u130_sel_dupes1:      db "SELECT option_name, COUNT(option_name) AS dupes FROM `", 0
s_u130_sel_dupes2:      db "` GROUP BY option_name", 0
s_u130_sel_did1:        db "SELECT option_id FROM ", 0
s_u130_sel_did2:        db " WHERE option_name = '", 0
s_u130_sel_did3:        db "' LIMIT ", 0
s_u130_del_did1:        db "DELETE FROM ", 0
s_u130_del_did2:        db " WHERE option_id IN (", 0
s_u130_del_did3:        db ")", 0

; drop_index & add_clean_index
s_di_alter1:            db "ALTER TABLE `", 0
s_di_drop_idx:          db "` DROP INDEX `", 0
s_di_bt:                db "`", 0
s_di_add_idx:           db "` ADD INDEX ( `", 0
s_di_add_end:           db "` )", 0

; get_alloptions_110 & __get_option
s_ga110_sel:            db "SELECT option_name, option_value FROM ", 0
s_ga110_siteurl:        db "siteurl", 0
s_ga110_home:           db "home", 0
s_ga110_catbase:        db "category_base", 0
s_ga110_re_slash:       db "|/+$|", 0
s_go_where:             db " WHERE option_name = '", 0

; deslash regexes & replacements
s_re_deslash_sq:        db "/\\+'/", 0
s_re_deslash_dq:        db '/\\+"/', 0
s_re_deslash_bs:        db "/\\+/", 0
s_sq:                   db "'", 0
s_dq:                   db '"', 0
s_bs_esc:               db "\\", 0

; dbDelta strings & regexes
s_semi:                 db ";", 0
s_nl:                   db 10, 0
s_comma:                db ",", 0
s_dot:                  db ".", 0
s_trim_fld_mask:        db ", ", 10, 0
s_re_create_tbl:        db "|CREATE TABLE ([^ ]*)|", 0
s_re_create_db:         db "|CREATE DATABASE ([^ ]*)|", 0
s_re_insert_into:       db "|INSERT INTO ([^ ]*)|", 0
s_re_update:            db "|UPDATE ([^ ]*)|", 0
s_re_parens:            db "|\((.*)\)|ms", 0
s_re_firstword:         db "|^([^ ]*)|", 0
s_re_default_val:       db "| DEFAULT '(.*)'|i", 0
s_re_ftype_suf:         db " ([^ ]*( unsigned)?)|i", 0
s_created_tbl:          db "Created table ", 0
s_show_tables_semi:     db "SHOW TABLES;", 0
s_describe_pfx:         db "DESCRIBE ", 0
s_show_idx_pfx:         db "SHOW INDEX FROM ", 0
s_kw_primary:           db "primary", 0
s_kw_index:             db "index", 0
s_kw_fulltext:          db "fulltext", 0
s_kw_unique:            db "unique", 0
s_kw_key:               db "key", 0
s_alt_tbl:              db "ALTER TABLE ", 0
s_alt_change_col:       db " CHANGE COLUMN ", 0
s_alt_alter_col:        db " ALTER COLUMN ", 0
s_alt_set_def1:         db " SET DEFAULT '", 0
s_alt_add_col:          db " ADD COLUMN ", 0
s_alt_add:              db " ADD ", 0
s_msg_chg_type1:        db "Changed type of ", 0
s_msg_from:             db " from ", 0
s_msg_to:               db " to ", 0
s_msg_chg_def1:         db "Changed default value of ", 0
s_msg_added_col:        db "Added column ", 0
s_msg_added_idx:        db "Added index ", 0
s_idx_PRIMARY:          db "PRIMARY", 0
s_idx_PRIMARY_sp:       db "PRIMARY ", 0
s_idx_UNIQUE_sp:        db "UNIQUE ", 0
s_idx_KEY_sp:           db "KEY ", 0
s_idx_lp:               db " (", 0
s_idx_rp:               db ")", 0
s_str_0:                db "0", 0

; make_db_current
s_ol_open:              db "<ol>", 10, 0
s_li_open:              db "<li>", 0
s_li_close:             db "</li>", 10, 0
s_ol_close:             db "</ol>", 10, 0

; make_site_theme / oldschool / default
s_themes_rel:           db "wp-content/themes/", 0
s_themes_dir:           db "wp-content/themes", 0
s_default_theme_rel:    db "wp-content/themes/default", 0
s_default_idx_rel:      db "wp-content/themes/default/index.php", 0
s_wp_layout_css:        db "wp-layout.css", 0
s_index_php:            db "index.php", 0
s_style_css:            db "style.css", 0
s_wp_comments_php:      db "wp-comments.php", 0
s_comments_php:         db "comments.php", 0
s_wp_comm_pop_php:      db "wp-comments-popup.php", 0
s_comm_pop_php:         db "comments-popup.php", 0
s_wp_use_themes:        db "WP_USE_THEMES", 0
s_re_req_wbh:           db "/require.*wp-blog-header/", 0
s_cpp_comment:          db "//", 0
s_old_css_ref:          db "<?php echo __get_option('siteurl'); ?>/wp-layout.css", 0
s_new_css_ref:          db "<?php bloginfo('stylesheet_url'); ?>", 0
s_old_comm_ref:         db "<?php include(ABSPATH . 'wp-comments.php'); ?>", 0
s_new_comm_ref:         db "<?php comments_template(); ?>", 0
s_th_hdr1:              db "/*", 10, "Theme Name: ", 0
s_th_hdr2:              db 10, "Theme URI: ", 0
s_th_hdr3:              db 10, "Description: A theme automatically created by the upgrade.", 10, "Version: 1.0", 10, "Author: Moi", 10, "*/", 10, 0
s_th_key_name:          db "Theme Name:", 0
s_th_key_uri:           db "Theme URI:", 0
s_th_key_desc:          db "Description:", 0
s_th_key_ver:           db "Version:", 0
s_th_key_auth:          db "Author:", 0
s_th_val_name:          db "Theme Name: ", 0
s_th_val_uri:           db "Theme URI: ", 0
s_th_val_desc:          db "Description: Your theme", 0
s_th_val_ver:           db "Version: 1", 0
s_th_val_auth:          db "Author: You", 0
s_images_sub:           db "/images", 0
s_blogname_opt:         db "blogname", 0
s_template_opt:         db "template", 0
s_stylesheet_opt:       db "stylesheet", 0
s_default_str:          db "default", 0

; Local save_mod_rewrite_rules / get_home_path / insert_with_markers strings
s_htaccess:             db ".htaccess", 0
s_wp_marker:            db "WPASM", 0
s_begin_pfx:            db "# BEGIN ", 0
s_end_pfx:              db "# END ", 0
s_path_key:             db "path", 0
s_srv_php_self:         db "PHP_SELF", 0
s_srv_script_fn:        db "SCRIPT_FILENAME", 0
s_srv_server_name:      db "SERVER_NAME", 0

; wp_install strings (exact from wp-admin/install.php:142-191)
s_inst_upd_opt1:        db "UPDATE ", 0
s_inst_upd_opt2:        db " SET option_value = '", 0
s_inst_upd_blogname:    db "' WHERE option_name = 'blogname'", 0
s_inst_upd_adminemail:  db "' WHERE option_name = 'admin_email'", 0
s_inst_blogroll:        db "Blogroll", 0
s_inst_ins_lc1:         db "INSERT INTO ", 0
s_inst_ins_lc2:         db " (cat_id, cat_name) VALUES (1, '", 0
s_inst_ins_lc3:         db "')", 0
s_inst_ins_link_pfx:    db " (link_url, link_name, link_category, link_rss) VALUES ", 0
s_inst_lnk1:            db "('http://blog.carthik.net/index.php', 'Carthik', 1, 'http://blog.carthik.net/feed/');", 0
s_inst_lnk2:            db "('http://blogs.linux.ie/xeer/', 'Donncha', 1, 'http://blogs.linux.ie/xeer/feed/');", 0
s_inst_lnk3:            db "('http://zengun.org/weblog/', 'Michel', 1, 'http://zengun.org/weblog/feed/');", 0
s_inst_lnk4:            db "('http://boren.nu/', 'Ryan', 1, 'http://boren.nu/feed/');", 0
s_inst_lnk5:            db "('http://photomatt.net/', 'Matt', 1, 'http://xml.photomatt.net/feed/');", 0
s_inst_lnk6:            db "('http://zed1.com/journalized/', 'Mike', 1, 'http://zed1.com/journalized/feed/');", 0
s_inst_lnk7:            db "('http://www.alexking.org/', 'Alex', 1, 'http://www.alexking.org/blog/wp-rss2.php');", 0
s_inst_lnk8:            db "('http://dougal.gunters.org/', 'Dougal', 1, 'http://dougal.gunters.org/feed/');", 0
align 8
inst_links_tbl:
    dq s_inst_lnk1, s_inst_lnk2, s_inst_lnk3, s_inst_lnk4
    dq s_inst_lnk5, s_inst_lnk6, s_inst_lnk7, s_inst_lnk8, 0

s_inst_uncat:           db "Uncategorized", 0
s_inst_ins_cat2:        db " (cat_ID, cat_name, category_nicename) VALUES ('0', '", 0
s_inst_mid_q:           db "', '", 0
s_inst_dt_fmt:          db "Y-m-d H:i:s", 0
s_inst_post_content:    db "Welcome to WPASM. This is your first post. Edit or delete it, then start blogging!", 0
s_inst_post_title:      db "Hello world!", 0
s_inst_post_slug:       db "hello-world", 0
s_inst_ins_post2:       db " (post_author, post_date, post_date_gmt, post_content, post_title, post_category, post_name, post_modified, post_modified_gmt) VALUES ('1', '", 0
s_inst_post_cat0:       db "', '0', '", 0
s_inst_ins_p2c2:        db " (`rel_id`, `post_id`, `category_id`) VALUES (1, 1, 1)", 0
s_inst_mr_wp:           db "Mr WPASM", 0
s_inst_comm_body:       db "Hi, this is a comment.<br />To delete a comment, just log in, and view the posts' comments, there you will have the option to edit or delete them.", 0
s_inst_ins_comm2:       db " (comment_post_ID, comment_author, comment_author_email, comment_author_url, comment_author_IP, comment_date, comment_date_gmt, comment_content) VALUES ('1', '", 0
s_inst_comm_mid:        db "', '', 'http://wordpress.org', '127.0.0.1', '", 0
s_inst_admin_nick:      db "Administrator", 0
s_inst_ins_usr2:        db " (ID, user_login, user_pass, user_nickname, user_email, user_level, user_idmode, user_registered) VALUES ( '1', 'admin', MD5('", 0
s_inst_ins_usr3:        db "'), '", 0
s_inst_ins_usr4:        db "', '10', 'nickname', NOW() )", 0
s_inst_mail_from1:      db "From: ", 0
s_inst_mail_from2:      db " <wordpress@", 0
s_inst_mail_from3:      db ">", 0
s_inst_mail_subj:       db "New WPASM Blog", 0
s_inst_mail_body:
    db "Your new WPASM blog has been successfully set up at:", 10, 10
    db "%1$s", 10, 10
    db "You can log in to the administrator account with the following information:", 10, 10
    db "Username: admin", 10
    db "Password: %2$s", 10, 10
    db "We hope you enjoy your new weblog. Thanks!", 10, 10
    db "--The WPASM Team", 10
    db "http://wordpress.org/", 10, 0

section .text

; ============================================================================
; Internal Helpers
; ============================================================================

; _uf_table(int64_t wpdb_off, const char *suffix) -> Str*
_uf_table:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    lea rax, [g_wpdb]
    mov rax, [rax + rbx]
    test rax, rax
    jnz .done
    mov r13, [g_table_prefix]
    test r13, r13
    jnz .have_pfx
    lea rdi, [s_uf_pfx_def]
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

; _uf_row_get_str(PhpArray *row, const char *col_cstr) -> Str* (never NULL)
_uf_row_get_str:
    sub rsp, 8
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    ret
.empty:
    call str_empty
    add rsp, 8
    ret

; _uf_extract_row(PhpArrayEntry *entry) -> PhpArray* or NULL
_uf_extract_row:
    test rdi, rdi
    jz .null
    mov rax, [rdi + ENTRY_VAL]
    test rax, rax
    jz .null
    mov rcx, [rax + ZVAL_TYPE]
    cmp rcx, Z_ARRAY
    je .ok
    cmp rcx, Z_OBJ
    je .ok
.null:
    xor eax, eax
    ret
.ok:
    mov rax, [rax + ZVAL_VAL]
    ret

; _uf_regex_group1(const char *pat_cstr, Str *subject) -> Str* or NULL (if no match)
_uf_regex_group1:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; pat_cstr
    mov r12, rsi                ; subject

    call arr_new
    mov r13, rax                ; matches

    mov rdi, rbx
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call regex_match_pat
    test eax, eax
    jz .no_match

    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .empty_match
    mov rdi, rax
    call zval_to_str
    pop r13
    pop r12
    pop rbx
    ret
.empty_match:
    call str_empty
    pop r13
    pop r12
    pop rbx
    ret
.no_match:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

; _uf_copy_file(Str *src_path, Str *dst_path) -> 1 on ok, 0 on failure
_uf_copy_file:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi

    mov rdi, [rbx + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .fail

    mov rdi, [r12 + STR_PTR]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_file_all
    test rax, rax
    js .fail

    mov eax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; _uf_is_dir(Str *path) -> 1 if directory, 0 otherwise
_uf_is_dir:
    sub rsp, STAT_SIZE + 8
    mov rdi, [rdi + STR_PTR]
    mov rsi, rsp
    call sys_stat
    test rax, rax
    js .no
    mov eax, [rsp + STAT_ST_MODE]
    and eax, S_IFMT
    cmp eax, S_IFDIR
    sete al
    movzx eax, al
    add rsp, STAT_SIZE + 8
    ret
.no:
    xor eax, eax
    add rsp, STAT_SIZE + 8
    ret

; _uf_file_exists(Str *path) -> 1 or 0
_uf_file_exists:
    sub rsp, 8
    mov rdi, [rdi + STR_PTR]
    mov esi, F_OK
    call sys_access
    test rax, rax
    sets al
    xor al, 1
    movzx eax, al
    add rsp, 8
    ret

; _uf_is_writable(Str *path) -> 1 or 0
_uf_is_writable:
    sub rsp, 8
    mov rdi, [rdi + STR_PTR]
    mov esi, W_OK
    call sys_access
    test rax, rax
    sets al
    xor al, 1
    movzx eax, al
    add rsp, 8
    ret

; _uf_path_join(Str *dir, const char *name_cstr) -> Str* ("dir/name")
_uf_path_join:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov sil, '/'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; _a7_get_home_path() -> Str* (local equivalent of admin-functions.php:902)
_a7_get_home_path:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    lea rdi, [s_ga110_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rbx, rax                ; $home
    test rbx, rbx
    jz .use_abs
    cmp qword [rbx + STR_LEN], 0
    je .use_abs

    lea rdi, [s_ga110_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .use_abs

    ; parse_url($home)['path']
    mov rdi, rbx
    call parse_url
    mov rdi, rax
    lea rsi, [s_path_key]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov r12, rax                ; $home_path

    ; $root = str_replace($_SERVER['PHP_SELF'], '', $_SERVER['SCRIPT_FILENAME'])
    mov rdi, [g_SERVER]
    lea rsi, [s_srv_php_self]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov r13, rax                ; PHP_SELF

    mov rdi, [g_SERVER]
    lea rsi, [s_srv_script_fn]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov r14, rax                ; SCRIPT_FILENAME

    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, r14
    call str_replace            ; $root

    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call trailingslashit
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.use_abs:
    mov rax, [g_abspath]
    test rax, rax
    jnz .ret_abs
    call str_empty
.ret_abs:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _a7_insert_with_markers(Str *filename, Str *marker, PhpArray *insertion) -> int64_t
; Local equivalent of admin-functions.php:499
_a7_insert_with_markers:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 56
    ; [rbp-48] = filename, [rbp-56] = marker, [rbp-64] = insertion
    ; [rbp-72] = begin_str, [rbp-80] = end_str, [rbp-88] = foundit, [rbp-96] = tmp_str
    ; [rsp] = out StrBuf
    mov [rbp - 48], rdi
    mov [rbp - 56], rsi
    mov [rbp - 64], rdx

    ; Check !file_exists || is_writable
    mov rdi, [rbp - 48]
    call _uf_file_exists
    test eax, eax
    jz .can_write
    mov rdi, [rbp - 48]
    call _uf_is_writable
    test eax, eax
    jz .ret_false
.can_write:
    ; Build "# BEGIN <marker>" and "# END <marker>"
    lea rdi, [s_begin_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 56]
    call str_concat
    mov [rbp - 72], rax

    lea rdi, [s_end_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rbp - 56]
    call str_concat
    mov [rbp - 80], rax

    mov rdi, rsp
    mov rsi, 1024
    call buf_init

    mov qword [rbp - 88], 0     ; foundit = 0

    ; Read existing file if it exists
    mov rdi, [rbp - 48]
    call _uf_file_exists
    test eax, eax
    jz .after_existing

    mov rdi, [rbp - 48]
    mov rdi, [rdi + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .after_existing
    cmp qword [rax + STR_LEN], 0
    je .after_existing

    mov rbx, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r12, rax                ; markerdata array
    mov r13d, 1                 ; state = true
    xor r14d, r14d              ; has_newline = 0

    mov rdi, r12
    call arr_iter_reset
.mloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .after_existing
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; markerline

    ; if strstr(markerline, "# BEGIN ...") -> state = false
    mov rdi, r15
    mov rsi, [rbp - 72]
    call str_strstr
    test rax, rax
    jz .no_begin
    xor r13d, r13d
.no_begin:
    test r13d, r13d
    jz .skip_emit_orig
    test r14d, r14d
    jz .no_nl1
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
.no_nl1:
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
.skip_emit_orig:
    ; if strstr(markerline, "# END ...") -> emit block, state = true, foundit = true
    mov rdi, r15
    mov rsi, [rbp - 80]
    call str_strstr
    test rax, rax
    jz .next_mline

    test r14d, r14d
    jz .no_nl2
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
.no_nl2:
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str

    mov rbx, [rbp - 64]         ; insertion array
    test rbx, rbx
    jz .end_ins1
    mov rdi, rbx
    call arr_iter_reset
.ins1_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .end_ins1
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov [rbp - 96], rax
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    jmp .ins1_loop
.end_ins1:
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    mov r13d, 1
    mov qword [rbp - 88], 1
.next_mline:
    mov r14d, 1
    jmp .mloop

.after_existing:
    cmp qword [rbp - 88], 0
    jne .write_out

    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte

    mov rbx, [rbp - 64]
    test rbx, rbx
    jz .end_ins2
    mov rdi, rbx
    call arr_iter_reset
.ins2_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .end_ins2
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
    jmp .ins2_loop
.end_ins2:
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str

.write_out:
    mov rdi, rsp
    call buf_to_str
    mov rbx, [rbp - 48]
    mov rdi, [rbx + STR_PTR]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_file_all
    test rax, rax
    js .ret_false
    mov eax, 1
    jmp .epilogue
.ret_false:
    xor eax, eax
.epilogue:
    add rsp, BUF_SIZE + 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; _a7_save_mod_rewrite_rules() -> void (local equivalent of admin-functions.php:560)
_a7_save_mod_rewrite_rules:
    push rbx
    push r12
    push r13
    call _a7_get_home_path
    mov rbx, rax                ; $home_path

    call wp_rewrite_using_mod_rewrite_permalinks
    test rax, rax
    jz .done

    ; $ht = $home_path . '.htaccess'
    lea rdi, [s_htaccess]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov r12, rax

    ; ((!file_exists($ht) && is_writable($home_path)) || is_writable($ht))
    mov rdi, r12
    call _uf_file_exists
    test eax, eax
    jnz .chk_ht_w
    mov rdi, rbx
    call _uf_is_writable
    test eax, eax
    jnz .chk_apache
    jmp .done
.chk_ht_w:
    mov rdi, r12
    call _uf_is_writable
    test eax, eax
    jz .done

.chk_apache:
    cmp qword [g_is_apache], 0
    je .done

    call wp_rewrite_mod_rewrite_rules
    mov r13, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov r13, rax

    lea rdi, [s_wp_marker]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, r13
    call _a7_insert_with_markers
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; upgrade_all() -> void
; source: wp-admin/upgrade-functions.php:6
; ============================================================================
global upgrade_all
upgrade_all:
    sub rsp, 8
    call populate_options
    call upgrade_100
    call upgrade_101
    call upgrade_110
    call upgrade_130
    call _a7_save_mod_rewrite_rules
    add rsp, 8
    ret

; ============================================================================
; upgrade_100() -> void
; source: wp-admin/upgrade-functions.php:15
; ============================================================================
global upgrade_100
upgrade_100:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 56
    ; [rbp-48] = $wpdb->posts, [rbp-56] = $wpdb->categories, [rbp-64] = $wpdb->options
    ; [rbp-72] = $wpdb->post2cat, [rbp-80] = $catwhere
    ; [rsp] = StrBuf

    mov rdi, WPDB_POSTS
    lea rsi, [s_uf_t_posts]
    call _uf_table
    mov [rbp - 48], rax

    mov rdi, WPDB_CATEGORIES
    lea rsi, [s_uf_t_cats]
    call _uf_table
    mov [rbp - 56], rax

    mov rdi, WPDB_OPTIONS
    lea rsi, [s_uf_t_opts]
    call _uf_table
    mov [rbp - 64], rax

    mov rdi, WPDB_POST2CAT
    lea rsi, [s_uf_t_p2c]
    call _uf_table
    mov [rbp - 72], rax

    ; 1. Fill missing post_name
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_sel_posts]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_where_pname]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u100_cats

    mov rdi, rbx
    call arr_iter_reset
.u100_p_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u100_cats
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u100_p_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_post_name]
    call _uf_row_get_str
    cmp qword [rax + STR_LEN], 0
    jne .u100_p_loop

    mov rdi, r12
    lea rsi, [s_c_post_title]
    call _uf_row_get_str
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax                ; $newtitle

    mov rdi, r12
    lea rsi, [s_c_ID]
    call _uf_row_get_str
    mov r14, rax                ; $post->ID

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_where_id1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u100_p_loop

.u100_cats:
    ; 2. Fill missing category_nicename
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_sel_cats]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u100_links_img

    mov rdi, rbx
    call arr_iter_reset
.u100_c_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u100_links_img
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u100_c_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_category_nicename]
    call _uf_row_get_str
    cmp qword [rax + STR_LEN], 0
    jne .u100_c_loop

    mov rdi, r12
    lea rsi, [s_c_cat_name]
    call _uf_row_get_str
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax

    mov rdi, r12
    lea rsi, [s_c_cat_ID]
    call _uf_row_get_str
    mov r14, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_upd_cat2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_where_catid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u100_c_loop

.u100_links_img:
    ; 3. Replace links_rating_image path
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 64]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_upd_links_img]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; 4. Populate post2cat from post_category
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_sel_p2c_dist]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax

    call str_empty
    mov [rbp - 80], rax         ; $catwhere = ''

    test rbx, rbx
    jz .u100_allposts
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .u100_allposts

    call arr_new
    mov r12, rax                ; $done_posts
    mov rdi, rbx
    call arr_iter_reset
.u100_done_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u100_done_join
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u100_done_loop
    mov rdi, rax
    lea rsi, [s_c_post_id]
    call _uf_row_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    jmp .u100_done_loop
.u100_done_join:
    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_implode
    mov r13, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_and_notin1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_and_notin2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov [rbp - 80], rax

.u100_allposts:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_sel_allposts1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_sel_allposts2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u100_done

    mov rdi, rbx
    call arr_iter_reset
.u100_ap_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u100_done
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u100_ap_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_ID]
    call _uf_row_get_str
    mov r13, rax                ; post->ID

    mov rdi, r12
    lea rsi, [s_c_post_category]
    call _uf_row_get_str
    mov r14, rax                ; post->post_category

    ; Check existing row in post2cat
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_chk_p2c1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_chk_p2c2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_chk_p2c3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jnz .u100_ap_loop

    mov rdi, r14
    mov esi, 10
    call str_intval
    test rax, rax
    jz .u100_ap_loop

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_ins_p2c1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_ins_p2c2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_ins_p2c3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_ins_p2c4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u100_ap_loop

.u100_done:
    add rsp, BUF_SIZE + 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; upgrade_101() -> void
; source: wp-admin/upgrade-functions.php:69
; ============================================================================
global upgrade_101
upgrade_101:
    push rbx
    push r12
    sub rsp, 8

    ; posts: post_name, post_status
    mov rdi, WPDB_POSTS
    lea rsi, [s_uf_t_posts]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_idx_post_name]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index
    lea rdi, [s_idx_post_status]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index

    ; categories: category_nicename
    mov rdi, WPDB_CATEGORIES
    lea rsi, [s_uf_t_cats]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_idx_cat_nicename]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index

    ; comments: comment_approved, comment_post_ID
    mov rdi, WPDB_COMMENTS
    lea rsi, [s_uf_t_comments]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_idx_comm_approved]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index
    lea rdi, [s_idx_comm_post_id]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index

    ; links: link_category, link_visible
    mov rdi, WPDB_LINKS
    lea rsi, [s_uf_t_links]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_idx_link_cat]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index
    lea rdi, [s_idx_link_vis]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call add_clean_index

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; upgrade_110() -> void
; source: wp-admin/upgrade-functions.php:83
; ============================================================================
global upgrade_110
upgrade_110:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 56
    ; [rbp-48] = $wpdb->users, [rbp-56] = $wpdb->posts, [rbp-64] = $wpdb->comments
    ; [rbp-72] = add_hours (int64), [rbp-80] = add_minutes (int64)

    mov rdi, WPDB_USERS
    lea rsi, [s_uf_t_users]
    call _uf_table
    mov [rbp - 48], rax

    mov rdi, WPDB_POSTS
    lea rsi, [s_uf_t_posts]
    call _uf_table
    mov [rbp - 56], rax

    mov rdi, WPDB_COMMENTS
    lea rsi, [s_uf_t_comments]
    call _uf_table
    mov [rbp - 64], rax

    ; 1. Set user_nicename
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u110_sel_users1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u110_pass

    mov rdi, rbx
    call arr_iter_reset
.u110_un_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u110_pass
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u110_un_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_user_nicename]
    call _uf_row_get_str
    cmp qword [rax + STR_LEN], 0
    jne .u110_un_loop

    mov rdi, r12
    lea rsi, [s_c_user_nickname]
    call _uf_row_get_str
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax

    mov rdi, r12
    lea rsi, [s_c_ID]
    call _uf_row_get_str
    mov r14, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_upd_unice]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_where_id1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u110_un_loop

.u110_pass:
    ; 2. MD5-hash non-MD5 user passwords
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u110_sel_users2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u110_gmt

    lea rdi, [s_u110_re_md5]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r15, rax

    mov rdi, rbx
    call arr_iter_reset
.u110_pw_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u110_gmt
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u110_pw_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_user_pass]
    call _uf_row_get_str
    mov r13, rax

    mov rdi, r15
    mov rsi, r13
    xor edx, edx
    call regex_match
    test eax, eax
    jnz .u110_pw_loop

    mov rdi, r12
    lea rsi, [s_c_ID]
    call _uf_row_get_str
    mov r14, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_upd_pass]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_upd_pass_w]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u110_pw_loop

.u110_gmt:
    ; 3. GMT offset from time_difference (TZ=UTC => server_time == gmt_time)
    call get_alloptions_110
    xor r12d, r12d              ; time_difference = 0
    test rax, rax
    jz .u110_add_gmt
    mov rdi, rax
    lea rsi, [s_c_time_difference]
    call arr_get_cstr
    test rax, rax
    jz .u110_add_gmt
    mov rdi, rax
    call zval_to_int
    mov r12, rax                ; $gmt_offset = $time_difference
.u110_add_gmt:
    ; add_option('gmt_offset', $gmt_offset)
    mov rdi, r12
    call str_from_i64
    mov r13, rax
    lea rdi, [s_u110_gmt_offset]
    call str_from_cstr
    mov r14, rax
    call str_empty
    mov r15, rax
    lea rdi, [s_u110_yes]
    call str_from_cstr
    mov rcx, rax
    mov rdi, r14
    mov rsi, r13
    mov rdx, r15
    call add_option

    ; diff_gmt_weblogger = -$gmt_offset
    mov rax, r12
    neg rax
    mov [rbp - 72], rax         ; $add_hours
    mov qword [rbp - 80], 0     ; $add_minutes

    ; Check MAX(post_date_gmt) == '0000-00-00 00:00:00'
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u110_sel_maxgmt]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .u110_done
    mov rbx, rax
    lea rdi, [s_u110_zero_date]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .u110_done

    ; Not yet set: run the 5 GMT date updates
    ; (a) posts.post_date_gmt
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_da_p1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; (b) posts.post_modified = post_date
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_da_p2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; (c) posts.post_modified_gmt
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_da_p3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_p3_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; (d) comments.comment_date_gmt
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 64]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_da_c1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; (e) users.user_registered
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u110_da_u1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_u110_da_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.u110_done:
    add rsp, BUF_SIZE + 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; upgrade_130() -> void
; source: wp-admin/upgrade-functions.php:139
; ============================================================================
global upgrade_130
upgrade_130:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 88
    ; [rbp-48]=posts, [rbp-56]=comments, [rbp-64]=links, [rbp-72]=options
    ; [rbp-80]=tmp1, [rbp-88]=tmp2, [rbp-96]=tmp3, [rbp-104]=tmp4

    mov rdi, WPDB_POSTS
    lea rsi, [s_uf_t_posts]
    call _uf_table
    mov [rbp - 48], rax

    mov rdi, WPDB_COMMENTS
    lea rsi, [s_uf_t_comments]
    call _uf_table
    mov [rbp - 56], rax

    mov rdi, WPDB_LINKS
    lea rsi, [s_uf_t_links]
    call _uf_table
    mov [rbp - 64], rax

    mov rdi, WPDB_OPTIONS
    lea rsi, [s_uf_t_opts]
    call _uf_table
    mov [rbp - 72], rax

    ; 1. Remove extraneous backslashes on posts & fill empty guid
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_posts]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u130_comments

    mov rdi, rbx
    call arr_iter_reset
.u130_p_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u130_comments
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u130_p_loop
    mov r12, rax

    ; post_content = addslashes(deslash($post->post_content))
    mov rdi, r12
    lea rsi, [s_c_post_content]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov [rbp - 80], rax

    ; post_title
    mov rdi, r12
    lea rsi, [s_c_post_title]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov [rbp - 88], rax

    ; post_excerpt
    mov rdi, r12
    lea rsi, [s_c_post_excerpt]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov [rbp - 96], rax

    ; ID
    mov rdi, r12
    lea rsi, [s_c_ID]
    call _uf_row_get_str
    mov r14, rax

    ; guid
    mov rdi, r12
    lea rsi, [s_c_guid]
    call _uf_row_get_str
    cmp qword [rax + STR_LEN], 0
    jne .u130_have_guid
    mov rdi, r14
    mov esi, 10
    call str_intval
    mov rdi, rax
    call get_permalink
.u130_have_guid:
    mov [rbp - 104], rax

    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_p1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 88]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_p2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_p3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_p4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 104]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_where_id1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u130_p_loop

.u130_comments:
    ; 2. Deslash comments
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_comm]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u130_links

    mov rdi, rbx
    call arr_iter_reset
.u130_c_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u130_links
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u130_c_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_comment_content]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov r13, rax

    mov rdi, r12
    lea rsi, [s_c_comment_author]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov r14, rax

    mov rdi, r12
    lea rsi, [s_c_comment_ID]
    call _uf_row_get_str
    mov r15, rax

    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_c1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_c2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_c3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u130_c_loop

.u130_links:
    ; 3. Deslash links
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_links]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 64]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u130_wts

    mov rdi, rbx
    call arr_iter_reset
.u130_l_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u130_wts
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u130_l_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_link_name]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov r13, rax

    mov rdi, r12
    lea rsi, [s_c_link_description]
    call _uf_row_get_str
    mov rdi, rax
    call deslash
    mov rdi, rax
    call str_addslashes
    mov r14, rax

    mov rdi, r12
    lea rsi, [s_c_link_id]
    call _uf_row_get_str
    mov r15, rax

    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 64]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_l1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_l2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_l3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u130_l_loop

.u130_wts:
    ; 4. Convert what_to_show == 'paged' -> 'posts'
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_wts1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_sel_wts2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .u130_plugins
    mov rbx, rax
    lea rdi, [s_u130_paged]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .u130_plugins

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_wts]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.u130_plugins:
    ; 5. Convert active_plugins from newline string to array if !is_array
    lea rdi, [s_u130_active_plugins]
    call str_from_cstr
    mov rbx, rax
    mov rdi, rbx
    call __get_option
    test rax, rax
    jz .u130_conv_plugins
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .u130_drop_obs
.u130_conv_plugins:
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r12, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, rax
    call update_option

.u130_drop_obs:
    ; 6. Drop 4 obsolete tables
    mov r12, [g_table_prefix]
    test r12, r12
    jnz .u130_have_pfx
    lea rdi, [s_uf_pfx_def]
    call str_from_cstr
    mov r12, rax
.u130_have_pfx:
    ; optionvalues
    lea r13, [s_u130_obs1]
    call .u130_drop_one
    lea r13, [s_u130_obs2]
    call .u130_drop_one
    lea r13, [s_u130_obs3]
    call .u130_drop_one
    lea r13, [s_u130_obs4]
    call .u130_drop_one

    ; 7. Trackback / pingback comment_type migration
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_tb]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u100_upd_pname1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_upd_pb]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; 8. Remove duplicate option_name rows
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_dupes1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_sel_dupes2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u130_theme

    mov rdi, rbx
    call arr_iter_reset
.u130_dup_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u130_theme
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .u130_dup_loop
    mov r12, rax

    mov rdi, r12
    lea rsi, [s_c_dupes]
    call _uf_row_get_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    cmp rax, 1
    jle .u130_dup_loop
    dec rax
    mov r13, rax                ; $limit = dupes - 1

    mov rdi, r12
    lea rsi, [s_c_option_name]
    call _uf_row_get_str
    mov r14, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_did1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_sel_did2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_sel_did3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    test rax, rax
    jz .u130_dup_loop
    mov r15, rax

    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    call str_implode
    mov r15, rax
    cmp qword [r15 + STR_LEN], 0
    je .u130_dup_loop

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_del_did1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_del_did2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u130_del_did3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .u130_dup_loop

.u130_theme:
    call make_site_theme

    add rsp, BUF_SIZE + 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; Local subroutine inside upgrade_130 (r12 = prefix Str*, r13 = suffix cstr)
.u130_drop_one:
    sub rsp, 8
    mov rdi, rsp
    add rdi, 16                 ; caller's rsp StrBuf (8 ret + 8 sub = +16)
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    add rdi, 16
    lea rsi, [s_u130_drop_if]
    call buf_append_cstr
    mov rdi, rsp
    add rdi, 16
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    add rdi, 16
    mov rsi, r13
    call buf_append_cstr
    mov rdi, rsp
    add rdi, 16
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    add rsp, 8
    ret

; ============================================================================
; drop_index(Str *table, Str *index) -> int64_t (1)
; source: wp-admin/upgrade-functions.php:237
; ============================================================================
global drop_index
drop_index:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi                ; table
    mov r12, rsi                ; index

    call wpdb_hide_errors

    ; ALTER TABLE `$table` DROP INDEX `$index`
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_di_alter1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_di_drop_idx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_di_bt]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Drop extra indices `{$index}_0` .. `{$index}_24`
    xor r13d, r13d
.loop:
    cmp r13, 25
    jge .done
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_di_alter1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_di_drop_idx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov sil, '_'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_di_bt]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    inc r13
    jmp .loop

.done:
    call wpdb_show_errors
    mov eax, 1
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; add_clean_index(Str *table, Str *index) -> int64_t (1)
; source: wp-admin/upgrade-functions.php:249
; ============================================================================
global add_clean_index
add_clean_index:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi
    mov r12, rsi

    call drop_index

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_di_alter1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_di_add_idx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_di_add_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov eax, 1
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; get_alloptions_110() -> PhpArray*
; source: wp-admin/upgrade-functions.php:283
; ============================================================================
global get_alloptions_110
get_alloptions_110:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE

    call arr_new
    mov r12, rax                ; $all_options

    mov rdi, WPDB_OPTIONS
    lea rsi, [s_uf_t_opts]
    call _uf_table
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_ga110_sel]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .done

    lea rdi, [s_ga110_re_slash]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r15, rax                ; Regex* |/+$|

    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .done
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .loop
    mov r13, rax

    mov rdi, r13
    lea rsi, [s_c_option_name]
    call _uf_row_get_str
    mov r14, rax                ; option_name

    mov rdi, r13
    lea rsi, [s_c_option_value]
    call _uf_row_get_str
    mov r13, rax                ; option_value

    ; Strip trailing slashes for siteurl, home, category_base
    lea rdi, [s_ga110_siteurl]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .strip_sl

    lea rdi, [s_ga110_home]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .strip_sl

    lea rdi, [s_ga110_catbase]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .no_strip

.strip_sl:
    test r15, r15
    jz .no_strip
    call str_empty
    mov rdi, r15
    mov rsi, rax
    mov rdx, r13
    xor ecx, ecx
    call regex_replace
    mov r13, rax

.no_strip:
    mov rdi, r13
    call str_stripslashes
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, r14
    mov rdx, rax
    call arr_set_str
    jmp .loop

.done:
    mov rax, r12
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; __get_option(Str *setting) -> ZVal*
; source: wp-admin/upgrade-functions.php:299
; ============================================================================
global __get_option
__get_option:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi                ; setting

    mov rdi, WPDB_OPTIONS
    lea rsi, [s_uf_t_opts]
    call _uf_table
    mov r12, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_u130_sel_wts1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_go_where]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_u100_qend]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov rbx, rax
    test rbx, rbx
    jz .ret_null

    mov rdi, rbx
    call php_unserialize
    test rax, rax
    jnz .done
    mov rdi, rbx
    call zval_str
    jmp .done
.ret_null:
    call zval_null
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; deslash(Str *content) -> Str*
; source: wp-admin/upgrade-functions.php:311
; ============================================================================
global deslash
deslash:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jnz .run
    call str_empty
    jmp .done
.run:
    ; 1. preg_replace("/\\+'/", "'", $content)
    lea rdi, [s_re_deslash_sq]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r12, rax
    lea rdi, [s_sq]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax

    ; 2. preg_replace('/\\+"/', '"', $content)
    lea rdi, [s_re_deslash_dq]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r12, rax
    lea rdi, [s_dq]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax

    ; 3. preg_replace("/\\+/", "\\", $content)
    lea rdi, [s_re_deslash_bs]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r12, rax
    lea rdi, [s_bs_esc]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; dbDelta(Str *queries, int64_t execute) -> PhpArray* ($for_update)
; source: wp-admin/upgrade-functions.php:328
; ============================================================================
global dbDelta
dbDelta:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 152
    ; Stack locals:
    ; [rbp - 48]  = execute (int64)
    ; [rbp - 56]  = queries_arr (PhpArray*)
    ; [rbp - 64]  = cqueries (PhpArray*)
    ; [rbp - 72]  = iqueries (PhpArray*)
    ; [rbp - 80]  = for_update (PhpArray*)
    ; [rbp - 88]  = tables (PhpArray*)
    ; [rbp - 96]  = cur_table (Str*)
    ; [rbp - 104] = cur_table_lo (Str*)
    ; [rbp - 112] = cfields (PhpArray*)
    ; [rbp - 120] = indices (PhpArray*)
    ; [rbp - 128] = last_fieldname (Str*)
    ; [rbp - 136] = tablefields (PhpArray*)
    ; [rbp - 144] = tableindices (PhpArray*)
    ; [rbp - 152] = index_ary (PhpArray*)
    ; [rbp - 160] = cur_field_name (Str*)
    ; [rbp - 168] = cur_field_lo (Str*)
    ; [rbp - 176] = cur_field_def (Str*)
    ; [rbp - 184] = cur_row (PhpArray*)
    ; [rsp]       = scratch StrBuf (32B)
    mov [rbp - 48], rsi

    ; 1. Explode $queries by ';' and pop trailing empty element
    mov rbx, rdi
    test rbx, rbx
    jnz .have_q
    call str_empty
    mov rbx, rax
.have_q:
    lea rdi, [s_semi]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov [rbp - 56], rax

    ; if ('' == $queries[count($queries) - 1]) array_pop($queries)
    mov rdi, rax
    call arr_count
    test rax, rax
    jz .init_arrs
    dec rax
    mov rdi, [rbp - 56]
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .init_arrs
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    jne .init_arrs
    mov rdi, [rbp - 56]
    call arr_pop

.init_arrs:
    call arr_new
    mov [rbp - 64], rax         ; cqueries
    call arr_new
    mov [rbp - 72], rax         ; iqueries
    call arr_new
    mov [rbp - 80], rax         ; for_update

    ; 2. Classify each query into $cqueries / $iqueries
    mov rdi, [rbp - 56]
    call arr_iter_reset
.cls_loop:
    mov rdi, [rbp - 56]
    call arr_iter_next
    test rax, rax
    jz .cls_done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax                ; $qry

    ; CREATE TABLE ([^ ]*)
    lea rdi, [s_re_create_tbl]
    mov rsi, rbx
    call _uf_regex_group1
    test rax, rax
    jz .chk_create_db
    mov r12, rax                ; $matches[1]
    mov rdi, r12
    call str_tolower
    mov r13, rax                ; strtolower($matches[1])
    mov rdi, rbx
    call zval_str
    mov rdi, [rbp - 64]
    mov rsi, r13
    mov rdx, rax
    call arr_set_str

    ; $for_update[$matches[1]] = 'Created table ' . $matches[1]
    lea rdi, [s_created_tbl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 80]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    jmp .cls_loop

.chk_create_db:
    lea rdi, [s_re_create_db]
    mov rsi, rbx
    call _uf_regex_group1
    test rax, rax
    jz .chk_insert
    mov rdi, rbx
    call zval_str
    mov rdi, [rbp - 64]
    mov rsi, rax
    call arr_unshift
    jmp .cls_loop

.chk_insert:
    lea rdi, [s_re_insert_into]
    mov rsi, rbx
    call _uf_regex_group1
    test rax, rax
    jz .chk_update
    mov rdi, rbx
    call zval_str
    mov rdi, [rbp - 72]
    mov rsi, rax
    call arr_push
    jmp .cls_loop

.chk_update:
    lea rdi, [s_re_update]
    mov rsi, rbx
    call _uf_regex_group1
    test rax, rax
    jz .cls_loop
    mov rdi, rbx
    call zval_str
    mov rdi, [rbp - 72]
    mov rsi, rax
    call arr_push
    jmp .cls_loop

.cls_done:
    ; 3. Check existing tables via SHOW TABLES;
    lea rdi, [s_show_tables_semi]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    mov [rbp - 88], rax
    test rax, rax
    jz .exec_queries

    mov rdi, rax
    call arr_iter_reset

.tbl_loop:
    mov rdi, [rbp - 88]
    call arr_iter_next
    test rax, rax
    jz .exec_queries
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov [rbp - 96], rax         ; $table
    mov rdi, rax
    call str_tolower
    mov [rbp - 104], rax        ; strtolower($table)

    ; if (!array_key_exists(strtolower($table), $cqueries)) continue
    mov rdi, [rbp - 64]
    mov rsi, rax
    call arr_key_exists_str
    test eax, eax
    jz .tbl_loop

    call arr_new
    mov [rbp - 112], rax        ; $cfields
    call arr_new
    mov [rbp - 120], rax        ; $indices
    call str_empty
    mov [rbp - 128], rax        ; $last_fieldname

    ; Extract body inside (...) with |\((.*)\)|ms
    mov rdi, [rbp - 64]
    mov rsi, [rbp - 104]
    call arr_get_str
    mov rdi, rax
    call zval_to_str
    lea rdi, [s_re_parens]
    mov rsi, rax
    call _uf_regex_group1
    test rax, rax
    jz .after_parse_flds

    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rbx, rax                ; $qryline

    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r12, rax                ; $flds

    mov rdi, r12
    call arr_iter_reset
.fld_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .after_parse_flds
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r13, rax                ; trim($fld)

    lea rdi, [s_re_firstword]
    mov rsi, r13
    call _uf_regex_group1
    test rax, rax
    jnz .have_fw
    call str_empty
.have_fw:
    mov [rbp - 128], rax        ; $fieldname
    mov rdi, rax
    call str_tolower
    mov r14, rax                ; strtolower($fieldname)

    ; Check if keyword: '', 'primary', 'index', 'fulltext', 'unique', 'key'
    cmp qword [r14 + STR_LEN], 0
    je .is_idx_line

    lea rdi, [s_kw_primary]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .is_idx_line

    lea rdi, [s_kw_index]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .is_idx_line

    lea rdi, [s_kw_fulltext]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .is_idx_line

    lea rdi, [s_kw_unique]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .is_idx_line

    lea rdi, [s_kw_key]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .is_idx_line

    ; Valid field: $cfields[strtolower($fieldname)] = trim($fld, ", \n")
    lea rdi, [s_trim_fld_mask]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_trim
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 112]
    mov rsi, r14
    mov rdx, rax
    call arr_set_str
    jmp .fld_loop

.is_idx_line:
    lea rdi, [s_trim_fld_mask]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_trim
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 120]
    mov rsi, rax
    call arr_push
    jmp .fld_loop

.after_parse_flds:
    ; DESCRIBE {$table};
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_describe_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, ';'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov [rbp - 136], rax
    test rax, rax
    jz .add_rem_fields

    mov rdi, rax
    call arr_iter_reset
.tf_loop:
    mov rdi, [rbp - 136]
    call arr_iter_next
    test rax, rax
    jz .add_rem_fields
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .tf_loop
    mov [rbp - 184], rax        ; $tablefield

    mov rdi, rax
    lea rsi, [s_c_Field]
    call _uf_row_get_str
    mov [rbp - 160], rax        ; $tablefield->Field
    mov rdi, rax
    call str_tolower
    mov [rbp - 168], rax        ; strtolower($tablefield->Field)

    ; if (!array_key_exists(strtolower($tablefield->Field), $cfields)) continue
    mov rdi, [rbp - 112]
    mov rsi, rax
    call arr_key_exists_str
    test eax, eax
    jz .tf_loop

    mov rdi, [rbp - 112]
    mov rsi, [rbp - 168]
    call arr_get_str
    mov rdi, rax
    call zval_to_str
    mov [rbp - 176], rax        ; $cfields[strtolower($tablefield->Field)]

    ; Match field type: "|" . $tablefield->Field . " ([^ ]*( unsigned)?)|i"
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov sil, '|'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_re_ftype_suf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r12, rax                ; pattern Str*

    call arr_new
    mov r13, rax                ; matches
    mov rdi, r12
    mov rsi, [rbp - 176]
    mov rdx, r13
    call regex_match_pat
    test eax, eax
    jz .tf_ftype_empty
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r14, rax                ; $fieldtype
    jmp .tf_cmp_type
.tf_ftype_empty:
    call str_empty
    mov r14, rax

.tf_cmp_type:
    mov rdi, [rbp - 184]
    lea rsi, [s_c_Type]
    call _uf_row_get_str
    mov r15, rax                ; $tablefield->Type
    mov rdi, r15
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .tf_chk_default

    ; ALTER TABLE {$table} CHANGE COLUMN {$tablefield->Field} {$cfields[...]}
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_alt_tbl]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_alt_change_col]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    mov sil, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 176]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 64]
    mov rsi, rax
    call arr_push

    ; $for_update["$table.$field"] = "Changed type of $table.$field from $Type to $fieldtype"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_msg_chg_type1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_msg_from]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_msg_to]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax

    ; key = "$table.$field"
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r13, rax

    mov rdi, r12
    call zval_str
    mov rdi, [rbp - 80]
    mov rsi, r13
    mov rdx, rax
    call arr_set_str

.tf_chk_default:
    ; if (preg_match("| DEFAULT '(.*)'|i", $cfields[...], $matches))
    lea rdi, [s_re_default_val]
    mov rsi, [rbp - 176]
    call _uf_regex_group1
    test rax, rax
    jz .tf_unset
    mov r14, rax                ; $default_value

    mov rdi, [rbp - 184]
    lea rsi, [s_c_Default]
    call _uf_row_get_str
    mov r15, rax                ; $tablefield->Default

    mov rdi, r15
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .tf_unset

    ; ALTER TABLE {$table} ALTER COLUMN {$field} SET DEFAULT '{$default_value}'
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_alt_tbl]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_alt_alter_col]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_alt_set_def1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    mov sil, "'"
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 64]
    mov rsi, rax
    call arr_push

    ; $for_update["$table.$field"] = "Changed default value of $table.$field from $Default to $default_value"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_msg_chg_def1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_msg_from]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_msg_to]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 160]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r13, rax

    mov rdi, r12
    call zval_str
    mov rdi, [rbp - 80]
    mov rsi, r13
    mov rdx, rax
    call arr_set_str

.tf_unset:
    mov rdi, [rbp - 112]
    mov rsi, [rbp - 168]
    call arr_unset_str
    jmp .tf_loop

.add_rem_fields:
    ; For every remaining field in $cfields -> ADD COLUMN
    mov rdi, [rbp - 112]
    call arr_iter_reset
.rem_f_loop:
    mov rdi, [rbp - 112]
    call arr_iter_next
    test rax, rax
    jz .check_indices
    mov r12, [rax + ENTRY_KEY_STR]
    test r12, r12
    jnz .rem_have_key
    mov rdi, [rax + ENTRY_KEY_INT]
    call str_from_i64
    mov r12, rax
.rem_have_key:
    mov [rbp - 128], r12        ; updates $fieldname like PHP foreach
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r13, rax                ; $fielddef

    ; ALTER TABLE {$table} ADD COLUMN $fielddef
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_alt_tbl]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_alt_add_col]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 64]
    mov rsi, rax
    call arr_push

    ; $for_update["$table.$fieldname"] = "Added column $table.$fieldname"
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_msg_added_col]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r14, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r15, rax

    mov rdi, r14
    call zval_str
    mov rdi, [rbp - 80]
    mov rsi, r15
    mov rdx, rax
    call arr_set_str
    jmp .rem_f_loop

.check_indices:
    ; SHOW INDEX FROM {$table};
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_show_idx_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, ';'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str

    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov [rbp - 144], rax
    test rax, rax
    jz .add_rem_indices

    mov rdi, rax
    call arr_count
    test rax, rax
    jz .add_rem_indices

    call arr_new
    mov [rbp - 152], rax        ; $index_ary

    mov rdi, [rbp - 144]
    call arr_iter_reset
.ti_loop:
    mov rdi, [rbp - 144]
    call arr_iter_next
    test rax, rax
    jz .ti_match_loop
    mov rdi, rax
    call _uf_extract_row
    test rax, rax
    jz .ti_loop
    mov r12, rax                ; $tableindex

    mov rdi, r12
    lea rsi, [s_c_Key_name]
    call _uf_row_get_str
    mov r13, rax                ; $keyname

    ; Get or create $index_ary[$keyname]
    mov rdi, [rbp - 152]
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jnz .have_ia_entry
    call arr_new
    mov r14, rax
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, r14
    lea rsi, [s_c_columns]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r14
    call zval_array
    mov rdi, [rbp - 152]
    mov rsi, r13
    mov rdx, rax
    call arr_set_str
    jmp .ia_append_col
.have_ia_entry:
    mov r14, [rax + ZVAL_VAL]   ; $index_ary[$keyname] PhpArray*

.ia_append_col:
    ; Create column entry { fieldname, subpart }
    call arr_new
    mov r15, rax
    mov rdi, r12
    lea rsi, [s_c_Column_name]
    call _uf_row_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [s_c_fieldname]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [s_c_Sub_part]
    call _uf_row_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [s_c_subpart]
    mov rdx, rax
    call arr_set_cstr

    ; Push into $index_ary[$keyname]['columns']
    mov rdi, r14
    lea rsi, [s_c_columns]
    call arr_get_cstr
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, r15
    call zval_array
    mov rdi, rbx
    mov rsi, rax
    call arr_push

    ; $index_ary[$keyname]['unique'] = ($tableindex->Non_unique == 0)
    mov rdi, r12
    lea rsi, [s_c_Non_unique]
    call _uf_row_get_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    test rax, rax
    sete al
    movzx edi, al
    call zval_bool
    mov rdi, r14
    lea rsi, [s_c_unique]
    mov rdx, rax
    call arr_set_cstr
    jmp .ti_loop

.ti_match_loop:
    ; For each ($index_name => $index_data) in $index_ary
    mov rdi, [rbp - 152]
    call arr_iter_reset
.ia_loop:
    mov rdi, [rbp - 152]
    call arr_iter_next
    test rax, rax
    jz .add_rem_indices
    mov r12, [rax + ENTRY_KEY_STR]
    test r12, r12
    jnz .ia_have_name
    mov rdi, [rax + ENTRY_KEY_INT]
    call str_from_i64
    mov r12, rax
.ia_have_name:
    mov rcx, [rax + ENTRY_VAL]
    mov r13, [rcx + ZVAL_VAL]   ; $index_data

    ; Build $index_string in rsp StrBuf
    mov rdi, rsp
    mov rsi, 256
    call buf_init

    ; Check if PRIMARY
    lea rdi, [s_idx_PRIMARY]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    mov r14d, eax               ; r14d = is_primary

    test r14d, r14d
    jz .ia_not_primary
    mov rdi, rsp
    lea rsi, [s_idx_PRIMARY_sp]
    call buf_append_cstr
    jmp .ia_append_key
.ia_not_primary:
    mov rdi, r13
    lea rsi, [s_c_unique]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_bool
    test eax, eax
    jz .ia_append_key
    mov rdi, rsp
    lea rsi, [s_idx_UNIQUE_sp]
    call buf_append_cstr
.ia_append_key:
    mov rdi, rsp
    lea rsi, [s_idx_KEY_sp]
    call buf_append_cstr

    test r14d, r14d
    jnz .ia_cols
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str

.ia_cols:
    mov rdi, rsp
    lea rsi, [s_idx_lp]
    call buf_append_cstr

    mov rdi, r13
    lea rsi, [s_c_columns]
    call arr_get_cstr
    mov r15, [rax + ZVAL_VAL]   ; columns array
    mov rdi, r15
    call arr_iter_reset
    xor ebx, ebx                ; col_count = 0
.ia_col_loop:
    mov rdi, r15
    call arr_iter_next
    test rax, rax
    jz .ia_col_done
    mov rcx, [rax + ENTRY_VAL]
    mov r13, [rcx + ZVAL_VAL]   ; column_data

    test ebx, ebx
    jz .ia_no_comma
    mov rdi, rsp
    mov sil, ','
    call buf_append_byte
.ia_no_comma:
    inc ebx
    mov rdi, r13
    lea rsi, [s_c_fieldname]
    call _uf_row_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, r13
    lea rsi, [s_c_subpart]
    call _uf_row_get_str
    cmp qword [rax + STR_LEN], 0
    je .ia_col_loop
    mov [rbp - 184], rax
    mov rdi, rsp
    mov sil, '('
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 184]
    call buf_append_str
    mov rdi, rsp
    mov sil, ')'
    call buf_append_byte
    jmp .ia_col_loop

.ia_col_done:
    mov rdi, rsp
    lea rsi, [s_idx_rp]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    ; array_search($index_string, $indices)
    mov rdi, rax
    call zval_str
    mov rdi, rax
    mov rsi, [rbp - 120]
    xor edx, edx
    call arr_search
    test rax, rax
    jz .ia_loop

    ; unset($indices[$aindex])
    cmp qword [rax + ZVAL_TYPE], Z_INT
    jne .unset_idx_str
    mov rdi, [rbp - 120]
    mov rsi, [rax + ZVAL_VAL]
    call arr_unset_int
    jmp .ia_loop
.unset_idx_str:
    mov rdi, [rbp - 120]
    mov rsi, [rax + ZVAL_VAL]
    call arr_unset_str
    jmp .ia_loop

.add_rem_indices:
    ; For every remaining index in $indices -> ALTER TABLE {$table} ADD $index
    mov rdi, [rbp - 120]
    call arr_iter_reset
.rem_i_loop:
    mov rdi, [rbp - 120]
    call arr_iter_next
    test rax, rax
    jz .tbl_cleanup
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r12, rax                ; $index

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_alt_tbl]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_alt_add]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rdi, [rbp - 64]
    mov rsi, rax
    call arr_push

    ; $for_update["$table.$fieldname"] = "Added index $table $index"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_msg_added_idx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r13, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    mov sil, '.'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rbp - 128]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r14, rax

    mov rdi, r13
    call zval_str
    mov rdi, [rbp - 80]
    mov rsi, r14
    mov rdx, rax
    call arr_set_str
    jmp .rem_i_loop

.tbl_cleanup:
    ; unset($cqueries[strtolower($table)]); unset($for_update[strtolower($table)]);
    mov rdi, [rbp - 64]
    mov rsi, [rbp - 104]
    call arr_unset_str
    mov rdi, [rbp - 80]
    mov rsi, [rbp - 104]
    call arr_unset_str
    jmp .tbl_loop

.exec_queries:
    mov rdi, [rbp - 64]
    mov rsi, [rbp - 72]
    call arr_merge
    mov rbx, rax                ; $allqueries

    cmp qword [rbp - 48], 0
    je .ret_updates

    mov rdi, rbx
    call arr_iter_reset
.exec_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .ret_updates
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    call wpdb_query
    jmp .exec_loop

.ret_updates:
    mov rax, [rbp - 80]
    add rsp, BUF_SIZE + 152
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; make_db_current() -> void
; source: wp-admin/upgrade-functions.php:530
; ============================================================================
global make_db_current
make_db_current:
    push rbx
    push r12
    sub rsp, 8
    call get_wp_queries
    mov rdi, rax
    mov esi, 1
    call dbDelta
    mov rbx, rax

    lea rdi, [s_ol_open]
    call http_echo_cstr

    test rbx, rbx
    jz .close_ol
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .close_ol
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r12, rax
    lea rdi, [s_li_open]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [s_li_close]
    call http_echo_cstr
    jmp .loop
.close_ol:
    lea rdi, [s_ol_close]
    call http_echo_cstr
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; make_db_current_silent() -> void
; source: wp-admin/upgrade-functions.php:539
; ============================================================================
global make_db_current_silent
make_db_current_silent:
    sub rsp, 8
    call get_wp_queries
    mov rdi, rax
    mov esi, 1
    call dbDelta
    add rsp, 8
    ret

; ============================================================================
; make_site_theme_from_oldschool(Str *theme_name, Str *template) -> int64_t
; source: wp-admin/upgrade-functions.php:545
; ============================================================================
global make_site_theme_from_oldschool
make_site_theme_from_oldschool:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 88
    ; [rbp-48]=theme_name, [rbp-56]=template, [rbp-64]=home_path, [rbp-72]=site_dir
    ; [rbp-80]=re_wbh, [rbp-88]=old_css, [rbp-96]=new_css, [rbp-104]=old_comm, [rbp-112]=new_comm
    mov [rbp - 48], rdi
    mov [rbp - 56], rsi

    call _a7_get_home_path
    mov [rbp - 64], rax

    ; $site_dir = ABSPATH . "wp-content/themes/$template"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rbx, [g_abspath]
    test rbx, rbx
    jz .os_no_abs
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
.os_no_abs:
    mov rdi, rsp
    lea rsi, [s_themes_rel]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov [rbp - 72], rax

    ; if (!file_exists("$home_path/index.php")) return false
    mov rdi, [rbp - 64]
    lea rsi, [s_index_php]
    call _uf_path_join
    mov rdi, rax
    call _uf_file_exists
    test eax, eax
    jz .os_false

    ; Compile regex & prepare replacement strings
    lea rdi, [s_re_req_wbh]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rbp - 80], rax
    lea rdi, [s_old_css_ref]
    call str_from_cstr
    mov [rbp - 88], rax
    lea rdi, [s_new_css_ref]
    call str_from_cstr
    mov [rbp - 96], rax
    lea rdi, [s_old_comm_ref]
    call str_from_cstr
    mov [rbp - 104], rax
    lea rdi, [s_new_comm_ref]
    call str_from_cstr
    mov [rbp - 112], rax

    ; Process 4 files:
    ; 0: index.php -> index.php (from home_path, check WP_USE_THEMES)
    ; 1: wp-layout.css -> style.css (from ABSPATH)
    ; 2: wp-comments.php -> comments.php (from ABSPATH)
    ; 3: wp-comments-popup.php -> comments-popup.php (from ABSPATH)
    xor r12d, r12d
.os_file_loop:
    cmp r12d, 4
    jge .os_header

    cmp r12d, 0
    je .os_f0
    cmp r12d, 1
    je .os_f1
    cmp r12d, 2
    je .os_f2
    ; f3
    mov rdi, [g_abspath]
    lea rsi, [s_wp_comm_pop_php]
    call _uf_path_join
    mov r13, rax                ; src
    mov rdi, [rbp - 72]
    lea rsi, [s_comm_pop_php]
    call _uf_path_join
    mov r14, rax                ; dst
    jmp .os_do_copy
.os_f0:
    mov rdi, [rbp - 64]
    lea rsi, [s_index_php]
    call _uf_path_join
    mov r13, rax
    mov rdi, [rbp - 72]
    lea rsi, [s_index_php]
    call _uf_path_join
    mov r14, rax
    ; Check WP_USE_THEMES in index.php
    mov rdi, [r13 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .os_do_copy
    mov rbx, rax
    lea rdi, [s_wp_use_themes]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .os_do_copy
    ; Copy default theme index.php instead and continue
    mov rdi, [g_abspath]
    lea rsi, [s_default_idx_rel]
    call _uf_path_join
    mov rdi, rax
    mov rsi, r14
    call _uf_copy_file
    test eax, eax
    jz .os_false
    inc r12d
    jmp .os_file_loop
.os_f1:
    mov rdi, [g_abspath]
    lea rsi, [s_wp_layout_css]
    call _uf_path_join
    mov r13, rax
    mov rdi, [rbp - 72]
    lea rsi, [s_style_css]
    call _uf_path_join
    mov r14, rax
    jmp .os_do_copy
.os_f2:
    mov rdi, [g_abspath]
    lea rsi, [s_wp_comments_php]
    call _uf_path_join
    mov r13, rax
    mov rdi, [rbp - 72]
    lea rsi, [s_comments_php]
    call _uf_path_join
    mov r14, rax

.os_do_copy:
    mov rdi, r13
    mov rsi, r14
    call _uf_copy_file
    test eax, eax
    jz .os_false

    mov rdi, [r14 + STR_PTR]
    mov esi, 0o777
    call sys_chmod

    ; Rewrite lines in dst file
    mov rdi, [r14 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .os_next_file
    mov rbx, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r15, rax                ; lines

    mov rdi, rsp
    mov rsi, 4096
    call buf_init
    mov rdi, r15
    call arr_iter_reset
.os_ln_loop:
    mov rdi, r15
    call arr_iter_next
    test rax, rax
    jz .os_ln_write
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax

    mov rdi, [rbp - 80]
    test rdi, rdi
    jz .os_no_wbh
    mov rsi, rbx
    xor edx, edx
    call regex_match
    test eax, eax
    jz .os_no_wbh
    lea rdi, [s_cpp_comment]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
.os_no_wbh:
    mov rdi, [rbp - 88]
    mov rsi, [rbp - 96]
    mov rdx, rbx
    call str_replace
    mov rdi, [rbp - 104]
    mov rsi, [rbp - 112]
    mov rdx, rax
    call str_replace
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
    jmp .os_ln_loop

.os_ln_write:
    mov rdi, rsp
    call buf_to_str
    mov rdi, [r14 + STR_PTR]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_file_all

.os_next_file:
    inc r12d
    jmp .os_file_loop

.os_header:
    ; Prepend theme header to style.css
    mov rdi, [rbp - 72]
    lea rsi, [s_style_css]
    call _uf_path_join
    mov r14, rax
    mov rdi, [r14 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .os_true
    mov r15, rax

    lea rdi, [s_ga110_siteurl]
    call str_from_cstr
    mov rdi, rax
    call __get_option
    mov rdi, rax
    call zval_to_str
    mov r13, rax

    mov rdi, rsp
    mov rsi, 4096
    call buf_init
    mov rdi, rsp
    lea rsi, [s_th_hdr1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_th_hdr2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_th_hdr3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, [r14 + STR_PTR]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_file_all

.os_true:
    mov eax, 1
    jmp .os_ret
.os_false:
    xor eax, eax
.os_ret:
    add rsp, BUF_SIZE + 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; Internal helper: _uf_copy_dir_files(Str *src_dir, Str *dst_dir) -> 1 or 0
_uf_copy_dir_files:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 4136
    ; [rbp-48]=src_dir, [rbp-56]=dst_dir, [rbp-64]=fd, [rbp-72]=dst_path, [rsp]=4096B dirent buf
    mov [rbp - 48], rdi
    mov [rbp - 56], rsi

    mov rdi, [rdi + STR_PTR]
    mov esi, O_RDONLY | O_DIRECTORY
    xor edx, edx
    call sys_open
    test rax, rax
    js .ok_ret                  ; PHP returns normally if @dir() fails
    mov [rbp - 64], rax

.read_loop:
    mov rdi, [rbp - 64]
    mov rsi, rsp
    mov edx, 4096
    call sys_getdents64
    test rax, rax
    jle .close_ok
    mov r12, rax                ; nread
    xor r13d, r13d              ; pos

.ent_loop:
    cmp r13, r12
    jge .read_loop
    lea rbx, [rsp + r13]
    movzx r14d, word [rbx + 16] ; d_reclen
    lea r15, [rbx + 19]         ; d_name (cstr)

    ; Build src_path = src_dir + "/" + d_name
    mov rdi, [rbp - 48]
    mov rsi, r15
    call _uf_path_join
    mov rbx, rax
    mov rdi, rbx
    call _uf_is_dir
    test eax, eax
    jnz .next_ent

    ; Build dst_path = dst_dir + "/" + d_name
    mov rdi, [rbp - 56]
    mov rsi, r15
    call _uf_path_join
    mov [rbp - 72], rax
    mov rdi, rbx
    mov rsi, rax
    call _uf_copy_file
    test eax, eax
    jz .close_fail
    mov rdx, [rbp - 72]
    mov rdi, [rdx + STR_PTR]
    mov esi, 0o777
    call sys_chmod

.next_ent:
    add r13, r14
    jmp .ent_loop

.close_fail:
    mov rdi, [rbp - 64]
    call sys_close
    xor eax, eax
    jmp .epilogue
.close_ok:
    mov rdi, [rbp - 64]
    call sys_close
.ok_ret:
    mov eax, 1
.epilogue:
    add rsp, 4136
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; make_site_theme_from_default(Str *theme_name, Str *template) -> int64_t
; source: wp-admin/upgrade-functions.php:613
; ============================================================================
global make_site_theme_from_default
make_site_theme_from_default:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 72
    ; [rbp-48]=theme_name, [rbp-56]=template, [rbp-64]=site_dir, [rbp-72]=default_dir
    ; [rbp-80]=siteurl
    mov [rbp - 48], rdi
    mov [rbp - 56], rsi

    ; site_dir = ABSPATH . "wp-content/themes/$template"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rbx, [g_abspath]
    test rbx, rbx
    jz .df_no_abs1
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
.df_no_abs1:
    mov rdi, rsp
    lea rsi, [s_themes_rel]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov [rbp - 64], rax

    ; default_dir = ABSPATH . "wp-content/themes/default"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rbx, [g_abspath]
    test rbx, rbx
    jz .df_no_abs2
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
.df_no_abs2:
    mov rdi, rsp
    lea rsi, [s_default_theme_rel]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov [rbp - 72], rax

    ; Copy top-level files from default_dir to site_dir
    mov rdi, [rbp - 72]
    mov rsi, [rbp - 64]
    call _uf_copy_dir_files
    test eax, eax
    jz .df_false

    ; Rewrite theme header in $site_dir/style.css
    mov rdi, [rbp - 64]
    lea rsi, [s_style_css]
    call _uf_path_join
    mov r12, rax                ; style_path
    mov rdi, [r12 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .df_images
    mov rbx, rax

    lea rdi, [s_ga110_siteurl]
    call str_from_cstr
    mov rdi, rax
    call __get_option
    mov rdi, rax
    call zval_to_str
    mov [rbp - 80], rax

    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r13, rax

    mov rdi, rsp
    mov rsi, 4096
    call buf_init
    mov rdi, r13
    call arr_iter_reset
.df_css_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .df_css_write
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r14, rax

    lea rdi, [s_th_key_name]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .df_chk_uri
    mov rdi, rsp
    lea rsi, [s_th_val_name]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    jmp .df_css_nl

.df_chk_uri:
    lea rdi, [s_th_key_uri]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .df_chk_desc
    mov rdi, rsp
    lea rsi, [s_th_val_uri]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    jmp .df_css_nl

.df_chk_desc:
    lea rdi, [s_th_key_desc]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .df_chk_ver
    mov rdi, rsp
    lea rsi, [s_th_val_desc]
    call buf_append_cstr
    jmp .df_css_nl

.df_chk_ver:
    lea rdi, [s_th_key_ver]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .df_chk_auth
    mov rdi, rsp
    lea rsi, [s_th_val_ver]
    call buf_append_cstr
    jmp .df_css_nl

.df_chk_auth:
    lea rdi, [s_th_key_auth]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .df_css_orig
    mov rdi, rsp
    lea rsi, [s_th_val_auth]
    call buf_append_cstr
    jmp .df_css_nl

.df_css_orig:
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
.df_css_nl:
    mov rdi, rsp
    mov sil, 10
    call buf_append_byte
    jmp .df_css_loop

.df_css_write:
    mov rdi, rsp
    call buf_to_str
    mov rdi, [r12 + STR_PTR]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_file_all

.df_images:
    ; mkdir("$site_dir/images", 0777)
    lea rdi, [s_images_sub]
    call str_from_cstr
    mov rdi, [rbp - 64]
    mov rsi, rax
    call str_concat
    mov r12, rax
    mov rdi, [r12 + STR_PTR]
    mov esi, 0o777
    call sys_mkdir
    test rax, rax
    js .df_false

    lea rdi, [s_images_sub]
    call str_from_cstr
    mov rdi, [rbp - 72]
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call _uf_copy_dir_files
    test eax, eax
    jz .df_false

    ; Match WP 1.5.2 wp-admin/upgrade-functions.php:613-663:
    ; make_site_theme_from_default() omits `return true;` and implicitly
    ; returns NULL (falsy), so make_site_theme() returns false without
    ; modifying the template/stylesheet options.
    xor eax, eax
    jmp .df_ret
.df_false:
    xor eax, eax
.df_ret:
    add rsp, BUF_SIZE + 72
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; make_site_theme() -> Str* (template name) or NULL
; source: wp-admin/upgrade-functions.php:666
; ============================================================================
global make_site_theme
make_site_theme:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    ; $theme_name = __get_option('blogname')
    lea rdi, [s_blogname_opt]
    call str_from_cstr
    mov rdi, rax
    call __get_option
    mov rdi, rax
    call zval_to_str
    mov rbx, rax                ; $theme_name

    ; $template = sanitize_title($theme_name)
    mov rdi, rbx
    xor esi, esi
    call sanitize_title
    mov r12, rax                ; $template

    ; $site_dir = ABSPATH . "wp-content/themes/$template"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov r14, [g_abspath]
    test r14, r14
    jz .mst_no_abs
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
.mst_no_abs:
    mov rdi, rsp
    lea rsi, [s_themes_rel]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r13, rax                ; $site_dir

    ; if (is_dir($site_dir)) return false
    mov rdi, r13
    call _uf_is_dir
    test eax, eax
    jnz .mst_false

    ; if (!is_writable(ABSPATH . "wp-content/themes")) return false
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    test r14, r14
    jz .mst_no_abs2
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
.mst_no_abs2:
    mov rdi, rsp
    lea rsi, [s_themes_dir]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call _uf_is_writable
    test eax, eax
    jz .mst_false

    ; mkdir($site_dir, 0777)
    mov rdi, [r13 + STR_PTR]
    mov esi, 0o777
    call sys_mkdir
    test rax, rax
    js .mst_false

    ; if (file_exists(ABSPATH . 'wp-layout.css')) oldschool else default
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    test r14, r14
    jz .mst_no_abs3
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
.mst_no_abs3:
    mov rdi, rsp
    lea rsi, [s_wp_layout_css]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call _uf_file_exists
    test eax, eax
    jz .mst_from_def

    mov rdi, rbx
    mov rsi, r12
    call make_site_theme_from_oldschool
    test eax, eax
    jz .mst_false
    jmp .mst_activate

.mst_from_def:
    mov rdi, rbx
    mov rsi, r12
    call make_site_theme_from_default
    test eax, eax
    jz .mst_false

.mst_activate:
    lea rdi, [s_template_opt]
    call str_from_cstr
    mov rdi, rax
    call __get_option
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    lea rdi, [s_default_str]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .mst_ret_tpl

    lea rdi, [s_template_opt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call update_option_str

    lea rdi, [s_stylesheet_opt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call update_option_str

.mst_ret_tpl:
    mov rax, r12
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.mst_false:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_install(Str *weblog_title, Str *admin_email, Str *guessurl) -> Str* ($random_password)
; source: wp-admin/install.php:139
; Runs core WP 1.5.2 installation database population, admin creation, welcome mail,
; and upgrade_all().
; ============================================================================
global wp_install
wp_install:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 104
    ; [rbp-48]=weblog_title, [rbp-56]=admin_email, [rbp-64]=guessurl
    ; [rbp-72]=now, [rbp-80]=now_gmt, [rbp-88]=random_password
    ; [rbp-96]=tmp1, [rbp-104]=tmp2, [rbp-112]=sprintf_args[2] (16 bytes)
    mov [rbp - 48], rdi
    mov [rbp - 56], rsi
    mov [rbp - 64], rdx

    call make_db_current_silent
    call populate_options

    ; UPDATE $wpdb->options SET option_value = '$weblog_title' WHERE option_name = 'blogname'
    mov rdi, WPDB_OPTIONS
    lea rsi, [s_uf_t_opts]
    call _uf_table
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_upd_opt1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_upd_opt2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_upd_blogname]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; UPDATE $wpdb->options SET option_value = '$admin_email' WHERE option_name = 'admin_email'
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_upd_opt1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_upd_opt2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_upd_adminemail]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Default link category: Blogroll
    mov rdi, WPDB_LINKCATEGORIES
    lea rsi, [s_uf_t_linkcats]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_inst_blogroll]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov r12, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; 8 Default links
    mov rdi, WPDB_LINKS
    lea rsi, [s_uf_t_links]
    call _uf_table
    mov rbx, rax
    lea r12, [inst_links_tbl]
.inst_lnk_loop:
    mov r13, [r12]
    test r13, r13
    jz .inst_cat
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_link_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    add r12, 8
    jmp .inst_lnk_loop

.inst_cat:
    ; Default category: Uncategorized
    mov rdi, WPDB_CATEGORIES
    lea rsi, [s_uf_t_cats]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_inst_uncat]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax
    mov rdi, r12
    call str_addslashes
    mov r13, rax
    mov rdi, r12
    xor esi, esi
    call sanitize_title
    mov r14, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_cat2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; First post: Hello world!
    call rt_time
    mov r12, rax                ; timestamp
    lea rdi, [s_inst_dt_fmt]
    call str_from_cstr
    mov r13, rax
    mov rdi, r13
    mov rsi, r12
    xor edx, edx
    call rt_date
    mov [rbp - 72], rax         ; $now
    mov rdi, r13
    mov rsi, r12
    call rt_gmdate
    mov [rbp - 80], rax         ; $now_gmt

    lea rdi, [s_inst_post_content]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov [rbp - 96], rax         ; content

    lea rdi, [s_inst_post_title]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov [rbp - 104], rax        ; title

    lea rdi, [s_inst_post_slug]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov r14, rax                ; slug

    mov rdi, WPDB_POSTS
    lea rsi, [s_uf_t_posts]
    call _uf_table
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_post2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 96]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 104]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_post_cat0]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; post2cat (1, 1, 1)
    mov rdi, WPDB_POST2CAT
    lea rsi, [s_uf_t_p2c]
    call _uf_table
    mov rbx, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_p2c2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Default comment: Mr WPASM
    mov rdi, WPDB_COMMENTS
    lea rsi, [s_uf_t_comments]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_inst_mr_wp]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov r12, rax
    lea rdi, [s_inst_comm_body]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov r13, rax

    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_comm2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_comm_mid]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 72]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Admin user + random password: substr(md5(uniqid(microtime())), 0, 6)
    call rt_microtime
    mov rdi, rax
    call rt_uniqid
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov rdi, rax
    xor esi, esi
    mov edx, 6
    mov ecx, 1
    call str_substr
    mov [rbp - 88], rax         ; $random_password

    mov rdi, WPDB_USERS
    lea rsi, [s_uf_t_users]
    call _uf_table
    mov rbx, rax
    lea rdi, [s_inst_admin_nick]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call str_addslashes
    mov r12, rax

    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_ins_lc1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_usr2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 88]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_usr3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mid_q]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rbp - 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_ins_usr4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Send welcome email via wp_mail
    mov rdi, [rbp - 48]
    call str_stripslashes
    mov r12, rax
    mov rdi, [g_SERVER]
    lea rsi, [s_srv_server_name]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov r13, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inst_mail_from1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mail_from2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inst_mail_from3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r14, rax                ; $message_headers

    mov rdi, [rbp - 64]
    call zval_str
    mov [rbp - 112], rax
    mov rdi, [rbp - 88]
    call zval_str
    mov [rbp - 104], rax
    lea rdi, [s_inst_mail_body]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rbp - 112]
    mov edx, 2
    call rt_sprintf
    mov r15, rax                ; $message

    lea rdi, [s_inst_mail_subj]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, [rbp - 56]
    mov rsi, rax
    mov rdx, r15
    mov rcx, r14
    call wp_mail

    ; upgrade_all()
    call upgrade_all

    mov rax, [rbp - 88]
    add rsp, BUF_SIZE + 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; wp_upgrade() -> void
; source: wp-admin/upgrade.php:76
; ============================================================================
global wp_upgrade
wp_upgrade:
    sub rsp, 8
    call make_db_current_silent
    call upgrade_all
    add rsp, 8
    ret
