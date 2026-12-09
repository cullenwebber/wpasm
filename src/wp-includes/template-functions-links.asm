; ============================================================================
; src/wp-includes/template-functions-links.asm
; WPASM 1.5.2 Template Functions — Links (PATCHED)
; Source: reference/wp-patched/wp-includes/template-functions-links.php
;         reference/wp-patched/wp-includes/template-functions-category.php:22
;         reference/wp-patched/wp-includes/template-functions-author.php:125
;         reference/wp-patched/wp-includes/feed-functions.php:92,109
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_TF_LINKS
%include "wp_api.inc"

section .rodata
s_the_permalink_flt:    db "the_permalink", 0
s_post_link_flt:        db "post_link", 0
s_page_link_flt:        db "page_link", 0
s_year_link_flt:        db "year_link", 0
s_month_link_flt:       db "month_link", 0
s_day_link_flt:         db "day_link", 0
s_feed_link_flt:        db "feed_link", 0
s_category_link_flt:    db "category_link", 0
s_cat_feed_link_flt:    db "category_feed_link", 0
s_author_link_flt:      db "author_link", 0
s_auth_feed_link_flt:   db "author_feed_link", 0
s_the_title_flt:        db "the_title", 0

s_home:                 db "home", 0
s_siteurl:              db "siteurl", 0
s_permalink_structure:  db "permalink_structure", 0
s_gmt_offset:           db "gmt_offset", 0
s_blogfilename:         db "blogfilename", 0
s_static:               db "static", 0
s_draft:                db "draft", 0
s_ID:                   db "ID", 0
s_post_status:          db "post_status", 0
s_post_date:            db "post_date", 0
s_post_title:           db "post_title", 0
s_post_name:            db "post_name", 0
s_post_author:          db "post_author", 0
s_post_parent:          db "post_parent", 0
s_cat_ID:               db "cat_ID", 0
s_category_nicename:    db "category_nicename", 0
s_category_parent:      db "category_parent", 0
s_user_nicename:        db "user_nicename", 0
s_comment_ID:           db "comment_ID", 0
s_path:                 db "path", 0
s_what_to_show:         db "what_to_show", 0
s_posts_val:            db "posts", 0

; Anchor
s_title:                db "title", 0
s_id_lower:             db "id", 0
s_a_id_open:            db '<a id="', 0
s_a_id_post:            db '<a id="post-', 0
s_a_id_close:           db '"></a>', 0

; Permalink tokens
s_tok_year:             db "%year%", 0
s_tok_monthnum:         db "%monthnum%", 0
s_tok_day:              db "%day%", 0
s_tok_hour:             db "%hour%", 0
s_tok_minute:           db "%minute%", 0
s_tok_second:           db "%second%", 0
s_tok_postname:         db "%postname%", 0
s_tok_post_id:          db "%post_id%", 0
s_tok_category:         db "%category%", 0
s_tok_author:           db "%author%", 0
s_tok_pagename:         db "%pagename%", 0
s_tok_feed:             db "%feed%", 0

s_fmt_Y:                db "Y", 0
s_fmt_m:                db "m", 0
s_fmt_d:                db "d", 0
s_fmt_H:                db "H", 0
s_fmt_i:                db "i", 0
s_fmt_s:                db "s", 0
s_fmt_j:                db "j", 0

s_slash:                db "/", 0
s_qp_p:                 db "/?p=", 0
s_qp_page_id:           db "/?page_id=", 0
s_qp_m:                 db "/?m=", 0
s_qp_feed:              db "/?feed=", 0
s_qp_cat:               db "?cat=", 0
s_qp_author:            db "/?author=", 0
s_qp_feed_cat:          db "?feed=rss2&amp;cat=", 0
s_qp_feed_author:       db "?feed=rss2&amp;author=", 0
s_feed_slash:           db "feed/", 0
s_rss2:                 db "rss2", 0
s_comments_under:       db "comments_", 0
s_comments_dash:        db "comments-", 0
s_re_slashes:           db "#/+#", 0
s_comments_def:         db "comments", 0
s_feed_def:             db "feed", 0
s_slash_tok_feed:       db "/%feed%", 0

; Edit links
s_edit_this:            db "Edit This", 0
s_edit_post_path:       db "/wp-admin/post.php?action=edit&amp;post=", 0
s_edit_cmt_path:        db "/wp-admin/post.php?action=editcomment&amp;comment=", 0
s_sp_a_dq:              db ' <a href="', 0
s_dq_gt:                db '">', 0
s_sp_a_sq:              db " <a href='", 0
s_sq_gt:                db "'>", 0
s_a_close_sp:           db "</a> ", 0

; Prev/Next post
s_inner_join_1:         db " INNER JOIN ", 0
s_inner_join_2:         db " ON ", 0
s_inner_join_3:         db ".ID= ", 0
s_inner_join_4:         db ".post_id ", 0
s_and_cat_1:            db " AND (category_id = ", 0
s_or_cat:               db " OR category_id = ", 0
s_and_str:              db "and", 0
s_and_post_cat_ne:      db " AND post_category != ", 0
s_mysql:                db "mysql", 0
s_sql_prev_1:           db "SELECT ID, post_title FROM ", 0
s_sql_prev_2:           db " WHERE post_date < '", 0
s_sql_prev_3:           db "' AND post_status = 'publish' ", 0
s_sql_prev_4:           db " ORDER BY post_date DESC LIMIT 1", 0
s_sql_next_1:           db "SELECT ID,post_title FROM ", 0
s_sql_next_2:           db " WHERE post_date > '", 0
s_sql_next_3:           db "' AND post_date < '", 0
s_sql_next_4:           db "' AND post_status = 'publish' ", 0
s_sql_next_5:           db " AND ID != ", 0
s_sql_next_6:           db " ORDER BY post_date ASC LIMIT 1", 0

s_def_prev_fmt:         db "&laquo; %link", 0
s_def_next_fmt:         db "%link &raquo;", 0
s_def_link_tok:         db "%title", 0
s_tok_link:             db "%link", 0
s_a_href_open:          db '<a href="', 0
s_a_close:              db "</a>", 0
s_pct:                  db "%", 0
s_def_prev_old:         db "previous post: ", 0
s_def_next_old:         db "next post: ", 0
s_yes:                  db "yes", 0
s_no:                   db "no", 0

; Pagination
s_REQUEST_URI:          db "REQUEST_URI", 0
s_PHP_SELF:             db "PHP_SELF", 0
s_paged:                db "paged", 0
s_paged_eq:             db "paged=", 0
s_page_slash:           db "page/", 0
s_qmark:                db "?", 0
s_amp_paged_eq:         db "&amp;paged=", 0
s_re_lead_slashes:      db "|^/+|", 0
s_re_paged_q:           db "/paged[^\d]+\d+/", 0
s_re_page_mod:          db "|page/?\d+|", 0
s_re_amp_ent:           db "/&([^#])(?![a-z]{1,8};)/", 0
s_repl_amp_ent:         db "&#038;$1", 0
s_re_from_grp:          db "#FROM (.*) GROUP BY#", 0
s_sql_cnt_from:         db "SELECT COUNT(ID) FROM ", 0
s_lt:                   db "<", 0
s_gt:                   db ">", 0
s_dq:                   db '"', 0
s_sq:                   db "'", 0
s_ent_lt:               db "&lt;", 0
s_ent_gt:               db "&gt;", 0
s_ent_quot:             db "&quot;", 0
s_ent_apos:             db "&#039;", 0
s_def_next_lbl:         db "Next Page &raquo;", 0
s_def_prev_lbl:         db "&laquo; Previous Page", 0
s_def_nav_sep:          db " &#8212; ", 0
s_index_php:            db "index.php", 0
s_ck_mnp:               db "__max_num_pages", 0

section .bss
align 8
; Per-request cache of $max_num_pages keyed by g_request pointer
s_mnp_req_ptr:          resq 1
s_mnp_valid:            resq 1
s_mnp_val:              resq 1

section .text

; ----------------------------------------------------------------------------
; Local helpers
; ----------------------------------------------------------------------------
_tfl_opt:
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

_tfl_obj_str:
    push rbx
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jnz .ok
.empty:
    call str_empty
.ok:
    pop rbx
    ret

_tfl_obj_int:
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

_tfl_is_empty:
    test rdi, rdi
    jz .yes
    cmp qword [rdi + STR_LEN], 0
    je .yes
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

_tfl_str_eq_cstr:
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

_tfl_filter1:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    test r12, r12
    jnz .ok
    call str_empty
    mov r12, rax
.ok:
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

; _tfl_filter2_zval(const char *tag, Str *val, ZVal *arg1) -> Str*
_tfl_filter2_zval:
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rbx, rdi
    mov r12, rsi
    mov [rsp], rdx
    test r12, r12
    jnz .ok
    call str_empty
    mov r12, rax
.ok:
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

; _tfl_replace_cstr(Str *subject, const char *search_cstr, Str *repl) -> Str*
_tfl_replace_cstr:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rdx
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    mov rdx, r12
    call str_replace
    pop r13
    pop r12
    pop rbx
    ret

; _tfl_replace_cstr_cstr(Str *subject, const char *search_cstr, const char *repl_cstr) -> Str*
_tfl_replace_cstr_cstr:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rdx
    mov rdi, rsi
    call str_from_cstr
    mov rbx, rax
    mov rdi, r13
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call str_replace
    pop r13
    pop r12
    pop rbx
    ret

; _tfl_regex_replace_cstr(const char *pat_cstr, const char *repl_cstr, Str *subj) -> Str*
_tfl_regex_replace_cstr:
    push rbx
    push r12
    push r13
    mov r12, rsi
    mov r13, rdx
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .fallback
    mov rbx, rax
    mov rdi, r12
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r13
    xor ecx, ecx
    call regex_replace
    pop r13
    pop r12
    pop rbx
    ret
.fallback:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret

; _tfl_gmt_now() -> int64_t timestamp + gmt_offset*3600
_tfl_gmt_now:
    push rbx
    lea rdi, [s_gmt_offset]
    call _tfl_opt
    mov rdi, rax
    mov rsi, 10
    call str_intval
    imul rbx, rax, 3600
    call rt_time
    add rax, rbx
    pop rbx
    ret

; _tfl_get_page_uri(int64_t page_id) -> Str*
; source: wp-includes/functions.php:1059
_tfl_get_page_uri:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    call get_page
    test rax, rax
    jz .empty
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_post_name]
    call _tfl_obj_str
    mov rdi, rax
    call urldecode
    mov r13, rax                ; $uri

    mov rdi, r12
    lea rsi, [s_post_parent]
    call _tfl_obj_int
    mov r14, rax
    mov rdi, r12
    lea rsi, [s_ID]
    call _tfl_obj_int
    cmp r14, rax
    je .ret_uri                 ; page cannot be its own parent

    xor ebx, ebx                ; depth safety guard (max 64)
.parent_loop:
    test r14, r14
    jz .ret_uri
    cmp rbx, 64
    jge .ret_uri
    inc rbx
    mov rdi, r14
    call get_page
    test rax, rax
    jz .ret_uri
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_post_name]
    call _tfl_obj_str
    mov rdi, rax
    call urldecode
    mov r14, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov r13, rax
    mov rdi, r12
    lea rsi, [s_post_parent]
    call _tfl_obj_int
    mov r14, rax
    jmp .parent_loop

.ret_uri:
    mov rax, r13
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.empty:
    call str_empty
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _tfl_compute_max_num_pages() -> int64_t
; Cached per-request in g_cache_userlogins["__max_num_pages"] (reset every request by wp_state_reset)
_tfl_compute_max_num_pages:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8

    mov rdi, [g_cache_userlogins]
    test rdi, rdi
    jz .compute
    lea rsi, [s_ck_mnp]
    call arr_get_cstr
    test rax, rax
    jz .compute
    mov rdi, rax
    call zval_to_int
    jmp .done

.compute:
    mov rbx, 1                  ; default max_num_pages = 1

    mov r12, [g_request]
    test r12, r12
    jz .store_val

    call arr_new
    mov rbx, rax
    lea rdi, [s_re_from_grp]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call regex_match_pat
    test rax, rax
    jz .default_one

    mov rdi, rbx
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .default_one
    mov rdi, rax
    call zval_to_str
    mov r12, rax                ; $fromwhere

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cnt_from]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .default_one
    mov rdi, rax
    mov rsi, 10
    call str_intval             ; numposts
    mov rcx, [g_posts_per_page]
    cmp rcx, 1
    jge .div_ok
    mov rcx, 10
.div_ok:
    ; ceil(numposts / posts_per_page) = (numposts + ppp - 1) / ppp
    test rax, rax
    jle .zero_pages
    lea rax, [rax + rcx - 1]
    xor edx, edx
    div rcx
    mov rbx, rax
    jmp .store_val
.zero_pages:
    xor ebx, ebx
    jmp .store_val
.default_one:
    mov rbx, 1
.store_val:
    cmp qword [g_cache_userlogins], 0
    jne .have_mnp_root
    call arr_new
    mov [g_cache_userlogins], rax
.have_mnp_root:
    mov rdi, rbx
    call zval_int
    mov rdi, [g_cache_userlogins]
    lea rsi, [s_ck_mnp]
    mov rdx, rax
    call arr_set_cstr
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:3
; void the_permalink(void)
; ============================================================================
global the_permalink
the_permalink:
    push rbx
    xor edi, edi
    call get_permalink
    lea rdi, [s_the_permalink_flt]
    mov rsi, rax
    call _tfl_filter1
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:7
; void permalink_link(void)
; ============================================================================
global permalink_link
permalink_link:
    jmp the_permalink

; ============================================================================
; source: template-functions-links.php:11
; void permalink_anchor(Str *mode)
; ============================================================================
global permalink_anchor
permalink_anchor:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jz .mode_id
    mov rdi, r12
    call str_tolower
    mov rdi, rax
    lea rsi, [s_title]
    call _tfl_str_eq_cstr
    test rax, rax
    jz .mode_id

    ; title mode
    lea rdi, [s_a_id_open]
    call http_echo_cstr
    mov rdi, [g_post]
    lea rsi, [s_post_title]
    call _tfl_obj_str
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov rdi, rax
    call http_echo
    mov rdi, [g_id]
    call str_from_i64
    mov rbx, rax
    ; output "-" + id
    sub rsp, 16
    mov byte [rsp], '-'
    mov rdi, rsp
    mov esi, 1
    call http_write
    add rsp, 16
    mov rdi, rbx
    call http_echo
    lea rdi, [s_a_id_close]
    call http_echo_cstr
    jmp .done

.mode_id:
    lea rdi, [s_a_id_post]
    call http_echo_cstr
    mov rdi, [g_id]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_a_id_close]
    call http_echo_cstr
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:25
; Str* get_permalink(int64_t id_or_0)
; ============================================================================
global get_permalink
get_permalink:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [0]=unixtime, [8]=category Str*, [16]=author Str*, [24]=post_id_str

    call get_post
    mov r12, rax                ; $post PhpArray* (may be NULL)
    test r12, r12
    jnz .have_post
    call str_empty
    mov r13, rax
    jmp .not_static
.have_post:

    ; if ($post->post_status == 'static') return get_page_link($post->ID);
    mov rdi, r12
    lea rsi, [s_post_status]
    call _tfl_obj_str
    mov r13, rax                ; post_status
    mov rdi, r13
    lea rsi, [s_static]
    call _tfl_str_eq_cstr
    test rax, rax
    jz .not_static
    mov rdi, r12
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rdi, rax
    call get_page_link
    jmp .done

.not_static:
    lea rdi, [s_permalink_structure]
    call _tfl_opt
    mov r14, rax                ; $permalink

    mov rdi, r14
    call _tfl_is_empty
    test rax, rax
    jnz .ugly_link
    mov rdi, r13
    lea rsi, [s_draft]
    call _tfl_str_eq_cstr
    test rax, rax
    jnz .ugly_link

    ; Fancy permalink
    mov rdi, r12
    lea rsi, [s_post_date]
    call _tfl_obj_str
    mov rdi, rax
    xor esi, esi
    call rt_strtotime
    mov [rsp + 0], rax          ; unixtime

    ; category if %category% in permalink
    call str_empty
    mov [rsp + 8], rax
    lea rdi, [s_tok_category]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .got_cat

    mov rdi, r12
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rdi, rax
    call get_the_category
    test rax, rax
    jz .got_cat
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .got_cat
    mov r15, [rax + ZVAL_VAL]   ; $cats[0]
    mov rdi, r15
    lea rsi, [s_category_nicename]
    call _tfl_obj_str
    mov [rsp + 8], rax
    mov rdi, r15
    lea rsi, [s_category_parent]
    call _tfl_obj_int
    test rax, rax
    jz .got_cat
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    xor esi, esi                ; link = false
    mov rdx, rax                ; sep = '/'
    mov ecx, 1                  ; nicename = true
    call get_category_parents
    mov rdi, rax
    mov rsi, [rsp + 8]
    call str_concat
    mov [rsp + 8], rax

.got_cat:
    ; author nicename
    mov rdi, r12
    lea rsi, [s_post_author]
    call _tfl_obj_int
    mov rdi, rax
    call get_userdata
    mov rdi, rax
    lea rsi, [s_user_nicename]
    call _tfl_obj_str
    mov [rsp + 16], rax

    ; Replace all tokens sequentially in r14
    ; %year%
    lea rdi, [s_fmt_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 0]
    call rt_gmdate
    mov rdi, r14
    lea rsi, [s_tok_year]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %monthnum%
    lea rdi, [s_fmt_m]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 0]
    call rt_gmdate
    mov rdi, r14
    lea rsi, [s_tok_monthnum]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %day%
    lea rdi, [s_fmt_d]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 0]
    call rt_gmdate
    mov rdi, r14
    lea rsi, [s_tok_day]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %hour%
    lea rdi, [s_fmt_H]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 0]
    call rt_gmdate
    mov rdi, r14
    lea rsi, [s_tok_hour]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %minute%
    lea rdi, [s_fmt_i]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 0]
    call rt_gmdate
    mov rdi, r14
    lea rsi, [s_tok_minute]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %second%
    lea rdi, [s_fmt_s]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 0]
    call rt_gmdate
    mov rdi, r14
    lea rsi, [s_tok_second]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %postname% and %pagename%
    mov rdi, r12
    lea rsi, [s_post_name]
    call _tfl_obj_str
    mov r15, rax
    mov rdi, r14
    lea rsi, [s_tok_postname]
    mov rdx, r15
    call _tfl_replace_cstr
    mov r14, rax

    ; %post_id%
    mov rdi, r12
    lea rsi, [s_ID]
    call _tfl_obj_str
    mov rdi, r14
    lea rsi, [s_tok_post_id]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax

    ; %category%
    mov rdi, r14
    lea rsi, [s_tok_category]
    mov rdx, [rsp + 8]
    call _tfl_replace_cstr
    mov r14, rax

    ; %author%
    mov rdi, r14
    lea rsi, [s_tok_author]
    mov rdx, [rsp + 16]
    call _tfl_replace_cstr
    mov r14, rax

    ; %pagename%
    mov rdi, r14
    lea rsi, [s_tok_pagename]
    mov rdx, r15
    call _tfl_replace_cstr
    mov r14, rax

    ; home . replaced
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, r14
    call str_concat
    mov r14, rax
    jmp .apply_flt

.ugly_link:
    lea rdi, [s_home]
    call _tfl_opt
    mov rbx, rax
    lea rdi, [s_qp_p]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r12
    lea rsi, [s_ID]
    call _tfl_obj_str
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov r14, rax

.apply_flt:
    test r12, r12
    jz .flt_null_post
    mov rdi, r12
    call zval_array
    jmp .flt_call
.flt_null_post:
    call zval_null
.flt_call:
    lea rdi, [s_post_link_flt]
    mov rsi, r14
    mov rdx, rax
    call _tfl_filter2_zval
    jmp .done

.ret_empty:
    call str_empty
.done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:80
; Str* get_page_link(int64_t id_or_0)
; ============================================================================
global get_page_link
get_page_link:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rdi
    test r12, r12
    jnz .id_ok
    mov rdi, [g_post]
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov r12, rax
.id_ok:
    call wp_rewrite_get_page_permastruct
    mov r13, rax
    mov rdi, r13
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    mov rdi, r12
    call _tfl_get_page_uri
    mov rdi, r13
    lea rsi, [s_tok_pagename]
    mov rdx, rax
    call _tfl_replace_cstr
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    jmp .flt

.ugly:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_qp_page_id]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

.flt:
    mov rdi, r12
    call zval_int
    lea rdi, [s_page_link_flt]
    mov rsi, rbx
    mov rdx, rax
    call _tfl_filter2_zval

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:100
; Str* get_year_link(int64_t year)
; ============================================================================
global get_year_link
get_year_link:
    push rbx
    push r12
    push r13
    mov r12, rdi
    test r12, r12
    jnz .y_ok
    call _tfl_gmt_now
    mov rbx, rax
    lea rdi, [s_fmt_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r12, rax
.y_ok:
    call wp_rewrite_get_year_permastruct
    mov r13, rax
    mov rdi, r13
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    mov rdi, r12
    call str_from_i64
    mov rdi, r13
    lea rsi, [s_tok_year]
    mov rdx, rax
    call _tfl_replace_cstr
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    jmp .flt

.ugly:
    lea rdi, [s_home]
    call _tfl_opt
    mov rbx, rax
    lea rdi, [s_qp_m]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r12
    call str_from_i64
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax

.flt:
    mov rdi, r12
    call zval_int
    lea rdi, [s_year_link_flt]
    mov rsi, rbx
    mov rdx, rax
    call _tfl_filter2_zval

    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:112
; Str* get_month_link(int64_t year, int64_t month)
; ============================================================================
global get_month_link
get_month_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24

    mov r12, rdi                ; year
    mov r13, rsi                ; month
    test r12, r12
    jnz .y_ok
    call _tfl_gmt_now
    mov rbx, rax
    lea rdi, [s_fmt_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r12, rax
.y_ok:
    test r13, r13
    jnz .m_ok
    call _tfl_gmt_now
    mov rbx, rax
    lea rdi, [s_fmt_m]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r13, rax
.m_ok:
    call wp_rewrite_get_month_permastruct
    mov r14, rax
    mov rdi, r14
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    mov rdi, r12
    call str_from_i64
    mov rdi, r14
    lea rsi, [s_tok_year]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r14, rax
    mov rdi, r13
    mov esi, 2
    call zeroise
    mov rdi, r14
    lea rsi, [s_tok_monthnum]
    mov rdx, rax
    call _tfl_replace_cstr
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    jmp .flt

.ugly:
    lea rdi, [s_home]
    call _tfl_opt
    mov rbx, rax
    lea rdi, [s_qp_m]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r12
    call str_from_i64
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r13
    mov esi, 2
    call zeroise
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax

.flt:
    mov rdi, r12
    call zval_int
    mov [rsp + 0], rax
    mov rdi, r13
    call zval_int
    mov [rsp + 8], rax
    lea rdi, [s_month_link_flt]
    call str_from_cstr
    mov r14, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r14
    mov rsi, rax
    mov rdx, rsp
    mov ecx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:126
; Str* get_day_link(int64_t year, int64_t month, int64_t day)
; ============================================================================
global get_day_link
get_day_link:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32

    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    test r12, r12
    jnz .y_ok
    call _tfl_gmt_now
    mov rbx, rax
    lea rdi, [s_fmt_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r12, rax
.y_ok:
    test r13, r13
    jnz .m_ok
    call _tfl_gmt_now
    mov rbx, rax
    lea rdi, [s_fmt_m]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r13, rax
.m_ok:
    test r14, r14
    jnz .d_ok
    call _tfl_gmt_now
    mov rbx, rax
    lea rdi, [s_fmt_j]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax
.d_ok:
    call wp_rewrite_get_day_permastruct
    mov r15, rax
    mov rdi, r15
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    mov rdi, r12
    call str_from_i64
    mov rdi, r15
    lea rsi, [s_tok_year]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r15, rax
    mov rdi, r13
    mov esi, 2
    call zeroise
    mov rdi, r15
    lea rsi, [s_tok_monthnum]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r15, rax
    mov rdi, r14
    mov esi, 2
    call zeroise
    mov rdi, r15
    lea rsi, [s_tok_day]
    mov rdx, rax
    call _tfl_replace_cstr
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    jmp .flt

.ugly:
    lea rdi, [s_home]
    call _tfl_opt
    mov rbx, rax
    lea rdi, [s_qp_m]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r12
    call str_from_i64
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r13
    mov esi, 2
    call zeroise
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax
    mov rdi, r14
    mov esi, 2
    call zeroise
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax

.flt:
    mov rdi, r12
    call zval_int
    mov [rsp + 0], rax
    mov rdi, r13
    call zval_int
    mov [rsp + 8], rax
    mov rdi, r14
    call zval_int
    mov [rsp + 16], rax
    lea rdi, [s_day_link_flt]
    call str_from_cstr
    mov r15, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r15
    mov rsi, rax
    mov rdx, rsp
    mov ecx, 3
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:143
; Str* get_feed_link(Str *feed)
; ============================================================================
global get_feed_link
get_feed_link:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rdi
    test r12, r12
    jnz .f_ok
    lea rdi, [s_rss2]
    call str_from_cstr
    mov r12, rax
.f_ok:
    call wp_rewrite_get_feed_permastruct
    mov r13, rax
    mov rdi, r13
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    ; Check if 'comments_' in $feed
    lea rdi, [s_comments_under]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .chk_rss2

    ; strip 'comments_'
    call str_empty
    mov rdi, r12
    lea rsi, [s_comments_under]
    mov rdx, rax
    call _tfl_replace_cstr
    mov r12, rax

    ; get_comment_feed_permastruct() -> g_wp_rewrite.comment_feed_structure or root . comments_base . '/' . feed_base . '/%feed%'
    mov rax, [g_wp_rewrite + WPR_COMMENTS_FEED_ST]
    test rax, rax
    jz .build_cfeed
    cmp qword [rax + STR_LEN], 0
    jne .got_cfeed
.build_cfeed:
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rsi, [g_wp_rewrite + WPR_ROOT]
    test rsi, rsi
    jz .cf_no_root
    mov rdi, rsp
    call buf_append_str
.cf_no_root:
    mov rsi, [g_wp_rewrite + WPR_COMMENTS_BASE]
    test rsi, rsi
    jnz .cf_cb
    lea rsi, [s_comments_def]
    mov rdi, rsp
    call buf_append_cstr
    jmp .cf_sl
.cf_cb:
    mov rdi, rsp
    call buf_append_str
.cf_sl:
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rsi, [g_wp_rewrite + WPR_FEED_BASE]
    test rsi, rsi
    jnz .cf_fb
    lea rsi, [s_feed_def]
    mov rdi, rsp
    call buf_append_cstr
    jmp .cf_end
.cf_fb:
    mov rdi, rsp
    call buf_append_str
.cf_end:
    mov rdi, rsp
    lea rsi, [s_slash_tok_feed]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
.got_cfeed:
    mov r13, rax

.chk_rss2:
    mov rdi, r12
    lea rsi, [s_rss2]
    call _tfl_str_eq_cstr
    test rax, rax
    jz .sub_feed
    call str_empty
    mov r12, rax

.sub_feed:
    mov rdi, r13
    lea rsi, [s_tok_feed]
    mov rdx, r12
    call _tfl_replace_cstr
    mov rbx, rax
    ; "/$permalink/"
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str

    lea rdi, [s_re_slashes]
    lea rsi, [s_slash]
    mov rdx, rax
    call _tfl_regex_replace_cstr
    mov rbx, rax
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    jmp .flt

.ugly:
    lea rdi, [s_comments_under]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .ugly_build
    mov rdi, r12
    lea rsi, [s_comments_under]
    lea rdx, [s_comments_dash]
    call _tfl_replace_cstr_cstr
    mov r12, rax

.ugly_build:
    lea rdi, [s_home]
    call _tfl_opt
    mov rbx, rax
    lea rdi, [s_qp_feed]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rbx, rax

.flt:
    mov rdi, r12
    call zval_str
    lea rdi, [s_feed_link_flt]
    mov rsi, rbx
    mov rdx, rax
    call _tfl_filter2_zval

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:22
; Str* get_category_link(int64_t echo_or_catid, int64_t cat_id, Str *cat_nicename)
; Supports both 3-arg (echo, cat_id, nicename) per wp_api.inc AND 1-arg (cat_id)
; ============================================================================
global get_category_link
get_category_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    test rsi, rsi
    jnz .three_arg
    mov r12, rdi                ; cat_id = rdi
    xor r13d, r13d              ; echo = 0
    jmp .args_ok
.three_arg:
    mov r13, rdi                ; echo
    mov r12, rsi                ; cat_id
.args_ok:
    call wp_rewrite_get_category_permastruct
    mov r14, rax
    mov rdi, r14
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    mov rdi, r12
    call get_category
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_category_nicename]
    call _tfl_obj_str
    mov [rsp + BUF_SIZE], rax   ; nicename

    mov rdi, rbx
    lea rsi, [s_category_parent]
    call _tfl_obj_int
    test rax, rax
    jz .sub_cat
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call get_category_parents
    mov rbx, rax
    mov rdi, rbx
    mov rsi, [rsp + BUF_SIZE]
    call str_concat
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov [rsp + BUF_SIZE], rax

.sub_cat:
    mov rdi, r14
    lea rsi, [s_tok_category]
    mov rdx, [rsp + BUF_SIZE]
    call _tfl_replace_cstr
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    jmp .flt

.ugly:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    lea rdi, [s_blogfilename]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_qp_cat]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

.flt:
    mov rdi, r12
    call zval_int
    lea rdi, [s_category_link_flt]
    mov rsi, rbx
    mov rdx, rax
    call _tfl_filter2_zval
    mov rbx, rax
    test r13, r13
    jz .ret
    mov rdi, rbx
    call http_echo
.ret:
    mov rax, rbx
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:109
; Str* get_category_rss_link(int64_t echo, int64_t cat_id, Str *cat_nicename)
; ============================================================================
global get_category_rss_link
get_category_rss_link:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rdi                ; echo
    mov r13, rsi                ; cat_id
    lea rdi, [s_permalink_structure]
    call _tfl_opt
    mov rdi, rax
    call _tfl_is_empty
    test rax, rax
    jz .fancy

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_qp_feed_cat]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    jmp .flt

.fancy:
    xor edi, edi
    mov rsi, r13
    xor edx, edx
    call get_category_link
    mov rbx, rax
    lea rdi, [s_feed_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax

.flt:
    lea rdi, [s_cat_feed_link_flt]
    mov rsi, rbx
    call _tfl_filter1
    mov rbx, rax
    test r12, r12
    jz .ret
    mov rdi, rbx
    call http_echo
.ret:
    mov rax, rbx
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:125
; Str* get_author_link(int64_t echo, int64_t author_id, Str *author_nicename)
; ============================================================================
global get_author_link
get_author_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 24

    mov r12, rdi                ; echo
    mov r13, rsi                ; author_id
    mov r14, rdx                ; author_nicename

    call wp_rewrite_get_author_permastruct
    mov rbx, rax
    mov rdi, rbx
    call _tfl_is_empty
    test rax, rax
    jnz .ugly

    mov rdi, r14
    call _tfl_is_empty
    test rax, rax
    jz .sub_auth
    mov rdi, r13
    call get_userdata
    mov rdi, rax
    lea rsi, [s_user_nicename]
    call _tfl_obj_str
    mov r14, rax
.sub_auth:
    mov rdi, rbx
    lea rsi, [s_tok_author]
    mov rdx, r14
    call _tfl_replace_cstr
    mov rdi, rax
    call trailingslashit
    mov rbx, rax
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    jmp .flt

.ugly:
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_qp_author]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

.flt:
    mov rdi, r13
    call zval_int
    mov [rsp + BUF_SIZE + 0], rax
    test r14, r14
    jnz .n_ok
    call str_empty
    mov r14, rax
.n_ok:
    mov rdi, r14
    call zval_str
    mov [rsp + BUF_SIZE + 8], rax

    lea rdi, [s_author_link_flt]
    call str_from_cstr
    mov r14, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r14
    mov rsi, rax
    lea rdx, [rsp + BUF_SIZE]
    mov ecx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rbx, rax

    test r12, r12
    jz .ret
    mov rdi, rbx
    call http_echo
.ret:
    mov rax, rbx
    add rsp, BUF_SIZE + 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:92
; Str* get_author_rss_link(int64_t echo, int64_t author_id, Str *author_nicename)
; ============================================================================
global get_author_rss_link
get_author_rss_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    lea rdi, [s_permalink_structure]
    call _tfl_opt
    mov rdi, rax
    call _tfl_is_empty
    test rax, rax
    jz .fancy

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_qp_feed_author]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    jmp .flt

.fancy:
    xor edi, edi
    mov rsi, r13
    mov rdx, r14
    call get_author_link
    mov rbx, rax
    lea rdi, [s_feed_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax

.flt:
    lea rdi, [s_auth_feed_link_flt]
    mov rsi, rbx
    call _tfl_filter1
    mov rbx, rax
    test r12, r12
    jz .ret
    mov rdi, rbx
    call http_echo
.ret:
    mov rax, rbx
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:172 (get_edit_post_link helper)
; Str* get_edit_post_link(int64_t id)
; ============================================================================
global get_edit_post_link
get_edit_post_link:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8

    mov r12, rdi
    test r12, r12
    jnz .id_ok
    mov rdi, [g_post]
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov r12, rax
.id_ok:
    call get_currentuserinfo
    mov rdi, [g_user_ID]
    mov rsi, r12
    mov edx, 1
    call user_can_edit_post
    test rax, rax
    jz .ret_null

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_siteurl]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_edit_post_path]
    call buf_append_cstr
    test r12, r12
    jz .skip_post_id
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
.skip_post_id:
    mov rdi, rsp
    call buf_to_str
    jmp .done
.ret_null:
    xor eax, eax
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:172
; void edit_post_link(Str *link, Str *before, Str *after)
; ============================================================================
global edit_post_link
edit_post_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    mov r12, rdi                ; link
    mov r13, rsi                ; before
    mov r14, rdx                ; after
    test r12, r12
    jnz .l_ok
    lea rdi, [s_edit_this]
    call str_from_cstr
    mov r12, rax
.l_ok:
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
    xor edi, edi
    call get_edit_post_link
    test rax, rax
    jz .done
    mov rbx, rax

    mov rdi, r13
    call http_echo
    lea rdi, [s_sp_a_dq]
    call http_echo_cstr
    mov rdi, rbx
    call http_echo
    lea rdi, [s_dq_gt]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [s_a_close_sp]
    call http_echo_cstr
    mov rdi, r14
    call http_echo
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:185
; void edit_comment_link(Str *link, Str *before, Str *after)
; ============================================================================
global edit_comment_link
edit_comment_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8

    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    test r12, r12
    jnz .l_ok
    lea rdi, [s_edit_this]
    call str_from_cstr
    mov r12, rax
.l_ok:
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
    call get_currentuserinfo
    mov rdi, [g_post]
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rsi, rax
    mov rdi, [g_user_ID]
    mov edx, 1
    call user_can_edit_post_comments
    test rax, rax
    jz .done

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    lea rdi, [s_siteurl]
    call _tfl_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_edit_cmt_path]
    call buf_append_cstr
    mov rdi, [g_comment]
    lea rsi, [s_comment_ID]
    call _tfl_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

    mov rdi, r13
    call http_echo
    lea rdi, [s_sp_a_sq]
    call http_echo_cstr
    mov rdi, rbx
    call http_echo
    lea rdi, [s_sq_gt]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [s_a_close_sp]
    call http_echo_cstr
    mov rdi, r14
    call http_echo
.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper for get_previous_post / get_next_post
; _tfl_adj_post(int64_t is_next, int64_t in_same_cat, Str *excluded_categories) -> PhpArray*/NULL
; source: template-functions-links.php:200,232
; ============================================================================
_tfl_adj_post:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [rsp+32]=join, [rsp+40]=excl, [rsp+48]=is_next, [rsp+56]=in_same_cat, [rsp+64]=excl_in

    mov [rsp + 48], rdi
    mov [rsp + 56], rsi
    mov [rsp + 64], rdx

    xor edi, edi
    call is_single
    test rax, rax
    jz .ret_null

    ; Build $join
    call str_empty
    mov [rsp + 32], rax
    cmp qword [rsp + 56], 0
    je .build_excl

    mov rdi, rsp
    mov rsi, 160
    call buf_init
    mov rdi, rsp
    lea rsi, [s_inner_join_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inner_join_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inner_join_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_inner_join_4]
    call buf_append_cstr

    mov rdi, [g_post]
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rdi, rax
    call get_the_category
    mov r12, rax
    test r12, r12
    jz .join_fin
    mov r13, [r12 + ARR_HEAD]
    test r13, r13
    jz .join_fin
    xor r14d, r14d
.cat_loop:
    test r13, r13
    jz .cat_close
    mov r15, [r13 + ENTRY_VAL]
    mov r15, [r15 + ZVAL_VAL]
    mov rdi, r15
    lea rsi, [s_cat_ID]
    call _tfl_obj_int
    mov rbx, rax
    test r14, r14
    jnz .cat_or
    mov rdi, rsp
    lea rsi, [s_and_cat_1]
    call buf_append_cstr
    jmp .cat_num
.cat_or:
    mov rdi, rsp
    lea rsi, [s_or_cat]
    call buf_append_cstr
.cat_num:
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    inc r14
    mov r13, [r13 + ENTRY_NEXT]
    jmp .cat_loop
.cat_close:
    mov rdi, rsp
    mov esi, ')'
    call buf_append_byte
.join_fin:
    mov rdi, rsp
    call buf_to_str
    mov [rsp + 32], rax

.build_excl:
    call str_empty
    mov [rsp + 40], rax
    mov r12, [rsp + 64]
    mov rdi, r12
    call _tfl_is_empty
    test rax, rax
    jnz .build_sql

    lea rdi, [s_and_str]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    test rax, rax
    jz .build_sql
    mov r13, [rax + ARR_HEAD]
    mov rdi, rsp
    mov rsi, 128
    call buf_init
.ex_loop:
    test r13, r13
    jz .ex_fin
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_int
    mov rbx, rax
    mov rdi, rsp
    lea rsi, [s_and_post_cat_ne]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov r13, [r13 + ENTRY_NEXT]
    jmp .ex_loop
.ex_fin:
    mov rdi, rsp
    call buf_to_str
    mov [rsp + 40], rax

.build_sql:
    mov rdi, [g_post]
    lea rsi, [s_post_date]
    call _tfl_obj_str
    mov r12, rax                ; current_post_date

    mov rdi, rsp
    mov rsi, 320
    call buf_init
    cmp qword [rsp + 48], 0
    jne .sql_next

    ; prev
    mov rdi, rsp
    lea rsi, [s_sql_prev_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_prev_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_prev_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_prev_4]
    call buf_append_cstr
    jmp .run_sql

.sql_next:
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov r13, rax                ; now
    mov rdi, rsp
    lea rsi, [s_sql_next_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_next_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_next_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_next_4]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_next_5]
    call buf_append_cstr
    mov rdi, [g_post]
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_next_6]
    call buf_append_cstr

.run_sql:
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    jmp .done

.ret_null:
    xor eax, eax
.done:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:200,232
; ============================================================================
global get_previous_post
get_previous_post:
    mov rdx, rsi
    mov rsi, rdi
    xor edi, edi
    jmp _tfl_adj_post

global get_next_post
get_next_post:
    mov rdx, rsi
    mov rsi, rdi
    mov edi, 1
    jmp _tfl_adj_post

; Internal: _tfl_adj_post_link(is_next, fmt, link, in_same_cat, excl)
_tfl_adj_post_link:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16

    mov r12, rsi                ; fmt
    mov r13, rdx                ; link
    test r12, r12
    jnz .f_ok
    test rdi, rdi
    jnz .def_n
    lea rdi, [s_def_prev_fmt]
    push rdi
    xor edi, edi
    jmp .mk_f
.def_n:
    lea rax, [s_def_next_fmt]
    push rax
    mov edi, 1
.mk_f:
    mov [rsp + 8], rdi          ; save is_next
    pop rdi
    push rcx
    push r8
    call str_from_cstr
    pop r8
    pop rcx
    mov r12, rax
    mov rdi, [rsp]
.f_ok:
    mov [rsp], rdi              ; save is_next
    test r13, r13
    jnz .l_ok
    push rcx
    push r8
    lea rdi, [s_def_link_tok]
    call str_from_cstr
    pop r8
    pop rcx
    mov r13, rax
.l_ok:
    mov rdi, [rsp]
    mov rsi, rcx
    mov rdx, r8
    call _tfl_adj_post
    test rax, rax
    jz .done
    mov r14, rax                ; $post

    mov rdi, r14
    lea rsi, [s_post_title]
    call _tfl_obj_str
    mov rbx, rax
    mov rdi, r14
    call zval_array
    lea rdi, [s_the_title_flt]
    mov rsi, rbx
    mov rdx, rax
    call _tfl_filter2_zval
    mov r15, rax                ; $title

    ; $string = '<a href="' . get_permalink($post->ID) . '">'
    mov rdi, r14
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rdi, rax
    call get_permalink
    mov rbx, rax
    lea rdi, [s_a_href_open]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rbx, rax
    lea rdi, [s_dq_gt]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov r14, rax                ; <a href="...">

    ; $link = str_replace('%title', $title, $link)
    mov rdi, r13
    lea rsi, [s_def_link_tok]
    mov rdx, r15
    call _tfl_replace_cstr
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r14, rax
    lea rdi, [s_a_close]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_concat
    mov r14, rax                ; full <a>...</a>

    mov rdi, r12
    lea rsi, [s_tok_link]
    mov rdx, r14
    call _tfl_replace_cstr
    mov rdi, rax
    call http_echo
.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:266,286
; ============================================================================
global previous_post_link
previous_post_link:
    mov r8, rcx
    mov rcx, rdx
    mov rdx, rsi
    mov rsi, rdi
    xor edi, edi
    jmp _tfl_adj_post_link

global next_post_link
next_post_link:
    mov r8, rcx
    mov rcx, rdx
    mov rdx, rsi
    mov rsi, rdi
    mov edi, 1
    jmp _tfl_adj_post_link

; ============================================================================
; source: template-functions-links.php:307,330
; Deprecated previous_post / next_post
; ============================================================================
_tfl_adj_post_old:
    ; stack: rdi=is_next, rsi=fmt, rdx=label, rcx=title_flag_str, r8=in_same_cat_str, r9=excl
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32
    mov [rsp + 32], rdi         ; is_next
    mov r12, rsi                ; fmt
    mov r13, rdx                ; label
    mov r14, rcx                ; title_str
    mov r15, r8                 ; in_same_cat_str
    mov [rsp + 40], r9          ; excl

    test r12, r12
    jnz .f_ok
    lea rdi, [s_pct]
    call str_from_cstr
    mov r12, rax
.f_ok:
    test r13, r13
    jnz .l_ok
    cmp qword [rsp + 32], 0
    jne .def_n_lbl
    lea rdi, [s_def_prev_old]
    jmp .mk_l
.def_n_lbl:
    lea rdi, [s_def_next_old]
.mk_l:
    call str_from_cstr
    mov r13, rax
.l_ok:
    test r14, r14
    jnz .t_ok
    lea rdi, [s_yes]
    call str_from_cstr
    mov r14, rax
.t_ok:
    ; convert in_same_cat_str to bool (empty or 'no' -> 0 else 1)
    xor ebx, ebx
    mov rdi, r15
    call _tfl_is_empty
    test rax, rax
    jnz .isc_ok
    mov rdi, r15
    lea rsi, [s_no]
    call _tfl_str_eq_cstr
    test rax, rax
    jnz .isc_ok
    mov ebx, 1
.isc_ok:
    mov rdi, [rsp + 32]
    mov rsi, rbx
    mov rdx, [rsp + 40]
    call _tfl_adj_post
    test rax, rax
    jz .done
    mov r15, rax                ; $post

    mov rdi, rsp
    mov rsi, 160
    call buf_init
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    mov rdi, r15
    lea rsi, [s_ID]
    call _tfl_obj_int
    mov rdi, rax
    call get_permalink
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_dq_gt]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str

    mov rdi, r14
    lea rsi, [s_yes]
    call _tfl_str_eq_cstr
    test rax, rax
    jz .no_t
    mov rdi, r15
    lea rsi, [s_post_title]
    call _tfl_obj_str
    mov rbx, rax
    mov rdi, r15
    call zval_array
    lea rdi, [s_the_title_flt]
    mov rsi, rbx
    mov rdx, rax
    call _tfl_filter2_zval
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.no_t:
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    mov rdi, r12
    lea rsi, [s_pct]
    mov rdx, rax
    call _tfl_replace_cstr
    mov rdi, rax
    call http_echo

.done:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global previous_post
previous_post:
    ; (fmt, prev, title, in_same_cat, limitprev, excl) -> rdi..r9
    ; pass excl in r9 (already r9), in_same_cat in r8 (from rcx), title in rcx (from rdx), prev in rdx (from rsi), fmt in rsi (from rdi)
    mov r8, rcx
    mov rcx, rdx
    mov rdx, rsi
    mov rsi, rdi
    xor edi, edi
    jmp _tfl_adj_post_old

global next_post
next_post:
    mov r8, rcx
    mov rcx, rdx
    mov rdx, rsi
    mov rsi, rdi
    mov edi, 1
    jmp _tfl_adj_post_old

; ============================================================================
; source: template-functions-links.php:352 (PATCHED XSS escape)
; Str* get_pagenum_link(int64_t pagenum)
; ============================================================================
global get_pagenum_link
get_pagenum_link:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48
    ; [rsp + 32] = pagenum (int)
    ; [rsp + 40] = pagenum Str*
    ; [rsp + 48] = permalink flag (0/1)
    ; [rsp + 56] = home_root Str*
    ; [rsp + 64] = index Str*

    ; PHP 4.4 parity: get_pagenum_link(0) outputs paged=0 (no 0 -> 1 fallback)
    mov [rsp + 32], rdi
    call str_from_i64
    mov [rsp + 40], rax
    mov qword [rsp + 48], 0

    ; $qstr = stripslashes($_SERVER['REQUEST_URI'])
    ; PHP 4.4 parity: SAPI magic_quotes + wp-settings add_magic_quotes($_SERVER) slashes twice,
    ; so single stripslashes leaves 1 layer (which ASM's g_SERVER already has).
    mov rdi, [g_SERVER]
    lea rsi, [s_REQUEST_URI]
    call _tfl_obj_str
    mov r12, rax                ; $qstr

    ; $home_root = trailingslashit(parse_url(get_settings('home'))['path'])
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    call parse_url
    mov rdi, rax
    lea rsi, [s_path]
    call _tfl_obj_str
    mov rdi, rax
    call trailingslashit
    mov [rsp + 56], rax         ; $home_root

    ; Build pattern "|^$home_root|"
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov esi, '|'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '^'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    mov esi, '|'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call regex_compile
    mov r13, rax                ; re_home_root

    ; $qstr = preg_replace('|^'.$home_root.'|', '', $qstr); preg_replace('|^/+|', '', $qstr)
    test r13, r13
    jz .strip_q_sl
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.strip_q_sl:
    lea rdi, [s_re_lead_slashes]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r14, rax                ; re_lead_slashes
    call str_empty
    mov rdi, r14
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax

    ; $index = stripslashes($_SERVER['PHP_SELF'])
    mov rdi, [g_SERVER]
    lea rsi, [s_PHP_SELF]
    call _tfl_obj_str
    mov rdi, rax
    call str_stripslashes
    mov r15, rax
    test r13, r13
    jz .strip_i_sl
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov r15, rax
.strip_i_sl:
    call str_empty
    mov rdi, r14
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov [rsp + 64], rax         ; $index

    ; Branch 1: if (stristr($qstr, 'paged'))
    lea rdi, [s_paged]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_istr
    test rax, rax
    jz .chk_mod

    lea rdi, [s_paged_eq]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 40]
    call str_concat
    mov rbx, rax
    lea rdi, [s_re_paged_q]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
    jmp .finish_qstr

.chk_mod:
    ; Branch 2: elseif (preg_match('|page/?\d+|', $qstr))
    lea rdi, [s_re_page_mod]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    xor edx, edx
    call regex_match
    test rax, rax
    jz .no_page_yet

    mov qword [rsp + 48], 1
    lea rdi, [s_page_slash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 40]
    call str_concat
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
    jmp .finish_qstr

.no_page_yet:
    ; Branch 3a: if (stristr($qstr, '?'))
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_istr
    test rax, rax
    jz .chk_perma

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_amp_paged_eq]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax
    jmp .finish_qstr

.chk_perma:
    ; Branch 3b: elseif ('' != permalink_structure && !is_admin())
    lea rdi, [s_permalink_structure]
    call _tfl_opt
    mov rdi, rax
    call _tfl_is_empty
    test rax, rax
    jnz .fallback_index
    call is_admin
    test rax, rax
    jnz .fallback_index

    mov qword [rsp + 48], 1
    mov r15, [g_wp_rewrite + WPR_INDEX]
    test r15, r15
    jnz .wpr_idx_ok
    lea rdi, [s_index_php]
    call str_from_cstr
    mov r15, rax
.wpr_idx_ok:
    call wp_rewrite_using_index_permalinks
    test rax, rax
    jnz .using_idx

    ; $qstr = preg_replace("#/*" . $index . "/*#", '/', $qstr)
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov esi, '#'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '*'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '*'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '#'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call regex_compile
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
    jmp .append_mod

.using_idx:
    mov rdi, r12
    mov rsi, r15
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .append_mod
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov esi, '/'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax

.append_mod:
    mov rdi, r12
    call trailingslashit
    mov r12, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_page_slash]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax
    jmp .finish_qstr

.fallback_index:
    ; $qstr = $index . '?paged=' . $pagenum
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    mov rsi, [rsp + 64]
    call buf_append_str
    mov rdi, rsp
    mov esi, '?'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [s_paged_eq]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax

.finish_qstr:
    ; $qstr = preg_replace('|^/+|', '', $qstr)
    call str_empty
    mov rdi, r14
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax

    cmp qword [rsp + 48], 0
    je .no_ts
    mov rdi, r12
    call trailingslashit
    mov r12, rax
.no_ts:
    lea rdi, [s_home]
    call _tfl_opt
    mov rdi, rax
    call trailingslashit
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov r12, rax

    ; preg_replace('/&([^#])(?![a-z]{1,8};)/', '&#038;$1', ...)
    lea rdi, [s_re_amp_ent]
    lea rsi, [s_repl_amp_ent]
    mov rdx, r12
    call _tfl_regex_replace_cstr
    mov r12, rax

    ; PATCHED: str_replace(['<', '>', '"', "'"], ['&lt;', '&gt;', '&quot;', '&#039;'], $result)
    mov rdi, r12
    lea rsi, [s_lt]
    lea rdx, [s_ent_lt]
    call _tfl_replace_cstr_cstr
    mov rdi, rax
    lea rsi, [s_gt]
    lea rdx, [s_ent_gt]
    call _tfl_replace_cstr_cstr
    mov rdi, rax
    lea rsi, [s_dq]
    lea rdx, [s_ent_quot]
    call _tfl_replace_cstr_cstr
    mov rdi, rax
    lea rsi, [s_sq]
    lea rdx, [s_ent_apos]
    call _tfl_replace_cstr_cstr

    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:416
; void next_posts(int64_t max_page)
; ============================================================================
global next_posts
next_posts:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    xor edi, edi
    call is_single
    test rax, rax
    jnz .done
    mov rax, [g_paged]
    test rax, rax
    jnz .pg_ok
    ; PHP 4.4 parity: if (!$paged) $paged = 1; — truthy non-numeric paged (e.g. 'abc')
    ; keeps $paged unchanged so intval($paged)+1 == 1 instead of 2.
    mov rdi, [g_wp_query + WPQ_QUERY_VARS]
    test rdi, rdi
    jz .pg_set1
    lea rsi, [s_paged]
    call arr_get_cstr
    test rax, rax
    jz .pg_set1
    mov rdi, rax
    call zval_to_bool
    test rax, rax
    jnz .pg_truthy_zero
.pg_set1:
    mov rax, 1
    mov [g_paged], rax
    jmp .pg_ok
.pg_truthy_zero:
    xor eax, eax
.pg_ok:
    add rax, 1                  ; nextpage (check INT64_MAX + 1 overflow)
    jo .next_ovf
    test r12, r12
    jz .emit
    cmp r12, rax
    jl .done
    jmp .emit
.next_ovf:
    test r12, r12
    jnz .done                   ; INT64_MAX+1 > any int64 max_page
.emit:
    mov rdi, rax
    call get_pagenum_link
    mov rdi, rax
    call http_echo
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:428
; void next_posts_link(Str *label, int64_t max_page)
; ============================================================================
global next_posts_link
next_posts_link:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; label
    mov r13, rsi                ; max_page
    test r12, r12
    jnz .l_ok
    lea rdi, [s_def_next_lbl]
    call str_from_cstr
    mov r12, rax
.l_ok:
    test r13, r13
    jnz .mp_ok
    call _tfl_compute_max_num_pages
    mov r13, rax
.mp_ok:
    mov rax, [g_paged]
    test rax, rax
    jnz .pg_ok
    ; PHP 4.4 parity: if (!$paged) $paged = 1; — truthy non-numeric paged (e.g. 'abc')
    ; keeps $paged unchanged so intval($paged)+1 == 1 instead of 2.
    mov rdi, [g_wp_query + WPQ_QUERY_VARS]
    test rdi, rdi
    jz .pg_set1
    lea rsi, [s_paged]
    call arr_get_cstr
    test rax, rax
    jz .pg_set1
    mov rdi, rax
    call zval_to_bool
    test rax, rax
    jnz .pg_truthy_zero
.pg_set1:
    mov rax, 1
    mov [g_paged], rax
    jmp .pg_ok
.pg_truthy_zero:
    xor eax, eax
.pg_ok:
    mov rbx, rax
    add rbx, 1                  ; nextpage (guard INT64_MAX + 1 overflow)
    jo .done
    xor edi, edi
    call is_single
    test rax, rax
    jnz .done
    cmp rbx, r13
    jg .done

    lea rdi, [s_a_href_open]
    call http_echo_cstr
    mov rdi, r13
    call next_posts
    lea rdi, [s_dq_gt]
    call http_echo_cstr
    lea rdi, [s_re_amp_ent]
    lea rsi, [s_repl_amp_ent]
    mov rdx, r12
    call _tfl_regex_replace_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_a_close]
    call http_echo_cstr
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:451
; void previous_posts(void)
; ============================================================================
global previous_posts
previous_posts:
    push rbx
    xor edi, edi
    call is_single
    test rax, rax
    jnz .done
    mov rax, [g_paged]
    cmp rax, 1
    jle .clamp_1
    dec rax
    jmp .ok
.clamp_1:
    mov rax, 1
.ok:
    mov rdi, rax
    call get_pagenum_link
    mov rdi, rax
    call http_echo
.done:
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:461
; void previous_posts_link(Str *label)
; ============================================================================
global previous_posts_link
previous_posts_link:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jnz .l_ok
    lea rdi, [s_def_prev_lbl]
    call str_from_cstr
    mov r12, rax
.l_ok:
    xor edi, edi
    call is_single
    test rax, rax
    jnz .done
    cmp qword [g_paged], 1
    jle .done

    lea rdi, [s_a_href_open]
    call http_echo_cstr
    call previous_posts
    lea rdi, [s_dq_gt]
    call http_echo_cstr
    lea rdi, [s_re_amp_ent]
    lea rsi, [s_repl_amp_ent]
    mov rdx, r12
    call _tfl_regex_replace_cstr
    mov rdi, rax
    call http_echo
    lea rdi, [s_a_close]
    call http_echo_cstr
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-links.php:470
; void posts_nav_link(Str *sep, Str *prelabel, Str *nxtlabel)
; ============================================================================
global posts_nav_link
posts_nav_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    mov r12, rdi                ; sep
    mov r13, rsi                ; prelabel
    mov r14, rdx                ; nxtlabel
    test r12, r12
    jnz .s_ok
    lea rdi, [s_def_nav_sep]
    call str_from_cstr
    mov r12, rax
.s_ok:
    test r13, r13
    jnz .p_ok
    lea rdi, [s_def_prev_lbl]
    call str_from_cstr
    mov r13, rax
.p_ok:
    test r14, r14
    jnz .n_ok
    lea rdi, [s_def_next_lbl]
    call str_from_cstr
    mov r14, rax
.n_ok:
    xor edi, edi
    call is_single
    test rax, rax
    jnz .done

    lea rdi, [s_what_to_show]
    call str_from_cstr
    mov rdi, rax
    call get_query_var
    mov rdi, rax
    lea rsi, [s_posts_val]
    call _tfl_str_eq_cstr
    test rax, rax
    jz .not_posts
    call _tfl_compute_max_num_pages
    mov rbx, rax
    jmp .chk_mnp
.not_posts:
    mov rbx, 999999
    cmp qword [g_cache_userlogins], 0
    jne .np_have_root
    call arr_new
    mov [g_cache_userlogins], rax
.np_have_root:
    mov rdi, rbx
    call zval_int
    mov rdi, [g_cache_userlogins]
    lea rsi, [s_ck_mnp]
    mov rdx, rax
    call arr_set_cstr
.chk_mnp:
    cmp rbx, 1
    jle .done

    mov rdi, r13
    call previous_posts_link
    lea rdi, [s_re_amp_ent]
    lea rsi, [s_repl_amp_ent]
    mov rdx, r12
    call _tfl_regex_replace_cstr
    mov rdi, rax
    call http_echo
    mov rdi, r14
    xor esi, esi                ; PHP passes unset $max_page (=0), next_posts_link uses cached $max_num_pages
    call next_posts_link

.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
