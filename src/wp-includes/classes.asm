; ============================================================================
; src/wp-includes/classes.asm — WPASM 1.5.2 (PATCHED) Core Classes
; Port of reference/wp-patched/wp-includes/classes.php
;   - WP_Query + global Loop wrappers (have_posts, the_post, rewind_posts,
;     query_posts, setup_postdata)
;   - WP_Rewrite (permastructs, generate_rewrite_rules, wp_rewrite_rules,
;     mod_rewrite_rules)
;   - retrospam_mgr (retrospam_move_spam [PATCHED (int) cast])
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_CLASSES
%include "wp_api.inc"

section .rodata
; Query var keys
k_m:                db "m", 0
k_p:                db "p", 0
k_name:             db "name", 0
k_hour:             db "hour", 0
k_minute:           db "minute", 0
k_second:           db "second", 0
k_year:             db "year", 0
k_monthnum:         db "monthnum", 0
k_day:              db "day", 0
k_static:           db "static", 0
k_pagename:         db "pagename", 0
k_page_id:          db "page_id", 0
k_s:                db "s", 0
k_search_terms:     db "search_terms", 0
k_exact:            db "exact", 0
k_sentence:         db "sentence", 0
k_w:                db "w", 0
k_cat:              db "cat", 0
k_category_name:    db "category_name", 0
k_author:           db "author", 0
k_author_name:      db "author_name", 0
k_feed:             db "feed", 0
k_tb:               db "tb", 0
k_error:            db "error", 0
k_paged:            db "paged", 0
k_page:             db "page", 0
k_comments_popup:   db "comments_popup", 0
k_posts_per_page:   db "posts_per_page", 0
k_posts_per_arch:   db "posts_per_archive_page", 0
k_what_to_show:     db "what_to_show", 0
k_showposts:        db "showposts", 0
k_nopaging:         db "nopaging", 0
k_order:            db "order", 0
k_orderby:          db "orderby", 0
k_posts_per_rss:    db "posts_per_rss", 0
k_PHP_SELF:         db "PHP_SELF", 0
k_ID:               db "ID", 0
k_post_status:      db "post_status", 0
k_post_author:      db "post_author", 0
k_post_date:        db "post_date", 0
k_post_content:     db "post_content", 0
k_permalink_struct: db "permalink_structure", 0
k_category_base:    db "category_base", 0
k_page_uris:        db "page_uris", 0
k_siteurl:          db "siteurl", 0
k_home:             db "home", 0
k_path:             db "path", 0

; Common literal strings
s_zero:             db "0", 0
s_404:              db "404", 0
s_dash:             db "-", 0
s_slash:            db "/", 0
s_space:            db " ", 0
s_comma:            db ",", 0
s_dquote:           db '"', 0
s_pct:              db "%", 0
s_pct2F:            db "%2F", 0
s_pipe:             db "|", 0
s_qmark:            db "?", 0
s_amp:              db "&", 0
s_dollar:           db "$", 0
s_lbrack:           db "[", 0
s_rbrack:           db "]", 0
s_wp_admin_sl:      db "wp-admin/", 0
s_posts:            db "posts", 0
s_days:             db "days", 0
s_ASC:              db "ASC", 0
s_DESC:             db "DESC", 0
s_date:             db "date", 0
s_author:           db "author", 0
s_category:         db "category", 0
s_title:            db "title", 0
s_post_php:         db "post.php", 0
s_edit_php:         db "edit.php", 0
s_publish:          db "publish", 0
s_draft:            db "draft", 0
s_private:          db "private", 0
s_DISTINCT:         db "DISTINCT", 0
s_gmdate_fmt:       db "Y-m-d H:i:59", 0
s_dmy_fmt:          db "d.m.y", 0
s_m_fmt:            db "m", 0
s_eq_op:            db "=", 0
s_neq_op:           db "!=", 0
s_AND:              db "AND", 0
s_OR:               db "OR", 0
s_post_pfx:         db "post_", 0
s_comma_post_pfx:   db ",post_", 0
s_nextpage:         db "<!--nextpage-->", 0
s_nl_nextpage_nl:   db 10, "<!--nextpage-->", 10, 0
s_nl_nextpage:      db 10, "<!--nextpage-->", 0
s_nextpage_nl:      db "<!--nextpage-->", 10, 0

; Hook names
h_parse_query:      db "parse_query", 0
h_posts_where:      db "posts_where", 0
h_posts_join:       db "posts_join", 0
h_posts_where_pg:   db "posts_where_paged", 0
h_posts_join_pg:    db "posts_join_paged", 0
h_posts_orderby:    db "posts_orderby", 0
h_the_posts:        db "the_posts", 0
h_post_rw_rules:    db "post_rewrite_rules", 0
h_date_rw_rules:    db "date_rewrite_rules", 0
h_root_rw_rules:    db "root_rewrite_rules", 0
h_comm_rw_rules:    db "comments_rewrite_rules", 0
h_srch_rw_rules:    db "search_rewrite_rules", 0
h_cat_rw_rules:     db "category_rewrite_rules", 0
h_auth_rw_rules:    db "author_rewrite_rules", 0
h_page_rw_rules:    db "page_rewrite_rules", 0
h_gen_rw_rules:     db "generate_rewrite_rules", 0
h_rw_rules_arr:     db "rewrite_rules_array", 0
h_mod_rw_rules:     db "mod_rewrite_rules", 0
h_rw_rules:         db "rewrite_rules", 0

; Regex patterns
re_non_digits:      db "|[^0-9]|", 0
re_comma_spaces:    db "/, +/", 0
re_cat_split:       db "/[,\s]+/", 0
re_nextpage:        db "/<!--nextpage-->/", 0
re_percent_tok:     db "/%.+?%/", 0
re_multi_slash:     db "#/+#", 0
re_lead_slash:      db "|^/+|", 0

; SQL fragments
sql_and_year_eq:    db " AND YEAR(post_date)=", 0
sql_and_month_eq:   db " AND MONTH(post_date)=", 0
sql_and_dom_eq:     db " AND DAYOFMONTH(post_date)=", 0
sql_and_hour_eq:    db " AND HOUR(post_date)=", 0
sql_and_min_eq:     db " AND MINUTE(post_date)=", 0
sql_and_sec_eq:     db " AND SECOND(post_date)=", 0
sql_and_hour_q:     db " AND HOUR(post_date)='", 0
sql_and_min_q:      db " AND MINUTE(post_date)='", 0
sql_and_sec_q:      db " AND SECOND(post_date)='", 0
sql_and_year_q:     db " AND YEAR(post_date)='", 0
sql_and_month_q:    db " AND MONTH(post_date)='", 0
sql_and_dom_q:      db " AND DAYOFMONTH(post_date)='", 0
sql_and_week_q:     db " AND WEEK(post_date, 1)='", 0
sql_and_pname_q:    db " AND post_name = '", 0
sql_and_id_eq:      db " AND ID = ", 0
sql_squote:         db "'", 0
sql_and_lp:         db " AND (", 0
sql_s_tlike:        db "((post_title LIKE '", 0
sql_s_clike:        db "') OR (post_content LIKE '", 0
sql_s_end_term:     db "'))", 0
sql_s_and_tlike:    db " AND ((post_title LIKE '", 0
sql_s_or_full1:     db " OR (post_title LIKE '", 0
sql_s_or_full2:     db "') OR (post_content LIKE '", 0
sql_s_or_full3:     db "'))", 0
sql_s_sent1:        db " AND ((post_title LIKE '", 0
sql_left_join:      db " LEFT JOIN ", 0
sql_on_lp:          db " ON (", 0
sql_dot_id_eq:      db ".ID = ", 0
sql_dot_post_id_rp: db ".post_id) ", 0
sql_dot_post_id_lj: db ".post_id) LEFT JOIN ", 0
sql_dot_cat_id_eq:  db ".category_id = ", 0
sql_dot_cat_ID_rp:  db ".cat_ID) ", 0
sql_and_cat_id:     db " AND (category_id ", 0
sql_cat_id_sp:      db " category_id ", 0
sql_rp:             db ")", 0
sql_and_cat_nice:   db " AND (category_nicename = '", 0
sql_sel_cat_id1:    db "SELECT cat_ID FROM ", 0
sql_sel_cat_id2:    db " WHERE category_nicename = '", 0
sql_or_cat_id_eq:   db " OR category_id = ", 0
sql_and_pauth:      db " AND (post_author ", 0
sql_pauth_sp:       db " post_author ", 0
sql_sel_uid1:       db "SELECT ID FROM ", 0
sql_sel_uid2:       db " WHERE user_nicename='", 0
sql_and_pauth_eq:   db " AND (post_author = ", 0
sql_and_gmt_le:     db " AND post_date_gmt <= '", 0
sql_st_static:      db ' AND (post_status = "static")', 0
sql_st_not_static:  db ' AND (post_status != "static")', 0
sql_st_pub_open:    db ' AND (post_status = "publish"', 0
sql_st_or_auth:     db " OR post_author = ", 0
sql_st_not_draft:   db " AND post_status != 'draft' AND post_status != 'static')", 0
sql_limit:          db "LIMIT ", 0
sql_comma_sp:       db ", ", 0
sql_sel_max_dt:     db "SELECT max(post_date) FROM ", 0
sql_sel_min_dt:     db "SELECT min(post_date) FROM ", 0
sql_where_1eq1:     db " WHERE (1=1) ", 0
sql_grp_ymd_lim:    db " GROUP BY year(post_date), month(post_date), dayofmonth(post_date) ORDER BY post_date DESC LIMIT ", 0
sql_comma_1:        db ",1", 0
sql_and_dt_ge:      db " AND post_date >= '", 0
sql_and_dt_le:      db "' AND post_date <= '", 0
sql_group_by:       db " GROUP BY ", 0
sql_dot_ID:         db ".ID", 0
sql_sel_pre:        db " SELECT ", 0
sql_star_from:      db " * FROM ", 0
sql_where_1eq1_no:  db " WHERE 1=1", 0
sql_order_by:       db " ORDER BY ", 0

; WP_Rewrite literals
s_wpr_author:       db "author", 0
s_wpr_search:       db "search", 0
s_wpr_comments:     db "comments", 0
s_wpr_feed:         db "feed", 0
s_wpr_index:        db "index.php", 0
s_wpr_matches:      db "matches", 0
s_wpr_category_sl:  db "category/", 0
s_wpr_date_sl:      db "date/", 0
s_wpr_ymd:          db "%year%/%monthnum%/%day%", 0
s_wpr_dmy:          db "%day%/%monthnum%/%year%", 0
s_wpr_mdy:          db "%monthnum%/%day%/%year%", 0
s_tok_year:         db "%year%", 0
s_tok_monthnum:     db "%monthnum%", 0
s_tok_day:          db "%day%", 0
s_tok_hour:         db "%hour%", 0
s_tok_minute:       db "%minute%", 0
s_tok_minute_bug:   db "%minute", 0     ; exact WP 1.5.2 typo at classes.php:1135!
s_tok_second:       db "%second%", 0
s_tok_postname:     db "%postname%", 0
s_tok_post_id:      db "%post_id%", 0
s_tok_category:     db "%category%", 0
s_tok_author:       db "%author%", 0
s_tok_pagename:     db "%pagename%", 0
s_tok_search:       db "%search%", 0
s_tok_feed:         db "%feed%", 0

s_rep_year:         db "([0-9]{4})", 0
s_rep_2d:           db "([0-9]{1,2})", 0
s_rep_nslash:       db "([^/]+)", 0
s_rep_digits:       db "([0-9]+)", 0
s_rep_lazy:         db "(.+?)", 0
s_rep_greedy:       db "(.+)", 0

s_q_year:           db "year=", 0
s_q_monthnum:       db "monthnum=", 0
s_q_day:            db "day=", 0
s_q_hour:           db "hour=", 0
s_q_minute:         db "minute=", 0
s_q_second:         db "second=", 0
s_q_name:           db "name=", 0
s_q_p:              db "p=", 0
s_q_catname:        db "category_name=", 0
s_q_authname:       db "author_name=", 0
s_q_pagename:       db "pagename=", 0
s_q_s:              db "s=", 0

s_feed_feed:        db "feed", 0
s_feed_rdf:         db "rdf", 0
s_feed_rss:         db "rss", 0
s_feed_rss2:        db "rss2", 0
s_feed_atom:        db "atom", 0

s_rw_feed_end:      db ")/?$", 0
s_rw_tb_re:         db "trackback/?$", 0
s_rw_page_re:       db "page/?([0-9]{1,})/?$", 0
s_rw_paged_eq:      db "&paged=", 0
s_rw_feed_eq:       db "&feed=", 0
s_rw_withcomm:      db "&withcomments=1", 0
s_rw_tb_1:          db "&tb=1", 0
s_rw_post_pg:       db "(/[0-9]+)?/?$", 0
s_rw_page_eq:       db "&page=", 0
s_rw_opt_end:       db "?$", 0
s_rw_idx_re_pre:    db "#^/*", 0
s_rw_idx_re_suf:    db "#", 0

; mod_rewrite_rules strings
s_mod_hdr1:         db "<IfModule mod_rewrite.c>", 10
                    db "RewriteEngine On", 10
                    db "RewriteBase ", 0
s_mod_hdr2:         db 10, "RewriteCond %{REQUEST_FILENAME} -f [OR]", 10
                    db "RewriteCond %{REQUEST_FILENAME} -d", 10
                    db "RewriteRule ^.*$ - [S=", 0
s_mod_hdr3:         db "]", 10, 0
s_mod_rule_pre:     db "RewriteRule ^", 0
s_mod_rule_suf:     db " [QSA,L]", 10, 0
s_mod_foot:         db "</IfModule>", 10, 0
s_lazy_dot:         db ".+?", 0
s_greedy_dot:       db ".+", 0

; retrospam strings
sql_retro1:         db "update ", 0
sql_retro2:         db " set comment_approved = '0' where comment_ID = '", 0
s_retro_p1:         db "<div class='updated'><p>", 0
s_retro_p2:         db " comment", 0
s_retro_s:          db "s", 0
s_retro_p3:         db " moved to the moderation queue.</p></div>", 10, 0

section .bss
align 8
g_wpr_rewritecode:      resq 1      ; PhpArray*
g_wpr_rewritereplace:   resq 1      ; PhpArray*
g_wpr_queryreplace:     resq 1      ; PhpArray*
g_wpr_feeds:            resq 1      ; PhpArray*

section .text

; ============================================================================
; Internal Helpers
; ============================================================================

; _qv_get_str(PhpArray *qv, const char *key) -> Str* (never NULL; str_empty if missing)
_qv_get_str:
    push rbx
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .empty
    pop rbx
    ret
.empty:
    call str_empty
    pop rbx
    ret

; _qv_get_int(PhpArray *qv, const char *key) -> int64_t
_qv_get_int:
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

; _qv_is_nonempty(PhpArray *qv, const char *key) -> 1 if ('' != $qv[$key]), else 0
_qv_is_nonempty:
    push rbx
    call _qv_get_str
    cmp qword [rax + STR_LEN], 0
    setnz al
    movzx eax, al
    pop rbx
    ret

; _qv_not_php_empty(PhpArray *qv, const char *key) -> 1 if (!empty($qv[$key])), else 0
_qv_not_php_empty:
    push rbx
    test rdi, rdi
    jz .zero
    call arr_get_cstr
    test rax, rax
    jz .zero
    mov rdi, rax
    call zval_to_bool
    pop rbx
    ret
.zero:
    xor eax, eax
    pop rbx
    ret

; _qv_set_str(PhpArray *qv, const char *key, Str *val)
_qv_set_str:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, rdx
    call zval_str
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_cstr
    add rsp, 8
    pop r12
    pop rbx
    ret

; _qv_set_int(PhpArray *qv, const char *key, int64_t val)
_qv_set_int:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, rdx
    call zval_int
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_cstr
    add rsp, 8
    pop r12
    pop rbx
    ret

; _apply_str_filter(const char *tag_cstr, Str *val) -> Str*
_apply_str_filter:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi                ; val
    call str_from_cstr
    mov r12, rax                ; tag Str*
    mov rdi, rbx
    call zval_str
    mov rdi, r12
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

; _apply_arr_filter(const char *tag_cstr, PhpArray *arr) -> PhpArray*
_apply_arr_filter:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi                ; arr
    call str_from_cstr
    mov r12, rax
    test rbx, rbx
    jz .null_zv
    mov rdi, rbx
    call zval_array
    jmp .do_flt
.null_zv:
    call zval_null
.do_flt:
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    test rax, rax
    jz .ret_null
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_null
    mov rax, [rax + ZVAL_VAL]
    jmp .done
.ret_null:
    xor eax, eax
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; _arr_union(PhpArray *a, PhpArray *b) -> PhpArray* (PHP $a + $b)
; Keeps all entries from a in order, then appends entries from b whose keys
; do not already exist in a.
_arr_union:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; a
    mov r12, rsi                ; b

    test rbx, rbx
    jz .clone_b
    mov rdi, rbx
    call arr_clone
    mov rbx, rax
    jmp .merge_b
.clone_b:
    test r12, r12
    jz .new_empty
    mov rdi, r12
    call arr_clone
    jmp .done
.new_empty:
    call arr_new
    jmp .done

.merge_b:
    test r12, r12
    jz .ret_a
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .ret_a
    cmp qword [r13 + ENTRY_KEY_IS_INT], 0
    jne .int_key

    ; String key
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_KEY_STR]
    call arr_key_exists_str
    test eax, eax
    jnz .next
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_KEY_STR]
    mov rdx, [r13 + ENTRY_VAL]
    call arr_set_str
    jmp .next

.int_key:
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_KEY_INT]
    call arr_key_exists_int
    test eax, eax
    jnz .next
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_KEY_INT]
    mov rdx, [r13 + ENTRY_VAL]
    call arr_set_int

.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop

.ret_a:
    mov rax, rbx
.done:
    pop r13
    pop r12
    pop rbx
    ret

; _str_replace_arrays(PhpArray *search_arr, PhpArray *repl_arr, Str *subj) -> Str*
_str_replace_arrays:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov r12, rdi                ; search_arr
    mov r13, rsi                ; repl_arr
    mov rbx, rdx                ; cur subj

    test rbx, rbx
    jnz .s_ok
    call str_empty
    mov rbx, rax
.s_ok:
    test r12, r12
    jz .done
    mov r14, [r12 + ARR_HEAD]
    xor r15d, r15d
.loop:
    test r14, r14
    jz .done
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov [rsp], rax              ; search Str*
    mov rdi, r13
    mov rsi, r15
    call arr_get_int
    test rax, rax
    jz .empty_rep
    mov rdi, rax
    call zval_to_str
    mov rsi, rax
    jmp .do_rep
.empty_rep:
    call str_empty
    mov rsi, rax
.do_rep:
    mov rdi, [rsp]              ; search Str*
    mov rdx, rbx                ; subj Str*
    call str_replace
    mov rbx, rax
    inc r15
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.done:
    mov rax, rbx
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _is_allowed_orderby(Str *key) -> 1 if in {'author','date','category','title'}, else 0
_is_allowed_orderby:
    push rbx
    mov rbx, rdi
    lea rdi, [s_author]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .yes
    lea rdi, [s_date]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .yes
    lea rdi, [s_category]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .yes
    lea rdi, [s_title]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .yes
    xor eax, eax
    pop rbx
    ret
.yes:
    mov eax, 1
    pop rbx
    ret

; _strip_slash_segment(Str *val) -> Str*
; Mirrors classes.php:410-417 & 454-461: if contains '/', explode and pick last non-empty segment
_strip_slash_segment:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [s_slash]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call str_istr
    test rax, rax
    jz .ret_orig

    mov rdi, r12
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov rbx, rax
    mov rdi, rbx
    call arr_count
    cmp rax, 1
    jl .ret_empty
    dec rax                     ; count - 1
    mov [rsp], rax
    mov rdi, rbx
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .try_prev
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    jnz .done
.try_prev:
    mov rax, [rsp]
    dec rax                     ; count - 2
    js .ret_empty
    mov rdi, rbx
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .ret_empty
    mov rdi, rax
    call zval_to_str
    jmp .done
.ret_empty:
    call str_empty
    jmp .done
.ret_orig:
    mov rax, rbx
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; _str_is_int_numeric(Str *s) -> 1 if s is a PHP 4.4 numeric string representing an integer, else 0
; Matches PHP loose equality between MySQL integer strings ('0', '2', ...) and $s.
_str_is_int_numeric:
    test rdi, rdi
    jz .no
    mov rcx, [rdi + STR_PTR]
    mov rdx, [rdi + STR_LEN]
    test rdx, rdx
    jz .no
    xor r8d, r8d                ; pos = 0
.ws:
    cmp r8, rdx
    jae .no
    movzx eax, byte [rcx + r8]
    cmp al, ' '
    je .ws_next
    cmp al, 9
    jb .sign
    cmp al, 13
    jbe .ws_next
    jmp .sign
.ws_next:
    inc r8
    jmp .ws
.sign:
    movzx eax, byte [rcx + r8]
    cmp al, '+'
    je .sign_adv
    cmp al, '-'
    jne .digits
.sign_adv:
    inc r8
.digits:
    xor r9d, r9d                ; digit_count = 0
.dig_loop:
    cmp r8, rdx
    jae .chk_end
    movzx eax, byte [rcx + r8]
    cmp al, '.'
    je .frac
    sub al, '0'
    cmp al, 9
    ja .no
    inc r9
    inc r8
    jmp .dig_loop
.frac:
    inc r8
.frac_loop:
    cmp r8, rdx
    jae .chk_end
    cmp byte [rcx + r8], '0'
    jne .no
    inc r9
    inc r8
    jmp .frac_loop
.chk_end:
    test r9, r9
    jz .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; _str_eq_zero(Str *s) -> 1 if PHP ($s == '0'), else 0
_str_eq_zero:
    push rbx
    mov rbx, rdi
    call _str_is_int_numeric
    test eax, eax
    jz .no
    mov rdi, rbx
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .no
    mov eax, 1
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret

; ============================================================================
; WP_Query Methods
; ============================================================================

; ----------------------------------------------------------------------------
; void wp_query_init(WpQuery* q)
; source: wp-includes/classes.php:32
; ----------------------------------------------------------------------------
global wp_query_init
wp_query_init:
    push rbx
    mov rbx, rdi
    test rbx, rbx
    jz .done
    mov rdi, rbx
    xor esi, esi
    mov rdx, WPQ_SIZE
    call rt_memset
    mov qword [rbx + WPQ_CURRENT_POST], -1
    mov qword [rbx + WPQ_CURRENT_COMMENT], -1
.done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; void wp_query_parse_query(WpQuery* q, Str* query_str)
; source: wp-includes/classes.php:66
; ----------------------------------------------------------------------------
global wp_query_parse_query
wp_query_parse_query:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; 5 pushes + 16 = 56 (+8=64, 16-aligned)

    mov rbx, rdi                ; q (WpQuery*)
    mov r12, rsi                ; query_str (Str* or NULL)

    ; if ( !empty($query) || !isset($this->query) )
    test r12, r12
    jz .chk_unset
    cmp qword [r12 + STR_LEN], 0
    jne .do_reset
.chk_unset:
    cmp qword [rbx + WPQ_QUERY], 0
    jne .use_existing

.do_reset:
    mov rdi, rbx
    call wp_query_init
    call arr_new
    mov r13, rax                ; qv
    test r12, r12
    jz .set_empty_q
    cmp qword [r12 + STR_LEN], 0
    je .set_empty_q
    mov rdi, r12
    mov rsi, r13
    mov rdx, 1                  ; magic_quotes_gpc = On
    call http_parse_str
    mov [rbx + WPQ_QUERY], r12
    jmp .store_qv
.set_empty_q:
    call str_empty
    mov [rbx + WPQ_QUERY], rax
.store_qv:
    mov [rbx + WPQ_QUERY_VARS], r13
    jmp .parse_flags

.use_existing:
    mov r13, [rbx + WPQ_QUERY_VARS]
    test r13, r13
    jnz .parse_flags
    call arr_new
    mov r13, rax
    mov [rbx + WPQ_QUERY_VARS], r13

.parse_flags:
    ; m_int = (int) qv['m'], p_int = (int) qv['p']
    mov rdi, r13
    lea rsi, [k_m]
    call _qv_get_int
    mov r14, rax                ; m_int

    mov rdi, r13
    lea rsi, [k_p]
    call _qv_get_int
    mov r15, rax                ; p_int

    ; if ('' != $qv['name']) -> is_single = true
    mov rdi, r13
    lea rsi, [k_name]
    call _qv_is_nonempty
    test eax, eax
    jnz .set_single

    ; elseif ($qv['p']) -> is_single = true
    test r15, r15
    jnz .set_single

    ; elseif ('' != hour && '' != minute && '' != second && '' != year && '' != monthnum && '' != day)
    mov rdi, r13
    lea rsi, [k_hour]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_page
    mov rdi, r13
    lea rsi, [k_minute]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_page
    mov rdi, r13
    lea rsi, [k_second]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_page
    mov rdi, r13
    lea rsi, [k_year]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_page
    mov rdi, r13
    lea rsi, [k_monthnum]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_page
    mov rdi, r13
    lea rsi, [k_day]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_page

.set_single:
    mov qword [rbx + WPQ_IS_SINGLE], 1
    jmp .after_primary

.chk_page:
    ; elseif ('' != static || '' != pagename || '' != page_id)
    mov rdi, r13
    lea rsi, [k_static]
    call _qv_is_nonempty
    test eax, eax
    jnz .set_page
    mov rdi, r13
    lea rsi, [k_pagename]
    call _qv_is_nonempty
    test eax, eax
    jnz .set_page
    mov rdi, r13
    lea rsi, [k_page_id]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_search
.set_page:
    mov qword [rbx + WPQ_IS_PAGE], 1
    mov qword [rbx + WPQ_IS_SINGLE], 0
    jmp .after_primary

.chk_search:
    ; elseif (!empty($qv['s']))
    mov rdi, r13
    lea rsi, [k_s]
    call _qv_not_php_empty
    test eax, eax
    jz .chk_archives
    mov qword [rbx + WPQ_IS_SEARCH], 1
    jmp .after_primary

.chk_archives:
    ; second / minute / hour -> is_time & is_date
    mov rdi, r13
    lea rsi, [k_second]
    call _qv_get_int
    test rax, rax
    jz .chk_min
    mov qword [rbx + WPQ_IS_TIME], 1
    mov qword [rbx + WPQ_IS_DATE], 1
.chk_min:
    mov rdi, r13
    lea rsi, [k_minute]
    call _qv_get_int
    test rax, rax
    jz .chk_hr
    mov qword [rbx + WPQ_IS_TIME], 1
    mov qword [rbx + WPQ_IS_DATE], 1
.chk_hr:
    mov rdi, r13
    lea rsi, [k_hour]
    call _qv_get_int
    test rax, rax
    jz .chk_day
    mov qword [rbx + WPQ_IS_TIME], 1
    mov qword [rbx + WPQ_IS_DATE], 1
.chk_day:
    mov rdi, r13
    lea rsi, [k_day]
    call _qv_get_int
    test rax, rax
    jz .chk_monthnum
    cmp qword [rbx + WPQ_IS_DATE], 0
    jne .chk_monthnum
    mov qword [rbx + WPQ_IS_DAY], 1
    mov qword [rbx + WPQ_IS_DATE], 1
.chk_monthnum:
    mov rdi, r13
    lea rsi, [k_monthnum]
    call _qv_get_int
    test rax, rax
    jz .chk_year
    cmp qword [rbx + WPQ_IS_DATE], 0
    jne .chk_year
    mov qword [rbx + WPQ_IS_MONTH], 1
    mov qword [rbx + WPQ_IS_DATE], 1
.chk_year:
    mov rdi, r13
    lea rsi, [k_year]
    call _qv_get_int
    test rax, rax
    jz .chk_m_date
    cmp qword [rbx + WPQ_IS_DATE], 0
    jne .chk_m_date
    mov qword [rbx + WPQ_IS_YEAR], 1
    mov qword [rbx + WPQ_IS_DATE], 1

.chk_m_date:
    test r14, r14
    jz .chk_w
    mov qword [rbx + WPQ_IS_DATE], 1
    mov rdi, r14
    call str_from_i64
    mov rcx, [rax + STR_LEN]
    cmp rcx, 9
    ja .m_time
    cmp rcx, 7
    ja .m_day
    cmp rcx, 5
    ja .m_month
    mov qword [rbx + WPQ_IS_YEAR], 1
    jmp .chk_w
.m_time:
    mov qword [rbx + WPQ_IS_TIME], 1
    jmp .chk_w
.m_day:
    mov qword [rbx + WPQ_IS_DAY], 1
    jmp .chk_w
.m_month:
    mov qword [rbx + WPQ_IS_MONTH], 1

.chk_w:
    mov rdi, r13
    lea rsi, [k_w]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_cat
    mov qword [rbx + WPQ_IS_DATE], 1

.chk_cat:
    mov rdi, r13
    lea rsi, [k_cat]
    call _qv_not_php_empty
    test eax, eax
    jz .cat_false
    mov rdi, r13
    lea rsi, [k_cat]
    call _qv_get_str
    mov [rsp], rax
    mov rdi, rax
    call _str_eq_zero
    test eax, eax
    jnz .cat_false
    ; Check for '-'
    lea rdi, [s_dash]
    call str_from_cstr
    mov rdi, [rsp]
    mov rsi, rax
    call str_istr
    test rax, rax
    jnz .cat_false
    mov qword [rbx + WPQ_IS_CATEGORY], 1
    jmp .chk_catname
.cat_false:
    mov qword [rbx + WPQ_IS_CATEGORY], 0

.chk_catname:
    mov rdi, r13
    lea rsi, [k_category_name]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_author
    mov qword [rbx + WPQ_IS_CATEGORY], 1

.chk_author:
    mov rdi, r13
    lea rsi, [k_author]
    call _qv_not_php_empty
    test eax, eax
    jz .auth_false
    mov rdi, r13
    lea rsi, [k_author]
    call _qv_get_str
    mov rdi, rax
    call _str_eq_zero
    test eax, eax
    jnz .auth_false
    mov qword [rbx + WPQ_IS_AUTHOR], 1
    jmp .chk_authname
.auth_false:
    mov qword [rbx + WPQ_IS_AUTHOR], 0

.chk_authname:
    mov rdi, r13
    lea rsi, [k_author_name]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_is_archive
    mov qword [rbx + WPQ_IS_AUTHOR], 1

.chk_is_archive:
    mov rax, [rbx + WPQ_IS_DATE]
    or rax, [rbx + WPQ_IS_AUTHOR]
    or rax, [rbx + WPQ_IS_CATEGORY]
    test rax, rax
    jz .after_primary
    mov qword [rbx + WPQ_IS_ARCHIVE], 1

.after_primary:
    ; feed
    mov rdi, r13
    lea rsi, [k_feed]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_tb
    mov qword [rbx + WPQ_IS_FEED], 1
.chk_tb:
    mov rdi, r13
    lea rsi, [k_tb]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_404
    mov qword [rbx + WPQ_IS_TRACKBACK], 1
.chk_404:
    mov rdi, r13
    lea rsi, [k_error]
    call _qv_get_str
    mov [rsp], rax
    lea rdi, [s_404]
    call str_from_cstr
    mov rdi, [rsp]
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_paged
    mov qword [rbx + WPQ_IS_404], 1
.chk_paged:
    mov rdi, r13
    lea rsi, [k_paged]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_cp
    mov qword [rbx + WPQ_IS_PAGED], 1
.chk_cp:
    mov rdi, r13
    lea rsi, [k_comments_popup]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_admin
    mov qword [rbx + WPQ_IS_COMMENTS_POP], 1
.chk_admin:
    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .chk_home
    lea rsi, [k_PHP_SELF]
    call _qv_get_str
    mov [rsp], rax
    lea rdi, [s_wp_admin_sl]
    call str_from_cstr
    mov rdi, [rsp]
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .chk_home
    mov qword [rbx + WPQ_IS_ADMIN], 1

.chk_home:
    mov rax, [rbx + WPQ_IS_ARCHIVE]
    or rax, [rbx + WPQ_IS_SINGLE]
    or rax, [rbx + WPQ_IS_PAGE]
    or rax, [rbx + WPQ_IS_SEARCH]
    or rax, [rbx + WPQ_IS_FEED]
    or rax, [rbx + WPQ_IS_TRACKBACK]
    or rax, [rbx + WPQ_IS_404]
    or rax, [rbx + WPQ_IS_ADMIN]
    or rax, [rbx + WPQ_IS_COMMENTS_POP]
    test rax, rax
    jnz .chk_hook
    mov qword [rbx + WPQ_IS_HOME], 1

.chk_hook:
    test r12, r12
    jz .done
    cmp qword [r12 + STR_LEN], 0
    je .done
    lea rdi, [h_parse_query]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_query_get(WpQuery* q, Str* query_var)
; source: wp-includes/classes.php:208
; ----------------------------------------------------------------------------
global wp_query_get
wp_query_get:
    test rdi, rdi
    jz str_empty
    mov rdi, [rdi + WPQ_QUERY_VARS]
    test rdi, rdi
    jz str_empty
    test rsi, rsi
    jz str_empty
    call arr_get_str
    test rax, rax
    jz str_empty
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je str_empty
    mov rdi, rax
    jmp zval_to_str

; ----------------------------------------------------------------------------
; void wp_query_set(WpQuery* q, Str* query_var, Str* val)
; source: wp-includes/classes.php:216
; ----------------------------------------------------------------------------
global wp_query_set
wp_query_set:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    test rbx, rbx
    jz .done
    cmp qword [rbx + WPQ_QUERY_VARS], 0
    jne .have_qv
    call arr_new
    mov [rbx + WPQ_QUERY_VARS], rax
.have_qv:
    mov rdi, r13
    test rdi, rdi
    jz .null_v
    call zval_str
    jmp .do_set
.null_v:
    call zval_null
.do_set:
    mov rdi, [rbx + WPQ_QUERY_VARS]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wp_query_get_posts(WpQuery* q)
; Exact port of WP_Query::get_posts() [PATCHED].
; source: wp-includes/classes.php:220
; ----------------------------------------------------------------------------
global wp_query_get_posts
wp_query_get_posts:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack frame layout (192 bytes; 5 pushes(40)+192=232, +8=240, 16-aligned!):
    ;   [rsp + 0]   : Str* whichcat
    ;   [rsp + 8]   : Str* whichauthor
    ;   [rsp + 16]  : Str* search
    ;   [rsp + 24]  : Str* where
    ;   [rsp + 32]  : Str* limits
    ;   [rsp + 40]  : Str* distinct
    ;   [rsp + 48]  : Str* join
    ;   [rsp + 56]  : Str* tmp0
    ;   [rsp + 64]  : Str* tmp1
    ;   [rsp + 72]  : Str* tmp2
    ;   [rsp + 80]  : Str* tmp3
    ;   [rsp + 88]  : int64_t tmp_i0
    ;   [rsp + 96]  : int64_t tmp_i1
    ;   [rsp + 104] : StrBuf local_buf (32 bytes: 104..135)
    ;   [rsp + 136] : StrBuf where_buf (32 bytes: 136..167)
    ;   [rsp + 168] : Str* eq_str
    ;   [rsp + 176] : Str* andor_str
    ;   [rsp + 184] : Str* orderby_str
    sub rsp, 192

    mov rbx, rdi                ; WpQuery* q
    mov r12, [rbx + WPQ_QUERY_VARS]
    test r12, r12
    jnz .have_qv
    call arr_new
    mov r12, rax
    mov [rbx + WPQ_QUERY_VARS], r12
.have_qv:
    ; Initialize empty strings
    call str_empty
    mov [rsp + 0], rax          ; whichcat
    mov [rsp + 8], rax          ; whichauthor
    mov [rsp + 16], rax         ; search
    mov [rsp + 24], rax         ; where
    mov [rsp + 32], rax         ; limits
    mov [rsp + 40], rax         ; distinct
    mov [rsp + 48], rax         ; join

    ; --- posts_per_page / what_to_show / showposts / nopaging / is_feed ---
    mov rdi, r12
    lea rsi, [k_posts_per_page]
    call _qv_get_int
    test rax, rax
    jnz .have_ppp
    lea rdi, [k_posts_per_page]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, r12
    lea rsi, [k_posts_per_page]
    mov rdx, rax
    call _qv_set_str
.have_ppp:
    mov rdi, r12
    lea rsi, [k_what_to_show]
    call arr_get_cstr
    test rax, rax
    jnz .have_wts
    lea rdi, [k_what_to_show]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, r12
    lea rsi, [k_what_to_show]
    mov rdx, rax
    call _qv_set_str
.have_wts:
    mov rdi, r12
    lea rsi, [k_showposts]
    call _qv_get_int
    test rax, rax
    jz .chk_ppap
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_showposts]
    mov rdx, r13
    call _qv_set_int
    mov rdi, r12
    lea rsi, [k_posts_per_page]
    mov rdx, r13
    call _qv_set_int
.chk_ppap:
    mov rax, [rbx + WPQ_IS_ARCHIVE]
    or rax, [rbx + WPQ_IS_SEARCH]
    test rax, rax
    jz .chk_nopaging
    mov rdi, r12
    lea rsi, [k_posts_per_arch]
    call _qv_get_int
    test rax, rax
    jz .chk_nopaging
    mov rdi, r12
    lea rsi, [k_posts_per_page]
    mov rdx, rax
    call _qv_set_int
.chk_nopaging:
    mov rdi, r12
    lea rsi, [k_nopaging]
    call arr_get_cstr
    test rax, rax
    jnz .chk_feed_ov
    mov rdi, r12
    lea rsi, [k_posts_per_page]
    call _qv_get_int
    xor edx, edx
    cmp rax, -1
    sete dl
    mov rdi, r12
    lea rsi, [k_nopaging]
    call _qv_set_int
.chk_feed_ov:
    cmp qword [rbx + WPQ_IS_FEED], 0
    je .chk_page_trim
    lea rdi, [k_posts_per_rss]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, r12
    lea rsi, [k_posts_per_page]
    mov rdx, rax
    call _qv_set_str
    lea rdi, [s_posts]
    call str_from_cstr
    mov rdi, r12
    lea rsi, [k_what_to_show]
    mov rdx, rax
    call _qv_set_str
.chk_page_trim:
    mov rdi, r12
    lea rsi, [k_page]
    call arr_get_cstr
    test rax, rax
    jz .build_where_init
    mov rdi, rax
    call zval_to_str
    mov [rsp + 56], rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, [rsp + 56]
    mov rsi, rax
    call str_trim
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, r12
    lea rsi, [k_page]
    mov rdx, rax
    call _qv_set_int

.build_where_init:
    ; Initialize where_buf at [rsp + 136]
    lea rdi, [rsp + 136]
    mov rsi, 256
    call buf_init

    ; --- m (YYYYMMDDHHMMSS) ---
    mov rdi, r12
    lea rsi, [k_m]
    call _qv_get_int
    test rax, rax
    jz .chk_q_hour

    mov rdi, r12
    lea rsi, [k_m]
    call _qv_get_str
    mov [rsp + 56], rax
    lea rdi, [re_non_digits]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r13, rax
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, [rsp + 56]
    xor ecx, ecx
    call regex_replace
    mov r13, rax                ; cleaned m Str*
    mov rdi, r12
    lea rsi, [k_m]
    mov rdx, r13
    call _qv_set_str

    ; YEAR
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_year_eq]
    call buf_append_cstr
    mov rdi, r13
    xor esi, esi
    mov edx, 4
    mov ecx, 1
    call str_substr
    lea rdi, [rsp + 136]
    mov rsi, rax
    call buf_append_str

    cmp qword [r13 + STR_LEN], 5
    jbe .chk_q_hour
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_month_eq]
    call buf_append_cstr
    mov rdi, r13
    mov esi, 4
    mov edx, 2
    mov ecx, 1
    call str_substr
    lea rdi, [rsp + 136]
    mov rsi, rax
    call buf_append_str

    cmp qword [r13 + STR_LEN], 7
    jbe .chk_q_hour
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_dom_eq]
    call buf_append_cstr
    mov rdi, r13
    mov esi, 6
    mov edx, 2
    mov ecx, 1
    call str_substr
    lea rdi, [rsp + 136]
    mov rsi, rax
    call buf_append_str

    cmp qword [r13 + STR_LEN], 9
    jbe .chk_q_hour
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_hour_eq]
    call buf_append_cstr
    mov rdi, r13
    mov esi, 8
    mov edx, 2
    mov ecx, 1
    call str_substr
    lea rdi, [rsp + 136]
    mov rsi, rax
    call buf_append_str

    cmp qword [r13 + STR_LEN], 11
    jbe .chk_q_hour
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_min_eq]
    call buf_append_cstr
    mov rdi, r13
    mov esi, 10
    mov edx, 2
    mov ecx, 1
    call str_substr
    lea rdi, [rsp + 136]
    mov rsi, rax
    call buf_append_str

    cmp qword [r13 + STR_LEN], 13
    jbe .chk_q_hour
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_sec_eq]
    call buf_append_cstr
    mov rdi, r13
    mov esi, 12
    mov edx, 2
    mov ecx, 1
    call str_substr
    lea rdi, [rsp + 136]
    mov rsi, rax
    call buf_append_str

.chk_q_hour:
    mov rdi, r12
    lea rsi, [k_hour]
    call _qv_get_int
    test rax, rax
    jz .chk_q_minute
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_hour]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_hour_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_minute:
    mov rdi, r12
    lea rsi, [k_minute]
    call _qv_get_int
    test rax, rax
    jz .chk_q_second
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_minute]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_min_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_second:
    mov rdi, r12
    lea rsi, [k_second]
    call _qv_get_int
    test rax, rax
    jz .chk_q_year
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_second]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_sec_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_year:
    mov rdi, r12
    lea rsi, [k_year]
    call _qv_get_int
    test rax, rax
    jz .chk_q_monthnum
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_year]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_year_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_monthnum:
    mov rdi, r12
    lea rsi, [k_monthnum]
    call _qv_get_int
    test rax, rax
    jz .chk_q_day
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_monthnum]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_month_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_day:
    mov rdi, r12
    lea rsi, [k_day]
    call _qv_get_int
    test rax, rax
    jz .chk_q_name
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_day]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_dom_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_name:
    ; name / pagename (classes.php:312-319)
    mov rdi, r12
    lea rsi, [k_name]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_q_pagename
    mov rdi, r12
    lea rsi, [k_name]
    call _qv_get_str
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_name]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_pname_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte
    jmp .chk_q_w

.chk_q_pagename:
    mov rdi, r12
    lea rsi, [k_pagename]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_q_w
    mov rdi, r12
    lea rsi, [k_pagename]
    call _qv_get_str
    mov rdi, rax
    call urlencode
    mov [rsp + 56], rax
    lea rdi, [s_pct2F]
    call str_from_cstr
    mov [rsp + 64], rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, [rsp + 64]
    mov rsi, rax
    mov rdx, [rsp + 56]
    call str_replace
    mov rdi, rax
    xor esi, esi
    call str_basename
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_pagename]
    mov rdx, r13
    call _qv_set_str
    mov rdi, r12
    lea rsi, [k_name]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_pname_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_w:
    mov rdi, r12
    lea rsi, [k_w]
    call _qv_get_int
    test rax, rax
    jz .chk_q_cp
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_w]
    mov rdx, r13
    call _qv_set_str
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_week_q]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

.chk_q_cp:
    mov rdi, r12
    lea rsi, [k_comments_popup]
    call _qv_get_int
    test rax, rax
    jz .chk_q_p
    mov rdi, r12
    lea rsi, [k_p]
    mov rdx, rax
    call _qv_set_int

.chk_q_p:
    mov rdi, r12
    lea rsi, [k_p]
    call _qv_get_int
    test rax, rax
    jz .chk_q_page_id
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_p]
    mov rdx, r13
    call _qv_set_int
    ; $where = ' AND ID = ' . $q['p'] (overwrites prior $where!)
    lea rdi, [rsp + 136]
    call buf_clear
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_id_eq]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_i64

.chk_q_page_id:
    mov rdi, r12
    lea rsi, [k_page_id]
    call _qv_get_int
    test rax, rax
    jz .chk_q_search
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_page_id]
    mov rdx, r13
    call _qv_set_int
    mov rdi, r12
    lea rsi, [k_p]
    mov rdx, r13
    call _qv_set_int
    lea rdi, [rsp + 136]
    call buf_clear
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_id_eq]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r13
    call buf_append_i64

.chk_q_search:
    ; --- Search (PATCHED! classes.php:343-370) ---
    mov rdi, r12
    lea rsi, [k_s]
    call _qv_not_php_empty
    test eax, eax
    jz .chk_q_cat

    mov rdi, r12
    lea rsi, [k_s]
    call _qv_get_str
    mov rdi, rax
    call str_stripslashes
    mov r13, rax

    ; preg_replace('/, +/', ' ', $q['s'])
    lea rdi, [re_comma_spaces]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 56], rax
    lea rdi, [s_space]
    call str_from_cstr
    mov r14, rax                ; " "
    mov rdi, [rsp + 56]
    mov rsi, r14
    mov rdx, r13
    xor ecx, ecx
    call regex_replace
    mov r13, rax

    ; str_replace(',', ' ', $s)
    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    mov rdx, r13
    call str_replace
    mov r13, rax

    ; str_replace('"', ' ', $s)
    lea rdi, [s_dquote]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    mov rdx, r13
    call str_replace
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r13, rax                ; normalized $q['s']
    mov rdi, r12
    lea rsi, [k_s]
    mov rdx, r13
    call _qv_set_str

    ; $n = ($q['exact']) ? '' : '%'
    mov rdi, r12
    lea rsi, [k_exact]
    call _qv_not_php_empty
    test eax, eax
    jnz .s_exact
    lea rdi, [s_pct]
    call str_from_cstr
    mov [rsp + 56], rax         ; n = "%"
    jmp .s_esc_full
.s_exact:
    call str_empty
    mov [rsp + 56], rax         ; n = ""

.s_esc_full:
    mov rdi, r13
    call wpdb_escape
    mov [rsp + 64], rax         ; $s_esc

    lea rdi, [rsp + 104]
    mov rsi, 256
    call buf_init

    ; if (!$q['sentence'])
    mov rdi, r12
    lea rsi, [k_sentence]
    call _qv_not_php_empty
    test eax, eax
    jnz .s_sentence

    ; Explode by ' '
    mov rdi, r14                ; " "
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov r14, rax                ; s_array
    mov rdi, r14
    call zval_array
    mov rdi, r12
    lea rsi, [k_search_terms]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [rsp + 104]
    lea rsi, [sql_and_lp]
    call buf_append_cstr

    ; Term 0
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .s_t0_empty
    mov rdi, rax
    call zval_to_str
    jmp .s_t0_esc
.s_t0_empty:
    call str_empty
.s_t0_esc:
    mov rdi, rax
    call wpdb_escape
    mov r15, rax                ; term0

    lea rdi, [rsp + 104]
    lea rsi, [sql_s_tlike]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]         ; n
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_clike]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_end_term]
    call buf_append_cstr

    ; Loop i = 1 .. count(s_array) - 1
    mov rdi, r14
    call arr_count
    mov [rsp + 88], rax         ; count
    mov qword [rsp + 96], 1     ; i = 1
.s_term_loop:
    mov rax, [rsp + 96]
    cmp rax, [rsp + 88]
    jae .s_term_done
    mov rdi, r14
    mov rsi, rax
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call wpdb_escape
    mov r15, rax                ; termi

    lea rdi, [rsp + 104]
    lea rsi, [sql_s_and_tlike]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_clike]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_end_term]
    call buf_append_cstr

    inc qword [rsp + 96]
    jmp .s_term_loop

.s_term_done:
    ; OR (post_title LIKE '$n$s_esc$n') OR (post_content LIKE '$n$s_esc$n'))
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_or_full1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 64]         ; s_esc
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_or_full2]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 64]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_or_full3]
    call buf_append_cstr
    jmp .s_finish

.s_sentence:
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_sent1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 64]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_clike]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 64]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_s_end_term]
    call buf_append_cstr

.s_finish:
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 16], rax         ; search

.chk_q_cat:
    ; --- Category (classes.php:374-405) ---
    mov rax, [rbx + WPQ_IS_SINGLE]
    or rax, [rbx + WPQ_IS_PAGE]
    test rax, rax
    jnz .chk_q_catname

    mov rdi, r12
    lea rsi, [k_cat]
    call _qv_not_php_empty
    test eax, eax
    jz .chk_q_catname
    mov rdi, r12
    lea rsi, [k_cat]
    call _qv_get_str
    mov r13, rax
    mov rdi, r13
    call _str_eq_zero
    test eax, eax
    jnz .chk_q_catname

    mov rdi, r13
    call urldecode
    mov rdi, rax
    call addslashes_gpc
    mov r13, rax

    ; Check for '-'
    lea rdi, [s_dash]
    call str_from_cstr
    mov [rsp + 56], rax
    mov rdi, r13
    mov rsi, rax
    call str_istr
    test rax, rax
    jz .cat_pos

    ; Negative category
    lea rdi, [s_neq_op]
    call str_from_cstr
    mov [rsp + 168], rax        ; eq = "!="
    lea rdi, [s_AND]
    call str_from_cstr
    mov [rsp + 176], rax        ; andor = "AND"
    mov rdi, [rsp + 56]         ; "-"
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .cat_neg_0
    mov rdi, rax
    call zval_to_int
    jmp .cat_neg_str
.cat_neg_0:
    xor eax, eax
.cat_neg_str:
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    mov qword [rsp + 88], 1     ; is_neg = 1
    jmp .cat_build_join

.cat_pos:
    lea rdi, [s_eq_op]
    call str_from_cstr
    mov [rsp + 168], rax        ; eq = "="
    lea rdi, [s_OR]
    call str_from_cstr
    mov [rsp + 176], rax        ; andor = "OR"
    mov qword [rsp + 88], 0     ; is_neg = 0

.cat_build_join:
    ; $join = " LEFT JOIN $wpdb->post2cat ON ($wpdb->posts.ID = $wpdb->post2cat.post_id) "
    lea rdi, [rsp + 104]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_left_join]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_on_lp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_id_eq]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_post_id_rp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 48], rax         ; join

    ; Build child_prefix = " $andor category_id $eq "
    lea rdi, [rsp + 104]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 176]        ; andor
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_cat_id_sp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 168]        ; eq
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 72], rax         ; child_prefix

    ; $cat_array = preg_split('/[,\s]+/', $q['cat'])
    lea rdi, [re_cat_split]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    xor ecx, ecx
    call regex_split
    mov r14, rax                ; cat_array

    ; Build whichcat
    lea rdi, [rsp + 104]
    mov rsi, 128
    call buf_init

    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov [rsp + 64], rax         ; cat_array[0] ZVal*
    mov rdi, rax
    call zval_to_int
    mov r15, rax                ; cat0 int

    lea rdi, [rsp + 104]
    lea rsi, [sql_and_cat_id]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 168]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_i64

    ; PHP 4.4 parity (classes.php:396 + template-functions-category.php:135):
    ; get_category_children still runs its DB query, then compares string category_parent == $cat_array[0].
    ; Non-numeric strings (e.g. 'DESC') never match any numeric category_parent ('0', '1', ...),
    ; so pass -1 to preserve identical query count while matching 0 rows.
    mov rdi, [rsp + 64]
    call zval_to_str
    mov rdi, rax
    call _str_is_int_numeric
    test eax, eax
    jnz .cat0_gc
    mov r15, -1
.cat0_gc:
    call str_empty
    mov rdi, r15
    mov rsi, [rsp + 72]         ; child_prefix
    mov rdx, rax
    call get_category_children
    test rax, rax
    jz .cat_loop_init
    lea rdi, [rsp + 104]
    mov rsi, rax
    call buf_append_str

.cat_loop_init:
    mov rdi, r14
    call arr_count
    mov [rsp + 80], rax         ; count
    mov qword [rsp + 96], 1     ; i = 1
.cat_loop:
    mov rax, [rsp + 96]
    cmp rax, [rsp + 80]
    jae .cat_loop_done
    mov rdi, r14
    mov rsi, rax
    call arr_get_int
    mov [rsp + 64], rax         ; cat_array[i] ZVal*
    mov rdi, rax
    call zval_to_int
    mov r15, rax

    lea rdi, [rsp + 104]
    mov rsi, [rsp + 72]         ; " $andor category_id $eq "
    call buf_append_str
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_i64

    mov rdi, [rsp + 64]
    call zval_to_str
    mov rdi, rax
    call _str_is_int_numeric
    test eax, eax
    jnz .catn_gc
    mov r15, -1
.catn_gc:
    call str_empty
    mov rdi, r15
    mov rsi, [rsp + 72]
    mov rdx, rax
    call get_category_children
    test rax, rax
    jz .cat_next
    lea rdi, [rsp + 104]
    mov rsi, rax
    call buf_append_str
.cat_next:
    inc qword [rsp + 96]
    jmp .cat_loop

.cat_loop_done:
    lea rdi, [rsp + 104]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 0], rax          ; whichcat

    ; If negative, put '-' back onto q['cat']
    cmp qword [rsp + 88], 0
    je .cat_save_qv
    lea rdi, [s_dash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov r13, rax
.cat_save_qv:
    mov rdi, r12
    lea rsi, [k_cat]
    mov rdx, r13
    call _qv_set_str

.chk_q_catname:
    ; --- category_name (classes.php:409-425) ---
    mov rdi, r12
    lea rsi, [k_category_name]
    call _qv_is_nonempty
    test eax, eax
    jz .chk_q_author

    mov rdi, r12
    lea rsi, [k_category_name]
    call _qv_get_str
    mov rdi, rax
    call _strip_slash_segment
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax                ; sanitized category_name
    mov rdi, r12
    lea rsi, [k_category_name]
    mov rdx, r13
    call _qv_set_str

    ; $join = " LEFT JOIN $wpdb->post2cat ON ($wpdb->posts.ID = $wpdb->post2cat.post_id) LEFT JOIN $wpdb->categories ON ($wpdb->post2cat.category_id = $wpdb->categories.cat_ID) "
    lea rdi, [rsp + 104]
    mov rsi, 192
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_left_join]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_on_lp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_id_eq]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_post_id_lj]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_on_lp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_cat_id_eq]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_cat_ID_rp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 48], rax         ; join

    ; Query cat_ID
    lea rdi, [rsp + 104]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_cat_id1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_cat_id2]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov r14, rax                ; cat_ID Str* or NULL
    test r14, r14
    jnz .cn_have_id
    call str_empty
    mov r14, rax
.cn_have_id:
    mov rdi, r12
    lea rsi, [k_cat]
    mov rdx, r14
    call _qv_set_str

    ; Build whichcat = " AND (category_nicename = '$cn'" . get_category_children(...) . ")"
    lea rdi, [rsp + 104]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_and_cat_nice]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, "'"
    call buf_append_byte

    cmp qword [r14 + STR_LEN], 0
    je .cn_close
    mov rdi, r14
    mov rsi, 10
    call str_intval
    mov r15, rax
    lea rdi, [sql_or_cat_id_eq]
    call str_from_cstr
    mov [rsp + 56], rax
    call str_empty
    mov rdi, r15
    mov rsi, [rsp + 56]
    mov rdx, rax
    call get_category_children
    test rax, rax
    jz .cn_close
    lea rdi, [rsp + 104]
    mov rsi, rax
    call buf_append_str
.cn_close:
    lea rdi, [rsp + 104]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 0], rax          ; whichcat

.chk_q_author:
    ; --- author (classes.php:429-449) ---
    mov rdi, r12
    lea rsi, [k_author]
    call _qv_not_php_empty
    test eax, eax
    jz .chk_q_authname
    mov rdi, r12
    lea rsi, [k_author]
    call _qv_get_str
    mov r13, rax
    mov rdi, r13
    call _str_eq_zero
    test eax, eax
    jnz .chk_q_authname

    mov rdi, r13
    call urldecode
    mov rdi, rax
    call addslashes_gpc
    mov r13, rax

    lea rdi, [s_dash]
    call str_from_cstr
    mov [rsp + 56], rax
    mov rdi, r13
    mov rsi, rax
    call str_istr
    test rax, rax
    jz .auth_pos

    lea rdi, [s_neq_op]
    call str_from_cstr
    mov [rsp + 168], rax
    lea rdi, [s_AND]
    call str_from_cstr
    mov [rsp + 176], rax
    mov rdi, [rsp + 56]
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .auth_neg_0
    mov rdi, rax
    call zval_to_int
    jmp .auth_neg_s
.auth_neg_0:
    xor eax, eax
.auth_neg_s:
    mov rdi, rax
    call str_from_i64
    mov r13, rax
    jmp .auth_split

.auth_pos:
    lea rdi, [s_eq_op]
    call str_from_cstr
    mov [rsp + 168], rax
    lea rdi, [s_OR]
    call str_from_cstr
    mov [rsp + 176], rax

.auth_split:
    mov rdi, r12
    lea rsi, [k_author]
    mov rdx, r13
    call _qv_set_str

    lea rdi, [re_cat_split]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    xor ecx, ecx
    call regex_split
    mov r14, rax

    lea rdi, [rsp + 104]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_and_pauth]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 168]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    lea rdi, [rsp + 104]
    mov rsi, rax
    call buf_append_i64

    mov rdi, r14
    call arr_count
    mov [rsp + 80], rax
    mov qword [rsp + 96], 1
.auth_loop:
    mov rax, [rsp + 96]
    cmp rax, [rsp + 80]
    jae .auth_loop_done
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 176]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_pauth_sp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 168]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    mov rdi, r14
    mov rsi, [rsp + 96]
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    lea rdi, [rsp + 104]
    mov rsi, rax
    call buf_append_i64
    inc qword [rsp + 96]
    jmp .auth_loop

.auth_loop_done:
    lea rdi, [rsp + 104]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 8], rax          ; whichauthor

.chk_q_authname:
    ; --- author_name (classes.php:453-465) ---
    mov rdi, r12
    lea rsi, [k_author_name]
    call _qv_is_nonempty
    test eax, eax
    jz .combine_where

    mov rdi, r12
    lea rsi, [k_author_name]
    call _qv_get_str
    mov rdi, rax
    call _strip_slash_segment
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_author_name]
    mov rdx, r13
    call _qv_set_str

    lea rdi, [rsp + 104]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_uid1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_uid2]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov r14, rax
    test r14, r14
    jnz .an_have_id
    call str_empty
    mov r14, rax
.an_have_id:
    mov rdi, r12
    lea rsi, [k_author]
    mov rdx, r14
    call _qv_set_str

    mov rdi, r14
    mov rsi, 10
    call str_intval
    mov r15, rax
    lea rdi, [rsp + 104]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 8]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_and_pauth_eq]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_i64
    lea rdi, [rsp + 104]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 8], rax

.combine_where:
    ; $where .= $search . $whichcat . $whichauthor
    lea rdi, [rsp + 136]
    mov rsi, [rsp + 16]         ; search
    call buf_append_str
    lea rdi, [rsp + 136]
    mov rsi, [rsp + 0]          ; whichcat
    call buf_append_str
    lea rdi, [rsp + 136]
    mov rsi, [rsp + 8]          ; whichauthor
    call buf_append_str

    ; --- order & orderby (classes.php:469-494) ---
    mov rdi, r12
    lea rsi, [k_order]
    call _qv_get_str
    mov r13, rax
    cmp qword [r13 + STR_LEN], 0
    je .order_default
    mov rdi, r13
    call str_toupper
    mov r14, rax
    lea rdi, [s_ASC]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .order_ok
    lea rdi, [s_DESC]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .order_ok
.order_default:
    lea rdi, [s_DESC]
    call str_from_cstr
    mov r13, rax
    mov rdi, r12
    lea rsi, [k_order]
    mov rdx, r13
    call _qv_set_str
.order_ok:
    mov [rsp + 56], r13         ; order Str*

    mov rdi, r12
    lea rsi, [k_orderby]
    call _qv_not_php_empty
    test eax, eax
    jnz .ob_custom

    ; default orderby = "date " . $order
    lea rdi, [rsp + 104]
    mov rsi, 32
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [s_date]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 184], rax
    jmp .ob_store

.ob_custom:
    mov rdi, r12
    lea rsi, [k_orderby]
    call _qv_get_str
    mov rdi, rax
    call urldecode
    mov rdi, rax
    call addslashes_gpc
    mov [rsp + 64], rax
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 64]
    xor edx, edx
    call str_explode
    mov r14, rax                ; orderby_array

    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r15, rax
    mov rdi, r15
    call _is_allowed_orderby
    test eax, eax
    jnz .ob0_ok
    lea rdi, [s_date]
    call str_from_cstr
    mov r15, rax
.ob0_ok:
    lea rdi, [rsp + 104]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str

    mov rdi, r14
    call arr_count
    mov [rsp + 80], rax
    mov qword [rsp + 96], 1
.ob_loop:
    mov rax, [rsp + 96]
    cmp rax, [rsp + 80]
    jae .ob_done
    mov rdi, r14
    mov rsi, rax
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r15, rax
    mov rdi, r15
    call _is_allowed_orderby
    test eax, eax
    jz .ob_next
    lea rdi, [rsp + 104]
    lea rsi, [s_comma_post_pfx]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
.ob_next:
    inc qword [rsp + 96]
    jmp .ob_loop

.ob_done:
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 184], rax
.ob_store:
    mov rdi, r12
    lea rsi, [k_orderby]
    mov rdx, [rsp + 184]
    call _qv_set_str

    ; --- $now & post_date_gmt & post_status (classes.php:496-514) ---
    mov r13, [g_pagenow]
    test r13, r13
    jz .add_now_clause
    lea rdi, [s_post_php]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .post_status_clause
    lea rdi, [s_edit_php]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .post_status_clause

.add_now_clause:
    call rt_time
    mov r14, rax
    lea rdi, [s_gmdate_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    call rt_gmdate
    mov r14, rax
    lea rdi, [rsp + 136]
    lea rsi, [sql_and_gmt_le]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, r14
    call buf_append_str
    lea rdi, [rsp + 136]
    mov esi, "'"
    call buf_append_byte

    lea rdi, [s_DISTINCT]
    call str_from_cstr
    mov [rsp + 40], rax         ; distinct = "DISTINCT"

.post_status_clause:
    cmp qword [rbx + WPQ_IS_PAGE], 0
    je .ps_not_page
    lea rdi, [rsp + 136]
    lea rsi, [sql_st_static]
    call buf_append_cstr
    jmp .ps_done

.ps_not_page:
    cmp qword [rbx + WPQ_IS_SINGLE], 0
    je .ps_listing
    lea rdi, [rsp + 136]
    lea rsi, [sql_st_not_static]
    call buf_append_cstr
    jmp .ps_done

.ps_listing:
    lea rdi, [rsp + 136]
    lea rsi, [sql_st_pub_open]
    call buf_append_cstr
    mov rax, [g_user_ID]
    test rax, rax
    jz .ps_close
    ; PATCHED: (int) $user_ID
    lea rdi, [rsp + 136]
    lea rsi, [sql_st_or_auth]
    call buf_append_cstr
    lea rdi, [rsp + 136]
    mov rsi, [g_user_ID]
    call buf_append_i64
    lea rdi, [rsp + 136]
    lea rsi, [sql_st_not_draft]
    call buf_append_cstr
    jmp .ps_done
.ps_close:
    lea rdi, [rsp + 136]
    mov esi, ')'
    call buf_append_byte

.ps_done:
    lea rdi, [rsp + 136]
    call buf_to_str
    mov [rsp + 24], rax         ; where

    ; Apply posts_where & posts_join filters (classes.php:518-519)
    lea rdi, [h_posts_where]
    mov rsi, [rsp + 24]
    call _apply_str_filter
    mov [rsp + 24], rax

    lea rdi, [h_posts_join]
    mov rsi, [rsp + 48]
    call _apply_str_filter
    mov [rsp + 48], rax

    ; --- Paging (classes.php:522-548, PATCHED clamping!) ---
    cmp qword [rbx + WPQ_IS_SINGLE], 0
    jne .after_paging
    mov rdi, r12
    lea rsi, [k_nopaging]
    call _qv_not_php_empty
    test eax, eax
    jnz .after_paging

    mov rdi, r12
    lea rsi, [k_paged]
    call _qv_get_int
    cmp rax, 1
    jge .pg_ok
    mov rax, 1
.pg_ok:
    mov r14, rax                ; $page >= 1

    mov rdi, r12
    lea rsi, [k_posts_per_page]
    call _qv_get_int
    cmp rax, 1
    jge .ppp_ok
    mov rax, 1
.ppp_ok:
    mov r15, rax                ; $posts_per_page >= 1

    ; Check what_to_show
    mov rdi, r12
    lea rsi, [k_what_to_show]
    call _qv_get_str
    mov r13, rax

    lea rdi, [s_posts]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_days_paging

    ; what_to_show == 'posts': LIMIT ($page - 1) * $posts_per_page, $posts_per_page
    ; PHP 4.4 parity: signed 64-bit multiplication overflow promotes to double (%.14G)
    mov rax, r14
    dec rax
    imul rax, r15
    jo .posts_lim_float
    mov rdi, rax
    call str_from_i64
    jmp .posts_lim_have_str
.posts_lim_float:
    mov rax, r14
    dec rax
    cvtsi2sd xmm0, rax
    cvtsi2sd xmm1, r15
    mulsd xmm0, xmm1
    call zval_float
    mov rdi, rax
    call zval_to_str
.posts_lim_have_str:
    mov [rsp + 88], rax         ; offset Str*
    lea rdi, [rsp + 104]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_limit]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 88]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_comma_sp]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, r15
    call buf_append_i64
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 32], rax         ; limits
    jmp .after_paging

.chk_days_paging:
    lea rdi, [s_days]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .after_paging

    ; what_to_show == 'days' (classes.php:536-547)
    ; PHP 4.4 parity: signed 64-bit overflow promotes startrow / endrow to double (%.14G)
    mov rax, r14
    dec rax
    imul rax, r15               ; startrow
    jo .days_start_float
    mov r13, rax                ; startrow int64
    mov rdi, r13
    call str_from_i64
    mov [rsp + 88], rax         ; startrow Str*
    mov rax, r13
    add rax, r15
    jo .days_end_float
    dec rax                     ; endrow int64
    mov rdi, rax
    call str_from_i64
    mov [rsp + 96], rax         ; endrow Str*
    jmp .days_have_rows
.days_end_float:
    cvtsi2sd xmm0, r13
    cvtsi2sd xmm1, r15
    addsd xmm0, xmm1
    mov eax, 1
    cvtsi2sd xmm1, rax
    subsd xmm0, xmm1
    call zval_float
    mov rdi, rax
    call zval_to_str
    mov [rsp + 96], rax         ; endrow Str*
    jmp .days_have_rows
.days_start_float:
    mov rax, r14
    dec rax
    cvtsi2sd xmm0, rax
    cvtsi2sd xmm1, r15
    mulsd xmm0, xmm1
    movsd [rsp + 72], xmm0      ; save startrow double
    call zval_float
    mov rdi, rax
    call zval_to_str
    mov [rsp + 88], rax         ; startrow Str*
    movsd xmm0, [rsp + 72]
    cvtsi2sd xmm1, r15
    addsd xmm0, xmm1
    mov eax, 1
    cvtsi2sd xmm1, rax
    subsd xmm0, xmm1
    call zval_float
    mov rdi, rax
    call zval_to_str
    mov [rsp + 96], rax         ; endrow Str*
.days_have_rows:

    ; start_date query
    lea rdi, [rsp + 104]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_max_dt]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 48]         ; join
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_where_1eq1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 24]         ; where
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_grp_ymd_lim]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 88]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_comma_1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .sd_ok
    call str_empty
.sd_ok:
    mov [rsp + 56], rax         ; start_date

    ; end_date query
    lea rdi, [rsp + 104]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_min_dt]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 48]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_where_1eq1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 24]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_grp_ymd_lim]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 96]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_comma_1]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .ed_ok
    call str_empty
.ed_ok:
    mov [rsp + 64], rax         ; end_date

    lea rdi, [rsp + 104]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 24]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_and_dt_ge]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 64]
    call buf_append_str
    cmp r14, 1
    jle .days_p1
    lea rdi, [rsp + 104]
    lea rsi, [sql_and_dt_le]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 56]
    call buf_append_str
.days_p1:
    lea rdi, [rsp + 104]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 24], rax

.after_paging:
    ; Post-paging filters (classes.php:552-558)
    lea rdi, [h_posts_where_pg]
    mov rsi, [rsp + 24]
    call _apply_str_filter
    mov [rsp + 24], rax

    ; $where .= " GROUP BY $wpdb->posts.ID"
    lea rdi, [rsp + 104]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 24]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_group_by]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_dot_ID]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [rsp + 24], rax

    lea rdi, [h_posts_join_pg]
    mov rsi, [rsp + 48]
    call _apply_str_filter
    mov [rsp + 48], rax

    ; $orderby = apply_filters('posts_orderby', "post_" . $q['orderby'])
    lea rdi, [s_post_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 184]
    call str_concat
    lea rdi, [h_posts_orderby]
    mov rsi, rax
    call _apply_str_filter
    mov [rsp + 184], rax

    ; $request = " SELECT $distinct * FROM $wpdb->posts $join WHERE 1=1".$where." ORDER BY " . $orderby . " $limits";
    lea rdi, [rsp + 104]
    mov rsi, 512
    call buf_init
    lea rdi, [rsp + 104]
    lea rsi, [sql_sel_pre]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 40]         ; distinct
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_star_from]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 48]         ; join
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_where_1eq1_no]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 24]         ; where
    call buf_append_str
    lea rdi, [rsp + 104]
    lea rsi, [sql_order_by]
    call buf_append_cstr
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 184]        ; orderby
    call buf_append_str
    lea rdi, [rsp + 104]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 104]
    mov rsi, [rsp + 32]         ; limits
    call buf_append_str
    lea rdi, [rsp + 104]
    call buf_to_str
    mov [g_request], rax
    mov [rbx + WPQ_REQUEST], rax

    ; Execute query
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r13, rax                ; posts PhpArray* or NULL

    ; Single post status visibility check (classes.php:562-578)
    cmp qword [rbx + WPQ_IS_SINGLE], 0
    je .apply_the_posts
    test r13, r13
    jz .apply_the_posts
    mov rdi, r13
    call arr_count
    test rax, rax
    jz .apply_the_posts

    mov rdi, r13
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .apply_the_posts
    mov r14, [rax + ZVAL_VAL]   ; posts[0] PhpArray*
    mov rdi, r14
    lea rsi, [k_post_status]
    call _qv_get_str
    mov r15, rax                ; post_status Str*

    lea rdi, [s_publish]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .apply_the_posts

    ; Not publish: user must be logged in
    cmp qword [g_user_ID], 0
    je .clear_posts

    lea rdi, [s_draft]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_private

    ; draft: user_can_edit_post($user_ID, $post->ID, $blog_id)
    ; Match PHP functions-post.php:360: user_can_edit_post calls get_post($post_id) before checking author_level >= 10
    mov rdi, r14
    lea rsi, [k_ID]
    call _qv_get_int
    mov r15, rax
    mov rdi, r15
    call get_post
    mov rdi, [g_user_ID]
    mov rsi, r15
    mov rdx, [g_blog_id]
    call user_can_edit_post
    test rax, rax
    jz .clear_posts
    jmp .apply_the_posts

.chk_private:
    lea rdi, [s_private]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .apply_the_posts
    mov rdi, r14
    lea rsi, [k_post_author]
    call _qv_get_int
    cmp rax, [g_user_ID]
    je .apply_the_posts

.clear_posts:
    call arr_new
    mov r13, rax

.apply_the_posts:
    lea rdi, [h_the_posts]
    mov rsi, r13
    call _apply_arr_filter
    mov r13, rax
    mov [rbx + WPQ_POSTS], r13

    mov rdi, r13
    call arr_count
    mov [rbx + WPQ_POST_COUNT], rax
    test rax, rax
    jz .no_first_post
    mov rdi, r13
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .no_first_post
    mov rax, [rax + ZVAL_VAL]
    mov [rbx + WPQ_POST], rax
.no_first_post:
    mov rdi, r13
    call update_post_caches

    mov [rbx + WPQ_QUERY_VARS], r12

    ; Match PHP wp-blog-header.php:182-185: when query var 'posts' is non-empty,
    ; extract($wp_query->query_vars) overwrites $posts (aliased by reference to $wp_query->posts)
    ; with the string while leaving $wp_query->post_count unchanged.
    mov rdi, r12
    lea rsi, [s_posts]
    call _qv_get_str
    cmp qword [rax + STR_LEN], 0
    je .ret_posts
    call arr_new
    mov r13, rax
    mov [rbx + WPQ_POSTS], r13
.ret_posts:
    mov rax, r13

    add rsp, 192
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wp_query_next_post(WpQuery* q)
; source: wp-includes/classes.php:593
; ----------------------------------------------------------------------------
global wp_query_next_post
wp_query_next_post:
    push rbx
    mov rbx, rdi
    inc qword [rbx + WPQ_CURRENT_POST]
    mov rdi, [rbx + WPQ_POSTS]
    test rdi, rdi
    jz .null
    mov rsi, [rbx + WPQ_CURRENT_POST]
    call arr_get_int
    test rax, rax
    jz .null
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .null
    mov rax, [rax + ZVAL_VAL]
    mov [rbx + WPQ_POST], rax
    pop rbx
    ret
.null:
    mov qword [rbx + WPQ_POST], 0
    xor eax, eax
    pop rbx
    ret

; ----------------------------------------------------------------------------
; void wp_query_the_post(WpQuery* q)
; source: wp-includes/classes.php:601
; ----------------------------------------------------------------------------
global wp_query_the_post
wp_query_the_post:
    push rbx
    mov rbx, rdi
    mov qword [rbx + WPQ_IN_THE_LOOP], 1
    call wp_query_next_post
    mov [g_post], rax
    mov rdi, rax
    call setup_postdata
    pop rbx
    ret

; ----------------------------------------------------------------------------
; int64_t wp_query_have_posts(WpQuery* q)
; source: wp-includes/classes.php:607
; ----------------------------------------------------------------------------
global wp_query_have_posts
wp_query_have_posts:
    mov rax, [rdi + WPQ_CURRENT_POST]
    inc rax
    cmp rax, [rdi + WPQ_POST_COUNT]
    jl .yes
    mov qword [rdi + WPQ_IN_THE_LOOP], 0
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

; ----------------------------------------------------------------------------
; void wp_query_rewind_posts(WpQuery* q)
; source: wp-includes/classes.php:615
; ----------------------------------------------------------------------------
global wp_query_rewind_posts
wp_query_rewind_posts:
    push rbx
    mov rbx, rdi
    mov qword [rbx + WPQ_CURRENT_POST], -1
    cmp qword [rbx + WPQ_POST_COUNT], 0
    jle .done
    mov rdi, [rbx + WPQ_POSTS]
    test rdi, rdi
    jz .done
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .done
    mov rax, [rax + ZVAL_VAL]
    mov [rbx + WPQ_POST], rax
.done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wp_query_query(WpQuery* q, Str* query_str)
; source: wp-includes/classes.php:622
; ----------------------------------------------------------------------------
global wp_query_query
wp_query_query:
    push rbx
    mov rbx, rdi
    call wp_query_parse_query
    mov rdi, rbx
    call wp_query_get_posts
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wp_query_get_queried_object(WpQuery* q)
; source: wp-includes/classes.php:627
; ----------------------------------------------------------------------------
global wp_query_get_queried_object
wp_query_get_queried_object:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov rax, [rbx + WPQ_QUERIED_OBJ]
    test rax, rax
    jnz .done

    mov qword [rbx + WPQ_QUERIED_OBJ], 0
    mov qword [rbx + WPQ_QUERIED_OBJ_ID], 0

    cmp qword [rbx + WPQ_IS_CATEGORY], 0
    je .chk_single
    lea rdi, [k_cat]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call wp_query_get
    mov [rsp], rax              ; save raw cat Str*
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r12, rax
    test r12, r12
    jnz .cat_qobj_fetch
    ; PHP 4.4 parity (functions.php:579-593): non-empty non-'0' string (e.g. 'DESC') passes
    ; empty($category)==false, casts to (int)0, misses $cache_categories[0], and runs 1 query.
    mov rax, [rsp]
    test rax, rax
    jz .cat_qobj_fetch
    cmp qword [rax + STR_LEN], 0
    je .cat_qobj_fetch
    mov rdi, rax
    call _str_eq_zero
    test eax, eax
    jnz .cat_qobj_fetch
    mov rdi, -1
    call get_category
    xor eax, eax
    jmp .cat_qobj_chk
.cat_qobj_fetch:
    mov rdi, r12
    call get_category
.cat_qobj_chk:
    test rax, rax
    jnz .cat_qobj_ok
    ; Match PHP 4.4 get_category() auto-vivifying $category->cat_ID into empty stdClass
    call arr_new
.cat_qobj_ok:
    mov [rbx + WPQ_QUERIED_OBJ], rax
    mov [rbx + WPQ_QUERIED_OBJ_ID], r12
    jmp .ret_obj

.chk_single:
    mov rax, [rbx + WPQ_IS_SINGLE]
    or rax, [rbx + WPQ_IS_PAGE]
    test rax, rax
    jz .chk_author
    mov r12, [rbx + WPQ_POST]
    mov [rbx + WPQ_QUERIED_OBJ], r12
    test r12, r12
    jz .ret_obj
    mov rdi, r12
    lea rsi, [k_ID]
    call _qv_get_int
    mov [rbx + WPQ_QUERIED_OBJ_ID], rax
    jmp .ret_obj

.chk_author:
    cmp qword [rbx + WPQ_IS_AUTHOR], 0
    je .ret_obj
    lea rdi, [k_author]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call wp_query_get
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r12, rax
    mov rdi, [g_cache_userdata]
    test rdi, rdi
    jz .ret_obj
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .ret_obj
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_obj
    mov rax, [rax + ZVAL_VAL]
    mov [rbx + WPQ_QUERIED_OBJ], rax
    mov [rbx + WPQ_QUERIED_OBJ_ID], r12

.ret_obj:
    mov rax, [rbx + WPQ_QUERIED_OBJ]
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; int64_t wp_query_get_queried_object_id(WpQuery* q)
; source: wp-includes/classes.php:656
; ----------------------------------------------------------------------------
global wp_query_get_queried_object_id
wp_query_get_queried_object_id:
    push rbx
    mov rbx, rdi
    call wp_query_get_queried_object
    mov rax, [rbx + WPQ_QUERIED_OBJ_ID]
    pop rbx
    ret

; ============================================================================
; Global Loop Wrappers (functions.php:881, 1106, 1419-1434)
; ============================================================================

; ----------------------------------------------------------------------------
; int64_t have_posts(void)
; source: wp-includes/functions.php:1419
; ----------------------------------------------------------------------------
global have_posts
have_posts:
    lea rdi, [g_wp_query]
    jmp wp_query_have_posts

; ----------------------------------------------------------------------------
; void rewind_posts(void)
; source: wp-includes/functions.php:1425
; ----------------------------------------------------------------------------
global rewind_posts
rewind_posts:
    lea rdi, [g_wp_query]
    jmp wp_query_rewind_posts

; ----------------------------------------------------------------------------
; void the_post(void)
; source: wp-includes/functions.php:1431
; ----------------------------------------------------------------------------
global the_post
the_post:
    lea rdi, [g_wp_query]
    jmp wp_query_the_post

; ----------------------------------------------------------------------------
; PhpArray* query_posts(Str* query)
; source: wp-includes/functions.php:1106
; ----------------------------------------------------------------------------
global query_posts
query_posts:
    mov rsi, rdi
    lea rdi, [g_wp_query]
    jmp wp_query_query

; ----------------------------------------------------------------------------
; void setup_postdata(PhpArray* post)
; source: wp-includes/functions.php:881
; ----------------------------------------------------------------------------
global setup_postdata
setup_postdata:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; post PhpArray*
    test rbx, rbx
    jz .done

    ; $id = $post->ID
    mov rdi, rbx
    lea rsi, [k_ID]
    call _qv_get_int
    mov [g_id], rax

    ; $authordata = get_userdata($post->post_author)
    mov rdi, rbx
    lea rsi, [k_post_author]
    call _qv_get_int
    mov rdi, rax
    call get_userdata
    mov [g_authordata], rax

    ; $day = mysql2date('d.m.y', $post->post_date)
    mov rdi, rbx
    lea rsi, [k_post_date]
    call _qv_get_str
    mov r12, rax
    lea rdi, [s_dmy_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov edx, 1
    call mysql2date
    mov [g_currentday], rax

    ; $currentmonth = mysql2date('m', $post->post_date)
    lea rdi, [s_m_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov edx, 1
    call mysql2date
    mov [g_currentmonth], rax

    mov qword [g_numpages], 1
    lea rdi, [k_page]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .have_pg
    mov rax, 1
.have_pg:
    mov [g_page], rax

    cmp qword [g_wp_query + WPQ_IS_SINGLE], 0
    jne .set_more1
    cmp qword [g_wp_query + WPQ_IS_PAGE], 0
    je .chk_nextpage
.set_more1:
    mov qword [g_more], 1

.chk_nextpage:
    mov rdi, rbx
    lea rsi, [k_post_content]
    call _qv_get_str
    mov r12, rax                ; content

    lea rdi, [re_nextpage]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call regex_match_pat
    test eax, eax
    jz .single_page

    cmp qword [g_page], 1
    jle .mp_set
    mov qword [g_more], 1
.mp_set:
    mov qword [g_multipage], 1
    lea rdi, [s_nextpage]
    call str_from_cstr
    mov r13, rax                ; "<!--nextpage-->"

    lea rdi, [s_nl_nextpage_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    mov rdx, r12
    call str_replace
    mov r12, rax

    lea rdi, [s_nl_nextpage]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    mov rdx, r12
    call str_replace
    mov r12, rax

    lea rdi, [s_nextpage_nl]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    mov rdx, r12
    call str_replace
    mov r12, rax

    mov rdi, r13
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov [g_pages], rax
    mov rdi, rax
    call arr_count
    mov [g_numpages], rax
    jmp .done

.single_page:
    ; WPASM 1.5.2 functions.php:908 sets $pages[0] = $post->post_content WITHOUT
    ; reinitializing $pages = array(), preserving $pages[1..N] from earlier multi-page posts.
    mov r13, [g_pages]
    test r13, r13
    jnz .sp_have_arr
    call arr_new
    mov r13, rax
    mov [g_pages], r13
.sp_have_arr:
    mov rdi, r12
    call zval_str
    mov rdi, r13
    xor esi, esi
    mov rdx, rax
    call arr_set_int
    mov qword [g_multipage], 0

.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; WP_Rewrite Methods (classes.php:750-1305)
; ============================================================================

; Internal: _wpr_push_cstr(PhpArray *arr, const char *cstr)
_wpr_push_cstr:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    pop rbx
    ret

; Internal: _wpr_add_rewrite_tag(Str *tag, Str *pattern, Str *query)
; source: wp-includes/classes.php:1045
_wpr_add_rewrite_tag:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; tag
    mov r12, rsi                ; pattern
    mov r13, rdx                ; query

    mov rdi, rbx
    call zval_str
    mov rdi, rax
    mov rsi, [g_wpr_rewritecode]
    xor edx, edx
    call arr_search
    test rax, rax
    jz .append_new

    ; Replace at existing int index
    mov rdi, rax
    call zval_to_int
    mov rbx, rax                ; position
    mov rdi, r12
    call zval_str
    mov rdi, [g_wpr_rewritereplace]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int
    mov rdi, r13
    call zval_str
    mov rdi, [g_wpr_queryreplace]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int
    jmp .done

.append_new:
    mov rdi, rbx
    call zval_str
    mov rdi, [g_wpr_rewritecode]
    mov rsi, rax
    call arr_push
    mov rdi, r12
    call zval_str
    mov rdi, [g_wpr_rewritereplace]
    mov rsi, rax
    call arr_push
    mov rdi, r13
    call zval_str
    mov rdi, [g_wpr_queryreplace]
    mov rsi, rax
    call arr_push
.done:
    pop r13
    pop r12
    pop rbx
    ret

; Internal: _wpr_preg_index(int64_t number) -> Str*
; source: wp-includes/classes.php:846
_wpr_preg_index:
    push rbx
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi                ; number
    mov rdi, rsp
    mov rsi, 32
    call buf_init

    mov rdi, rsp
    mov esi, '$'
    call buf_append_byte

    mov rax, [g_wp_rewrite + WPR_MATCHES]
    test rax, rax
    jz .plain
    cmp qword [rax + STR_LEN], 0
    je .plain

    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, '['
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    mov esi, ']'
    call buf_append_byte
    jmp .fin

.plain:
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
.fin:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop rbx
    ret

; ----------------------------------------------------------------------------
; void wp_rewrite_init(void)
; source: wp-includes/classes.php:1266
; ----------------------------------------------------------------------------
global wp_rewrite_init
wp_rewrite_init:
    push rbx
    push r12
    sub rsp, 8

    ; Default bases
    lea rdi, [s_wpr_author]
    call str_from_cstr
    mov [g_wp_rewrite + WPR_AUTHOR_BASE], rax
    lea rdi, [s_wpr_search]
    call str_from_cstr
    mov [g_wp_rewrite + WPR_SEARCH_BASE], rax
    lea rdi, [s_wpr_comments]
    call str_from_cstr
    mov [g_wp_rewrite + WPR_COMMENTS_BASE], rax
    lea rdi, [s_wpr_feed]
    call str_from_cstr
    mov [g_wp_rewrite + WPR_FEED_BASE], rax
    lea rdi, [s_wpr_index]
    call str_from_cstr
    mov [g_wp_rewrite + WPR_INDEX], rax
    call str_empty
    mov [g_wp_rewrite + WPR_MATCHES], rax

    ; Populate rewritecode, rewritereplace, queryreplace, feeds arrays
    call arr_new
    mov rbx, rax
    mov [g_wpr_rewritecode], rbx
    mov rdi, rbx
    lea rsi, [s_tok_year]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_monthnum]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_day]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_hour]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_minute]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_second]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_postname]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_post_id]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_category]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_author]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_pagename]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_tok_search]
    call _wpr_push_cstr

    call arr_new
    mov rbx, rax
    mov [g_wpr_rewritereplace], rbx
    mov rdi, rbx
    lea rsi, [s_rep_year]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_2d]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_2d]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_2d]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_2d]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_2d]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_nslash]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_digits]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_lazy]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_nslash]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_nslash]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_rep_greedy]
    call _wpr_push_cstr

    call arr_new
    mov rbx, rax
    mov [g_wpr_queryreplace], rbx
    mov rdi, rbx
    lea rsi, [s_q_year]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_monthnum]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_day]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_hour]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_minute]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_second]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_name]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_p]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_catname]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_authname]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_pagename]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_q_s]
    call _wpr_push_cstr

    call arr_new
    mov rbx, rax
    mov [g_wpr_feeds], rbx
    mov rdi, rbx
    lea rsi, [s_feed_feed]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_feed_rdf]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_feed_rss]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_feed_rss2]
    call _wpr_push_cstr
    mov rdi, rbx
    lea rsi, [s_feed_atom]
    call _wpr_push_cstr

    ; $this->permalink_structure = get_settings('permalink_structure')
    lea rdi, [k_permalink_struct]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_ps
    call str_empty
.have_ps:
    mov rbx, rax
    mov [g_wp_rewrite + WPR_PERMALINK_STRUCT], rbx

    ; $this->front = substr($permalink_structure, 0, strpos($permalink_structure, '%'))
    lea rdi, [s_pct]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jle .empty_front
    mov rdi, rbx
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov [g_wp_rewrite + WPR_FRONT], rax
    jmp .set_root
.empty_front:
    call str_empty
    mov [g_wp_rewrite + WPR_FRONT], rax

.set_root:
    call str_empty
    mov [g_wp_rewrite + WPR_ROOT], rax
    call wp_rewrite_using_index_permalinks
    test rax, rax
    jz .get_cat_base
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, [g_wp_rewrite + WPR_INDEX]
    mov rsi, rax
    call str_concat
    mov [g_wp_rewrite + WPR_ROOT], rax

.get_cat_base:
    lea rdi, [k_category_base]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_cb
    call str_empty
.have_cb:
    mov [g_wp_rewrite + WPR_CATEGORY_BASE], rax

    ; Clear cached structures
    mov qword [g_wp_rewrite + WPR_CATEGORY_STRUCT], 0
    mov qword [g_wp_rewrite + WPR_AUTHOR_STRUCT], 0
    mov qword [g_wp_rewrite + WPR_DATE_STRUCT], 0
    mov qword [g_wp_rewrite + WPR_PAGE_STRUCT], 0
    mov qword [g_wp_rewrite + WPR_SEARCH_STRUCT], 0
    mov qword [g_wp_rewrite + WPR_FEED_STRUCT], 0
    mov qword [g_wp_rewrite + WPR_COMMENTS_FEED_ST], 0
    mov qword [g_wp_rewrite + WPR_RULES], 0

    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; int64_t wp_rewrite_using_permalinks(void)
; source: wp-includes/classes.php:819
; ----------------------------------------------------------------------------
global wp_rewrite_using_permalinks
wp_rewrite_using_permalinks:
    mov rax, [g_wp_rewrite + WPR_PERMALINK_STRUCT]
    test rax, rax
    jz .no
    cmp qword [rax + STR_LEN], 0
    je .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; int64_t wp_rewrite_using_index_permalinks(void)
; source: wp-includes/classes.php:826
; ----------------------------------------------------------------------------
global wp_rewrite_using_index_permalinks
wp_rewrite_using_index_permalinks:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, [g_wp_rewrite + WPR_PERMALINK_STRUCT]
    test rbx, rbx
    jz .no
    cmp qword [rbx + STR_LEN], 0
    je .no

    ; preg_match('#^/*' . $this->index . '#', $this->permalink_structure)
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_rw_idx_re_pre]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_INDEX]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_rw_idx_re_suf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    movzx eax, al
    add rsp, BUF_SIZE
    pop rbx
    ret
.no:
    xor eax, eax
    add rsp, BUF_SIZE
    pop rbx
    ret

; ----------------------------------------------------------------------------
; int64_t wp_rewrite_using_mod_rewrite_permalinks(void)
; source: wp-includes/classes.php:839
; ----------------------------------------------------------------------------
global wp_rewrite_using_mod_rewrite_permalinks
wp_rewrite_using_mod_rewrite_permalinks:
    sub rsp, 8
    call wp_rewrite_using_permalinks
    test rax, rax
    jz .no
    call wp_rewrite_using_index_permalinks
    test rax, rax
    jnz .no
    mov eax, 1
    add rsp, 8
    ret
.no:
    xor eax, eax
    add rsp, 8
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_date_permastruct(void)
; source: wp-includes/classes.php:874
; ----------------------------------------------------------------------------
global wp_rewrite_get_date_permastruct
wp_rewrite_get_date_permastruct:
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rax, [g_wp_rewrite + WPR_DATE_STRUCT]
    test rax, rax
    jnz .done

    mov rbx, [g_wp_rewrite + WPR_PERMALINK_STRUCT]
    test rbx, rbx
    jz .empty_false
    cmp qword [rbx + STR_LEN], 0
    je .empty_false

    ; Check 3 endians
    xor r12d, r12d
    lea rdi, [s_wpr_ymd]
    call str_from_cstr
    mov r13, rax
    mov rdi, rbx
    mov rsi, r13
    xor edx, edx
    call str_pos
    test rax, rax
    jns .found_endian

    lea rdi, [s_wpr_dmy]
    call str_from_cstr
    mov r13, rax
    mov rdi, rbx
    mov rsi, r13
    xor edx, edx
    call str_pos
    test rax, rax
    jns .found_endian

    lea rdi, [s_wpr_mdy]
    call str_from_cstr
    mov r13, rax
    mov rdi, rbx
    mov rsi, r13
    xor edx, edx
    call str_pos
    test rax, rax
    jns .found_endian

    lea rdi, [s_wpr_ymd]
    call str_from_cstr
    mov r13, rax

.found_endian:
    ; r13 = date_endian Str*
    mov r12, [g_wp_rewrite + WPR_FRONT]

    ; preg_match_all('/%.+?%/', $permalink_structure, $tokens)
    lea rdi, [re_percent_tok]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp], rax              ; re
    call arr_new
    mov [rsp + 8], rax          ; tokens
    mov rdi, [rsp]
    mov rsi, rbx
    mov rdx, rax
    mov ecx, PREG_PATTERN_ORDER
    call regex_match_all
    mov rdi, [rsp + 8]          ; tokens
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .build_ds
    mov rbx, [rax + ZVAL_VAL]   ; tokens[0] PhpArray*
    lea rdi, [s_tok_post_id]
    call str_from_cstr
    mov [rsp], rax              ; "%post_id%"
    mov rbx, [rbx + ARR_HEAD]
.tok_loop:
    test rbx, rbx
    jz .build_ds
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    mov rsi, [rsp]
    call str_eq
    test eax, eax
    jnz .add_date_pfx
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .tok_loop
.add_date_pfx:
    ; Note: in WP 1.5.2 classes.php:904-910 $tok_index stays 1, so any %post_id% adds 'date/'!
    lea rdi, [s_wpr_date_sl]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov r12, rax

.build_ds:
    mov rdi, r12
    mov rsi, r13
    call str_concat
    mov [g_wp_rewrite + WPR_DATE_STRUCT], rax
    jmp .done

.empty_false:
    call str_empty
    mov [g_wp_rewrite + WPR_DATE_STRUCT], rax
    xor eax, eax
.done:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_year_permastruct(void)
; source: wp-includes/classes.php:917
; ----------------------------------------------------------------------------
global wp_rewrite_get_year_permastruct
wp_rewrite_get_year_permastruct:
    push rbx
    push r12
    sub rsp, 8
    call wp_rewrite_get_date_permastruct
    test rax, rax
    jz .ret_null
    cmp qword [rax + STR_LEN], 0
    je .ret_null
    mov rbx, rax
    call str_empty
    mov r12, rax
    lea rdi, [s_tok_monthnum]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call str_replace
    mov rbx, rax
    lea rdi, [s_tok_day]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call str_replace
    mov rbx, rax
    lea rdi, [re_multi_slash]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r12, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_month_permastruct(void)
; source: wp-includes/classes.php:932
; ----------------------------------------------------------------------------
global wp_rewrite_get_month_permastruct
wp_rewrite_get_month_permastruct:
    push rbx
    push r12
    sub rsp, 8
    call wp_rewrite_get_date_permastruct
    test rax, rax
    jz .ret_null
    cmp qword [rax + STR_LEN], 0
    je .ret_null
    mov rbx, rax
    call str_empty
    mov r12, rax
    lea rdi, [s_tok_day]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call str_replace
    mov rbx, rax
    lea rdi, [re_multi_slash]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r12, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_day_permastruct(void)
; source: wp-includes/classes.php:946
; ----------------------------------------------------------------------------
global wp_rewrite_get_day_permastruct
wp_rewrite_get_day_permastruct:
    jmp wp_rewrite_get_date_permastruct

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_category_permastruct(void)
; source: wp-includes/classes.php:950
; ----------------------------------------------------------------------------
global wp_rewrite_get_category_permastruct
wp_rewrite_get_category_permastruct:
    push rbx
    mov rax, [g_wp_rewrite + WPR_CATEGORY_STRUCT]
    test rax, rax
    jnz .done
    call wp_rewrite_using_permalinks
    test rax, rax
    jz .ret_false

    mov rbx, [g_wp_rewrite + WPR_CATEGORY_BASE]
    test rbx, rbx
    jz .def_cat
    cmp qword [rbx + STR_LEN], 0
    je .def_cat
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    jmp .add_tok
.def_cat:
    lea rdi, [s_wpr_category_sl]
    call str_from_cstr
    mov rdi, [g_wp_rewrite + WPR_FRONT]
    mov rsi, rax
    call str_concat
    mov rbx, rax
.add_tok:
    lea rdi, [s_tok_category]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov [g_wp_rewrite + WPR_CATEGORY_STRUCT], rax
    jmp .done
.ret_false:
    call str_empty
    mov [g_wp_rewrite + WPR_CATEGORY_STRUCT], rax
    xor eax, eax
.done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_author_permastruct(void)
; source: wp-includes/classes.php:970
; ----------------------------------------------------------------------------
global wp_rewrite_get_author_permastruct
wp_rewrite_get_author_permastruct:
    push rbx
    sub rsp, BUF_SIZE
    mov rax, [g_wp_rewrite + WPR_AUTHOR_STRUCT]
    test rax, rax
    jnz .done
    call wp_rewrite_using_permalinks
    test rax, rax
    jz .ret_false

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_FRONT]
    call buf_append_str
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_AUTHOR_BASE]
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [s_tok_author]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov [g_wp_rewrite + WPR_AUTHOR_STRUCT], rax
    jmp .done
.ret_false:
    call str_empty
    mov [g_wp_rewrite + WPR_AUTHOR_STRUCT], rax
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_search_permastruct(void)
; source: wp-includes/classes.php:985
; ----------------------------------------------------------------------------
global wp_rewrite_get_search_permastruct
wp_rewrite_get_search_permastruct:
    push rbx
    sub rsp, BUF_SIZE
    mov rax, [g_wp_rewrite + WPR_SEARCH_STRUCT]
    test rax, rax
    jnz .done
    call wp_rewrite_using_permalinks
    test rax, rax
    jz .ret_false

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_ROOT]
    call buf_append_str
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_SEARCH_BASE]
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [s_tok_search]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov [g_wp_rewrite + WPR_SEARCH_STRUCT], rax
    jmp .done
.ret_false:
    call str_empty
    mov [g_wp_rewrite + WPR_SEARCH_STRUCT], rax
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_page_permastruct(void)
; source: wp-includes/classes.php:1000
; ----------------------------------------------------------------------------
global wp_rewrite_get_page_permastruct
wp_rewrite_get_page_permastruct:
    push rbx
    mov rax, [g_wp_rewrite + WPR_PAGE_STRUCT]
    test rax, rax
    jnz .done
    call wp_rewrite_using_permalinks
    test rax, rax
    jz .ret_false
    lea rdi, [s_tok_pagename]
    call str_from_cstr
    mov rdi, [g_wp_rewrite + WPR_ROOT]
    mov rsi, rax
    call str_concat
    mov [g_wp_rewrite + WPR_PAGE_STRUCT], rax
    jmp .done
.ret_false:
    call str_empty
    mov [g_wp_rewrite + WPR_PAGE_STRUCT], rax
    xor eax, eax
.done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_get_feed_permastruct(void)
; source: wp-includes/classes.php:1015
; ----------------------------------------------------------------------------
global wp_rewrite_get_feed_permastruct
wp_rewrite_get_feed_permastruct:
    push rbx
    sub rsp, BUF_SIZE
    mov rax, [g_wp_rewrite + WPR_FEED_STRUCT]
    test rax, rax
    jnz .done
    call wp_rewrite_using_permalinks
    test rax, rax
    jz .ret_false

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_ROOT]
    call buf_append_str
    mov rdi, rsp
    mov rsi, [g_wp_rewrite + WPR_FEED_BASE]
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [s_tok_feed]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov [g_wp_rewrite + WPR_FEED_STRUCT], rax
    jmp .done
.ret_false:
    call str_empty
    mov [g_wp_rewrite + WPR_FEED_STRUCT], rax
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; _ltrim_slash(Str *s) -> Str*
; Strips leading '/' bytes only (avoids runtime str_ltrim ecx-clobber bug).
_ltrim_slash:
    test rdi, rdi
    jz str_empty
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    xor ecx, ecx
.loop:
    cmp rcx, r9
    jae .mk
    cmp byte [r8 + rcx], '/'
    jne .mk
    inc rcx
    jmp .loop
.mk:
    lea rdi, [r8 + rcx]
    mov rsi, r9
    sub rsi, rcx
    jmp str_new

; ----------------------------------------------------------------------------
; Internal: _wpr_generate_rewrite_rules(Str *permalink_structure,
;     int64_t page, int64_t feed, int64_t forcomments, int64_t walk_dirs) -> PhpArray*
; source: wp-includes/classes.php:1060
; ----------------------------------------------------------------------------
_wpr_generate_rewrite_rules:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Locals (256 bytes; 5 pushes(40)+256=296, +8=304, 16-aligned!)
    ;   [rsp + 0]   : Str* permalink_structure
    ;   [rsp + 8]   : int64_t page_flag
    ;   [rsp + 16]  : int64_t feed_flag
    ;   [rsp + 24]  : int64_t forcomments
    ;   [rsp + 32]  : int64_t walk_dirs
    ;   [rsp + 40]  : Str* feedregex2
    ;   [rsp + 48]  : Str* feedregex
    ;   [rsp + 56]  : Str* trackbackregex
    ;   [rsp + 64]  : Str* pageregex
    ;   [rsp + 72]  : Str* front
    ;   [rsp + 80]  : PhpArray* queries
    ;   [rsp + 88]  : PhpArray* dirs
    ;   [rsp + 96]  : int64_t num_dirs
    ;   [rsp + 104] : PhpArray* post_rewrite
    ;   [rsp + 112] : Str* struct_cur
    ;   [rsp + 120] : int64_t j
    ;   [rsp + 128] : Str* match_cur
    ;   [rsp + 136] : Str* query_cur
    ;   [rsp + 144] : int64_t num_toks
    ;   [rsp + 152] : PhpArray* rewrite_cur
    ;   [rsp + 160] : Str* tmp0
    ;   [rsp + 168] : Str* tmp1
    ;   [rsp + 176] : Str* tmp2
    ;   [rsp + 184] : Str* tmp3
    ;   [rsp + 192] : Regex* re_pct_tok
    ;   [rsp + 200] : StrBuf buf (32 bytes: 200..231)
    ;   [rsp + 232] : Str* slash_str
    ;   [rsp + 240] : Str* index_str
    sub rsp, 256

    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov [rsp + 16], rdx
    mov [rsp + 24], rcx
    mov [rsp + 32], r8

    test rdi, rdi
    jnz .have_ps_in
    call str_empty
    mov [rsp + 0], rax
.have_ps_in:

    lea rdi, [s_slash]
    call str_from_cstr
    mov [rsp + 232], rax

    mov rax, [g_wp_rewrite + WPR_INDEX]
    mov [rsp + 240], rax

    ; Build $feedregex2 = '(' . trim('feed|rdf|rss|rss2|atom|', '|') . ')/?$'
    lea rdi, [rsp + 200]
    mov rsi, 64
    call buf_init
    mov rbx, [g_wpr_feeds]
    mov rbx, [rbx + ARR_HEAD]
.fr_loop:
    test rbx, rbx
    jz .fr_done
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    lea rdi, [rsp + 200]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '|'
    call buf_append_byte
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .fr_loop
.fr_done:
    lea rdi, [rsp + 200]
    call buf_to_str
    mov rbx, rax
    lea rdi, [s_pipe]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_trim
    mov rbx, rax

    lea rdi, [rsp + 200]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 200]
    mov esi, '('
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 200]
    lea rsi, [s_rw_feed_end]
    call buf_append_cstr
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 40], rax         ; feedregex2

    ; $feedregex = $this->feed_base . '/' . $feedregex2
    lea rdi, [rsp + 200]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [g_wp_rewrite + WPR_FEED_BASE]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '/'
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 40]
    call buf_append_str
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 48], rax         ; feedregex

    lea rdi, [s_rw_tb_re]
    call str_from_cstr
    mov [rsp + 56], rax
    lea rdi, [s_rw_page_re]
    call str_from_cstr
    mov [rsp + 64], rax

    ; $front = substr($permalink_structure, 0, strpos($permalink_structure, '%'))
    lea rdi, [s_pct]
    call str_from_cstr
    mov rdi, [rsp + 0]
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jle .gr_empty_front
    mov rdi, [rsp + 0]
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov [rsp + 72], rax
    jmp .gr_tokens
.gr_empty_front:
    call str_empty
    mov [rsp + 72], rax

.gr_tokens:
    ; preg_match_all('/%.+?%/', $permalink_structure, $tokens)
    lea rdi, [re_percent_tok]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 192], rax        ; re_pct_tok

    call arr_new
    mov r12, rax                ; tokens
    mov rdi, [rsp + 192]
    mov rsi, [rsp + 0]
    mov rdx, r12
    mov ecx, PREG_PATTERN_ORDER
    call regex_match_all

    ; Extract tokens[0]
    mov rdi, r12
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .gr_no_toks
    mov r12, [rax + ZVAL_VAL]   ; tokens[0] PhpArray*
    jmp .gr_build_queries
.gr_no_toks:
    call arr_new
    mov r12, rax

.gr_build_queries:
    call arr_new
    mov [rsp + 80], rax         ; queries
    mov rdi, r12
    call arr_count
    mov r13, rax                ; num_tokens
    xor r14d, r14d              ; i = 0
.q_loop:
    cmp r14, r13
    jae .q_done
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    test r14, r14
    jz .q_first
    mov rdi, [rsp + 80]
    lea rsi, [r14 - 1]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    lea rdi, [rsp + 200]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '&'
    call buf_append_byte
.q_first:
    mov rdi, r12
    mov rsi, r14
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdx, rax
    mov rdi, [g_wpr_rewritecode]
    mov rsi, [g_wpr_queryreplace]
    call _str_replace_arrays
    lea rdi, [rsp + 200]
    mov rsi, rax
    call buf_append_str

    lea rdi, [r14 + 1]
    call _wpr_preg_index
    lea rdi, [rsp + 200]
    mov rsi, rax
    call buf_append_str

    lea rdi, [rsp + 200]
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 80]
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    inc r14
    jmp .q_loop

.q_done:
    ; $structure = $permalink_structure
    mov rbx, [rsp + 0]
    ; if ($front != '/') $structure = str_replace($front, '', $structure)
    mov rdi, [rsp + 72]
    mov rsi, [rsp + 232]
    call str_eq
    test eax, eax
    jnz .gr_trim_struct
    cmp qword [rsp + 72], 0
    je .gr_trim_struct
    mov rax, [rsp + 72]
    cmp qword [rax + STR_LEN], 0
    je .gr_trim_struct
    call str_empty
    mov rdi, [rsp + 72]
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    mov rbx, rax
.gr_trim_struct:
    mov rdi, rbx
    mov rsi, [rsp + 232]        ; "/"
    call str_trim
    mov rbx, rax                ; trimmed structure

    ; if ($walk_dirs) $dirs = explode('/', $structure); else $dirs[] = $structure;
    cmp qword [rsp + 32], 0
    je .gr_no_walk
    mov rdi, [rsp + 232]
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov [rsp + 88], rax
    jmp .gr_front_clean
.gr_no_walk:
    call arr_new
    mov [rsp + 88], rax
    mov rdi, rbx
    call zval_str
    mov rdi, [rsp + 88]
    mov rsi, rax
    call arr_push

.gr_front_clean:
    mov rdi, [rsp + 88]
    call arr_count
    mov [rsp + 96], rax         ; num_dirs

    ; $front = preg_replace('|^/+|', '', $front)
    lea rdi, [re_lead_slash]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    call str_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp + 72]
    xor ecx, ecx
    call regex_replace
    mov [rsp + 72], rax

    call arr_new
    mov [rsp + 104], rax        ; post_rewrite
    mov rax, [rsp + 72]
    mov [rsp + 112], rax        ; struct = front
    mov qword [rsp + 120], 0    ; j = 0

.dir_loop:
    mov rax, [rsp + 120]
    cmp rax, [rsp + 96]
    jae .dir_done

    ; $struct .= $dirs[$j] . '/'; $struct = ltrim($struct, '/');
    mov rdi, [rsp + 88]
    mov rsi, rax
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 112]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '/'
    call buf_append_byte
    lea rdi, [rsp + 200]
    call buf_to_str
    mov rdi, rax
    call _ltrim_slash
    mov [rsp + 112], rax        ; struct

    ; $match = str_replace($rewritecode, $rewritereplace, $struct)
    mov rdi, [g_wpr_rewritecode]
    mov rsi, [g_wpr_rewritereplace]
    mov rdx, rax
    call _str_replace_arrays
    mov [rsp + 128], rax        ; match

    ; $num_toks = preg_match_all('/%.+?%/', $struct, $toks)
    mov rdi, [rsp + 192]
    mov rsi, [rsp + 112]
    xor edx, edx
    mov ecx, PREG_PATTERN_ORDER
    call regex_match_all
    mov [rsp + 144], rax        ; num_toks

    ; $query = ($num_toks > 0) ? $queries[$num_toks - 1] : ''
    test rax, rax
    jle .dir_empty_q
    mov rdi, [rsp + 80]
    lea rsi, [rax - 1]
    call arr_get_int
    test rax, rax
    jz .dir_empty_q
    mov rdi, rax
    call zval_to_str
    mov [rsp + 136], rax
    jmp .dir_build_subrules
.dir_empty_q:
    call str_empty
    mov [rsp + 136], rax

.dir_build_subrules:
    ; preg_index($num_toks + 1) -> r15
    mov rdi, [rsp + 144]
    inc rdi
    call _wpr_preg_index
    mov r15, rax

    ; $rewrite = array()
    call arr_new
    mov [rsp + 152], rax

    ; if ($feed)
    cmp qword [rsp + 16], 0
    je .dir_chk_page

    ; $feedmatch = $match . $feedregex
    mov rdi, [rsp + 128]
    mov rsi, [rsp + 48]
    call str_concat
    mov [rsp + 160], rax
    ; $feedquery = $index . '?' . $query . '&feed=' . preg_index(num_toks+1) [. '&withcomments=1']
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 240]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '?'
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 136]
    call buf_append_str
    lea rdi, [rsp + 200]
    lea rsi, [s_rw_feed_eq]
    call buf_append_cstr
    lea rdi, [rsp + 200]
    mov rsi, r15
    call buf_append_str
    cmp qword [rsp + 24], 0
    je .dir_fq_done
    lea rdi, [rsp + 200]
    lea rsi, [s_rw_withcomm]
    call buf_append_cstr
.dir_fq_done:
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 168], rax        ; feedquery (same as feedquery2!)

    ; Set feedmatch => feedquery
    mov rdi, [rsp + 168]
    call zval_str
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 160]
    mov rdx, rax
    call arr_set_str

    ; Set feedmatch2 => feedquery2
    mov rdi, [rsp + 128]
    mov rsi, [rsp + 40]
    call str_concat
    mov [rsp + 160], rax
    mov rdi, [rsp + 168]
    call zval_str
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 160]
    mov rdx, rax
    call arr_set_str

.dir_chk_page:
    cmp qword [rsp + 8], 0
    je .dir_chk_toks

    ; $pagematch = $match . $pageregex
    mov rdi, [rsp + 128]
    mov rsi, [rsp + 64]
    call str_concat
    mov [rsp + 160], rax

    ; $pagequery = $index . '?' . $query . '&paged=' . preg_index(num_toks+1)
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 240]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '?'
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 136]
    call buf_append_str
    lea rdi, [rsp + 200]
    lea rsi, [s_rw_paged_eq]
    call buf_append_cstr
    lea rdi, [rsp + 200]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 168], rax

    ; $rewrite = $rewrite + array($pagematch => $pagequery)
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 160]
    call arr_key_exists_str
    test eax, eax
    jnz .dir_chk_toks
    mov rdi, [rsp + 168]
    call zval_str
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 160]
    mov rdx, rax
    call arr_set_str

.dir_chk_toks:
    cmp qword [rsp + 144], 0
    je .dir_union_post

    ; Determine if $post == 1 (classes.php:1133-1135)
    xor r13d, r13d              ; post = 0
    mov r12, [rsp + 112]        ; struct

    lea rdi, [s_tok_postname]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .is_post_rule

    lea rdi, [s_tok_post_id]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .is_post_rule

    lea rdi, [s_tok_pagename]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .is_post_rule

    ; All 6 date/time tokens?
    lea rdi, [s_tok_year]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .not_post_rule
    lea rdi, [s_tok_monthnum]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .not_post_rule
    lea rdi, [s_tok_day]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .not_post_rule
    lea rdi, [s_tok_hour]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .not_post_rule
    lea rdi, [s_tok_minute_bug]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .not_post_rule
    lea rdi, [s_tok_second]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .not_post_rule

.is_post_rule:
    mov r13d, 1
    ; $trackbackmatch = $match . $trackbackregex
    mov rdi, [rsp + 128]
    mov rsi, [rsp + 56]
    call str_concat
    mov [rsp + 176], rax        ; trackbackmatch

    ; $trackbackquery = $index . '?' . $query . '&tb=1'
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 240]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '?'
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 136]
    call buf_append_str
    lea rdi, [rsp + 200]
    lea rsi, [s_rw_tb_1]
    call buf_append_cstr
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 184], rax        ; trackbackquery

    ; $match = rtrim($match, '/') . '(/[0-9]+)?/?$'
    mov rdi, [rsp + 128]
    mov rsi, [rsp + 232]
    call str_rtrim
    mov [rsp + 160], rax
    lea rdi, [s_rw_post_pg]
    call str_from_cstr
    mov rdi, [rsp + 160]
    mov rsi, rax
    call str_concat
    mov [rsp + 128], rax

    ; $query = $index . '?' . $query . '&page=' . preg_index(num_toks+1)
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 240]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '?'
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 136]
    call buf_append_str
    lea rdi, [rsp + 200]
    lea rsi, [s_rw_page_eq]
    call buf_append_cstr
    lea rdi, [rsp + 200]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 136], rax
    jmp .dir_add_main_rule

.not_post_rule:
    ; $match .= '?$'
    lea rdi, [s_rw_opt_end]
    call str_from_cstr
    mov rdi, [rsp + 128]
    mov rsi, rax
    call str_concat
    mov [rsp + 128], rax

    ; $query = $index . '?' . $query
    lea rdi, [rsp + 200]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 240]
    call buf_append_str
    lea rdi, [rsp + 200]
    mov esi, '?'
    call buf_append_byte
    lea rdi, [rsp + 200]
    mov rsi, [rsp + 136]
    call buf_append_str
    lea rdi, [rsp + 200]
    call buf_to_str
    mov [rsp + 136], rax

.dir_add_main_rule:
    ; $rewrite = $rewrite + array($match => $query)
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 128]
    call arr_key_exists_str
    test eax, eax
    jnz .dir_chk_tb_pre
    mov rdi, [rsp + 136]
    call zval_str
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 128]
    mov rdx, rax
    call arr_set_str

.dir_chk_tb_pre:
    test r13d, r13d
    jz .dir_union_post
    ; $rewrite = array($trackbackmatch => $trackbackquery) + $rewrite
    call arr_new
    mov r14, rax
    mov rdi, [rsp + 184]
    call zval_str
    mov rdi, r14
    mov rsi, [rsp + 176]
    mov rdx, rax
    call arr_set_str
    mov rdi, r14
    mov rsi, [rsp + 152]
    call _arr_union
    mov [rsp + 152], rax

.dir_union_post:
    ; $post_rewrite = $rewrite + $post_rewrite
    mov rdi, [rsp + 152]
    mov rsi, [rsp + 104]
    call _arr_union
    mov [rsp + 104], rax

    inc qword [rsp + 120]
    jmp .dir_loop

.dir_done:
    mov rax, [rsp + 104]
    add rsp, 256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal: _wpr_page_rewrite_rules(void) -> PhpArray*
; source: wp-includes/classes.php:858
_wpr_page_rewrite_rules:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; 5 pushes(40)+48=88 (+8=96, 16-aligned!)

    call arr_new
    mov rbx, rax                ; rewrite_rules

    call wp_rewrite_get_page_permastruct
    mov r12, rax                ; page_structure

    lea rdi, [k_page_uris]
    call str_from_cstr
    mov rdi, rax
    call get_option_zval
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done

    mov r13, [rax + ZVAL_VAL]   ; uris PhpArray*
    mov r14, [r13 + ARR_HEAD]
.loop:
    test r14, r14
    jz .done
    ; Get URI key as Str*
    cmp qword [r14 + ENTRY_KEY_IS_INT], 0
    jne .int_k
    mov r15, [r14 + ENTRY_KEY_STR]
    jmp .have_k
.int_k:
    mov rdi, [r14 + ENTRY_KEY_INT]
    call str_from_i64
    mov r15, rax
.have_k:
    ; pattern = "($uri)"
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov esi, '('
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    mov esi, ')'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov r15, rax

    lea rdi, [s_tok_pagename]
    call str_from_cstr
    mov [rsp + BUF_SIZE], rax
    lea rdi, [s_q_pagename]
    call str_from_cstr
    mov rdx, rax
    mov rdi, [rsp + BUF_SIZE]
    mov rsi, r15
    call _wpr_add_rewrite_tag

    mov rdi, r12                ; page_structure
    mov esi, 1                  ; page = true
    mov edx, 1                  ; feed = true
    xor ecx, ecx                ; forcomments = false
    mov r8d, 1                  ; walk_dirs = true
    call _wpr_generate_rewrite_rules
    mov rdi, rbx
    mov rsi, rax
    call _arr_union
    mov rbx, rax

    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.done:
    mov rax, rbx
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal: _wpr_rewrite_rules(void) -> PhpArray*
; source: wp-includes/classes.php:1168
_wpr_rewrite_rules:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64                 ; 5 pushes(40)+64=104 (+8=112, 16-aligned!)
    ; [0]=post, [8]=date, [16]=root, [24]=comm, [32]=search, [40]=cat, [48]=auth, [56]=page

    call wp_rewrite_using_permalinks
    test rax, rax
    jnz .build
    call arr_new
    jmp .done

.build:
    ; Post
    mov rdi, [g_wp_rewrite + WPR_PERMALINK_STRUCT]
    mov esi, 1
    mov edx, 1
    xor ecx, ecx
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_post_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 0], rax

    ; Date
    call wp_rewrite_get_date_permastruct
    mov rdi, rax
    mov esi, 1
    mov edx, 1
    xor ecx, ecx
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_date_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 8], rax

    ; Root ($this->root . '/')
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, [g_wp_rewrite + WPR_ROOT]
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov esi, 1
    mov edx, 1
    xor ecx, ecx
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_root_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 16], rax

    ; Comments ($this->root . $this->comments_base, true, true, true, true)
    mov rdi, [g_wp_rewrite + WPR_ROOT]
    mov rsi, [g_wp_rewrite + WPR_COMMENTS_BASE]
    call str_concat
    mov rdi, rax
    mov esi, 1
    mov edx, 1
    mov ecx, 1                  ; forcomments = true
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_comm_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 24], rax

    ; Search
    call wp_rewrite_get_search_permastruct
    mov rdi, rax
    mov esi, 1
    mov edx, 1
    xor ecx, ecx
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_srch_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 32], rax

    ; Categories
    call wp_rewrite_get_category_permastruct
    mov rdi, rax
    mov esi, 1
    mov edx, 1
    xor ecx, ecx
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_cat_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 40], rax

    ; Authors
    call wp_rewrite_get_author_permastruct
    mov rdi, rax
    mov esi, 1
    mov edx, 1
    xor ecx, ecx
    mov r8d, 1
    call _wpr_generate_rewrite_rules
    lea rdi, [h_auth_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 48], rax

    ; Pages
    call _wpr_page_rewrite_rules
    lea rdi, [h_page_rw_rules]
    mov rsi, rax
    call _apply_arr_filter
    mov [rsp + 56], rax

    ; Combine in exact order (classes.php:1209):
    ; page + root + comments + search + category + author + date + post
    mov rdi, [rsp + 56]
    mov rsi, [rsp + 16]
    call _arr_union
    mov rdi, rax
    mov rsi, [rsp + 24]
    call _arr_union
    mov rdi, rax
    mov rsi, [rsp + 32]
    call _arr_union
    mov rdi, rax
    mov rsi, [rsp + 40]
    call _arr_union
    mov rdi, rax
    mov rsi, [rsp + 48]
    call _arr_union
    mov rdi, rax
    mov rsi, [rsp + 8]
    call _arr_union
    mov rdi, rax
    mov rsi, [rsp + 0]
    call _arr_union
    mov [g_wp_rewrite + WPR_RULES], rax

    lea rdi, [h_gen_rw_rules]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

    lea rdi, [h_rw_rules_arr]
    mov rsi, [g_wp_rewrite + WPR_RULES]
    call _apply_arr_filter
    mov [g_wp_rewrite + WPR_RULES], rax

.done:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wp_rewrite_rules(void)
; source: wp-includes/classes.php:1216
; ----------------------------------------------------------------------------
global wp_rewrite_rules
wp_rewrite_rules:
    sub rsp, 8
    lea rdi, [s_wpr_matches]
    call str_from_cstr
    mov [g_wp_rewrite + WPR_MATCHES], rax
    call _wpr_rewrite_rules
    add rsp, 8
    ret

; ----------------------------------------------------------------------------
; Str* wp_rewrite_mod_rewrite_rules(void)
; source: wp-includes/classes.php:1221
; ----------------------------------------------------------------------------
global wp_rewrite_mod_rewrite_rules
wp_rewrite_mod_rewrite_rules:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; 5 pushes(40)+64=104 (+8=112, 16-aligned!)
    ; [0..31]=buf, [32]=site_root, [40]=home_root, [48]=lazy_dot, [56]=greedy_dot

    call wp_rewrite_using_permalinks
    test rax, rax
    jnz .build
    call str_empty
    jmp .done

.build:
    ; $site_root = trailingslashit(parse_url(get_settings('siteurl'))['path'])
    lea rdi, [k_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call parse_url
    mov rdi, rax
    lea rsi, [k_path]
    call _qv_get_str
    mov rdi, rax
    call trailingslashit
    mov [rsp + 32], rax

    ; $home_root = trailingslashit(parse_url(get_settings('home'))['path'])
    lea rdi, [k_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rdi, rax
    call parse_url
    mov rdi, rax
    lea rsi, [k_path]
    call _qv_get_str
    mov rdi, rax
    call trailingslashit
    mov [rsp + 40], rax

    call str_empty
    mov [g_wp_rewrite + WPR_MATCHES], rax
    call _wpr_rewrite_rules
    mov r12, rax                ; rewrite rules PhpArray*

    mov rdi, r12
    call arr_count
    mov r13, rax                ; num_rules

    mov rdi, rsp
    mov rsi, 1024
    call buf_init
    mov rdi, rsp
    lea rsi, [s_mod_hdr1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]         ; home_root
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_mod_hdr2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_mod_hdr3]
    call buf_append_cstr

    lea rdi, [s_lazy_dot]
    call str_from_cstr
    mov [rsp + 48], rax
    lea rdi, [s_greedy_dot]
    call str_from_cstr
    mov [rsp + 56], rax

    mov r14, [r12 + ARR_HEAD]
.loop:
    test r14, r14
    jz .foot
    cmp qword [r14 + ENTRY_KEY_IS_INT], 0
    jne .ik
    mov rbx, [r14 + ENTRY_KEY_STR]
    jmp .got_k
.ik:
    mov rdi, [r14 + ENTRY_KEY_INT]
    call str_from_i64
    mov rbx, rax
.got_k:
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; query

    ; Apache 1.3 compat: replace '.+?' -> '.+'
    mov rdi, [rsp + 48]
    mov rsi, [rsp + 56]
    mov rdx, rbx
    call str_replace
    mov rbx, rax                ; match

    mov rdi, rsp
    lea rsi, [s_mod_rule_pre]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte

    ; if (strstr($query, $this->index)) use $home_root else $site_root
    mov rdi, r15
    mov rsi, [g_wp_rewrite + WPR_INDEX]
    call str_strstr
    test rax, rax
    jz .use_site
    mov rsi, [rsp + 40]
    jmp .app_root
.use_site:
    mov rsi, [rsp + 32]
.app_root:
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_mod_rule_suf]
    call buf_append_cstr

    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.foot:
    mov rdi, rsp
    lea rsi, [s_mod_foot]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    lea rdi, [h_mod_rw_rules]
    mov rsi, rax
    call _apply_str_filter
    lea rdi, [h_rw_rules]
    mov rsi, rax
    call _apply_str_filter

.done:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; retrospam_mgr::move_spam [PATCHED (int) cast]
; ============================================================================

; ----------------------------------------------------------------------------
; int64_t retrospam_move_spam(Str* ids)
; source: wp-includes/classes.php:693
; ----------------------------------------------------------------------------
global retrospam_move_spam
retrospam_move_spam:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; 5 pushes(40)+48=88 (+8=96, 16-aligned!)

    mov rbx, rdi                ; ids Str*
    xor r12d, r12d              ; cnt = 0
    test rbx, rbx
    jz .emit_msg

    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r13, rax
    mov r14, [r13 + ARR_HEAD]

.loop:
    test r14, r14
    jz .emit_msg
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_int            ; PATCHED: $comment = (int) $comment
    mov r15, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_retro1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_retro2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_i64
    mov rdi, rsp
    mov esi, "'"
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    test rax, rax
    jz .next
    inc r12
.next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.emit_msg:
    lea rdi, [s_retro_p1]
    call http_echo_cstr
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_retro_p2]
    call http_echo_cstr
    cmp r12, 1
    je .no_plural
    lea rdi, [s_retro_s]
    call http_echo_cstr
.no_plural:
    lea rdi, [s_retro_p3]
    call http_echo_cstr

    mov rax, r12
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
