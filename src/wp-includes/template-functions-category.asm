; ============================================================================
; src/wp-includes/template-functions-category.asm
; WPASM 1.5.2 Template Functions — Category
; Source: reference/wp-patched/wp-includes/template-functions-category.php
;         reference/wp-patched/wp-includes/feed-functions.php:125
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_TF_CATEGORY
%include "wp_api.inc"

section .rodata
s_the_category_flt:     db "the_category", 0
s_the_cat_rss_flt:      db "the_category_rss", 0
s_cat_desc_flt:         db "category_description", 0
s_list_cats_flt:        db "list_cats", 0
s_list_cats_excl_flt:   db "list_cats_exclusions", 0

s_Uncategorized:        db "Uncategorized", 0
s_No_categories:        db "No categories", 0
s_None:                 db "None", 0
s_All:                  db "All", 0
s_ID_col:               db "ID", 0
s_asc:                  db "asc", 0
s_home:                 db "home", 0
s_cat_ID:               db "cat_ID", 0
s_category_id_l:        db "category_id", 0
s_cat_name:             db "cat_name", 0
s_category_nicename:    db "category_nicename", 0
s_category_description: db "category_description", 0
s_category_parent:      db "category_parent", 0
s_cat_count:            db "cat_count", 0
s_ts_col:               db "ts", 0
s_multiple:             db "multiple", 0
s_single:               db "single", 0
s_rdf:                  db "rdf", 0
s_rss:                  db "rss", 0
s_mysql:                db "mysql", 0
s_Ymd:                  db "Y-m-d", 0
s_view_in_fmt:          db "View all posts in %s", 0
s_view_filed_fmt:       db "View all posts filed under %s", 0

; HTML fragments
s_ul_post_cats:         db '<ul class="post-categories">', 0
s_nl_tab_li:            db 10, 9, "<li>", 0
s_a_href_open:          db '<a href="', 0
s_title_attr:           db '" title="', 0
s_rel_cat_tag:          db '" rel="category tag">', 0
; Exact WP 1.5.2 quirk on line 62 (missing closing quote on title attr in single+no-sep mode)
s_rel_cat_tag_quirk:    db ' rel="category tag">', 0
s_a_li_close:           db "</a></li>", 0
s_a_close:              db "</a>", 0
s_ul_close:             db "</ul>", 0
s_rdf_open:             db 10, 9, "<dc:subject>", 0
s_rdf_close:            db "</dc:subject>", 0
s_cat_open:             db 10, 9, "<category>", 0
s_cat_close:            db "</category>", 0

; wp_list_cats args
s_arg_optionall:        db "optionall", 0
s_arg_all:              db "all", 0
s_arg_sort_column:      db "sort_column", 0
s_arg_sort_order:       db "sort_order", 0
s_arg_file:             db "file", 0
s_arg_list:             db "list", 0
s_arg_optiondates:      db "optiondates", 0
s_arg_optioncount:      db "optioncount", 0
s_arg_hide_empty:       db "hide_empty", 0
s_arg_use_desc:         db "use_desc_for_title", 0
s_arg_children:         db "children", 0
s_arg_child_of:         db "child_of", 0
s_arg_categories:       db "categories", 0
s_arg_recurse:          db "recurse", 0
s_arg_feed:             db "feed", 0
s_arg_feed_image:       db "feed_image", 0
s_arg_exclude:          db "exclude", 0
s_arg_hierarchical:     db "hierarchical", 0

; list_cats SQL & HTML
s_re_ws_comma:          db "/[\s,]+/", 0
s_and_cat_ne:           db " AND cat_ID <> ", 0
s_cat_pfx:              db "cat_", 0
s_sql_cats_1:           db 10, 9, 9, 9, "SELECT cat_ID, cat_name, category_nicename, category_description, category_parent", 10, 9, 9, 9, "FROM ", 0
s_sql_cats_2:           db 10, 9, 9, 9, "WHERE cat_ID > 0 ", 0
s_sql_cats_3:           db 10, 9, 9, 9, "ORDER BY ", 0

s_sql_cnt_1:            db 9, "SELECT cat_ID,", 10, 9, 9, "COUNT(", 0
s_sql_cnt_2:            db ".post_id) AS cat_count", 10, 9, 9, "FROM ", 0
s_sql_cnt_3:            db " ", 10, 9, 9, "INNER JOIN ", 0
s_sql_cnt_4:            db " ON (cat_ID = category_id)", 10, 9, 9, "INNER JOIN ", 0
s_sql_cnt_5:            db " ON (ID = post_id)", 10, 9, 9, "WHERE post_status = 'publish'", 10, 9, 9, "AND post_date_gmt < '", 0
s_sql_cnt_6:            db "' ", 0
s_sql_cnt_7:            db 10, 9, 9, "GROUP BY category_id", 0

s_sql_dt_1:             db 9, "SELECT category_id,", 10, 9, 9, "UNIX_TIMESTAMP( MAX(post_date) ) AS ts", 10, 9, 9, "FROM ", 0
s_sql_dt_2:             db ", ", 0
s_sql_dt_3:             db 10, 9, 9, "WHERE post_status = 'publish' AND post_id = ID ", 0
s_sql_dt_4:             db 10, 9, 9, "GROUP BY category_id", 0

s_a_href_sp_title:      db '" title="', 0
s_a_href_q_sp:          db '" ', 0
s_title_eq_q:           db 'title="', 0
s_sp_title_eq_q:        db ' title="', 0
s_sp_alt_eq_q:          db ' alt="', 0
s_img_sq_1:             db "<img src='", 0
s_img_sq_2:             db "' ", 0
s_img_close:            db " />", 0
s_sp_lparen:            db " (", 0
s_rparen:               db ")", 0
s_tab_li:               db 9, "<li>", 0
s_li_close_nl:          db "</li>", 10, 0
s_br_nl:                db "<br />", 10, 0
s_li_open:              db "<li>", 0
s_li_close:             db "</li>", 0
s_ul_children_open:     db 9, 9, "<ul class='children'>", 0
s_ul_children_close:    db 9, 9, "</ul>", 10, 0
s_slash:                db "/", 0

section .bss
align 8
; Per-request cache of $category_posts (keyed by g_arena_req.base + pos sanity or reset when g_wpdb changes)
s_cat_posts_cache:      resq 1
s_cat_posts_req_tag:    resq 1
s_prev_cat_id:          resq 1

section .text

; ----------------------------------------------------------------------------
; Local helpers
; ----------------------------------------------------------------------------
_tfc_obj_str:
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

_tfc_obj_int:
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

_tfc_is_empty:
    test rdi, rdi
    jz .yes
    cmp qword [rdi + STR_LEN], 0
    je .yes
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

_tfc_str_eq_cstr:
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

_tfc_trans:
    push rbx
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    pop rbx
    ret

; _tfc_sprintf1(const char *fmt_cstr_translated, Str *arg0) -> Str*
_tfc_sprintf1:
    push rbx
    push r12
    sub rsp, 24
    mov r12, rsi
    call _tfc_trans
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov [rsp], rax
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 1
    call rt_sprintf
    add rsp, 24
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:103
; Str* get_the_category_by_ID(int64_t cat_ID)
; ============================================================================
global get_the_category_by_ID
get_the_category_by_ID:
    push rbx
    call get_category
    mov rdi, rax
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:42
; Str* get_the_category_list(Str *separator, Str *parents)
; ============================================================================
global get_the_category_list
get_the_category_list:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48
    ; [rsp + 0..31] = StrBuf
    ; [rsp + 32] = separator Str*
    ; [rsp + 40] = parents_lo Str*
    ; [rsp + 48] = parents_orig Str*
    ; [rsp + 56] = extra[0], [rsp + 64] = extra[1]
    ; [rsp + 72] = loop index i

    mov r12, rdi
    mov r13, rsi
    test r12, r12
    jnz .s_ok
    call str_empty
    mov r12, rax
.s_ok:
    test r13, r13
    jnz .p_ok
    call str_empty
    mov r13, rax
.p_ok:
    mov [rsp + 32], r12
    mov [rsp + 48], r13
    mov rdi, r13
    call str_tolower
    mov [rsp + 40], rax

    xor edi, edi
    call get_the_category
    mov r14, rax                ; $categories
    test r14, r14
    jz .uncat
    mov rdi, r14
    call arr_count
    test rax, rax
    jnz .has_cats

.uncat:
    lea rdi, [s_Uncategorized]
    call _tfc_trans
    mov rbx, rax
    jmp .apply_flt

.has_cats:
    mov rdi, rsp
    mov rsi, 256
    call buf_init

    mov rdi, r12
    call _tfc_is_empty
    test rax, rax
    jz .with_sep

    ; '' == $separator -> <ul class="post-categories">
    mov rdi, rsp
    lea rsi, [s_ul_post_cats]
    call buf_append_cstr

    mov r15, [r14 + ARR_HEAD]
.ul_loop:
    test r15, r15
    jz .ul_end
    mov rbx, [r15 + ENTRY_VAL]
    mov rbx, [rbx + ZVAL_VAL]   ; $category

    mov rdi, rsp
    lea rsi, [s_nl_tab_li]
    call buf_append_cstr

    mov rdi, [rsp + 40]
    lea rsi, [s_multiple]
    call _tfc_str_eq_cstr
    test rax, rax
    jnz .ul_multiple

    mov rdi, [rsp + 40]
    lea rsi, [s_single]
    call _tfc_str_eq_cstr
    test rax, rax
    jnz .ul_single

    jmp .ul_default

.ul_multiple:
    mov rdi, rbx
    lea rsi, [s_category_parent]
    call _tfc_obj_int
    test rax, rax
    jz .ul_default
    mov rdi, rax
    mov esi, 1
    lea rdx, [s_slash]
    push rdi
    push rsi
    mov rdi, rdx
    call str_from_cstr
    mov rdx, rax
    pop rsi
    pop rdi
    xor ecx, ecx
    call get_category_parents
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    jmp .ul_default

.ul_single:
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    xor edi, edi
    mov rsi, rax
    xor edx, edx
    call get_category_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov rsi, rax
    lea rdi, [s_view_in_fmt]
    call _tfc_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    ; Exact WP 1.5.2 line 62 quirk (missing closing quote)
    mov rdi, rsp
    lea rsi, [s_rel_cat_tag_quirk]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_category_parent]
    call _tfc_obj_int
    test rax, rax
    jz .ul_single_name
    push rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdx, rax
    pop rdi
    xor esi, esi
    xor ecx, ecx
    call get_category_parents
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.ul_single_name:
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_li_close]
    call buf_append_cstr
    jmp .ul_next

.ul_default:
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    xor edi, edi
    mov rsi, rax
    xor edx, edx
    call get_category_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    push rax
    mov rsi, rax
    lea rdi, [s_view_in_fmt]
    call _tfc_sprintf1
    mov rdi, rsp
    add rdi, 8
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    add rdi, 8
    lea rsi, [s_rel_cat_tag]
    call buf_append_cstr
    pop rsi
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_li_close]
    call buf_append_cstr

.ul_next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .ul_loop

.ul_end:
    mov rdi, rsp
    lea rsi, [s_ul_close]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    jmp .apply_flt

; ---- Non-empty separator ----
.with_sep:
    mov qword [rsp + 72], 0
    mov r15, [r14 + ARR_HEAD]
.sep_loop:
    test r15, r15
    jz .sep_end
    mov rbx, [r15 + ENTRY_VAL]
    mov rbx, [rbx + ZVAL_VAL]

    cmp qword [rsp + 72], 0
    jle .no_sep_pfx
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
.no_sep_pfx:

    mov rdi, [rsp + 40]
    lea rsi, [s_multiple]
    call _tfc_str_eq_cstr
    test rax, rax
    jnz .sep_multiple

    mov rdi, [rsp + 40]
    lea rsi, [s_single]
    call _tfc_str_eq_cstr
    test rax, rax
    jnz .sep_single

    jmp .sep_default

.sep_multiple:
    mov rdi, rbx
    lea rsi, [s_category_parent]
    call _tfc_obj_int
    test rax, rax
    jz .sep_default
    push rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdx, rax
    pop rdi
    mov esi, 1
    xor ecx, ecx
    call get_category_parents
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    jmp .sep_default

.sep_single:
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    xor edi, edi
    mov rsi, rax
    xor edx, edx
    call get_category_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov rsi, rax
    lea rdi, [s_view_in_fmt]
    call _tfc_sprintf1
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_rel_cat_tag]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_category_parent]
    call _tfc_obj_int
    test rax, rax
    jz .sep_single_name
    push rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdx, rax
    pop rdi
    xor esi, esi
    xor ecx, ecx
    call get_category_parents
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.sep_single_name:
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    jmp .sep_next

.sep_default:
    mov rdi, rsp
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    xor edi, edi
    mov rsi, rax
    xor edx, edx
    call get_category_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    push rax
    mov rsi, rax
    lea rdi, [s_view_in_fmt]
    call _tfc_sprintf1
    mov rdi, rsp
    add rdi, 8
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    add rdi, 8
    lea rsi, [s_rel_cat_tag]
    call buf_append_cstr
    pop rsi
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr

.sep_next:
    inc qword [rsp + 72]
    mov r15, [r15 + ENTRY_NEXT]
    jmp .sep_loop

.sep_end:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

.apply_flt:
    mov rdi, [rsp + 32]
    call zval_str
    mov [rsp + 56], rax
    mov rdi, [rsp + 48]
    call zval_str
    mov [rsp + 64], rax
    lea rdi, [s_the_category_flt]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    lea rdx, [rsp + 56]
    mov ecx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:99
; void the_category(Str *separator, Str *parents)
; ============================================================================
global the_category
the_category:
    push rbx
    call get_the_category_list
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:125
; Str* get_the_category_rss(Str *type)
; ============================================================================
global get_the_category_rss
get_the_category_rss:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 16

    mov r12, rdi
    test r12, r12
    jnz .t_ok
    lea rdi, [s_rss]
    call str_from_cstr
    mov r12, rax
.t_ok:
    mov rdi, rsp
    mov rsi, 128
    call buf_init

    xor edi, edi
    call get_the_category
    test rax, rax
    jz .flt
    mov r13, [rax + ARR_HEAD]
.loop:
    test r13, r13
    jz .flt
    mov rbx, [r13 + ENTRY_VAL]
    mov rbx, [rbx + ZVAL_VAL]
    mov rdi, rbx
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov rdi, rax
    xor esi, esi
    call convert_chars
    mov r14, rax

    mov rdi, r12
    lea rsi, [s_rdf]
    call _tfc_str_eq_cstr
    test rax, rax
    jz .do_cat
    mov rdi, rsp
    lea rsi, [s_rdf_open]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_rdf_close]
    call buf_append_cstr
    jmp .next
.do_cat:
    mov rdi, rsp
    lea rsi, [s_cat_open]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_cat_close]
    call buf_append_cstr
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop

.flt:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov [rsp + BUF_SIZE], rax
    lea rdi, [s_the_cat_rss_flt]
    call str_from_cstr
    mov r13, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r13
    mov rsi, rax
    lea rdx, [rsp + BUF_SIZE]
    mov ecx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str

    add rsp, BUF_SIZE + 16
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:125
; void the_category_rss(Str *type)
; ============================================================================
global the_category_rss
the_category_rss:
    push rbx
    call get_the_category_rss
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:168
; Str* category_description(int64_t cat_id)
; ============================================================================
global category_description
category_description:
    push rbx
    push r12
    sub rsp, 24
    mov r12, rdi
    test r12, r12
    jnz .id_ok
    mov rdi, [g_cat]
    test rdi, rdi
    jz .id_ok
    mov rsi, 10
    call str_intval
    mov r12, rax
.id_ok:
    mov rdi, r12
    call get_category
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    mov rdi, rax
    call zval_int
    mov [rsp], rax
    mov rdi, rbx
    lea rsi, [s_category_description]
    call _tfc_obj_str
    mov rbx, rax
    lea rdi, [s_cat_desc_flt]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    mov rdx, rsp
    mov ecx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    add rsp, 24
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:392
; int64_t in_category(int64_t cat_id)
; ============================================================================
global in_category
in_category:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    xor edi, edi
    call get_the_category
    test rax, rax
    jz .no
    mov rbx, [rax + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .no
    mov rdi, [rbx + ENTRY_VAL]
    mov rdi, [rdi + ZVAL_VAL]
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    cmp rax, r12
    je .yes
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.yes:
    mov eax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:224
; void wp_list_cats(Str *args)
; ============================================================================
global wp_list_cats
wp_list_cats:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 160
    ; Local parsed values (18 args total):
    ; [rsp + 0]   = arg7  optiondates (default 0)
    ; [rsp + 8]   = arg8  optioncount (default 0)
    ; [rsp + 16]  = arg9  hide_empty (default 1)
    ; [rsp + 24]  = arg10 use_desc_for_title (default 1)
    ; [rsp + 32]  = arg11 children (default 1)
    ; [rsp + 40]  = arg12 child_of (default 0)
    ; [rsp + 48]  = arg13 categories (default 0)
    ; [rsp + 56]  = arg14 recurse (default 0)
    ; [rsp + 64]  = arg15 feed (default '')
    ; [rsp + 72]  = arg16 feed_image (default '')
    ; [rsp + 80]  = arg17 exclude (default '')
    ; [rsp + 88]  = arg18 hierarchical (default 1)
    ; [rsp + 96]  = arg1  optionall (default 0)
    ; [rsp + 104] = arg2  all (default 'All')
    ; [rsp + 112] = arg3  sort_column (default 'ID')
    ; [rsp + 120] = arg4  sort_order (default 'asc')
    ; [rsp + 128] = arg5  file (default '')
    ; [rsp + 136] = arg6  list (default 1)

    mov rbx, rdi
    call arr_new
    mov r12, rax
    test rbx, rbx
    jz .parsed
    mov rdi, rbx
    mov rsi, r12
    call wp_parse_str
.parsed:
    ; Set defaults
    mov qword [rsp + 96], 0     ; optionall
    lea rdi, [s_All]
    call str_from_cstr
    mov [rsp + 104], rax
    lea rdi, [s_ID_col]
    call str_from_cstr
    mov [rsp + 112], rax
    lea rdi, [s_asc]
    call str_from_cstr
    mov [rsp + 120], rax
    call str_empty
    mov [rsp + 128], rax
    mov qword [rsp + 136], 1    ; list = true
    mov qword [rsp + 0], 0      ; optiondates
    mov qword [rsp + 8], 0      ; optioncount
    mov qword [rsp + 16], 1     ; hide_empty
    mov qword [rsp + 24], 1     ; use_desc_for_title
    mov qword [rsp + 32], 1     ; children
    mov qword [rsp + 40], 0     ; child_of
    mov qword [rsp + 48], 0     ; categories
    mov qword [rsp + 56], 0     ; recurse
    call str_empty
    mov [rsp + 64], rax
    call str_empty
    mov [rsp + 72], rax
    call str_empty
    mov [rsp + 80], rax
    mov qword [rsp + 88], 1     ; hierarchical = true

    ; Override from $r
    mov rdi, r12
    lea rsi, [s_arg_optionall]
    call arr_get_cstr
    test rax, rax
    jz .o2
    mov rdi, rax
    call zval_to_int
    mov [rsp + 96], rax
.o2:
    mov rdi, r12
    lea rsi, [s_arg_all]
    call arr_get_cstr
    test rax, rax
    jz .o3
    mov rdi, rax
    call zval_to_str
    mov [rsp + 104], rax
.o3:
    mov rdi, r12
    lea rsi, [s_arg_sort_column]
    call arr_get_cstr
    test rax, rax
    jz .o4
    mov rdi, rax
    call zval_to_str
    mov [rsp + 112], rax
.o4:
    mov rdi, r12
    lea rsi, [s_arg_sort_order]
    call arr_get_cstr
    test rax, rax
    jz .o5
    mov rdi, rax
    call zval_to_str
    mov [rsp + 120], rax
.o5:
    mov rdi, r12
    lea rsi, [s_arg_file]
    call arr_get_cstr
    test rax, rax
    jz .o6
    mov rdi, rax
    call zval_to_str
    mov [rsp + 128], rax
.o6:
    mov rdi, r12
    lea rsi, [s_arg_list]
    call arr_get_cstr
    test rax, rax
    jz .o7
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 136], rax
.o7:
    mov rdi, r12
    lea rsi, [s_arg_optiondates]
    call arr_get_cstr
    test rax, rax
    jz .o8
    mov rdi, rax
    call zval_to_int
    mov [rsp + 0], rax
.o8:
    mov rdi, r12
    lea rsi, [s_arg_optioncount]
    call arr_get_cstr
    test rax, rax
    jz .o9
    mov rdi, rax
    call zval_to_int
    mov [rsp + 8], rax
.o9:
    mov rdi, r12
    lea rsi, [s_arg_hide_empty]
    call arr_get_cstr
    test rax, rax
    jz .o10
    mov rdi, rax
    call zval_to_int
    mov [rsp + 16], rax
.o10:
    mov rdi, r12
    lea rsi, [s_arg_use_desc]
    call arr_get_cstr
    test rax, rax
    jz .o11
    mov rdi, rax
    call zval_to_int
    mov [rsp + 24], rax
.o11:
    mov rdi, r12
    lea rsi, [s_arg_children]
    call arr_get_cstr
    test rax, rax
    jz .o12
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 32], rax
.o12:
    mov rdi, r12
    lea rsi, [s_arg_child_of]
    call arr_get_cstr
    test rax, rax
    jz .o13
    mov rdi, rax
    call zval_to_int
    mov [rsp + 40], rax
.o13:
    mov rdi, r12
    lea rsi, [s_arg_recurse]
    call arr_get_cstr
    test rax, rax
    jz .o14
    mov rdi, rax
    call zval_to_int
    mov [rsp + 56], rax
.o14:
    mov rdi, r12
    lea rsi, [s_arg_feed]
    call arr_get_cstr
    test rax, rax
    jz .o15
    mov rdi, rax
    call zval_to_str
    mov [rsp + 64], rax
.o15:
    mov rdi, r12
    lea rsi, [s_arg_feed_image]
    call arr_get_cstr
    test rax, rax
    jz .o16
    mov rdi, rax
    call zval_to_str
    mov [rsp + 72], rax
.o16:
    mov rdi, r12
    lea rsi, [s_arg_exclude]
    call arr_get_cstr
    test rax, rax
    jz .o17
    mov rdi, rax
    call zval_to_str
    mov [rsp + 80], rax
.o17:
    mov rdi, r12
    lea rsi, [s_arg_hierarchical]
    call arr_get_cstr
    test rax, rax
    jz .call_lc
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 88], rax

.call_lc:
    ; Stack args 7..18 are ALREADY at [rsp+0]..[rsp+88] in exact ABI order!
    ; rsp is 16-byte aligned (5 pushes + 160 = 200 -> +8 ret = 208 % 16 == 0).
    mov rdi, [rsp + 96]
    mov rsi, [rsp + 104]
    mov rdx, [rsp + 112]
    mov rcx, [rsp + 120]
    mov r8, [rsp + 128]
    mov r9, [rsp + 136]
    call list_cats

    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-category.php:248
; Str*/void list_cats(
;   rdi=optionall, rsi=all, rdx=sort_col, rcx=sort_ord, r8=file, r9=list,
;   [rbp+16]=optiondates, [rbp+24]=optioncount, [rbp+32]=hide_empty,
;   [rbp+40]=use_desc, [rbp+48]=children, [rbp+56]=child_of,
;   [rbp+64]=categories(PhpArray* or 0), [rbp+72]=recurse,
;   [rbp+80]=feed, [rbp+88]=feed_img, [rbp+96]=exclude, [rbp+104]=hierarchical)
; ============================================================================
global list_cats
list_cats:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + BUF_SIZE + 160
    ; Stack layout (rsp is 16-byte aligned: rbp+5 regs=48 + 224 = 272 -> +8 ret = 280? Wait: 6 pushes = 48, +8 ret = 56 -> sub 232! Let's adjust to +168!)
    ; Wait: let's verify alignment: entry rsp%16==8. 6 pushes -> rsp%16==8. sub rsp, 232 (232%16==8) -> rsp%16==0!
    sub rsp, 8                  ; total local = 232 bytes -> rsp % 16 == 0!
    ; [rsp + 0..31]    = StrBuf thelist
    ; [rsp + 32..63]   = StrBuf tmp/sql
    ; [rsp + 64]       = optionall
    ; [rsp + 72]       = all Str*
    ; [rsp + 80]       = sort_col Str*
    ; [rsp + 88]       = sort_ord Str*
    ; [rsp + 96]       = file Str*
    ; [rsp + 104]      = list flag
    ; [rsp + 112]      = exclusions Str*
    ; [rsp + 120]      = categories PhpArray*
    ; [rsp + 128]      = category_posts PhpArray*
    ; [rsp + 136]      = category_timestamp PhpArray*
    ; [rsp + 144]      = num_found
    ; [rsp + 152]      = extra ZVal* for apply_filters
    ; [rsp + 160..223] = scratch / child call stack args

    mov [rsp + 64], rdi
    mov [rsp + 72], rsi
    mov [rsp + 80], rdx
    mov [rsp + 88], rcx
    mov [rsp + 96], r8
    mov [rsp + 104], r9

    ; Defaults for NULL string params
    cmp qword [rsp + 72], 0
    jne .d1
    lea rdi, [s_All]
    call str_from_cstr
    mov [rsp + 72], rax
.d1:
    cmp qword [rsp + 80], 0
    jne .d2
    lea rdi, [s_ID_col]
    call str_from_cstr
    mov [rsp + 80], rax
.d2:
    cmp qword [rsp + 88], 0
    jne .d3
    lea rdi, [s_asc]
    call str_from_cstr
    mov [rsp + 88], rax
.d3:
    mov rdi, [rsp + 96]
    call _tfc_is_empty
    test rax, rax
    jz .d4
    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov [rsp + 96], rax
.d4:

    ; Build exclusions from [rbp + 96] (exclude Str*)
    lea rdi, [rsp + 32]
    mov rsi, 64
    call buf_init
    mov r12, [rbp + 96]
    mov rdi, r12
    call _tfc_is_empty
    test rax, rax
    jnz .excl_flt

    lea rdi, [s_re_ws_comma]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .excl_flt
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    xor ecx, ecx
    call regex_split
    test rax, rax
    jz .excl_flt
    mov r13, [rax + ARR_HEAD]
.ex_loop:
    test r13, r13
    jz .excl_flt
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_int
    mov rbx, rax
    lea rdi, [rsp + 32]
    lea rsi, [s_and_cat_ne]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp + 32]
    mov esi, ' '
    call buf_append_byte
    mov r13, [r13 + ENTRY_NEXT]
    jmp .ex_loop

.excl_flt:
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rbx, rax
    lea rdi, [s_list_cats_excl_flt]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov [rsp + 112], rax

    ; Categories: if [rbp+64] == 0, query DB
    mov rax, [rbp + 64]
    test rax, rax
    jnz .have_cats

    lea rdi, [rsp + 32]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cats_1]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cats_2]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [rsp + 112]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cats_3]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    lea rsi, [s_cat_pfx]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [rsp + 80]
    call buf_append_str
    lea rdi, [rsp + 32]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [rsp + 32]
    mov rsi, [rsp + 88]
    call buf_append_str
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
.have_cats:
    mov [rsp + 120], rax

    ; Category post counts (cached per request using g_timestart_usec + g_timestart_sec)
    mov rax, [g_timestart_sec]
    xor rax, [g_timestart_usec]
    cmp rax, [s_cat_posts_req_tag]
    jne .query_counts
    mov rax, [s_cat_posts_cache]
    test rax, rax
    jnz .have_counts

.query_counts:
    call arr_new
    mov [rsp + 128], rax
    mov [s_cat_posts_cache], rax
    mov rax, [g_timestart_sec]
    xor rax, [g_timestart_usec]
    mov [s_cat_posts_req_tag], rax

    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1                  ; gmt = 1
    call current_time
    mov r12, rax

    lea rdi, [rsp + 32]
    mov rsi, 320
    call buf_init
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_1]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_2]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_3]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_4]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_5]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_6]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [rsp + 112]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_cnt_7]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .chk_dates
    mov r13, [rax + ARR_HEAD]
.cnt_loop:
    test r13, r13
    jz .chk_dates
    mov r14, [r13 + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    mov r15, rax
    mov rdi, r14
    lea rsi, [s_cat_count]
    call _tfc_obj_int
    mov rdi, rax
    call zval_int
    mov rdi, [rsp + 128]
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    mov r13, [r13 + ENTRY_NEXT]
    jmp .cnt_loop

.have_counts:
    mov [rsp + 128], rax

.chk_dates:
    mov qword [rsp + 136], 0
    cmp qword [rbp + 16], 0     ; optiondates
    je .build_list
    call arr_new
    mov [rsp + 136], rax
    lea rdi, [rsp + 32]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_dt_1]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_dt_2]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_dt_3]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, [rsp + 112]
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_sql_dt_4]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .build_list
    mov r13, [rax + ARR_HEAD]
.dt_loop:
    test r13, r13
    jz .build_list
    mov r14, [r13 + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_category_id_l]
    call _tfc_obj_int
    mov r15, rax
    mov rdi, r14
    lea rsi, [s_ts_col]
    call _tfc_obj_int
    mov rdi, rax
    call zval_int
    mov rdi, [rsp + 136]
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    mov r13, [r13 + ENTRY_NEXT]
    jmp .dt_loop

.build_list:
    mov qword [rsp + 144], 0    ; num_found = 0
    mov rdi, rsp
    mov rsi, 512
    call buf_init

    mov rax, [rsp + 120]
    test rax, rax
    jz .loop_done
    mov r12, [rax + ARR_HEAD]

.cat_loop:
    test r12, r12
    jz .loop_done
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]   ; $category

    mov rdi, r13
    lea rsi, [s_cat_ID]
    call _tfc_obj_int
    mov r14, rax                ; cat_ID

    ; Check hide_empty: (hide_empty == 0 || isset(category_posts[cat_ID]))
    cmp qword [rbp + 32], 0
    je .chk_hier
    mov rdi, [rsp + 128]
    mov rsi, r14
    call arr_get_int
    test rax, rax
    jz .cat_next

.chk_hier:
    ; Check (!$hierarchical || $category->category_parent == $child_of)
    cmp qword [rbp + 104], 0
    je .emit_cat
    mov rdi, r13
    lea rsi, [s_category_parent]
    call _tfc_obj_int
    cmp rax, [rbp + 56]
    jne .cat_next

.emit_cat:
    inc qword [rsp + 144]

    ; Build $link in tmp buf [rsp + 32]
    lea rdi, [rsp + 32]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 32]
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    xor edi, edi
    mov rsi, r14
    xor edx, edx
    call get_category_link
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_a_href_q_sp]
    call buf_append_cstr

    ; title attribute
    lea rdi, [rsp + 32]
    lea rsi, [s_title_eq_q]
    call buf_append_cstr
    cmp qword [rbp + 40], 0     ; use_desc_for_title
    je .use_default_title
    mov rdi, r13
    lea rsi, [s_category_description]
    call _tfc_obj_str
    mov r15, rax
    mov rdi, r15
    call _tfc_is_empty
    test rax, rax
    jnz .use_default_title

    ; wp_specialchars(apply_filters('category_description', desc, category))
    mov rdi, r13
    call zval_array
    mov [rsp + 152], rax
    lea rdi, [s_cat_desc_flt]
    call str_from_cstr
    mov rbx, rax
    mov rdi, r15
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    lea rdx, [rsp + 152]
    mov ecx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str
    jmp .close_title

.use_default_title:
    mov rdi, r13
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rsi, rax
    lea rdi, [s_view_filed_fmt]
    call _tfc_sprintf1
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str

.close_title:
    lea rdi, [rsp + 32]
    mov esi, '"'
    call buf_append_byte
    lea rdi, [rsp + 32]
    mov esi, '>'
    call buf_append_byte

    ; apply_filters('list_cats', cat_name, category)
    mov rdi, r13
    call zval_array
    mov [rsp + 152], rax
    mov rdi, r13
    lea rsi, [s_cat_name]
    call _tfc_obj_str
    mov r15, rax
    lea rdi, [s_list_cats_flt]
    call str_from_cstr
    mov rbx, rax
    mov rdi, r15
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    lea rdx, [rsp + 152]
    mov ecx, 1
    call apply_filters
    mov rdi, rax
    call zval_to_str
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_a_close]
    call buf_append_cstr

    ; Optional feed / feed_image ([rbp+80]=feed, [rbp+88]=feed_img)
    mov rbx, [rbp + 80]
    mov r15, [rbp + 88]
    mov rdi, r15
    call _tfc_is_empty
    test rax, rax
    jz .do_cat_feed
    mov rdi, rbx
    call _tfc_is_empty
    test rax, rax
    jnz .chk_optcnt

.do_cat_feed:
    lea rdi, [rsp + 32]
    mov esi, ' '
    call buf_append_byte
    mov rdi, r15
    call _tfc_is_empty
    test rax, rax
    jz .no_cf_lp
    lea rdi, [rsp + 32]
    mov esi, '('
    call buf_append_byte
.no_cf_lp:
    lea rdi, [rsp + 32]
    lea rsi, [s_a_href_open]
    call buf_append_cstr
    mov rdi, r13
    lea rsi, [s_category_nicename]
    call _tfc_obj_str
    mov rdx, rax
    xor edi, edi
    mov rsi, r14
    call get_category_rss_link
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp + 32]
    mov esi, '"'
    call buf_append_byte
    mov rdi, rbx
    call _tfc_is_empty
    test rax, rax
    jnz .cf_gt
    lea rdi, [rsp + 32]
    lea rsi, [s_sp_title_eq_q]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 32]
    mov esi, '"'
    call buf_append_byte
.cf_gt:
    lea rdi, [rsp + 32]
    mov esi, '>'
    call buf_append_byte
    mov rdi, r15
    call _tfc_is_empty
    test rax, rax
    jnz .cf_text
    lea rdi, [rsp + 32]
    lea rsi, [s_img_sq_1]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_img_sq_2]
    call buf_append_cstr
    mov rdi, rbx
    call _tfc_is_empty
    test rax, rax
    jnz .cf_img_end
    lea rdi, [rsp + 32]
    lea rsi, [s_sp_alt_eq_q]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 32]
    mov esi, '"'
    call buf_append_byte
    lea rdi, [rsp + 32]
    lea rsi, [s_sp_title_eq_q]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 32]
    mov esi, '"'
    call buf_append_byte
.cf_img_end:
    lea rdi, [rsp + 32]
    lea rsi, [s_img_close]
    call buf_append_cstr
    jmp .cf_close
.cf_text:
    test rbx, rbx
    jz .cf_close
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_str
.cf_close:
    lea rdi, [rsp + 32]
    lea rsi, [s_a_close]
    call buf_append_cstr
    mov rdi, r15
    call _tfc_is_empty
    test rax, rax
    jz .chk_optcnt
    lea rdi, [rsp + 32]
    mov esi, ')'
    call buf_append_byte

.chk_optcnt:
    cmp qword [rbp + 24], 1     ; intval(optioncount) == 1
    jne .chk_optdt
    mov rdi, [rsp + 128]
    mov rsi, r14
    call arr_get_int
    xor ebx, ebx
    test rax, rax
    jz .emit_cnt
    mov rdi, rax
    call zval_to_int
    mov rbx, rax
.emit_cnt:
    lea rdi, [rsp + 32]
    lea rsi, [s_sp_lparen]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp + 32]
    lea rsi, [s_rparen]
    call buf_append_cstr

.chk_optdt:
    cmp qword [rbp + 16], 0
    je .append_to_thelist
    mov rdi, [rsp + 136]
    test rdi, rdi
    jz .append_to_thelist
    mov rsi, r14
    call arr_get_int
    xor ebx, ebx
    test rax, rax
    jz .fmt_dt
    mov rdi, rax
    call zval_to_int
    mov rbx, rax
.fmt_dt:
    lea rdi, [rsp + 32]
    mov esi, ' '
    call buf_append_byte
    lea rdi, [s_Ymd]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    lea rdi, [rsp + 32]
    mov rsi, rax
    call buf_append_str

.append_to_thelist:
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rbx, rax                ; $link Str*

    cmp qword [rsp + 104], 0
    je .not_list_item
    mov rdi, rsp
    lea rsi, [s_tab_li]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, 10
    call buf_append_byte
    jmp .chk_recurse
.not_list_item:
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_br_nl]
    call buf_append_cstr

.chk_recurse:
    cmp qword [rbp + 104], 0    ; hierarchical
    je .close_li
    cmp qword [rbp + 48], 0     ; children
    je .close_li

    ; Recursive call: push 12 stack args (96 bytes, 16-byte aligned!)
    sub rsp, 96
    mov rax, [rbp + 16]
    mov [rsp + 0], rax          ; optiondates
    mov rax, [rbp + 24]
    mov [rsp + 8], rax          ; optioncount
    mov rax, [rbp + 32]
    mov [rsp + 16], rax         ; hide_empty
    mov rax, [rbp + 40]
    mov [rsp + 24], rax         ; use_desc
    mov rax, [rbp + 104]
    mov [rsp + 32], rax         ; children = hierarchical
    mov [rsp + 40], r14         ; child_of = category->cat_ID
    mov rax, [rsp + 96 + 120]
    mov [rsp + 48], rax         ; categories
    mov qword [rsp + 56], 1     ; recurse = 1
    mov rax, [rbp + 80]
    mov [rsp + 64], rax         ; feed
    mov rax, [rbp + 88]
    mov [rsp + 72], rax         ; feed_img
    mov rax, [rbp + 96]
    mov [rsp + 80], rax         ; exclude
    mov rax, [rbp + 104]
    mov [rsp + 88], rax         ; hierarchical

    mov rdi, [rsp + 96 + 64]
    mov rsi, [rsp + 96 + 72]
    mov rdx, [rsp + 96 + 80]
    mov rcx, [rsp + 96 + 88]
    mov r8, [rsp + 96 + 96]
    mov r9, [rsp + 96 + 104]
    call list_cats
    add rsp, 96
    test rax, rax
    jz .close_li
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.close_li:
    cmp qword [rsp + 104], 0
    je .cat_next
    mov rdi, rsp
    lea rsi, [s_li_close_nl]
    call buf_append_cstr

.cat_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .cat_loop

.loop_done:
    ; if (!$num_found && !$child_of)
    cmp qword [rsp + 144], 0
    jne .wrap_children
    cmp qword [rbp + 56], 0
    jne .wrap_children

    cmp qword [rsp + 104], 0
    je .nc_nolist
    lea rdi, [s_li_open]
    call http_echo_cstr
    lea rdi, [s_No_categories]
    call _tfc_trans
    mov rdi, rax
    call http_echo
    lea rdi, [s_li_close_nl]
    call http_echo_cstr
    xor eax, eax
    jmp .done
.nc_nolist:
    lea rdi, [s_No_categories]
    call _tfc_trans
    mov rdi, rax
    call http_echo
    sub rsp, 16
    mov byte [rsp], 10
    mov rdi, rsp
    mov esi, 1
    call http_write
    add rsp, 16
    xor eax, eax
    jmp .done

.wrap_children:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax

    cmp qword [rsp + 104], 0
    je .no_wrap
    cmp qword [rbp + 56], 0
    je .no_wrap
    cmp qword [rsp + 144], 0
    je .no_wrap
    cmp qword [rbp + 72], 0
    je .no_wrap

    lea rdi, [rsp + 32]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp + 32]
    lea rsi, [s_ul_children_open]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 32]
    lea rsi, [s_ul_children_close]
    call buf_append_cstr
    lea rdi, [rsp + 32]
    call buf_to_str
    mov rbx, rax

.no_wrap:
    cmp qword [rbp + 72], 0
    je .emit_top
    mov rax, rbx
    jmp .done

.emit_top:
    lea rdi, [s_list_cats_flt]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call http_echo
    xor eax, eax

.done:
    add rsp, BUF_SIZE + BUF_SIZE + 168
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
