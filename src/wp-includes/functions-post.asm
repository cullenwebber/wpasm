; ============================================================================
; src/wp-includes/functions-post.asm
; Port of wp-includes/functions-post.php (PATCHED WP 1.5.2)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_FUNCTIONS_POST
%include "wp_api.inc"

global wp_insert_post
global wp_update_post
global wp_delete_post
global wp_get_single_post
global wp_get_recent_posts
global wp_get_post_cats
global wp_set_post_cats
global get_extended
global wp_new_comment
global wp_allow_comment
global wp_blacklist_check
global wp_set_comment_status
global wp_delete_comment
global get_commentdata
global get_pung
global get_enclosed
global get_to_ping
global add_ping
global user_can_create_post
global user_can_create_draft
global user_can_edit_post
global user_can_delete_post
global user_can_set_post_date
global user_can_edit_post_date
global user_can_edit_post_comments
global user_can_delete_post_comments
global user_can_edit_user
global get_cat_name
global get_cat_ID
global get_author_name
global trackback_url_list

section .rodata

; Field & option names
s_ID:                   db "ID", 0
s_post_ID:              db "post_ID", 0
s_post_author:          db "post_author", 0
s_post_date:            db "post_date", 0
s_post_date_gmt:        db "post_date_gmt", 0
s_post_content:         db "post_content", 0
s_post_title:           db "post_title", 0
s_post_excerpt:         db "post_excerpt", 0
s_post_category:        db "post_category", 0
s_post_status:          db "post_status", 0
s_post_name:            db "post_name", 0
s_comment_status:       db "comment_status", 0
s_ping_status:          db "ping_status", 0
s_post_parent:          db "post_parent", 0
s_default_category:     db "default_category", 0
s_default_comment_st:   db "default_comment_status", 0
s_default_ping_st:      db "default_ping_status", 0
s_mysql:                db "mysql", 0
s_publish:              db "publish", 0
s_static:               db "static", 0
s_publish_post:         db "publish_post", 0
s_edit_post:            db "edit_post", 0
s_user_level:           db "user_level", 0
s_user_idmode:          db "user_idmode", 0
s_user_nickname:        db "user_nickname", 0
s_user_login:           db "user_login", 0
s_user_firstname:       db "user_firstname", 0
s_user_lastname:        db "user_lastname", 0
s_nickname:             db "nickname", 0
s_login:                db "login", 0
s_firstname:            db "firstname", 0
s_lastname:             db "lastname", 0
s_namefl:               db "namefl", 0
s_namelf:               db "namelf", 0
s_more_tag:             db "<!--more-->", 0
s_main:                 db "main", 0
s_extended:             db "extended", 0
s_pat_trim_ext:         db "/^[\s]*(.*)[\s]*$/", 0
s_bref1:                db "$1", 0
s_comma:                db ",", 0
s_dots3:                db "...", 0
s_nl:                   db 10, 0
s_pat_ws:               db "/\s/", 0
s_enclosure:            db "enclosure", 0

; Comment keys & filters
s_preprocess_comment:   db "preprocess_comment", 0
s_comment_post_ID:      db "comment_post_ID", 0
s_user_ID:              db "user_ID", 0
s_comment_author:       db "comment_author", 0
s_comment_author_email: db "comment_author_email", 0
s_comment_author_url:   db "comment_author_url", 0
s_comment_content:      db "comment_content", 0
s_comment_type:         db "comment_type", 0
s_pre_user_id:          db "pre_user_id", 0
s_pre_ca_name:          db "pre_comment_author_name", 0
s_pre_ca_email:         db "pre_comment_author_email", 0
s_pre_ca_url:           db "pre_comment_author_url", 0
s_pre_c_content:        db "pre_comment_content", 0
s_post_c_text:          db "post_comment_text", 0
s_c_presave:            db "comment_content_presave", 0
s_pre_c_ip:             db "pre_comment_user_ip", 0
s_pre_c_domain:         db "pre_comment_user_domain", 0
s_pre_c_ua:             db "pre_comment_user_agent", 0
s_pre_c_approved:       db "pre_comment_approved", 0
s_comment_flood:        db "comment_flood_trigger", 0
s_comment_post_act:     db "comment_post", 0
s_wp_bl_act:            db "wp_blacklist_check", 0
s_wp_set_cs_act:        db "wp_set_comment_status", 0
s_REMOTE_ADDR:          db "REMOTE_ADDR", 0
s_HTTP_USER_AGENT:      db "HTTP_USER_AGENT", 0
s_comments_notify:      db "comments_notify", 0
s_blacklist_keys:       db "blacklist_keys", 0
s_pat_ascii_ent:        db "/&#(\d+);/", 0
s_spam:                 db "spam", 0
s_hold:                 db "hold", 0
s_approve:              db "approve", 0
s_delete:               db "delete", 0
s_0:                    db "0", 0
s_1:                    db "1", 0
s_U:                    db "U", 0
s_General:              db "General", 0
s_err_dupe_comment:     db "Duplicate comment detected; it looks as though you've already said that!", 0
s_err_flood:            db "Sorry, you can only post a new comment once every 15 seconds. Slow down cowboy.", 0

; SQL snippets
sql_sel_pname:          db "SELECT post_name FROM ", 0
sql_where_pname:        db " WHERE post_name = '", 0
sql_and_pub_neq:        db "' AND post_status = 'publish' AND ID != '", 0
sql_lim1_q:             db "' LIMIT 1", 0
sql_ins_posts1:         db "INSERT INTO ", 0
sql_ins_posts2:         db " (post_author, post_date, post_date_gmt, post_modified, post_modified_gmt, post_content, post_title, post_excerpt, post_category, post_status, post_name, comment_status, ping_status, post_parent) VALUES ('", 0
sql_upd_guid1:          db "UPDATE ", 0
sql_upd_guid2:          db " SET guid = '", 0
sql_where_id_q:         db "' WHERE ID = '", 0
sql_sel_all_id:         db "SELECT * FROM ", 0
sql_where_id_raw:       db " WHERE ID=", 0
sql_sel_recent:         db "SELECT * FROM ", 0
sql_where_recent:       db " WHERE post_status IN ('publish', 'draft', 'private') ORDER BY post_date DESC ", 0
sql_limit_sp:           db "LIMIT ", 0
sql_upd_post_set:       db " SET post_content = '", 0
sql_u_title:            db "', post_title = '", 0
sql_u_cat:              db "', post_category = ", 0
sql_u_status:           db ", post_status = '", 0
sql_u_date:             db "', post_date = '", 0
sql_u_dategmt:          db "', post_date_gmt = '", 0
sql_u_mod:              db "', post_modified = '", 0
sql_u_modgmt:           db "', post_modified_gmt = '", 0
sql_u_exc:              db "', post_excerpt = '", 0
sql_u_ping:             db "', ping_status = '", 0
sql_u_comm:             db "', comment_status = '", 0
sql_u_where_id:         db "' WHERE ID = ", 0
sql_sel_p2c_cat:        db "SELECT category_id FROM ", 0
sql_where_p2c_pid:      db " WHERE post_id = ", 0
sql_ord_catid:          db " ORDER BY category_id", 0
sql_del_p2c1:           db "DELETE FROM ", 0
sql_del_p2c2:           db " WHERE category_id = ", 0
sql_del_p2c3:           db " AND post_id = ", 0
sql_ins_p2c:            db " (post_id, category_id) VALUES (", 0
sql_upd_static1:        db " SET post_parent = ", 0
sql_upd_static2:        db " WHERE post_parent = ", 0
sql_upd_static3:        db " AND post_status = 'static'", 0
sql_del_id_eq:          db " WHERE ID = ", 0
sql_del_cpid_eq:        db " WHERE comment_post_ID = ", 0
sql_sel_cname:          db "SELECT cat_name FROM ", 0
sql_where_catid:        db " WHERE cat_ID=", 0
sql_sel_cid:            db "SELECT cat_ID FROM ", 0
sql_where_cname:        db " WHERE cat_name='", 0
sql_sel_pauth:          db "SELECT post_author FROM ", 0
sql_where_id_q2:        db " WHERE ID = '", 0
sql_sel_dupe1:          db "SELECT comment_ID FROM ", 0
sql_sel_dupe2:          db " WHERE comment_post_ID = '", 0
sql_sel_dupe3:          db "' AND ( comment_author = '", 0
sql_sel_dupe_em:        db "' OR comment_author_email = '", 0
sql_sel_dupe4:          db "' ) AND comment_content = '", 0
sql_sel_flood1:         db "SELECT comment_date_gmt FROM ", 0
sql_sel_flood2:         db " WHERE comment_author_IP = '", 0
sql_sel_flood3:         db "' OR comment_author_email = '", 0
sql_sel_flood4:         db "' ORDER BY comment_date DESC LIMIT 1", 0
sql_ins_comm:           db " (comment_post_ID, comment_author, comment_author_email, comment_author_url, comment_author_IP, comment_date, comment_date_gmt, comment_content, comment_approved, comment_agent, comment_type, user_id) VALUES ('", 0
sql_upd_cs_hold:        db " SET comment_approved='0' WHERE comment_ID='", 0
sql_upd_cs_app:         db " SET comment_approved='1' WHERE comment_ID='", 0
sql_upd_cs_spam:        db " SET comment_approved='spam' WHERE comment_ID='", 0
sql_del_cs:             db " WHERE comment_ID='", 0
sql_sel_cd:             db " WHERE comment_ID = '", 0
sql_and_capp1:          db "' AND comment_approved = '1'", 0
sql_sel_pinged:         db "SELECT pinged FROM ", 0
sql_sel_toping:         db "SELECT to_ping FROM ", 0
sql_upd_pinged:         db " SET pinged = '", 0
sql_where_id_sp:        db "' WHERE ID = ", 0
sql_sep_qq:             db "', '", 0

section .text

; Internal helpers
_fp_get_str:
    test rdi, rdi
    jz str_empty
    call arr_get_cstr
    test rax, rax
    jz str_empty
    mov rdi, rax
    jmp zval_to_str

_fp_get_int:
    test rdi, rdi
    jz .z
    call arr_get_cstr
    test rax, rax
    jz .z
    mov rdi, rax
    jmp zval_to_int
.z:
    xor eax, eax
    ret

; _fp_apply_str_filter(const char *tag_cstr, Str *val) -> Str*
_fp_apply_str_filter:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    mov rdi, rsi
    test rdi, rdi
    jnz .ok
    call str_empty
    mov rdi, rax
.ok:
    call zval_str
    mov rbx, rax
    mov rdi, r12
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

; _buf_app_quoted_sep(StrBuf *b, Str *s) -> appends "', '" then s
_buf_app_qsep:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    lea rsi, [sql_sep_qq]
    call buf_append_cstr
    mov rdi, rbx
    mov rsi, r12
    call buf_append_str
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:8
; int64_t wp_insert_post(PhpArray *postarr)
; ============================================================================
wp_insert_post:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Local slots:
    ; [rsp+0..31]  = StrBuf
    ; [rsp+32]     = postarr
    ; [rsp+40]     = post_author (int)
    ; [rsp+48]     = post_date (Str*)
    ; [rsp+56]     = post_date_gmt (Str*)
    ; [rsp+64]     = post_content (Str*)
    ; [rsp+72]     = post_title (Str*)
    ; [rsp+80]     = post_excerpt (Str*)
    ; [rsp+88]     = post_category (PhpArray*)
    ; [rsp+96]     = post_cat (int)
    ; [rsp+104]    = post_status (Str*)
    ; [rsp+112]    = post_name (Str*)
    ; [rsp+120]    = comment_status (Str*)
    ; [rsp+128]    = ping_status (Str*)
    ; [rsp+136]    = post_parent (int)
    ; [rsp+144]    = post_ID (int)
    ; [rsp+152]    = suffix / scratch
    sub rsp, 168                ; 5 pushes (40) + 8 + 168 = 216 -> wait 216%16=8! Use 160 -> 208 (16-aligned!)
    add rsp, 8                  ; now sub rsp, 160 total

    mov [rsp + 32], rdi
    mov r12, rdi

    ; Extract fields
    mov rdi, r12
    lea rsi, [s_post_title]
    call _fp_get_str
    mov [rsp + 72], rax

    ; $post_name = sanitize_title($post_title)
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov [rsp + 112], rax

    mov rdi, r12
    lea rsi, [s_post_author]
    call _fp_get_int
    mov [rsp + 40], rax

    mov rdi, r12
    lea rsi, [s_post_content]
    call _fp_get_str
    mov [rsp + 64], rax

    mov rdi, r12
    lea rsi, [s_post_excerpt]
    call _fp_get_str
    mov [rsp + 80], rax

    mov rdi, r12
    lea rsi, [s_post_status]
    call _fp_get_str
    mov [rsp + 104], rax

    mov rdi, r12
    lea rsi, [s_post_parent]
    call _fp_get_int
    mov [rsp + 136], rax

    mov rdi, r12
    lea rsi, [s_post_ID]
    call _fp_get_int
    mov [rsp + 144], rax

    ; post_category array
    mov rdi, r12
    lea rsi, [s_post_category]
    call arr_get_cstr
    test rax, rax
    jz .def_cat
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .def_cat
    mov rbx, [rax + ZVAL_VAL]
    cmp qword [rbx + ARR_COUNT], 0
    jne .have_cats
.def_cat:
    call arr_new
    mov rbx, rax
    lea rdi, [s_default_category]
    call str_from_cstr
    mov rdi, rax
    call get_option
    test rax, rax
    jnz .dc_ok
    lea rdi, [s_1]
    call str_from_cstr
.dc_ok:
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
.have_cats:
    mov [rsp + 88], rbx
    mov rdi, rbx
    xor esi, esi
    call arr_get_int
    xor ecx, ecx
    test rax, rax
    jz .set_pcat
    mov rdi, rax
    call zval_to_int
    mov rcx, rax
.set_pcat:
    mov [rsp + 96], rcx

    ; post_date
    mov rdi, r12
    lea rsi, [s_post_date]
    call _fp_get_str
    cmp qword [rax + STR_LEN], 0
    jne .have_pd
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
.have_pd:
    mov [rsp + 48], rax

    ; post_date_gmt
    mov rdi, r12
    lea rsi, [s_post_date_gmt]
    call _fp_get_str
    cmp qword [rax + STR_LEN], 0
    jne .have_pdg
    mov rdi, [rsp + 48]
    call get_gmt_from_date
.have_pdg:
    mov [rsp + 56], rax

    ; comment_status
    mov rdi, r12
    lea rsi, [s_comment_status]
    call _fp_get_str
    cmp qword [rax + STR_LEN], 0
    jne .have_cs
    lea rdi, [s_default_comment_st]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_cs
    call str_empty
.have_cs:
    mov [rsp + 120], rax

    ; ping_status
    mov rdi, r12
    lea rsi, [s_ping_status]
    call _fp_get_str
    cmp qword [rax + STR_LEN], 0
    jne .have_ps
    lea rdi, [s_default_ping_st]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_ps
    call str_empty
.have_ps:
    mov [rsp + 128], rax

    ; Deduplicate post_name when post_status == 'publish'
    lea rdi, [s_publish]
    call str_from_cstr
    mov rdi, [rsp + 104]
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .do_insert

    mov r13, [rsp + 112]        ; current candidate post_name
    mov r14, 2                  ; suffix
.dedup_loop:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_pname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_pname]
    call buf_append_cstr
    mov rdi, r13
    call wpdb_escape
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_and_pub_neq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 144]
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .dedup_done
    ; alt_post_name = orig_post_name . "-" . suffix
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    mov rsi, [rsp + 112]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, '-'
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov r13, rax
    inc r14
    jmp .dedup_loop
.dedup_done:
    mov [rsp + 112], r13

.do_insert:
    lea rdi, [rsp]
    mov rsi, 512
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_ins_posts1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_ins_posts2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 40]         ; post_author
    call buf_append_i64
    lea rdi, [rsp]
    mov rsi, [rsp + 48]         ; post_date
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 56]         ; post_date_gmt
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 48]         ; post_modified
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 56]         ; post_modified_gmt
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 64]         ; post_content
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 72]         ; post_title
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 80]         ; post_excerpt
    call _buf_app_qsep
    lea rdi, [rsp]
    lea rsi, [sql_sep_qq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 96]         ; post_cat
    call buf_append_i64
    lea rdi, [rsp]
    mov rsi, [rsp + 104]        ; post_status
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 112]        ; post_name
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 120]        ; comment_status
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 128]        ; ping_status
    call _buf_app_qsep
    lea rdi, [rsp]
    lea rsi, [sql_sep_qq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 136]        ; post_parent
    call buf_append_i64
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
    mov r14, rax                ; $result
    mov r15, [g_wpdb + WPDB_INSERT_ID] ; $post_ID

    ; Set GUID: UPDATE wp_posts SET guid = get_permalink(post_ID) WHERE ID = 'post_ID'
    mov rdi, r15
    call get_permalink
    mov rdi, rax
    call wpdb_escape
    mov rbx, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_q]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; wp_set_post_cats(1, post_ID, post_category)
    mov rdi, 1
    mov rsi, r15
    mov rdx, [rsp + 88]
    call wp_set_post_cats

    ; if (post_status == 'publish') do_action('publish_post', post_ID)
    lea rdi, [s_publish]
    call str_from_cstr
    mov rdi, [rsp + 104]
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .ret_ins
    mov rdi, r15
    call zval_int
    mov [rsp + 152], rax
    lea rdi, [s_publish_post]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [rsp + 152]
    mov rdx, 1
    call do_action

.ret_ins:
    xor eax, eax
    test r14, r14
    jz .done
    mov rax, r15
.done:
    add rsp, 160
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
; source: wp-includes/functions-post.php:71 (PATCHED Patch 01)
; PhpArray* wp_get_single_post(int64_t postid)
; ============================================================================
wp_get_single_post:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rdi
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_raw]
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
    mov rbx, rax
    mov rdi, 1
    mov rsi, r12
    call wp_get_post_cats
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_post_category]
    mov rdx, rax
    call arr_set_cstr
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:89 (PATCHED Patch 01)
; PhpArray* wp_get_recent_posts(int64_t num)
; ============================================================================
wp_get_recent_posts:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_recent]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_recent]
    call buf_append_cstr
    cmp rbx, 0
    jle .no_lim
    lea rdi, [rsp]
    lea rsi, [sql_limit_sp]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
.no_lim:
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jnz .done
    call arr_new
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:105 (PATCHED Patch 01)
; int64_t wp_update_post(PhpArray *postarr)
; ============================================================================
wp_update_post:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [0..31]=buf, [32]=merged PhpArray*, [40]=ID, [48]=post_category, [56]=rows_affected, [64]=do_action arg

    mov r12, rdi                ; postarr
    mov rdi, r12
    lea rsi, [s_ID]
    call _fp_get_int
    mov [rsp + 40], rax
    mov rdi, rax
    call wp_get_single_post
    test rax, rax
    jnz .have_orig
    call arr_new
.have_orig:
    mov rdi, rax
    call add_magic_quotes
    mov r13, rax                ; original post (escaped)

    ; Merge postarr over original
    mov rdi, r13
    mov rsi, r12
    call arr_merge
    mov [rsp + 32], rax
    mov r14, rax                ; merged

    ; post_category: use postarr's if non-empty array, else original's
    mov rdi, r12
    lea rsi, [s_post_category]
    call arr_get_cstr
    test rax, rax
    jz .use_orig_cat
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .use_orig_cat
    mov rbx, [rax + ZVAL_VAL]
    cmp qword [rbx + ARR_COUNT], 0
    jne .have_cat
.use_orig_cat:
    mov rdi, r13
    lea rsi, [s_post_category]
    call arr_get_cstr
    test rax, rax
    jz .empty_cat
    mov rbx, [rax + ZVAL_VAL]
    jmp .have_cat
.empty_cat:
    call arr_new
    mov rbx, rax
.have_cat:
    mov [rsp + 48], rbx
    mov rdi, rbx
    xor esi, esi
    call arr_get_int
    xor r15d, r15d
    test rax, rax
    jz .have_cat0
    mov rdi, rax
    call zval_to_int
    mov r15, rax                ; (int) post_category[0]
.have_cat0:

    ; Build UPDATE SQL
    lea rdi, [rsp]
    mov rsi, 512
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_post_set]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_post_content]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_title]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_post_title]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_cat]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_u_status]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_post_status]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_date]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_post_date]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_dategmt]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_post_date_gmt]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_mod]
    call buf_append_cstr
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_modgmt]
    call buf_append_cstr
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    call current_time
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_exc]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_post_excerpt]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_ping]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_ping_status]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_comm]
    call buf_append_cstr
    mov rdi, r14
    lea rsi, [s_comment_status]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_u_where_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 40]
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    mov rax, [g_wpdb + WPDB_ROWS_AFFECTED]
    mov [rsp + 56], rax

    mov rdi, 1
    mov rsi, [rsp + 40]
    mov rdx, [rsp + 48]
    call wp_set_post_cats

    mov rdi, [rsp + 40]
    call zval_int
    mov [rsp + 64], rax
    lea rdi, [s_edit_post]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [rsp + 64]
    mov rdx, 1
    call do_action

    mov rax, [rsp + 56]
    add rsp, BUF_SIZE + 48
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
; source: wp-includes/functions-post.php:153 (PATCHED Patch 01)
; PhpArray* wp_get_post_cats(int64_t blog_id, int64_t post_ID)
; ============================================================================
wp_get_post_cats:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rsi                ; post_ID
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_p2c_cat]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_p2c_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_ord_catid]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    test rax, rax
    jnz .uniq
    call arr_new
    jmp .done
.uniq:
    mov rdi, rax
    call arr_unique
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:170 (PATCHED Patch 01)
; int64_t wp_set_post_cats(int64_t blog_id, int64_t post_ID, PhpArray *post_categories)
; ============================================================================
wp_set_post_cats:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32]=old_cats, [40]=new_cats

    mov r12, rsi                ; post_ID
    mov r13, rdx                ; post_categories

    ; Normalize post_categories -> array of unique ints
    call arr_new
    mov r14, rax
    test r13, r13
    jz .def_cat
    cmp qword [r13 + ARR_COUNT], 0
    je .def_cat
    mov rbx, [r13 + ARR_HEAD]
.int_loop:
    test rbx, rbx
    jz .uniq_new
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_int
    mov rdi, rax
    call zval_int
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .int_loop

.def_cat:
    lea rdi, [s_default_category]
    call str_from_cstr
    mov rdi, rax
    call get_option
    mov rcx, 1
    test rax, rax
    jz .push_dc
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rcx, rax
.push_dc:
    mov rdi, rcx
    call zval_int
    mov rdi, r14
    mov rsi, rax
    call arr_push

.uniq_new:
    mov rdi, r14
    call arr_unique
    mov [rsp + 40], rax

    ; Fetch old categories
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_p2c_cat]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_p2c_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    test rax, rax
    jnz .norm_old
    call arr_new
    jmp .have_old
.norm_old:
    ; Convert old to int ZVals for clean arr_diff
    mov r13, rax
    call arr_new
    mov r14, rax
    mov rbx, [r13 + ARR_HEAD]
.old_int:
    test rbx, rbx
    jz .old_uniq
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_int
    mov rdi, rax
    call zval_int
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .old_int
.old_uniq:
    mov rdi, r14
    call arr_unique
.have_old:
    mov [rsp + 32], rax

    ; Delete removed categories: array_diff(old, new)
    mov rdi, [rsp + 32]
    mov rsi, [rsp + 40]
    call arr_diff
    mov r15, [rax + ARR_HEAD]
.del_loop:
    test r15, r15
    jz .add_phase
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_int
    mov rbx, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c3]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    mov r15, [r15 + ENTRY_NEXT]
    jmp .del_loop

.add_phase:
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 32]
    call arr_diff
    mov r15, [rax + ARR_HEAD]
.add_loop:
    test r15, r15
    jz .done
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_int
    mov rbx, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_ins_posts1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_ins_p2c]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    mov r15, [r15 + ENTRY_NEXT]
    jmp .add_loop

.done:
    mov eax, 1
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:222
; PhpArray* wp_delete_post(int64_t postid)
; ============================================================================
wp_delete_post:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_id_eq]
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
    mov r13, rax                ; $post

    ; If 'static' == post_status, reparent child pages
    mov rdi, r13
    lea rsi, [s_post_status]
    call _fp_get_str
    mov rbx, rax
    lea rdi, [s_static]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .del_rows
    mov rdi, r13
    lea rsi, [s_post_parent]
    call _fp_get_int
    mov rbx, rax
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_static1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_upd_static2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_upd_static3]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.del_rows:
    ; DELETE FROM wp_posts WHERE ID = $postid
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_id_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE FROM wp_comments WHERE comment_post_ID = $postid
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_cpid_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE FROM wp_post2cat WHERE post_id = $postid
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_p2c_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE FROM wp_postmeta WHERE post_id = $postid
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_p2c_pid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rax, r13
.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:253-338
; get_cat_name, get_cat_ID, get_author_name, get_extended, trackback_url_list
; ============================================================================
get_cat_name:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_cname]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_catid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    add rsp, BUF_SIZE
    pop rbx
    ret

; PATCHED Patch 01
get_cat_ID:
    push rbx
    sub rsp, BUF_SIZE
    test rdi, rdi
    jnz .has_n
    lea rdi, [s_General]
    call str_from_cstr
    mov rdi, rax
.has_n:
    call wpdb_escape
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_cid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_cname]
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
    jz .def1
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .done
.def1:
    mov eax, 1
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

get_author_name:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    call get_userdata
    test rax, rax
    jz .empty
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_user_idmode]
    call _fp_get_str
    mov rbx, rax

    lea rdi, [s_login]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_fn
    mov rdi, r12
    lea rsi, [s_user_login]
    call _fp_get_str
    jmp .done
.chk_fn:
    lea rdi, [s_firstname]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_ln
    mov rdi, r12
    lea rsi, [s_user_firstname]
    call _fp_get_str
    jmp .done
.chk_ln:
    lea rdi, [s_lastname]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_fl
    mov rdi, r12
    lea rsi, [s_user_lastname]
    call _fp_get_str
    jmp .done
.chk_fl:
    lea rdi, [s_namefl]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_lf
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    mov rdi, r12
    lea rsi, [s_user_firstname]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    mov rdi, r12
    lea rsi, [s_user_lastname]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    jmp .done
.chk_lf:
    lea rdi, [s_namelf]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .def_nick
    lea rdi, [rsp]
    mov rsi, 64
    call buf_init
    mov rdi, r12
    lea rsi, [s_user_lastname]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ' '
    call buf_append_byte
    mov rdi, r12
    lea rsi, [s_user_firstname]
    call _fp_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    jmp .done
.def_nick:
    mov rdi, r12
    lea rsi, [s_user_nickname]
    call _fp_get_str
    jmp .done
.empty:
    call str_empty
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-post.php:304
; PhpArray* get_extended(Str *post)
get_extended:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jnz .ok
    call str_empty
    mov r12, rax
.ok:
    lea rdi, [s_more_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, 2
    call str_explode
    mov r13, rax

    lea rdi, [s_pat_trim_ext]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r14, rax
    lea rdi, [s_bref1]
    call str_from_cstr
    mov rbx, rax

    ; main = parts[0]
    mov rdi, r13
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, r14
    mov rsi, rbx
    mov rdx, rax
    xor ecx, ecx
    call regex_replace
    push rax                    ; main

    ; extended = parts[1] (or '')
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jnz .has_ext
    call str_empty
    jmp .got_ext
.has_ext:
    mov rdi, rax
    call zval_to_str
    mov rdi, r14
    mov rsi, rbx
    mov rdx, rax
    xor ecx, ecx
    call regex_replace
.got_ext:
    mov r12, rax                ; extended

    call arr_new
    mov r13, rax
    pop rdi                     ; main
    call zval_str
    mov rdi, r13
    lea rsi, [s_main]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r12
    call zval_str
    mov rdi, r13
    lea rsi, [s_extended]
    mov rdx, rax
    call arr_set_cstr

    mov rax, r13
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/functions-post.php:317
trackback_url_list:
    test rdi, rdi
    jz .ret_void
    cmp qword [rdi + STR_LEN], 0
    je .ret_void
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; tb_list
    mov r13, rsi                ; post_id
    mov rdi, r13
    call wp_get_single_post
    test rax, rax
    jz .done
    mov r14, rax

    mov rdi, r14
    lea rsi, [s_post_excerpt]
    call _fp_get_str
    cmp qword [rax + STR_LEN], 0
    jne .got_ex
    mov rdi, r14
    lea rsi, [s_post_content]
    call _fp_get_str
.got_ex:
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov r15, rax
    cmp qword [r15 + STR_LEN], 255
    jle .ex_ok
    mov rdi, r15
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
    mov r15, rax
.ex_ok:
    mov rdi, r14
    lea rsi, [s_post_title]
    call _fp_get_str
    mov rdi, rax
    call str_stripslashes
    mov r14, rax                ; title

    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov rbx, [rax + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .done
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    mov rsi, r14
    mov rdx, r15
    mov rcx, r13
    call trackback
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_void:
    ret

; ============================================================================
; source: wp-includes/functions-post.php:346-409
; User Capability Functions
; ============================================================================
user_can_create_post:
    call get_userdata
    test rax, rax
    jz .no
    mov rdi, rax
    lea rsi, [s_user_level]
    call _fp_get_int
    cmp rax, 1
    setg al
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

user_can_create_draft:
    call get_userdata
    test rax, rax
    jz .no
    mov rdi, rax
    lea rsi, [s_user_level]
    call _fp_get_int
    cmp rax, 1
    setge al
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

user_can_edit_post:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; user_id
    mov r13, rsi                ; post_id

    mov rdi, r12
    call get_userdata
    mov r14, rax                ; author_data
    mov rdi, r14
    lea rsi, [s_user_level]
    call _fp_get_int
    mov rbx, rax                ; author_level

    ; if (author_level >= 10) return true
    cmp rbx, 10
    jge .yes

    mov rdi, r13
    call get_post
    mov r15, rax                ; post
    mov rdi, r15
    lea rsi, [s_post_author]
    call _fp_get_int
    mov rdi, rax
    call get_userdata
    mov r13, rax                ; post_author_data

    mov rdi, r13
    lea rsi, [s_user_level]
    call _fp_get_int
    ; if (author_level > post_author_level) return true
    cmp rbx, rax
    jg .yes

    ; if (user_id == post_author_data->ID && !(post_status == 'publish' && author_level < 2))
    mov rdi, r13
    lea rsi, [s_ID]
    call _fp_get_int
    cmp r12, rax
    jne .no

    cmp rbx, 2
    jge .yes
    mov rdi, r15
    lea rsi, [s_post_status]
    call _fp_get_str
    mov r14, rax
    lea rdi, [s_publish]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .yes
.no:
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

user_can_delete_post:
    jmp user_can_edit_post

user_can_set_post_date:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    call get_userdata
    test rax, rax
    jz .no
    mov rdi, rax
    lea rsi, [s_user_level]
    call _fp_get_int
    cmp rax, 4
    jle .no
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call user_can_create_post
    pop r13
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

user_can_edit_post_date:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    call get_userdata
    test rax, rax
    jz .no
    mov rdi, rax
    lea rsi, [s_user_level]
    call _fp_get_int
    cmp rax, 4
    jle .no
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call user_can_edit_post
    pop r13
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

user_can_edit_post_comments:
    jmp user_can_edit_post

user_can_delete_post_comments:
    jmp user_can_edit_post_comments

user_can_edit_user:
    push rbx
    push r12
    push r13
    mov r12, rsi
    call get_userdata
    mov rbx, rax                ; user
    mov rdi, r12
    call get_userdata
    mov r13, rax                ; other
    mov rdi, rbx
    lea rsi, [s_user_level]
    call _fp_get_int
    mov r12, rax                ; user_level
    cmp r12, 8
    jg .yes
    mov rdi, r13
    lea rsi, [s_user_level]
    call _fp_get_int
    cmp r12, rax
    jg .yes
    mov rdi, rbx
    lea rsi, [s_ID]
    call _fp_get_int
    mov r12, rax
    mov rdi, r13
    lea rsi, [s_ID]
    call _fp_get_int
    cmp r12, rax
    je .yes
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.yes:
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:411
; int64_t wp_blacklist_check(author, email, url, comment, ip, ua)
; ============================================================================
wp_blacklist_check:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 96      ; [0..31]=buf, [32..79]=6 args, [80..127]=6 zvals for do_action

    mov [rsp + 32], rdi         ; author
    mov [rsp + 40], rsi         ; email
    mov [rsp + 48], rdx         ; url
    mov [rsp + 56], rcx         ; comment
    mov [rsp + 64], r8          ; ip
    mov [rsp + 72], r9          ; ua

    ; Ensure non-null Str* for all 6 args
    xor ebx, ebx
.norm_a:
    cmp rbx, 6
    je .do_act
    mov rdi, [rsp + 32 + rbx*8]
    test rdi, rdi
    jnz .wrap_a
    call str_empty
    mov [rsp + 32 + rbx*8], rax
    mov rdi, rax
.wrap_a:
    call zval_str
    mov [rsp + 80 + rbx*8], rax
    inc rbx
    jmp .norm_a

.do_act:
    lea rdi, [s_wp_bl_act]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [rsp + 80]
    mov rdx, 6
    call do_action

    ; Check encoded ASCII entities &#(\d+); in comment . author . url
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str
    lea rdi, [rsp]
    mov rsi, [rsp + 48]
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    mov r12, rax

    call arr_new
    mov r13, rax
    lea rdi, [s_pat_ascii_ent]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    test rax, rax
    jle .chk_keys
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    mov rbx, [rax + ZVAL_VAL]
    mov rbx, [rbx + ARR_HEAD]
.ent_loop:
    test rbx, rbx
    jz .chk_keys
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_int
    cmp rax, 128
    jl .ret_true
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .ent_loop

.chk_keys:
    lea rdi, [s_blacklist_keys]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .ret_false
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .ret_false
    mov r12, rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov r13, [rax + ARR_HEAD]

.wloop:
    test r13, r13
    jz .ret_false
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .wnext
    mov rdi, rax
    mov esi, '#'
    call regex_quote
    mov r14, rax

    ; pattern = "#" . word . "#i"
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    mov esi, '#'
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp]
    mov esi, '#'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, 'i'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .wnext
    mov r15, rax

    ; Test all 6 fields
    xor ebx, ebx
.f_loop:
    cmp rbx, 6
    je .wnext
    mov rdi, r15
    mov rsi, [rsp + 32 + rbx*8]
    xor edx, edx
    call regex_match
    test rax, rax
    jnz .ret_true
    inc rbx
    jmp .f_loop

.wnext:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .wloop

.ret_true:
    mov eax, 1
    add rsp, BUF_SIZE + 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, BUF_SIZE + 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:466 (PATCHED Patch 01)
; int64_t wp_new_comment(PhpArray *commentdata)
; ============================================================================
wp_new_comment:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Frame (208 bytes, 16-aligned with 5 pushes + ret):
    ; [0..31]  = StrBuf
    ; [32]     = comment_post_ID (int)
    ; [40]     = user_id (int)
    ; [48]     = author (Str*)
    ; [56]     = email (Str*)
    ; [64]     = url (Str*)
    ; [72]     = comment (Str*)
    ; [80]     = user_ip (Str*)
    ; [88]     = user_agent (Str*)
    ; [96]     = comment_type (Str*)
    ; [104]    = now (Str*)
    ; [112]    = now_gmt (Str*)
    ; [120]    = author_sql
    ; [128]    = email_sql
    ; [136]    = url_sql
    ; [144]    = comment_sql
    ; [152]    = user_ip_sql
    ; [160]    = user_agent_sql
    ; [168]    = comment_type_sql
    ; [176]    = approved (ZVal*)
    ; [184]    = comment_id (int)
    ; [192..207] = do_action args (2 ZVal*)
    sub rsp, 208

    ; $commentdata = apply_filters('preprocess_comment', $commentdata)
    call zval_array
    mov rbx, rax
    lea rdi, [s_preprocess_comment]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov r12, [rax + ZVAL_VAL]   ; commentdata PhpArray*

    mov rdi, r12
    lea rsi, [s_comment_post_ID]
    call _fp_get_int
    mov [rsp + 32], rax

    ; user_id = (int) apply_filters('pre_user_id', user_ID)
    mov rdi, r12
    lea rsi, [s_user_ID]
    call _fp_get_int
    mov rdi, rax
    call zval_int
    mov rbx, rax
    lea rdi, [s_pre_user_id]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_int
    mov [rsp + 40], rax

    ; Filter author, email, url, comment
    mov rdi, r12
    lea rsi, [s_comment_author]
    call _fp_get_str
    lea rdi, [s_pre_ca_name]
    mov rsi, rax
    call _fp_apply_str_filter
    mov [rsp + 48], rax

    mov rdi, r12
    lea rsi, [s_comment_author_email]
    call _fp_get_str
    lea rdi, [s_pre_ca_email]
    mov rsi, rax
    call _fp_apply_str_filter
    mov [rsp + 56], rax

    mov rdi, r12
    lea rsi, [s_comment_author_url]
    call _fp_get_str
    lea rdi, [s_pre_ca_url]
    mov rsi, rax
    call _fp_apply_str_filter
    mov [rsp + 64], rax

    mov rdi, r12
    lea rsi, [s_comment_content]
    call _fp_get_str
    lea rdi, [s_pre_c_content]
    mov rsi, rax
    call _fp_apply_str_filter
    lea rdi, [s_post_c_text]
    mov rsi, rax
    call _fp_apply_str_filter
    lea rdi, [s_c_presave]
    mov rsi, rax
    call _fp_apply_str_filter
    mov [rsp + 72], rax

    mov rdi, r12
    lea rsi, [s_comment_type]
    call _fp_get_str
    mov [rsp + 96], rax

    ; user_ip & user_agent from $_SERVER
    mov rdi, [g_SERVER]
    lea rsi, [s_REMOTE_ADDR]
    call _fp_get_str
    lea rdi, [s_pre_c_ip]
    mov rsi, rax
    call _fp_apply_str_filter
    mov [rsp + 80], rax

    mov rdi, [g_SERVER]
    lea rsi, [s_HTTP_USER_AGENT]
    call _fp_get_str
    lea rdi, [s_pre_c_ua]
    mov rsi, rax
    call _fp_apply_str_filter
    mov [rsp + 88], rax

    ; now & now_gmt
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rbx, rax
    mov rdi, rbx
    xor esi, esi
    call current_time
    mov [rsp + 104], rax
    mov rdi, rbx
    mov rsi, 1
    call current_time
    mov [rsp + 112], rax

    ; Patch 01: unslash-then-escape all 7 string fields
    mov rdi, [rsp + 48]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 120], rax

    mov rdi, [rsp + 56]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 128], rax

    mov rdi, [rsp + 64]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 136], rax

    mov rdi, [rsp + 72]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 144], rax

    mov rdi, [rsp + 80]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 152], rax

    mov rdi, [rsp + 88]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 160], rax

    mov rdi, [rsp + 96]
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov [rsp + 168], rax

    ; Duplicate check
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_dupe1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_sel_dupe2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_sel_dupe3]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 120]
    call buf_append_str
    mov rax, [rsp + 56]
    cmp qword [rax + STR_LEN], 0
    je .no_em_dupe
    lea rdi, [rsp]
    lea rsi, [sql_sel_dupe_em]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 128]
    call buf_append_str
.no_em_dupe:
    lea rdi, [rsp]
    lea rsi, [sql_sel_dupe4]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 144]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .chk_flood
    lea rdi, [s_err_dupe_comment]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call http_echo
    xor edi, edi
    call wp_die_abort

.chk_flood:
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_sel_flood1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_sel_flood2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 152]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_sel_flood3]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 128]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_sel_flood4]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .chk_approval
    mov r13, rax                ; lasttime
    lea rdi, [s_U]
    call str_from_cstr
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r13
    xor edx, edx
    call mysql2date
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax                ; time_lastcomment
    mov rdi, rbx
    mov rsi, [rsp + 112]
    xor edx, edx
    call mysql2date
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r15, rax                ; time_newcomment
    sub rax, r14
    cmp rax, 15
    jge .chk_approval
    mov rdi, r14
    call zval_int
    mov [rsp + 192], rax
    mov rdi, r15
    call zval_int
    mov [rsp + 200], rax
    lea rdi, [s_comment_flood]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [rsp + 192]
    mov rdx, 2
    call do_action
    lea rdi, [s_err_flood]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call http_echo
    xor edi, edi
    call wp_die_abort

.chk_approval:
    ; Check if logged-in post author or level >= 9
    mov r13, [rsp + 40]         ; user_id
    test r13, r13
    jz .guest_check
    mov rdi, r13
    call get_userdata
    test rax, rax
    jz .guest_check
    mov r14, rax                ; userdata
    mov rdi, r14
    lea rsi, [s_user_level]
    call _fp_get_int
    cmp rax, 9
    jge .auto_approve
    ; Check post_author == user_id
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_sel_pauth]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_q2]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .guest_check
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp rax, r13
    jne .guest_check
.auto_approve:
    mov rdi, 1
    call zval_int
    mov [rsp + 176], rax
    jmp .flt_approved

.guest_check:
    ; check_comment(author, email, url, comment, user_ip, user_agent, comment_type)
    ; 7th arg on stack!
    sub rsp, 16
    mov rax, [rsp + 16 + 96]
    mov [rsp], rax
    mov rdi, [rsp + 16 + 48]
    mov rsi, [rsp + 16 + 56]
    mov rdx, [rsp + 16 + 64]
    mov rcx, [rsp + 16 + 72]
    mov r8, [rsp + 16 + 80]
    mov r9, [rsp + 16 + 88]
    call check_comment
    add rsp, 16
    mov rdi, rax
    call zval_int
    mov [rsp + 176], rax

    mov rdi, [rsp + 48]
    mov rsi, [rsp + 56]
    mov rdx, [rsp + 64]
    mov rcx, [rsp + 72]
    mov r8, [rsp + 80]
    mov r9, [rsp + 88]
    call wp_blacklist_check
    test rax, rax
    jz .flt_approved
    lea rdi, [s_spam]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov [rsp + 176], rax

.flt_approved:
    lea rdi, [s_pre_c_approved]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 176]
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov [rsp + 176], rax

    ; INSERT INTO wp_comments ...
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call wpdb_escape
    mov r13, rax                ; approved_sql

    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [sql_ins_posts1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_ins_comm]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_i64
    lea rdi, [rsp]
    mov rsi, [rsp + 120]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 128]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 136]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 152]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 104]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 112]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 144]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, r13
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 160]
    call _buf_app_qsep
    lea rdi, [rsp]
    mov rsi, [rsp + 168]
    call _buf_app_qsep
    lea rdi, [rsp]
    lea rsi, [sql_sep_qq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 40]
    call buf_append_i64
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
    mov r14, rax                ; $result
    mov r15, [g_wpdb + WPDB_INSERT_ID]
    mov [rsp + 184], r15

    ; do_action('comment_post', comment_id, approved)
    mov rdi, r15
    call zval_int
    mov [rsp + 192], rax
    mov rax, [rsp + 176]
    mov [rsp + 200], rax
    lea rdi, [s_comment_post_act]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [rsp + 192]
    mov rdx, 2
    call do_action

    ; Notifications if not 'spam'
    mov rdi, [rsp + 176]
    call zval_to_str
    mov rbx, rax
    lea rdi, [s_spam]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ret_res

    lea rdi, [s_0]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_notify_auth
    mov rdi, r15
    call wp_notify_moderator
    jmp .ret_res
.chk_notify_auth:
    lea rdi, [s_comments_notify]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .ret_res
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .ret_res
    mov rdi, r15
    mov rsi, [rsp + 96]
    call wp_notify_postauthor

.ret_res:
    mov rax, r14
    add rsp, 208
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
; source: wp-includes/functions-post.php (comment approval helper)
; ZVal* wp_allow_comment(PhpArray *commentdata) -> ZVal* (1, 0, or "spam")
; ============================================================================
wp_allow_comment:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64
    mov r12, rdi
    test r12, r12
    jz .ret_0

    mov rdi, r12
    lea rsi, [s_comment_author]
    call _fp_get_str
    mov [rsp + 0], rax
    mov rdi, r12
    lea rsi, [s_comment_author_email]
    call _fp_get_str
    mov [rsp + 8], rax
    mov rdi, r12
    lea rsi, [s_comment_author_url]
    call _fp_get_str
    mov [rsp + 16], rax
    mov rdi, r12
    lea rsi, [s_comment_content]
    call _fp_get_str
    mov [rsp + 24], rax
    mov rdi, [g_SERVER]
    lea rsi, [s_REMOTE_ADDR]
    call _fp_get_str
    mov [rsp + 32], rax
    mov rdi, [g_SERVER]
    lea rsi, [s_HTTP_USER_AGENT]
    call _fp_get_str
    mov [rsp + 40], rax
    mov rdi, r12
    lea rsi, [s_comment_type]
    call _fp_get_str
    mov [rsp + 48], rax

    ; Check blacklist first -> "spam"
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    mov rdx, [rsp + 16]
    mov rcx, [rsp + 24]
    mov r8, [rsp + 32]
    mov r9, [rsp + 40]
    call wp_blacklist_check
    test rax, rax
    jz .chk_c
    lea rdi, [s_spam]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    jmp .done
.chk_c:
    sub rsp, 16
    mov rax, [rsp + 16 + 48]
    mov [rsp], rax
    mov rdi, [rsp + 16 + 0]
    mov rsi, [rsp + 16 + 8]
    mov rdx, [rsp + 16 + 16]
    mov rcx, [rsp + 16 + 24]
    mov r8, [rsp + 16 + 32]
    mov r9, [rsp + 16 + 40]
    call check_comment
    add rsp, 16
    mov rdi, rax
    call zval_int
    jmp .done
.ret_0:
    xor edi, edi
    call zval_int
.done:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/comment-functions.php:583
; int64_t wp_set_comment_status(int64_t comment_id, Str *comment_status)
; ============================================================================
wp_set_comment_status:
    test rsi, rsi
    jz .ret_zero
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32..47]=action args
    mov r12, rdi                ; comment_id
    mov r13, rsi                ; comment_status

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init

    lea rdi, [s_hold]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_app
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_cs_hold]
    call buf_append_cstr
    jmp .finish_q

.chk_app:
    lea rdi, [s_approve]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_spam
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_cs_app]
    call buf_append_cstr
    jmp .finish_q

.chk_spam:
    lea rdi, [s_spam]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .chk_del
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_cs_spam]
    call buf_append_cstr
    jmp .finish_q

.chk_del:
    lea rdi, [s_delete]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .fail
    lea rdi, [rsp]
    lea rsi, [sql_del_p2c1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_cs]
    call buf_append_cstr

.finish_q:
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_lim1_q]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    test rax, rax
    jz .fail

    mov rdi, r12
    call zval_int
    mov [rsp + 32], rax
    mov rdi, r13
    call zval_str
    mov [rsp + 40], rax
    lea rdi, [s_wp_set_cs_act]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [rsp + 32]
    mov rdx, 2
    call do_action

    mov eax, 1
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
.ret_zero:
    xor eax, eax
    ret

; int64_t wp_delete_comment(int64_t comment_id)
wp_delete_comment:
    push rbx
    mov rbx, rdi
    lea rdi, [s_delete]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call wp_set_comment_status
    pop rbx
    ret

; ============================================================================
; source: wp-includes/comment-functions.php:388
; PhpArray* get_commentdata(int64_t comment_ID, int64_t no_cache, int64_t include_unapproved)
; ============================================================================
get_commentdata:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi                ; comment_ID
    mov r13, rdx                ; include_unapproved
    test rsi, rsi
    jnz .from_db
    mov rax, [g_comment]
    test rax, rax
    jnz .done
.from_db:
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_id]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_sel_cd]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    test r13, r13
    jnz .no_app_filter
    lea rdi, [rsp]
    lea rsi, [sql_and_capp1]
    call buf_append_cstr
    jmp .exec
.no_app_filter:
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
.exec:
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    xor edx, edx
    call wpdb_get_row
.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-post.php:579-622
; get_pung, get_enclosed, get_to_ping, add_ping
; ============================================================================
get_pung:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_pinged]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_id_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .tr
    call str_empty
.tr:
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rbx, rax
    lea rdi, [s_pat_ws]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, -1
    xor ecx, ecx
    call regex_split
    add rsp, BUF_SIZE
    pop rbx
    ret

get_enclosed:
    push rbx
    push r12
    push r13
    call get_post_custom
    mov r12, rax
    call arr_new
    mov r13, rax                ; pung
    test r12, r12
    jz .done
    mov rdi, r12
    lea rsi, [s_enclosure]
    call arr_get_cstr
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov rbx, [rax + ZVAL_VAL]
    mov rbx, [rbx + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .done
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    push rax
    lea rdi, [s_nl]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .next
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
.next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret

get_to_ping:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_toping]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_del_id_eq]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .tr
    call str_empty
.tr:
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rbx, rax
    lea rdi, [s_pat_ws]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, -1
    mov rcx, PREG_SPLIT_NO_EMPTY
    call regex_split
    add rsp, BUF_SIZE
    pop rbx
    ret

add_ping:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi                ; post_id
    mov r13, rsi                ; uri
    call get_pung
    mov rbx, rax
    mov rdi, r13
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call str_implode
    mov rdi, rax
    call wpdb_escape
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_upd_guid1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_upd_pinged]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_id_sp]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret
