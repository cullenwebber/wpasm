; ============================================================================
; src/wp-includes/links.asm — Port of wp-includes/links.php (PATCHED WP 1.5.2)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_LINKS
%include "wp_api.inc"

extern add_query_arg

global get_links
global get_links_list
global wp_get_links
global wp_get_linksbyname
global get_linksbyname
global get_linkobjects
global get_linkcatname

section .rodata
s_empty:            db 0
s_space:            db " ", 0
s_br:               db "<br />", 0
s_nl:               db 10, 0
s_eq:               db "=", 0
s_hash:             db "#", 0
s_http:             db "http", 0
s_Y:                db "Y", 0
s_id:               db "id", 0
s_name:             db "name", 0
s_url:              db "url", 0
s_owner:            db "owner", 0
s_rating:           db "rating", 0
s_updated:          db "updated", 0
s_target:           db "target", 0
s_description:      db "description", 0
s_notes:            db "notes", 0
s_length:           db "length", 0
s_rand:             db "rand", 0
s_ASC:              db " ASC", 0
s_DESC:             db " DESC", 0
s_noname:           db "noname", 0
s_category:         db "category", 0
s_before:           db "before", 0
s_after:            db "after", 0
s_between:          db "between", 0
s_show_images:      db "show_images", 0
s_orderby:          db "orderby", 0
s_show_description: db "show_description", 0
s_show_rating:      db "show_rating", 0
s_limit:            db "limit", 0
s_show_updated:     db "show_updated", 0
s_echo:             db "echo", 0
s_siteurl:          db "siteurl", 0
s_gmt_offset:       db "gmt_offset", 0
s_l_rec_time:       db "links_recently_updated_time", 0
s_l_rec_pre:        db "links_recently_updated_prepend", 0
s_l_rec_app:        db "links_recently_updated_append", 0
s_l_upd_fmt:        db "links_updated_date_format", 0

; Column names
s_cat_id:           db "cat_id", 0
s_cat_name:         db "cat_name", 0
s_sort_order:       db "sort_order", 0
s_sort_desc:        db "sort_desc", 0
s_text_before:      db "text_before_link", 0
s_text_after_link:  db "text_after_link", 0
s_text_after_all:   db "text_after_all", 0
s_list_limit:       db "list_limit", 0
s_link_category:    db "link_category", 0
s_link_url:         db "link_url", 0
s_link_name:        db "link_name", 0
s_link_image:       db "link_image", 0
s_link_target:      db "link_target", 0
s_link_description: db "link_description", 0
s_link_rating:      db "link_rating", 0
s_link_rel:         db "link_rel", 0
s_link_updated_f:   db "link_updated_f", 0
s_recently_updated: db "recently_updated", 0

; HTML fragments
s_a_href:           db "<a href='", 0
s_rel_pre:          db " rel='", 0
s_title_pre:        db " title='", 0
s_alt_pre:          db " alt='", 0
s_target_pre:       db " target='", 0
s_img_pre:          db "<img src='", 0
s_img_end:          db " />", 0
s_a_close:          db "</a>", 0
s_last_upd_pre:     db " (Last updated ", 0
s_li_open:          db "<li>", 0
s_li_close:         db "</li>", 0
s_lcat_li1:         db 9, '<li id="linkcat-', 0
s_lcat_li2:         db '"><h2>', 0
s_lcat_li3:         db "</h2>", 10, 9, "<ul>", 10, 0
s_lcat_end:         db 10, 9, "</ul>", 10, "</li>", 10, 0

; SQL fragments
sql_sel_catid:      db "SELECT cat_id FROM ", 0
sql_where_cname:    db " WHERE cat_name='", 0
sql_sel_catrow:     db "SELECT cat_id, cat_name, auto_toggle, show_images, show_description, show_rating, show_updated, sort_order, sort_desc, text_before_link, text_after_link, text_after_all, list_limit FROM ", 0
sql_where_cid:      db " WHERE cat_id=", 0
sql_sel_cname:      db "SELECT cat_name FROM ", 0
sql_gl_sel:         db "SELECT link_url, link_name, link_image, link_target, link_description, link_rating, link_rel ", 0
sql_gl_len:         db ",CHAR_LENGTH(link_name) AS length", 0
sql_gl_rec1:        db ", IF (DATE_ADD(link_updated, INTERVAL ", 0
sql_gl_rec2:        db " MINUTE) >= NOW(), 1,0) as recently_updated ", 0
sql_gl_upd:         db ", UNIX_TIMESTAMP(link_updated) AS link_updated_f ", 0
sql_gl_from:        db " FROM ", 0
sql_gl_vis:         db " WHERE link_visible = 'Y' ", 0
sql_gl_cat:         db " AND link_category = ", 0
sql_gl_ord:         db " ORDER BY ", 0
sql_gl_link_pre:    db " link_", 0
sql_gl_rand:        db "rand()", 0
sql_gl_lim:         db " LIMIT ", 0
sql_sel_all_links:  db "SELECT * FROM ", 0
sql_gll_sel:        db "SELECT DISTINCT link_category, cat_name, show_images, show_description, show_rating, show_updated, sort_order, sort_desc, list_limit FROM `", 0
sql_gll_join:       db "` LEFT JOIN `", 0
sql_gll_on:         db "` ON (link_category = cat_id) WHERE link_visible = 'Y' AND list_limit <> 0 ORDER BY ", 0
s_col_cat_name:     db "cat_name", 0
s_col_cat_id:       db "cat_id", 0

align 8
allowed_orders_links:
    dq s_id, s_url, s_name, s_owner, s_rating, s_updated, s_target, s_description, s_notes, s_length, s_rand, 0
allowed_orders_objs:
    dq s_id, s_url, s_name, s_owner, s_rating, s_updated, s_target, s_description, s_notes, s_rand, 0

section .text

_lk_get_str:
    test rdi, rdi
    jz str_empty
    call arr_get_cstr
    test rax, rax
    jz str_empty
    mov rdi, rax
    jmp zval_to_str

_lk_get_int:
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

; int64_t _bool_from_yn(Str *s) -> 1 if 'Y', else 0
_bool_from_yn:
    test rdi, rdi
    jz .no
    cmp qword [rdi + STR_LEN], 1
    jne .no
    mov rax, [rdi + STR_PTR]
    cmp byte [rax], 'Y'
    sete al
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

; _check_in_cstr_list(Str *s, const char **list) -> 1/0
_check_in_cstr_list:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    mov rbx, rsi
.loop:
    mov rdi, [rbx]
    test rdi, rdi
    jz .no
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .yes
    add rbx, 8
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
; source: wp-includes/links.php:144 (PATCHED Patch 05)
; get_links(cat, before, after, between, show_images, orderby,
;           [rsp+8]=show_desc, [rsp+16]=show_rating, [rsp+24]=limit,
;           [rsp+32]=show_updated, [rsp+40]=echo)
; ============================================================================
get_links:
    push rbp
    mov rbp, rsp                ; stack args at [rbp+16]=show_desc, [rbp+24]=show_rating, [rbp+32]=limit, [rbp+40]=show_updated, [rbp+48]=echo
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Frame (128 bytes, 16-aligned with 6 pushes + ret = 56 -> +120 = 176):
    ; [rsp+0..31]  = main SQL / output StrBuf
    ; [rsp+32]     = cat
    ; [rsp+40]     = before
    ; [rsp+48]     = after
    ; [rsp+56]     = between
    ; [rsp+64]     = show_images
    ; [rsp+72]     = orderby
    ; [rsp+80]     = direction_cstr
    ; [rsp+88]     = is_length_flag
    ; [rsp+96]     = results / cur_row
    ; [rsp+104]    = title Str*
    ; [rsp+112]    = name Str*
    sub rsp, 120

    mov [rsp + 32], rdi         ; cat
    mov [rsp + 40], rsi         ; before
    mov [rsp + 48], rdx         ; after
    mov [rsp + 56], rcx         ; between
    mov [rsp + 64], r8          ; show_images
    mov [rsp + 72], r9          ; orderby

    ; Defaults for NULL strings
    cmp qword [rsp + 40], 0
    jne .b_ok
    call str_empty
    mov [rsp + 40], rax
.b_ok:
    cmp qword [rsp + 48], 0
    jne .a_ok
    lea rdi, [s_br]
    call str_from_cstr
    mov [rsp + 48], rax
.a_ok:
    cmp qword [rsp + 56], 0
    jne .bw_ok
    lea rdi, [s_space]
    call str_from_cstr
    mov [rsp + 56], rax
.bw_ok:
    cmp qword [rsp + 72], 0
    jne .ob_lower
    lea rdi, [s_name]
    call str_from_cstr
    mov [rsp + 72], rax
.ob_lower:
    mov rdi, [rsp + 72]
    call str_tolower
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    jne .chk_under
    lea rdi, [s_id]
    call str_from_cstr
    mov r12, rax
.chk_under:
    lea rax, [s_ASC]
    mov [rsp + 80], rax
    mov rax, [r12 + STR_PTR]
    cmp byte [rax], '_'
    jne .chk_allowed
    lea rax, [s_DESC]
    mov [rsp + 80], rax
    mov rdi, r12
    mov rsi, 1
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
.chk_allowed:
    mov rdi, r12
    lea rsi, [allowed_orders_links]
    call _check_in_cstr_list
    test rax, rax
    jnz .ob_valid
    lea rdi, [s_id]
    call str_from_cstr
    mov r12, rax
.ob_valid:
    mov [rsp + 72], r12
    mov qword [rsp + 88], 0
    lea rdi, [s_length]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    mov [rsp + 88], rax

    ; Build SQL query
    lea rdi, [rsp]
    mov rsi, 384
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_gl_sel]
    call buf_append_cstr
    cmp qword [rsp + 88], 0
    je .no_len_col
    lea rdi, [rsp]
    lea rsi, [sql_gl_len]
    call buf_append_cstr
.no_len_col:
    ; links_recently_updated_time
    lea rdi, [s_l_rec_time]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .no_rec
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .no_rec
    push rax
    lea rdi, [rsp + 8]
    lea rsi, [sql_gl_rec1]
    call buf_append_cstr
    pop rsi
    lea rdi, [rsp]
    call buf_append_i64
    lea rdi, [rsp]
    lea rsi, [sql_gl_rec2]
    call buf_append_cstr
.no_rec:
    cmp qword [rbp + 40], 0     ; show_updated
    je .no_upd_col
    lea rdi, [rsp]
    lea rsi, [sql_gl_upd]
    call buf_append_cstr
.no_upd_col:
    lea rdi, [rsp]
    lea rsi, [sql_gl_from]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gl_vis]
    call buf_append_cstr

    cmp qword [rsp + 32], -1    ; category != -1
    je .no_cat_q
    lea rdi, [rsp]
    lea rsi, [sql_gl_cat]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_i64
.no_cat_q:
    lea rdi, [rsp]
    lea rsi, [sql_gl_ord]
    call buf_append_cstr

    ; ORDER BY clause
    cmp qword [rsp + 88], 0
    jne .ord_len
    lea rdi, [s_rand]
    call str_from_cstr
    mov rdi, [rsp + 72]
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .ord_rand
    lea rdi, [rsp]
    lea rsi, [sql_gl_link_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 72]
    call buf_append_str
    jmp .ord_dir
.ord_len:
    lea rdi, [rsp]
    mov rsi, [rsp + 72]
    call buf_append_str
    jmp .ord_dir
.ord_rand:
    lea rdi, [rsp]
    lea rsi, [sql_gl_rand]
    call buf_append_cstr
.ord_dir:
    lea rdi, [rsp]
    mov rsi, [rsp + 80]
    call buf_append_cstr

    cmp qword [rbp + 32], -1    ; limit != -1
    je .exec_sql
    lea rdi, [rsp]
    lea rsi, [sql_gl_lim]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rbp + 32]
    call buf_append_i64

.exec_sql:
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .ret_null
    cmp qword [rax + ARR_COUNT], 0
    je .ret_null
    mov r13, [rax + ARR_HEAD]

    ; Reuse [rsp] as output buffer
    lea rdi, [rsp]
    mov rsi, 512
    call buf_init

.row_loop:
    test r13, r13
    jz .rows_done
    mov rax, [r13 + ENTRY_VAL]
    mov r14, [rax + ZVAL_VAL]   ; row PhpArray*

    ; $output .= $before
    lea rdi, [rsp]
    mov rsi, [rsp + 40]
    call buf_append_str

    ; if ($show_updated && $row->recently_updated) $output .= prepend
    cmp qword [rbp + 40], 0
    je .no_rec_pre
    mov rdi, r14
    lea rsi, [s_recently_updated]
    call _lk_get_int
    test rax, rax
    jz .no_rec_pre
    lea rdi, [s_l_rec_pre]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .no_rec_pre
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.no_rec_pre:

    ; $the_link = !empty($row->link_url) ? wp_specialchars($row->link_url, 0) : '#'
    mov rdi, r14
    lea rsi, [s_link_url]
    call _lk_get_str
    cmp qword [rax + STR_LEN], 0
    jne .esc_url
    lea rdi, [s_hash]
    call str_from_cstr
    jmp .got_url
.esc_url:
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
.got_url:
    mov r15, rax                ; the_link

    ; Emit <a href='$the_link'
    lea rdi, [rsp]
    lea rsi, [s_a_href]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte

    ; rel (PATCHED wp_specialchars(..., 1))
    mov rdi, r14
    lea rsi, [s_link_rel]
    call _lk_get_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    cmp qword [rax + STR_LEN], 0
    je .no_rel
    push rax
    lea rdi, [rsp + 8]
    lea rsi, [s_rel_pre]
    call buf_append_cstr
    pop rsi
    lea rdi, [rsp]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
.no_rel:

    ; desc & name
    mov rdi, r14
    lea rsi, [s_link_description]
    call _lk_get_str
    mov rdi, rax
    mov rsi, ENT_QUOTES
    call wp_specialchars
    mov r15, rax                ; desc

    mov rdi, r14
    lea rsi, [s_link_name]
    call _lk_get_str
    mov rdi, rax
    mov rsi, ENT_QUOTES
    call wp_specialchars
    mov [rsp + 112], rax        ; name

    ; title = desc (+ optional Last updated)
    mov [rsp + 104], r15
    cmp qword [rbp + 40], 0     ; show_updated
    je .chk_title_emit
    mov rdi, r14
    lea rsi, [s_link_updated_f]
    call _lk_get_str
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 2
    jb .chk_title_emit
    mov rcx, [rbx + STR_PTR]
    cmp word [rcx], '00'
    je .chk_title_emit
    ; Append ' (Last updated ' . date(fmt, ts + gmt_offset*3600) . ')'
    mov rdi, rbx
    mov rsi, 10
    call str_intval
    push rax
    lea rdi, [s_gmt_offset]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    xor rcx, rcx
    test rax, rax
    jz .lu_off
    mov rdi, rax
    mov rsi, 10
    call str_intval
    imul rcx, rax, 3600
.lu_off:
    pop rbx
    add rbx, rcx
    lea rdi, [s_l_upd_fmt]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .chk_title_emit
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rbx, rax
    sub rsp, BUF_SIZE
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_last_upd_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE
    mov [rsp + 104], rax

.chk_title_emit:
    mov rbx, [rsp + 104]        ; title
    cmp qword [rbx + STR_LEN], 0
    je .no_title
    lea rdi, [rsp]
    lea rsi, [s_title_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
.no_title:

    ; target (PATCHED wp_specialchars(..., 1))
    mov rdi, r14
    lea rsi, [s_link_target]
    call _lk_get_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    cmp qword [rax + STR_LEN], 0
    je .no_target
    push rax
    lea rdi, [rsp + 8]
    lea rsi, [s_target_pre]
    call buf_append_cstr
    pop rsi
    lea rdi, [rsp]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
.no_target:

    lea rdi, [rsp]
    mov esi, '>'
    call buf_append_byte

    ; Image or name
    cmp qword [rsp + 64], 0     ; show_images
    je .emit_name
    mov rdi, r14
    lea rsi, [s_link_image]
    call _lk_get_str
    cmp qword [rax + STR_LEN], 0
    je .emit_name
    mov rbx, rax                ; link_image
    lea rdi, [rsp]
    lea rsi, [s_img_pre]
    call buf_append_cstr
    lea rdi, [s_http]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .img_src
    lea rdi, [s_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .img_src
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.img_src:
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    lea rdi, [rsp]
    lea rsi, [s_alt_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 112]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
    mov rbx, [rsp + 104]
    cmp qword [rbx + STR_LEN], 0
    je .img_close
    lea rdi, [rsp]
    lea rsi, [s_title_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, "'"
    call buf_append_byte
.img_close:
    lea rdi, [rsp]
    lea rsi, [s_img_end]
    call buf_append_cstr
    jmp .close_a

.emit_name:
    lea rdi, [rsp]
    mov rsi, [rsp + 112]
    call buf_append_str

.close_a:
    lea rdi, [rsp]
    lea rsi, [s_a_close]
    call buf_append_cstr

    ; if ($show_updated && $row->recently_updated) append
    cmp qword [rbp + 40], 0
    je .no_rec_app
    mov rdi, r14
    lea rsi, [s_recently_updated]
    call _lk_get_int
    test rax, rax
    jz .no_rec_app
    lea rdi, [s_l_rec_app]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .no_rec_app
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.no_rec_app:

    ; if ($show_description && $desc != '') $output .= $between . $desc
    cmp qword [rbp + 16], 0
    je .no_desc
    cmp qword [r15 + STR_LEN], 0
    je .no_desc
    lea rdi, [rsp]
    mov rsi, [rsp + 56]
    call buf_append_str
    lea rdi, [rsp]
    mov rsi, r15
    call buf_append_str
.no_desc:

    ; $output .= "$after\n"
    lea rdi, [rsp]
    mov rsi, [rsp + 48]
    call buf_append_str
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte

    mov r13, [r13 + ENTRY_NEXT]
    jmp .row_loop

.rows_done:
    lea rdi, [rsp]
    call buf_to_str
    cmp qword [rbp + 48], 0     ; echo flag
    je .done
    mov rdi, rax
    call http_echo
.ret_null:
    xor eax, eax
.done:
    add rsp, 120
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; source: wp-includes/links.php:25 (PATCHED Patch 05)
; get_linksbyname(cat_name, before, after, between, show_images, orderby,
;                 [rsp+8]=show_desc, [rsp+16]=show_rating, [rsp+24]=limit, [rsp+32]=show_updated)
; ============================================================================
get_linksbyname:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 56      ; [0..31]=buf, [32..71]=saved reg args

    mov [rsp + 32], rsi         ; before
    mov [rsp + 40], rdx         ; after
    mov [rsp + 48], rcx         ; between
    mov [rsp + 56], r8          ; show_images
    mov [rsp + 64], r9          ; orderby

    test rdi, rdi
    jnz .cn_ok
    lea rdi, [s_noname]
    call str_from_cstr
    mov rdi, rax
.cn_ok:
    call wpdb_escape
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_catid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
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
    mov rsi, WPDB_OBJECT
    call wpdb_get_results

    mov r12, -1
    test rax, rax
    jz .call_gl
    mov r13, [rax + ARR_HEAD]
.cloop:
    test r13, r13
    jz .call_gl
    mov rax, [r13 + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_cat_id]
    call _lk_get_int
    mov r12, rax
    mov r13, [r13 + ENTRY_NEXT]
    jmp .cloop

.call_gl:
    sub rsp, 48                 ; 5 stack args (40B) + 8 pad (16-aligned!)
    mov rax, [rbp + 16]         ; show_desc
    mov [rsp + 0], rax
    mov rax, [rbp + 24]         ; show_rating
    mov [rsp + 8], rax
    mov rax, [rbp + 32]         ; limit
    mov [rsp + 16], rax
    mov rax, [rbp + 40]         ; show_updated
    mov [rsp + 24], rax
    mov qword [rsp + 32], 1     ; echo = 1
    mov rdi, r12
    mov rsi, [rsp + 48 + 32]
    mov rdx, [rsp + 48 + 40]
    mov rcx, [rsp + 48 + 48]
    mov r8, [rsp + 48 + 56]
    mov r9, [rsp + 48 + 64]
    call get_links
    add rsp, 48

    add rsp, BUF_SIZE + 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; Helper: _call_get_links_from_cat(PhpArray *cat_row)
_call_get_links_from_cat:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64                 ; [0..39]=stack args for get_links, [40]=cat_id, [48]=before, [56]=after
    mov r12, rdi                ; cat row

    ; orderby = (sort_desc == 'Y' ? '_' : '') . sort_order
    mov rdi, r12
    lea rsi, [s_sort_order]
    call _lk_get_str
    mov r13, rax
    mov rdi, r12
    lea rsi, [s_sort_desc]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    test rax, rax
    jz .ord_ready
    sub rsp, 16
    mov byte [rsp], '_'
    mov rdi, rsp
    mov rsi, 1
    call str_new
    add rsp, 16
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov r13, rax                ; orderby
.ord_ready:

    mov rdi, r12
    lea rsi, [s_show_description]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov [rsp + 0], rax

    mov rdi, r12
    lea rsi, [s_show_rating]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov [rsp + 8], rax

    mov rdi, r12
    lea rsi, [s_list_limit]
    call _lk_get_int
    mov [rsp + 16], rax

    mov rdi, r12
    lea rsi, [s_show_updated]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov [rsp + 24], rax
    mov qword [rsp + 32], 1     ; echo = 1

    mov rdi, r12
    lea rsi, [s_cat_id]
    call _lk_get_int
    mov [rsp + 40], rax

    mov rdi, r12
    lea rsi, [s_text_before]
    call _lk_get_str
    mov [rsp + 48], rax

    mov rdi, r12
    lea rsi, [s_text_after_all]
    call _lk_get_str
    mov [rsp + 56], rax

    mov rdi, r12
    lea rsi, [s_text_after_link]
    call _lk_get_str
    mov r14, rax

    mov rdi, r12
    lea rsi, [s_show_images]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov r8, rax

    mov rdi, [rsp + 40]
    mov rsi, [rsp + 48]
    mov rdx, [rsp + 56]
    mov rcx, r14
    mov r9, r13
    call get_links

    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/links.php:52 (PATCHED Patch 05)
; void wp_get_linksbyname(Str *category, Str *args)
; ============================================================================
wp_get_linksbyname:
    test rdi, rdi
    jz .ret_void
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rsi                ; args
    call wpdb_escape
    mov rbx, rax

    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_catrow]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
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
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .done
    mov rbx, rax

    test r12, r12
    jz .no_args
    cmp qword [r12 + STR_LEN], 0
    je .no_args
    ; add_query_arg('category', cat->cat_id, args) -> wp_get_links
    mov rdi, rbx
    lea rsi, [s_cat_id]
    call _lk_get_str
    push rax
    lea rdi, [s_category]
    call str_from_cstr
    mov rdi, rax
    pop rsi
    mov rdx, r12
    call add_query_arg
    mov rdi, rax
    call wp_get_links
    jmp .done
.no_args:
    mov rdi, rbx
    call _call_get_links_from_cat
.done:
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
.ret_void:
    ret

; ============================================================================
; source: wp-includes/links.php:85 (PATCHED Patch 05)
; void wp_get_links(Str *args)
; ============================================================================
wp_get_links:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 64      ; [0..31]=buf, [32..79]=stack args/saved
    mov r12, rdi
    test r12, r12
    jz .parse_qs
    cmp qword [r12 + STR_LEN], 0
    je .parse_qs
    lea rdi, [s_eq]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .parse_qs

    ; Category ID form
    mov rdi, r12
    mov rsi, 10
    call str_intval
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_catrow]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_cid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_i64
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .done
    mov rdi, rax
    call _call_get_links_from_cat
    jmp .done

.parse_qs:
    call arr_new
    mov r13, rax
    test r12, r12
    jz .extract_defaults
    mov rdi, r12
    mov rsi, r13
    xor edx, edx
    call http_parse_str

.extract_defaults:
    ; show_description (default 1)
    mov rdi, r13
    lea rsi, [s_show_description]
    call arr_get_cstr
    mov qword [rsp + 32], 1
    test rax, rax
    jz .d_rat
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 32], rax
.d_rat:
    mov rdi, r13
    lea rsi, [s_show_rating]
    call arr_get_cstr
    mov qword [rsp + 40], 0
    test rax, rax
    jz .d_lim
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 40], rax
.d_lim:
    mov rdi, r13
    lea rsi, [s_limit]
    call arr_get_cstr
    mov qword [rsp + 48], -1
    test rax, rax
    jz .d_upd
    mov rdi, rax
    call zval_to_int
    mov [rsp + 48], rax
.d_upd:
    mov rdi, r13
    lea rsi, [s_show_updated]
    call arr_get_cstr
    mov qword [rsp + 56], 1
    test rax, rax
    jz .d_echo
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 56], rax
.d_echo:
    mov rdi, r13
    lea rsi, [s_echo]
    call arr_get_cstr
    mov qword [rsp + 64], 1
    test rax, rax
    jz .d_cat
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 64], rax
.d_cat:
    mov rdi, r13
    lea rsi, [s_category]
    call arr_get_cstr
    mov rbx, -1
    test rax, rax
    jz .d_bef
    mov rdi, rax
    call zval_to_int
    mov rbx, rax
.d_bef:
    mov [rsp + 72], rbx
    mov rdi, r13
    lea rsi, [s_before]
    call arr_get_cstr
    test rax, rax
    jz .bef_def
    mov rdi, rax
    call zval_to_str
    jmp .d_aft
.bef_def:
    call str_empty
.d_aft:
    mov [rsp + 80], rax
    mov rdi, r13
    lea rsi, [s_after]
    call arr_get_cstr
    test rax, rax
    jz .aft_def
    mov rdi, rax
    call zval_to_str
    jmp .d_btw
.aft_def:
    lea rdi, [s_br]
    call str_from_cstr
.d_btw:
    mov [rsp + 88], rax
    mov rdi, r13
    lea rsi, [s_between]
    call arr_get_cstr
    test rax, rax
    jz .btw_def
    mov rdi, rax
    call zval_to_str
    jmp .d_img
.btw_def:
    lea rdi, [s_space]
    call str_from_cstr
.d_img:
    mov r12, rax                ; between
    mov rdi, r13
    lea rsi, [s_show_images]
    call arr_get_cstr
    mov r8, 1
    test rax, rax
    jz .d_ob
    mov rdi, rax
    call zval_to_bool
    mov r8, rax
.d_ob:
    push r8
    mov rdi, r13
    lea rsi, [s_orderby]
    call arr_get_cstr
    test rax, rax
    jz .ob_def
    mov rdi, rax
    call zval_to_str
    jmp .do_call
.ob_def:
    lea rdi, [s_name]
    call str_from_cstr
.do_call:
    mov r9, rax
    pop r8
    sub rsp, 48
    mov rax, [rsp + 48 + 32]
    mov [rsp + 0], rax
    mov rax, [rsp + 48 + 40]
    mov [rsp + 8], rax
    mov rax, [rsp + 48 + 48]
    mov [rsp + 16], rax
    mov rax, [rsp + 48 + 56]
    mov [rsp + 24], rax
    mov rax, [rsp + 48 + 64]
    mov [rsp + 32], rax
    mov rdi, [rsp + 48 + 72]
    mov rsi, [rsp + 48 + 80]
    mov rdx, [rsp + 48 + 88]
    mov rcx, r12
    call get_links
    add rsp, 48

.done:
    add rsp, BUF_SIZE + 64
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/links.php:351 (PATCHED Patch 05)
; PhpArray* get_linkobjects(int64_t category, Str *orderby, int64_t limit)
; ============================================================================
get_linkobjects:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; category
    mov r13, rdx                ; limit
    test rsi, rsi
    jnz .ob_lo
    lea rdi, [s_name]
    call str_from_cstr
    mov rsi, rax
.ob_lo:
    mov rdi, rsi
    call str_tolower
    mov r14, rax
    cmp qword [r14 + STR_LEN], 0
    jne .chk_u
    lea rdi, [s_id]
    call str_from_cstr
    mov r14, rax
.chk_u:
    lea rbx, [s_empty]
    mov rax, [r14 + STR_PTR]
    cmp byte [rax], '_'
    jne .chk_al
    lea rbx, [s_DESC]
    mov rdi, r14
    mov rsi, 1
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r14, rax
.chk_al:
    mov rdi, r14
    lea rsi, [allowed_orders_objs]
    call _check_in_cstr_list
    test rax, rax
    jnz .build
    lea rdi, [s_id]
    call str_from_cstr
    mov r14, rax
.build:
    lea rdi, [rsp]
    mov rsi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_sel_all_links]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gl_vis]
    call buf_append_cstr
    cmp r12, -1
    je .no_cat
    lea rdi, [rsp]
    lea rsi, [sql_gl_cat]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_i64
.no_cat:
    lea rdi, [rsp]
    lea rsi, [sql_gl_ord]
    call buf_append_cstr
    lea rdi, [s_rand]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_ieq
    test rax, rax
    jnz .is_rand
    lea rdi, [rsp]
    lea rsi, [sql_gl_link_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_str
    jmp .app_dir
.is_rand:
    lea rdi, [rsp]
    lea rsi, [sql_gl_rand]
    call buf_append_cstr
.app_dir:
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_cstr
    cmp r13, -1
    je .exec
    lea rdi, [rsp]
    lea rsi, [sql_gl_lim]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_i64
.exec:
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/links.php:465 (PATCHED Patch 05)
; Str* get_linkcatname(int64_t id)
; ============================================================================
get_linkcatname:
    test rdi, rdi
    jz str_empty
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
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_where_cid]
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
    jnz .done
    call str_empty
.done:
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-includes/links.php:533
; void get_links_list(Str *order)
; ============================================================================
get_links_list:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48      ; [0..31]=buf, [32]=before, [40]=after, [48]=between, [56..71]=scratch

    test rdi, rdi
    jnz .lo
    lea rdi, [s_name]
    call str_from_cstr
    mov rdi, rax
.lo:
    call str_tolower
    mov r12, rax
    lea r13, [s_empty]
    cmp qword [r12 + STR_LEN], 0
    je .ord_col
    mov rax, [r12 + STR_PTR]
    cmp byte [rax], '_'
    jne .ord_col
    lea r13, [s_DESC]
    mov rdi, r12
    mov rsi, 1
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
.ord_col:
    lea rdi, [s_name]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    lea r14, [s_col_cat_id]
    test rax, rax
    jz .build_q
    lea r14, [s_col_cat_name]

.build_q:
    lea rdi, [rsp]
    mov rsi, 384
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_gll_sel]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKS]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gll_join]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_gll_on]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r14
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r13
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jz .done
    mov r15, [rax + ARR_HEAD]

    lea rdi, [s_li_open]
    call str_from_cstr
    mov [rsp + 32], rax
    lea rdi, [s_li_close]
    call str_from_cstr
    mov [rsp + 40], rax
    lea rdi, [s_nl]
    call str_from_cstr
    mov [rsp + 48], rax

.cloop:
    test r15, r15
    jz .done
    mov rax, [r15 + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]   ; cat PhpArray*

    ; orderby = (bool_from_yn(sort_desc) ? '_' : '') . sort_order
    mov rdi, r12
    lea rsi, [s_sort_order]
    call _lk_get_str
    mov r13, rax
    mov rdi, r12
    lea rsi, [s_sort_desc]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    test rax, rax
    jz .emit_hdr
    sub rsp, 16
    mov byte [rsp], '_'
    mov rdi, rsp
    mov rsi, 1
    call str_new
    add rsp, 16
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov r13, rax

.emit_hdr:
    ; echo '	<li id="linkcat-' . $cat['link_category'] . '"><h2>' . $cat['cat_name'] . "</h2>\n\t<ul>\n";
    lea rdi, [rsp]
    call buf_clear
    lea rdi, [rsp]
    lea rsi, [s_lcat_li1]
    call buf_append_cstr
    mov rdi, r12
    lea rsi, [s_link_category]
    call _lk_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_lcat_li2]
    call buf_append_cstr
    mov rdi, r12
    lea rsi, [s_cat_name]
    call _lk_get_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_lcat_li3]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call http_echo

    ; Call get_links
    sub rsp, 48
    mov rdi, r12
    lea rsi, [s_show_description]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov [rsp + 0], rax

    mov rdi, r12
    lea rsi, [s_show_rating]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov [rsp + 8], rax

    mov rdi, r12
    lea rsi, [s_list_limit]
    call _lk_get_int
    mov [rsp + 16], rax

    mov rdi, r12
    lea rsi, [s_show_updated]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov [rsp + 24], rax
    mov qword [rsp + 32], 1     ; echo = 1

    mov rdi, r12
    lea rsi, [s_show_images]
    call _lk_get_str
    mov rdi, rax
    call _bool_from_yn
    mov r14, rax

    mov rdi, r12
    lea rsi, [s_link_category]
    call _lk_get_int
    mov rdi, rax
    mov rsi, [rsp + 48 + 32]
    mov rdx, [rsp + 48 + 40]
    mov rcx, [rsp + 48 + 48]
    mov r8, r14
    mov r9, r13
    call get_links
    add rsp, 48

    lea rdi, [s_lcat_end]
    call http_echo_cstr

    mov r15, [r15 + ENTRY_NEXT]
    jmp .cloop

.done:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
