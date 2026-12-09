; ============================================================================
; src/wp-includes/template-functions-post.asm
; WPASM 1.5.2 Template Functions — Post & Pages
; Source: reference/wp-patched/wp-includes/template-functions-post.php
;         reference/wp-patched/wp-includes/feed-functions.php:12,19,52
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_TF_POST
%include "wp_api.inc"

section .rodata
s_siteurl:              db "siteurl", 0
s_date_format:          db "date_format", 0
s_permalink_structure:  db "permalink_structure", 0

; Password form exact bytes (template-functions-post.php:4-8)
s_pw_form_1:            db '<form action="', 0
s_pw_form_2:            db '/wp-pass.php" method="post">', 10, "    <p>", 0
s_pw_msg:               db "This post is password protected. To view it please enter your password below:", 0
s_pw_form_3:            db "</p>", 10, "    <p><label>", 0
s_pw_label:             db "Password:", 0
s_pw_form_4:            db ' <input name="post_password" type="password" size="20" /></label> <input type="submit" name="Submit" value="Submit" /></p>', 10, "    </form>", 10, "    ", 0
s_wp_postpass_pfx:      db "wp-postpass_", 0

; Post fields
s_ID:                   db "ID", 0
s_post_title:           db "post_title", 0
s_post_password:        db "post_password", 0
s_post_content:         db "post_content", 0
s_post_excerpt:         db "post_excerpt", 0
s_post_name:            db "post_name", 0
s_post_parent:          db "post_parent", 0
s_post_date:            db "post_date", 0
s_post_modified:        db "post_modified", 0
s_guid:                 db "guid", 0

; Filters
s_the_title_flt:        db "the_title", 0
s_the_title_rss_flt:    db "the_title_rss", 0
s_get_the_guid_flt:     db "get_the_guid", 0
s_the_content_flt:      db "the_content", 0
s_the_excerpt_flt:      db "the_excerpt", 0
s_get_the_excerpt_flt:  db "get_the_excerpt", 0
s_the_excerpt_rss_flt:  db "the_excerpt_rss", 0
s_wp_list_pages_flt:    db "wp_list_pages", 0

; Strings
s_protected_fmt:        db "Protected: %s", 0
s_def_more:             db "(more...)", 0
s_more_tag:             db "<!--more-->", 0
s_re_noteaser:          db "/<!--noteaser-->/", 0
s_re_preview_u:         db "/%u([0-9A-F]{4,4})/", 0
s_cdata_end:            db "]]>", 0
s_cdata_esc:            db "]]&gt;", 0
s_a_id_more:            db '<a id="more-', 0
s_a_id_more_end:        db '"></a>', 0
s_sp_a_href:            db ' <a href="', 0
s_hash_more:            db "#more-", 0
s_dq_gt:                db '">', 0
s_a_close:              db "</a>", 0
s_no_excerpt_msg:       db "There is no excerpt because this is a protected post.", 0
s_space:                db " ", 0
s_dots:                 db "...", 0
s_amp_hash:             db "&#", 0
s_semi:                 db ";", 0

; link_pages
s_arg_before:           db "before", 0
s_arg_after:            db "after", 0
s_arg_next_or_num:      db "next_or_number", 0
s_arg_nextpagelink:     db "nextpagelink", 0
s_arg_prevpagelink:     db "previouspagelink", 0
s_arg_pagelink:         db "pagelink", 0
s_arg_more_file:        db "more_file", 0
s_p_open:               db "<p>", 0
s_Pages_colon:          db "Pages:", 0
s_p_close:              db "</p>", 0
s_br:                   db "<br />", 0
s_number:               db "number", 0
s_Next_page_cap:        db "Next page", 0
s_Prev_page_cap:        db "Previous page", 0
s_next_page_lo:         db "next page", 0
s_prev_page_lo:         db "previous page", 0
s_pct:                  db "%", 0
s_a_href_open:          db '<a href="', 0
s_amp_page_eq:          db "&amp;page=", 0
s_slash_dq_gt:          db '/">', 0

; the_meta
s_ul_post_meta:         db "<ul class='post-meta'>", 10, 0
s_li_meta_1:            db "<li><span class='post-meta-key'>", 0
s_li_meta_2:            db ":</span> ", 0
s_li_close_nl:          db "</li>", 10, 0
s_ul_close_nl:          db "</ul>", 10, 0
s_comma_sp:             db ", ", 0

; get_pages / wp_list_pages
s_arg_child_of:         db "child_of", 0
s_arg_sort_column:      db "sort_column", 0
s_arg_sort_order:       db "sort_order", 0
s_arg_exclude:          db "exclude", 0
s_arg_depth:            db "depth", 0
s_arg_show_date:        db "show_date", 0
s_arg_title_li:         db "title_li", 0
s_arg_echo:             db "echo", 0
s_arg_date_format:      db "date_format", 0
s_ASC:                  db "ASC", 0
s_Pages:                db "Pages", 0
s_modified:             db "modified", 0
s_re_ws_comma:          db "/[\s,]+/", 0
s_and_id_ne:            db " AND ID <> ", 0
s_sql_pages_1:          db "SELECT * FROM ", 0
s_sql_pages_2:          db " WHERE post_status = 'static' ", 0
s_sql_pages_3:          db " ORDER BY ", 0
s_li_pagenav_1:         db '<li class="pagenav">', 0
s_ul_open:              db "<ul>", 0
s_ul_li_close:          db "</ul></li>", 0
s_k_title:              db "title", 0
s_k_name:               db "name", 0
s_k_ts:                 db "ts", 0
s_k_children:           db "children", 0
s_page_item:            db "page_item", 0
s_cur_page_item:        db " current_page_item", 0
s_li_class_1:           db '<li class="', 0
s_li_class_2:           db '"><a href="', 0
s_title_attr:           db '" title="', 0
s_ul_open_nl:           db "<ul>", 10, 0
s_tab_str:              db 9, 0
s_ck_pages:             db "__page_cache", 0

section .text

; ----------------------------------------------------------------------------
; Local helpers
; ----------------------------------------------------------------------------
_tfp_opt:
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

_tfp_obj_str:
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

_tfp_obj_int:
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

_tfp_is_empty:
    test rdi, rdi
    jz .yes
    cmp qword [rdi + STR_LEN], 0
    je .yes
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

_tfp_str_eq_cstr:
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

_tfp_trans:
    push rbx
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    pop rbx
    ret

_tfp_filter1:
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

; _tfp_get_postpass_cookie(int64_t strip_slashes) -> Str* (empty if absent)
_tfp_get_postpass_cookie:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    lea rdi, [s_wp_postpass_pfx]
    call str_from_cstr
    mov rbx, rax
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .no_hash
    mov rdi, rbx
    call str_concat
    mov rbx, rax
.no_hash:
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .empty
    mov rsi, rbx
    call arr_get_str
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test r12, r12
    jz .done
    mov rdi, rax
    call str_stripslashes
    jmp .done
.empty:
    call str_empty
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; Regex callback for preview %uXXXX -> &#DEC;
; Str* _tfp_preview_u_cb(PhpArray *matches, void *ctx)
_tfp_preview_u_cb:
    push rbx
    sub rsp, BUF_SIZE + 8
    mov rdi, rdi
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov esi, 16
    mov edx, 10
    call str_base_convert
    mov rbx, rax
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    lea rsi, [s_amp_hash]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_semi]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop rbx
    ret
.empty:
    call str_empty
    add rsp, BUF_SIZE + 8
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:3
; Str* get_the_password_form(void)
; ============================================================================
global get_the_password_form
get_the_password_form:
    push rbx
    sub rsp, BUF_SIZE + 8

    mov rdi, rsp
    mov rsi, 320
    call buf_init
    mov rdi, rsp
    lea rsi, [s_pw_form_1]
    call buf_append_cstr
    lea rdi, [s_siteurl]
    call _tfp_opt
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pw_form_2]
    call buf_append_cstr
    lea rdi, [s_pw_msg]
    call _tfp_trans
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pw_form_3]
    call buf_append_cstr
    lea rdi, [s_pw_label]
    call _tfp_trans
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pw_form_4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

    add rsp, BUF_SIZE + 8
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:62 (helper exported in wp_api.inc)
; int64_t post_password_required(void)
; ============================================================================
global post_password_required
post_password_required:
    push rbx
    mov rdi, [g_post]
    lea rsi, [s_post_password]
    call _tfp_obj_str
    mov rbx, rax
    mov rdi, rbx
    call _tfp_is_empty
    test rax, rax
    jnz .not_req

    mov edi, 1                  ; stripslashes cookie
    call _tfp_get_postpass_cookie
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .not_req
    mov eax, 1
    pop rbx
    ret
.not_req:
    xor eax, eax
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:12
; void the_ID(void) / int64_t get_the_ID(void)
; ============================================================================
global get_the_ID
get_the_ID:
    mov rax, [g_id]
    test rax, rax
    jnz .ret
    mov rdi, [g_post]
    lea rsi, [s_ID]
    jmp _tfp_obj_int
.ret:
    ret

global the_ID
the_ID:
    push rbx
    call get_the_ID
    test rax, rax
    jz .done
    mov rdi, rax
    call str_from_i64
    mov rdi, rax
    call http_echo
.done:
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:28
; Str* get_the_title(int64_t id_or_0)
; ============================================================================
global get_the_title
get_the_title:
    push rbx
    push r12
    sub rsp, 24

    call get_post
    test rax, rax
    jz .empty
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_post_title]
    call _tfp_obj_str
    mov rbx, rax

    mov rdi, r12
    lea rsi, [s_post_password]
    call _tfp_obj_str
    mov rdi, rax
    call _tfp_is_empty
    test rax, rax
    jnz .ret_title

    ; sprintf(__('Protected: %s'), $title)
    lea rdi, [s_protected_fmt]
    call _tfp_trans
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov [rsp], rax
    mov rdi, r12
    mov rsi, rsp
    mov edx, 1
    call rt_sprintf
    jmp .done

.ret_title:
    mov rax, rbx
    jmp .done
.empty:
    call str_empty
.done:
    add rsp, 24
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:17
; Str*/void the_title(Str *before, Str *after, int64_t echo)
; ============================================================================
global the_title
the_title:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24

    mov r12, rdi                ; before
    mov r13, rsi                ; after
    mov r14, rdx                ; echo
    test r12, r12
    jnz .b_ok
    call str_empty
    mov r12, rax
.b_ok:
    test r13, r13
    jnz .a_ok
    call str_empty
    mov r13, rax
.a_ok:
    xor edi, edi
    call get_the_title
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .ret_empty

    mov rdi, r12
    mov rsi, rbx
    call str_concat
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov rbx, rax

    mov rdi, r12
    call zval_str
    mov [rsp + 0], rax
    mov rdi, r13
    call zval_str
    mov [rsp + 8], rax
    lea rdi, [s_the_title_flt]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    mov rdx, rsp
    mov ecx, 2
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rbx, rax

    test r14, r14
    jz .ret_str
    mov rdi, rbx
    call http_echo
    xor eax, eax
    jmp .done
.ret_str:
    mov rax, rbx
    jmp .done
.ret_empty:
    xor eax, eax
.done:
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:12
; Str* get_the_title_rss(void) / void the_title_rss(void)
; ============================================================================
global get_the_title_rss
get_the_title_rss:
    push rbx
    xor edi, edi
    call get_the_title
    lea rdi, [s_the_title_flt]
    mov rsi, rax
    call _tfp_filter1
    lea rdi, [s_the_title_rss_flt]
    mov rsi, rax
    call _tfp_filter1
    pop rbx
    ret

global the_title_rss
the_title_rss:
    push rbx
    call get_the_title_rss
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:38
; Str* get_the_guid(int64_t id_or_0) / void the_guid(int64_t id_or_0)
; ============================================================================
global get_the_guid
get_the_guid:
    push rbx
    call get_post
    mov rdi, rax
    lea rsi, [s_guid]
    call _tfp_obj_str
    lea rdi, [s_get_the_guid_flt]
    mov rsi, rax
    call _tfp_filter1
    pop rbx
    ret

global the_guid
the_guid:
    push rbx
    call get_the_guid
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:56
; Str* get_the_content(Str *more_link_text, int64_t stripteaser, Str *more_file)
; ============================================================================
global get_the_content
get_the_content:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    mov r12, rdi                ; more_link_text
    mov r13, rsi                ; stripteaser
    mov r14, rdx                ; more_file
    test r12, r12
    jnz .m_ok
    lea rdi, [s_def_more]
    call str_from_cstr
    mov r12, rax
.m_ok:

    ; Password check (exact PHP: stripslashes cookie)
    call post_password_required
    test rax, rax
    jz .pw_ok
    call get_the_password_form
    jmp .done

.pw_ok:
    ; $content = $pages[$page - 1]
    mov rdi, [g_pages]
    test rdi, rdi
    jz .fallback_post_content
    mov rax, [g_page]
    cmp rax, 1
    jl .empty_page_content
    dec rax
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .empty_page_content
    mov rdi, rax
    call zval_to_str
    mov r15, rax
    jmp .have_content
.empty_page_content:
    call str_empty
    mov r15, rax
    jmp .have_content
.fallback_post_content:
    mov rdi, [g_post]
    lea rsi, [s_post_content]
    call _tfp_obj_str
    mov r15, rax

.have_content:
    ; $parts = explode('<!--more-->', $content, 2)
    lea rdi, [s_more_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    mov edx, 2
    call str_explode
    mov r15, rax                ; parts PhpArray*

    ; Check <!--noteaser-->
    cmp qword [g_multipage], 0
    je .chk_nt
    cmp qword [g_page], 1
    jne .nt_done
.chk_nt:
    mov rdi, [g_post]
    lea rsi, [s_post_content]
    call _tfp_obj_str
    mov rbx, rax
    lea rdi, [s_re_noteaser]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .nt_done
    mov r13, 1                  ; stripteaser = 1
.nt_done:

    ; $teaser = $parts[0]
    mov rdi, r15
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .t_empty
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    jmp .t_ok
.t_empty:
    call str_empty
    mov rbx, rax
.t_ok:
    cmp qword [g_more], 0
    je .build_out
    test r13, r13
    jz .build_out
    call str_empty
    mov rbx, rax

.build_out:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str

    ; if (count($parts) > 1)
    mov rdi, r15
    call arr_count
    cmp rax, 1
    jle .chk_preview

    cmp qword [g_more], 0
    je .more_link

    ; '<a id="more-' . $id . '"></a>' . $parts[1]
    mov rdi, rsp
    lea rsi, [s_a_id_more]
    call buf_append_cstr
    call get_the_ID
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_a_id_more_end]
    call buf_append_cstr
    mov rdi, r15
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .chk_preview
    mov rdi, rax
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    jmp .chk_preview

.more_link:
    ; ' <a href="' . get_permalink() . '#more-' . $id . '">' . $more_link_text . '</a>'
    mov rdi, rsp
    lea rsi, [s_sp_a_href]
    call buf_append_cstr
    xor edi, edi
    call get_permalink
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_hash_more]
    call buf_append_cstr
    call get_the_ID
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_dq_gt]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr

.chk_preview:
    mov rdi, rsp
    call buf_to_str
    mov rbx, rax
    cmp qword [g_preview], 0
    je .ret_out
    lea rdi, [s_re_preview_u]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .ret_out
    mov rdi, rax
    lea rsi, [_tfp_preview_u_cb]
    xor edx, edx
    mov rcx, rbx
    xor r8d, r8d
    call regex_replace_cb
    mov rbx, rax
.ret_out:
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:49
; void the_content(Str *more_link_text, int64_t stripteaser, Str *more_file)
; ============================================================================
global the_content
the_content:
    push rbx
    push r12
    sub rsp, 8
    call get_the_content
    lea rdi, [s_the_content_flt]
    mov rsi, rax
    call _tfp_filter1
    mov r12, rax
    lea rdi, [s_cdata_end]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_cdata_esc]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call str_replace
    mov rdi, rax
    call http_echo
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: feed-functions.php:19
; void the_content_rss(Str *more_link_text, int64_t stripteaser, Str *more_file, int64_t cut, int64_t encode_html)
; ============================================================================
global the_content_rss
the_content_rss:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    mov r12, rcx                ; cut
    mov r13, r8                 ; encode_html
    call get_the_content
    lea rdi, [s_the_content_flt]
    mov rsi, rax
    call _tfp_filter1
    mov r14, rax                ; $content

    test r12, r12
    jz .enc_step
    test r13, r13
    jnz .enc_step
    mov r13, 2
.enc_step:
    cmp r13, 1
    je .enc_1
    cmp r13, 0
    je .enc_0
    cmp r13, 2
    je .enc_2
    jmp .cut_step
.enc_1:
    mov rdi, r14
    xor esi, esi
    call wp_specialchars
    mov r14, rax
    xor r12d, r12d
    jmp .cut_step
.enc_0:
    mov rdi, r14
    call make_url_footnote
    mov r14, rax
    jmp .cut_step
.enc_2:
    mov rdi, r14
    xor esi, esi
    call str_strip_tags
    mov r14, rax

.cut_step:
    test r12, r12
    jz .cdata_esc
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    xor edx, edx
    call str_explode
    mov r15, rax                ; $blah
    mov rdi, r15
    call arr_count
    mov rbx, rax                ; total words
    xor ecx, ecx                ; use_dotdotdot = 0
    cmp rbx, r12
    jle .cut_k_ok
    mov rbx, r12
    mov ecx, 1
.cut_k_ok:
    mov [rsp + BUF_SIZE], rcx   ; save use_dotdotdot
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    xor r12d, r12d              ; i = 0
.cut_loop:
    cmp r12, rbx
    jge .cut_done
    mov rdi, r15
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .cut_sp
    mov rdi, rax
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.cut_sp:
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    inc r12
    jmp .cut_loop
.cut_done:
    cmp qword [rsp + BUF_SIZE], 0
    je .cut_fin
    mov rdi, rsp
    lea rsi, [s_dots]
    call buf_append_cstr
.cut_fin:
    mov rdi, rsp
    call buf_to_str
    mov r14, rax

.cdata_esc:
    lea rdi, [s_cdata_end]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_cdata_esc]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r14
    call str_replace
    mov rdi, rax
    call http_echo

    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:95-111 & feed-functions.php:52
; ============================================================================
global get_the_excerpt
get_the_excerpt:
    push rbx
    push r12
    sub rsp, 8

    mov rdi, [g_post]
    lea rsi, [s_post_excerpt]
    call _tfp_obj_str
    mov r12, rax

    mov rdi, [g_post]
    lea rsi, [s_post_password]
    call _tfp_obj_str
    mov rbx, rax
    mov rdi, rbx
    call _tfp_is_empty
    test rax, rax
    jnz .apply

    ; Note: exact PHP line 104 compares raw $_COOKIE['wp-postpass_'.COOKIEHASH]
    xor edi, edi
    call _tfp_get_postpass_cookie
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .apply

    lea rdi, [s_no_excerpt_msg]
    call _tfp_trans
    jmp .done

.apply:
    lea rdi, [s_get_the_excerpt_flt]
    mov rsi, r12
    call _tfp_filter1
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

global the_excerpt
the_excerpt:
    push rbx
    mov edi, 1
    call get_the_excerpt
    lea rdi, [s_the_excerpt_flt]
    mov rsi, rax
    call _tfp_filter1
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_excerpt_rss
the_excerpt_rss:
    push rbx
    mov edi, 1
    call get_the_excerpt
    lea rdi, [s_the_excerpt_rss_flt]
    mov rsi, rax
    call _tfp_filter1
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:113
; void wp_link_pages(Str *args)
; ============================================================================
global wp_link_pages
wp_link_pages:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [0]=nextpagelink, [8]=prevpagelink, [16]=pagelink

    mov rbx, rdi
    call arr_new
    mov r12, rax
    test rbx, rbx
    jz .parsed
    mov rdi, rbx
    mov rsi, r12
    call wp_parse_str
.parsed:
    ; before default '<p>' . __('Pages:')
    mov rdi, r12
    lea rsi, [s_arg_before]
    call arr_get_cstr
    test rax, rax
    jz .def_before
    mov rdi, rax
    call zval_to_str
    mov r13, rax
    jmp .got_before
.def_before:
    lea rdi, [s_p_open]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_Pages_colon]
    call _tfp_trans
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov r13, rax
.got_before:
    ; after default '</p>'
    mov rdi, r12
    lea rsi, [s_arg_after]
    call arr_get_cstr
    test rax, rax
    jz .def_after
    mov rdi, rax
    call zval_to_str
    mov r14, rax
    jmp .got_after
.def_after:
    lea rdi, [s_p_close]
    call str_from_cstr
    mov r14, rax
.got_after:
    ; next_or_number default 'number'
    mov rdi, r12
    lea rsi, [s_arg_next_or_num]
    call arr_get_cstr
    test rax, rax
    jz .def_non
    mov rdi, rax
    call zval_to_str
    mov r15, rax
    jmp .got_non
.def_non:
    lea rdi, [s_number]
    call str_from_cstr
    mov r15, rax
.got_non:
    ; nextpagelink default 'Next page'
    mov rdi, r12
    lea rsi, [s_arg_nextpagelink]
    call arr_get_cstr
    test rax, rax
    jz .def_npl
    mov rdi, rax
    call zval_to_str
    mov [rsp + 0], rax
    jmp .got_npl
.def_npl:
    lea rdi, [s_Next_page_cap]
    call str_from_cstr
    mov [rsp + 0], rax
.got_npl:
    ; previouspagelink default 'Previous page'
    mov rdi, r12
    lea rsi, [s_arg_prevpagelink]
    call arr_get_cstr
    test rax, rax
    jz .def_ppl
    mov rdi, rax
    call zval_to_str
    mov [rsp + 8], rax
    jmp .got_ppl
.def_ppl:
    lea rdi, [s_Prev_page_cap]
    call str_from_cstr
    mov [rsp + 8], rax
.got_ppl:
    ; pagelink default '%'
    mov rdi, r12
    lea rsi, [s_arg_pagelink]
    call arr_get_cstr
    test rax, rax
    jz .def_pl
    mov rdi, rax
    call zval_to_str
    mov [rsp + 16], rax
    jmp .got_pl
.def_pl:
    lea rdi, [s_pct]
    call str_from_cstr
    mov [rsp + 16], rax
.got_pl:
    mov rdi, r13
    mov rsi, r14
    mov rdx, r15
    mov rcx, [rsp + 0]
    mov r8, [rsp + 8]
    mov r9, [rsp + 16]
    call link_pages

    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:125
; void link_pages(Str *before, Str *after, Str *next_or_num, Str *nextpagelink, Str *prevpagelink, Str *pagelink)
; ============================================================================
global link_pages
link_pages:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    ; [rsp + 0]  = before
    ; [rsp + 8]  = after
    ; [rsp + 16] = next_or_num
    ; [rsp + 24] = nextpagelink
    ; [rsp + 32] = prevpagelink
    ; [rsp + 40] = pagelink

    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov [rsp + 16], rdx
    mov [rsp + 24], rcx
    mov [rsp + 32], r8
    mov [rsp + 40], r9

    cmp qword [g_multipage], 0
    je .done

    ; Defaults
    cmp qword [rsp + 0], 0
    jne .d1
    lea rdi, [s_br]
    call str_from_cstr
    mov [rsp + 0], rax
.d1:
    cmp qword [rsp + 8], 0
    jne .d2
    lea rdi, [s_br]
    call str_from_cstr
    mov [rsp + 8], rax
.d2:
    cmp qword [rsp + 16], 0
    jne .d3
    lea rdi, [s_number]
    call str_from_cstr
    mov [rsp + 16], rax
.d3:
    cmp qword [rsp + 24], 0
    jne .d4
    lea rdi, [s_next_page_lo]
    call str_from_cstr
    mov [rsp + 24], rax
.d4:
    cmp qword [rsp + 32], 0
    jne .d5
    lea rdi, [s_prev_page_lo]
    call str_from_cstr
    mov [rsp + 32], rax
.d5:
    cmp qword [rsp + 40], 0
    jne .d6
    lea rdi, [s_pct]
    call str_from_cstr
    mov [rsp + 40], rax
.d6:
    ; Check permalink_structure empty?
    lea rdi, [s_permalink_structure]
    call _tfp_opt
    mov rdi, rax
    call _tfp_is_empty
    mov r14, rax                ; r14 = 1 if ugly links, 0 if fancy

    mov rdi, [rsp + 16]
    lea rsi, [s_number]
    call _tfp_str_eq_cstr
    test rax, rax
    jz .mode_next

    ; ---- number mode ----
    mov rdi, [rsp + 0]
    call http_echo

    mov r12, 1                  ; i = 1..numpages
.num_loop:
    cmp r12, [g_numpages]
    jg .num_end

    ; $j = str_replace('%', "$i", $pagelink)
    lea rdi, [s_pct]
    call str_from_cstr
    mov rbx, rax
    mov rdi, r12
    call str_from_i64
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp + 40]
    call str_replace
    mov r13, rax                ; $j

    lea rdi, [s_space]
    call http_echo_cstr

    ; should_link = (i != page) || ((!more) && (page == 1))
    xor r15d, r15d
    cmp r12, [g_page]
    jne .do_link
    cmp qword [g_more], 0
    jne .no_link
    cmp qword [g_page], 1
    jne .no_link
.do_link:
    mov r15d, 1
    lea rdi, [s_a_href_open]
    call http_echo_cstr
    xor edi, edi
    call get_permalink
    mov rbx, rax
    test r14, r14
    jz .num_fancy
    mov rdi, rbx
    call http_echo
    lea rdi, [s_amp_page_eq]
    call http_echo_cstr
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_dq_gt]
    call http_echo_cstr
    jmp .no_link
.num_fancy:
    mov rdi, rbx
    call trailingslashit
    mov rdi, rax
    call http_echo
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_slash_dq_gt]
    call http_echo_cstr

.no_link:
    mov rdi, r13
    call http_echo
    test r15, r15
    jz .num_next
    lea rdi, [s_a_close]
    call http_echo_cstr
.num_next:
    inc r12
    jmp .num_loop

.num_end:
    mov rdi, [rsp + 8]
    call http_echo
    jmp .done

    ; ---- next mode ----
.mode_next:
    cmp qword [g_more], 0
    je .done
    mov rdi, [rsp + 0]
    call http_echo

    mov r12, [g_page]
    dec r12
    test r12, r12
    jle .chk_next_pg
    lea rdi, [s_a_href_open]
    call http_echo_cstr
    xor edi, edi
    call get_permalink
    mov rdi, rax
    call http_echo
    test r14, r14
    jz .prev_fancy
    lea rdi, [s_amp_page_eq]
    call http_echo_cstr
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_dq_gt]
    call http_echo_cstr
    jmp .prev_lbl
.prev_fancy:
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_slash_dq_gt]
    call http_echo_cstr
.prev_lbl:
    mov rdi, [rsp + 32]
    call http_echo
    lea rdi, [s_a_close]
    call http_echo_cstr

.chk_next_pg:
    mov r12, [g_page]
    inc r12
    cmp r12, [g_numpages]
    jg .next_end
    lea rdi, [s_a_href_open]
    call http_echo_cstr
    xor edi, edi
    call get_permalink
    mov rdi, rax
    call http_echo
    test r14, r14
    jz .next_fancy
    lea rdi, [s_amp_page_eq]
    call http_echo_cstr
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_dq_gt]
    call http_echo_cstr
    jmp .next_lbl
.next_fancy:
    mov rdi, r12
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [s_slash_dq_gt]
    call http_echo_cstr
.next_lbl:
    mov rdi, [rsp + 24]
    call http_echo
    lea rdi, [s_a_close]
    call http_echo_cstr

.next_end:
    mov rdi, [rsp + 8]
    call http_echo

.done:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:233
; void the_meta(void)
; ============================================================================
global the_meta
the_meta:
    push rbx
    push r12
    push r13
    push r14
    push r15

    xor edi, edi
    call get_post_custom
    test rax, rax
    jz .done
    mov r12, rax                ; map: key -> PhpArray* of values
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .done

    lea rdi, [s_ul_post_meta]
    call http_echo_cstr

    mov r13, [r12 + ARR_HEAD]
.key_loop:
    test r13, r13
    jz .ul_end
    mov r14, [r13 + ENTRY_KEY_STR]
    test r14, r14
    jz .key_next
    mov rax, [r13 + ENTRY_VAL]
    test rax, rax
    jz .key_next
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .key_next
    mov r15, [rax + ZVAL_VAL]   ; array of values

    lea rdi, [s_li_meta_1]
    call http_echo_cstr
    mov rdi, r14
    call http_echo
    lea rdi, [s_li_meta_2]
    call http_echo_cstr

    ; Trim and join values with ', '
    mov rbx, [r15 + ARR_HEAD]
    xor r14d, r14d              ; first flag
.val_loop:
    test rbx, rbx
    jz .val_end
    test r14, r14
    jz .no_comma
    lea rdi, [s_comma_sp]
    call http_echo_cstr
.no_comma:
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call http_echo
    inc r14
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .val_loop
.val_end:
    lea rdi, [s_li_close_nl]
    call http_echo_cstr

.key_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .key_loop

.ul_end:
    lea rdi, [s_ul_close_nl]
    call http_echo_cstr
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:253
; PhpArray* get_page_children(int64_t page_id, PhpArray *pages)
; ============================================================================
global get_page_children
get_page_children:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; page_id
    mov r13, rsi                ; pages
    call arr_new
    mov r14, rax                ; page_list
    test r13, r13
    jz .done

    mov r15, [r13 + ARR_HEAD]
.loop:
    test r15, r15
    jz .done
    mov rbx, [r15 + ENTRY_VAL]
    mov rdi, [rbx + ZVAL_VAL]   ; page PhpArray*
    lea rsi, [s_post_parent]
    call _tfp_obj_int
    cmp rax, r12
    jne .next

    mov rdi, r14
    mov rsi, rbx
    call arr_push

    mov rdi, [rbx + ZVAL_VAL]
    lea rsi, [s_ID]
    call _tfp_obj_int
    mov rdi, rax
    mov rsi, r13
    call get_page_children
    mov rbx, rax                ; child list PhpArray*
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .next
    mov rdi, r14
    mov rsi, rbx
    call arr_merge
    mov r14, rax
.next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, r14
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:272
; PhpArray* get_pages(Str *args)
; ============================================================================
global get_pages
get_pages:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32
    ; [rsp + 32] = child_of (int)
    ; [rsp + 40] = sort_column Str*
    ; [rsp + 48] = sort_order Str*
    ; [rsp + 56] = exclusions Str*

    mov rbx, rdi
    call arr_new
    mov r12, rax
    test rbx, rbx
    jz .parsed
    mov rdi, rbx
    mov rsi, r12
    call wp_parse_str
.parsed:
    ; child_of (default 0)
    mov rdi, r12
    lea rsi, [s_arg_child_of]
    call _tfp_obj_int
    mov [rsp + 32], rax

    ; sort_column (default 'post_title')
    mov rdi, r12
    lea rsi, [s_arg_sort_column]
    call arr_get_cstr
    test rax, rax
    jz .def_sc
    mov rdi, rax
    call zval_to_str
    mov [rsp + 40], rax
    jmp .got_sc
.def_sc:
    lea rdi, [s_post_title]
    call str_from_cstr
    mov [rsp + 40], rax
.got_sc:
    ; sort_order (default 'ASC')
    mov rdi, r12
    lea rsi, [s_arg_sort_order]
    call arr_get_cstr
    test rax, rax
    jz .def_so
    mov rdi, rax
    call zval_to_str
    mov [rsp + 48], rax
    jmp .got_so
.def_so:
    lea rdi, [s_ASC]
    call str_from_cstr
    mov [rsp + 48], rax
.got_so:
    ; exclusions
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, r12
    lea rsi, [s_arg_exclude]
    call _tfp_obj_str
    mov r13, rax
    mov rdi, r13
    call _tfp_is_empty
    test rax, rax
    jnz .excl_done

    lea rdi, [s_re_ws_comma]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .excl_done
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    xor ecx, ecx
    call regex_split
    test rax, rax
    jz .excl_done
    mov r14, [rax + ARR_HEAD]
.ex_loop:
    test r14, r14
    jz .excl_done
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_int
    mov rbx, rax
    mov rdi, rsp
    lea rsi, [s_and_id_ne]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov r14, [r14 + ENTRY_NEXT]
    jmp .ex_loop
.excl_done:
    mov rdi, rsp
    call buf_to_str
    mov [rsp + 56], rax

    ; Build SQL
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_pages_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_pages_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_pages_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .ret_empty_arr
    mov r15, rax

    ; Populate g_cache_userlogins["__page_cache"] (matching PHP update_page_cache($pages))
    cmp qword [g_cache_userlogins], 0
    jne .pc_have_root
    call arr_new
    mov [g_cache_userlogins], rax
.pc_have_root:
    mov rdi, [g_cache_userlogins]
    lea rsi, [s_ck_pages]
    call arr_get_cstr
    test rax, rax
    jnz .pc_have_sub
    call arr_new
    mov r12, rax
    mov rdi, r12
    call zval_array
    mov rdi, [g_cache_userlogins]
    lea rsi, [s_ck_pages]
    mov rdx, rax
    call arr_set_cstr
    jmp .pc_loop_init
.pc_have_sub:
    mov r12, [rax + ZVAL_VAL]
.pc_loop_init:
    mov r13, [r15 + ARR_HEAD]
.pc_loop:
    test r13, r13
    jz .pc_done
    mov r14, [r13 + ENTRY_VAL]
    mov rdi, [r14 + ZVAL_VAL]
    lea rsi, [s_ID]
    call _tfp_obj_int
    test rax, rax
    jz .pc_next
    mov rdi, r12
    mov rsi, rax
    mov rdx, r14
    call arr_set_int
.pc_next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .pc_loop
.pc_done:

    mov rdi, [rsp + 32]
    test rdi, rdi
    jz .ret_pages
    mov rsi, r15
    call get_page_children
    jmp .done

.ret_pages:
    mov rax, r15
    jmp .done
.ret_empty_arr:
    call arr_new
.done:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:367
; Str* _page_level_out(int64_t parent, PhpArray *page_tree, PhpArray *args, int64_t depth, int64_t echo)
; ============================================================================
global _page_level_out
_page_level_out:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 80
    ; [rsp + 0..31] = StrBuf output
    ; [rsp + 32] = parent
    ; [rsp + 40] = page_tree
    ; [rsp + 48] = args
    ; [rsp + 56] = depth
    ; [rsp + 64] = echo
    ; [rsp + 72] = queried_obj_id
    ; [rsp + 80] = indent Str*
    ; [rsp + 88] = args['depth'] int
    ; [rsp + 96] = cur_page PhpArray*
    ; [rsp + 104] = page_id int

    mov [rsp + 32], rdi
    mov [rsp + 40], rsi
    mov [rsp + 48], rdx
    mov [rsp + 56], rcx
    mov [rsp + 64], r8

    mov rdi, rsp
    mov rsi, 256
    call buf_init

    ; queried_obj->ID
    lea rdi, [g_wp_query]
    call wp_query_get_queried_object
    mov rdi, rax
    lea rsi, [s_ID]
    call _tfp_obj_int
    mov [rsp + 72], rax

    ; indent = str_repeat("\t", depth)
    cmp qword [rsp + 56], 0
    je .indent_empty
    lea rdi, [s_tab_str]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 56]
    call str_repeat
    mov [rsp + 80], rax
    jmp .indent_ok
.indent_empty:
    call str_empty
    mov [rsp + 80], rax
.indent_ok:

    mov rdi, [rsp + 48]
    lea rsi, [s_arg_depth]
    call _tfp_obj_int
    mov [rsp + 88], rax

    ; Get page_tree[parent]['children']
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 32]
    call arr_get_int
    test rax, rax
    jz .finish
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_k_children]
    call arr_get_cstr
    test rax, rax
    jz .finish
    mov rax, [rax + ZVAL_VAL]
    test rax, rax
    jz .finish
    mov r12, [rax + ARR_HEAD]

.loop:
    test r12, r12
    jz .finish
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_int
    mov r13, rax                ; page_id
    mov [rsp + 104], r13

    mov rdi, [rsp + 40]
    mov rsi, r13
    call arr_get_int
    test rax, rax
    jz .next
    mov r14, [rax + ZVAL_VAL]   ; cur_page
    mov [rsp + 96], r14

    mov rdi, r14
    lea rsi, [s_k_title]
    call _tfp_obj_str
    mov r15, rax                ; title

    ; $output .= $indent . '<li class="' . $css_class . '"><a href="' . get_page_link($page_id) . '" title="' . wp_specialchars($title) . '">' . $title . '</a>'
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_li_class_1]
    call buf_append_cstr
    mov rdi, rsp
    lea rsi, [s_page_item]
    call buf_append_cstr
    cmp r13, [rsp + 72]
    jne .cls_ok
    mov rdi, rsp
    lea rsi, [s_cur_page_item]
    call buf_append_cstr
.cls_ok:
    mov rdi, rsp
    lea rsi, [s_li_class_2]
    call buf_append_cstr
    mov rdi, r13
    call get_page_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, r15
    xor esi, esi
    call wp_specialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_dq_gt]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr

    ; Optional date
    mov rdi, r14
    lea rsi, [s_k_ts]
    call arr_get_cstr
    test rax, rax
    jz .emit_nl_quirk
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, [rsp + 48]
    lea rsi, [s_arg_date_format]
    call arr_get_cstr
    test rax, rax
    jz .def_df
    mov rdi, rax
    call zval_to_str
    jmp .fmt_dt
.def_df:
    lea rdi, [s_date_format]
    call _tfp_opt
.fmt_dt:
    mov rdi, rax
    mov rsi, rbx
    mov edx, 1
    call mysql2date
    mov rbx, rax
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str

.emit_nl_quirk:
    ; Exact WP 1.5.2 template-functions-post.php:395 quirk: echo "\n";
    sub rsp, 16
    mov byte [rsp], 10
    mov rdi, rsp
    mov esi, 1
    call http_write
    add rsp, 16

    ; Children recursion
    mov rdi, r14
    lea rsi, [s_k_children]
    call arr_get_cstr
    test rax, rax
    jz .close_li
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .close_li

    ; if (!$args['depth'] || $depth < ($args['depth'] - 1))
    mov rax, [rsp + 88]
    test rax, rax
    jz .do_children
    dec rax
    cmp [rsp + 56], rax
    jge .close_li

.do_children:
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_ul_open_nl]
    call buf_append_cstr

    mov rdi, r13
    mov rsi, [rsp + 40]
    mov rdx, [rsp + 48]
    mov rcx, [rsp + 56]
    inc rcx
    xor r8d, r8d                ; echo = false
    call _page_level_out
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_ul_close_nl]
    call buf_append_cstr

.close_li:
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_li_close_nl]
    call buf_append_cstr

.next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop

.finish:
    mov rdi, rsp
    call buf_to_str
    cmp qword [rsp + 64], 0
    je .done
    mov rdi, rax
    call http_echo
    xor eax, eax
.done:
    add rsp, BUF_SIZE + 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-post.php:309
; Str*/void wp_list_pages(Str *args)
; ============================================================================
global wp_list_pages
wp_list_pages:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 48
    ; [rsp + 0..31] = StrBuf output
    ; [rsp + 32] = args_str
    ; [rsp + 40] = $r PhpArray*
    ; [rsp + 48] = title_li Str*
    ; [rsp + 56] = show_date Str*
    ; [rsp + 64] = child_of int
    ; [rsp + 72] = echo_flag int

    mov [rsp + 32], rdi
    call arr_new
    mov r12, rax
    mov [rsp + 40], r12
    mov rdi, [rsp + 32]
    test rdi, rdi
    jz .parsed
    mov rsi, r12
    call wp_parse_str
.parsed:
    ; title_li (default __('Pages'))
    mov rdi, r12
    lea rsi, [s_arg_title_li]
    call arr_get_cstr
    test rax, rax
    jz .def_tli
    mov rdi, rax
    call zval_to_str
    mov [rsp + 48], rax
    jmp .got_tli
.def_tli:
    lea rdi, [s_Pages]
    call _tfp_trans
    mov [rsp + 48], rax
.got_tli:
    ; show_date
    mov rdi, r12
    lea rsi, [s_arg_show_date]
    call _tfp_obj_str
    mov [rsp + 56], rax
    ; child_of
    mov rdi, r12
    lea rsi, [s_arg_child_of]
    call _tfp_obj_int
    mov [rsp + 64], rax
    ; echo (default 1)
    mov qword [rsp + 72], 1
    mov rdi, r12
    lea rsi, [s_arg_echo]
    call arr_get_cstr
    test rax, rax
    jz .got_echo
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 72], rax
.got_echo:
    mov rdi, rsp
    mov rsi, 256
    call buf_init

    mov rdi, [rsp + 32]
    call get_pages
    mov r13, rax                ; $pages
    test r13, r13
    jz .apply_flt
    mov rdi, r13
    call arr_count
    test rax, rax
    jz .apply_flt

    ; if ($r['title_li'])
    mov rdi, [rsp + 48]
    call _tfp_is_empty
    test rax, rax
    jnz .build_tree
    mov rdi, rsp
    lea rsi, [s_li_pagenav_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_ul_open]
    call buf_append_cstr

.build_tree:
    call arr_new
    mov r14, rax                ; $page_tree

    mov r15, [r13 + ARR_HEAD]
.tree_loop:
    test r15, r15
    jz .tree_done
    mov rbx, [r15 + ENTRY_VAL]
    mov rbx, [rbx + ZVAL_VAL]   ; $page

    mov rdi, rbx
    lea rsi, [s_ID]
    call _tfp_obj_int
    push rax                    ; save page->ID on stack (keep 16B aligned -> push twice or use r12!)
    mov r12, rax                ; r12 = page->ID
    pop rax

    ; Get or create node = page_tree[page->ID]
    mov rdi, r14
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jnz .have_node
    call arr_new
    push rax
    sub rsp, 8
    mov rdi, rax
    call zval_array
    mov rdi, r14
    mov rsi, r12
    mov rdx, rax
    call arr_set_int
    add rsp, 8
    pop rax
    jmp .set_node_fields
.have_node:
    mov rax, [rax + ZVAL_VAL]
.set_node_fields:
    push rax                    ; node PhpArray* (careful: align stack!)
    sub rsp, 8                  ; stack 16B aligned

    mov rdi, rbx
    lea rsi, [s_post_title]
    call _tfp_obj_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_title]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [s_post_name]
    call _tfp_obj_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_name]
    mov rdx, rax
    call arr_set_cstr

    ; Optional show_date
    mov rdi, [rsp + 16 + 56]
    call _tfp_is_empty
    test rax, rax
    jnz .no_ts
    mov rdi, [rsp + 16 + 56]
    lea rsi, [s_modified]
    call _tfp_str_eq_cstr
    test rax, rax
    jz .ts_created
    mov rdi, rbx
    lea rsi, [s_post_modified]
    call _tfp_obj_str
    jmp .ts_set
.ts_created:
    mov rdi, rbx
    lea rsi, [s_post_date]
    call _tfp_obj_str
.ts_set:
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_ts]
    mov rdx, rax
    call arr_set_cstr
.no_ts:
    add rsp, 16                 ; pop node

    ; Add page->ID to page_tree[post_parent]['children']
    mov rdi, rbx
    lea rsi, [s_post_parent]
    call _tfp_obj_int
    cmp rax, r12
    je .tree_next               ; post_parent != ID
    mov rbx, rax                ; parent_id

    mov rdi, r14
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jnz .have_pnode
    call arr_new
    push rax
    sub rsp, 8
    mov rdi, rax
    call zval_array
    mov rdi, r14
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int
    add rsp, 8
    pop rax
    jmp .add_child
.have_pnode:
    mov rax, [rax + ZVAL_VAL]
.add_child:
    mov rbx, rax                ; parent node
    mov rdi, rbx
    lea rsi, [s_k_children]
    call arr_get_cstr
    test rax, rax
    jnz .have_clist
    call arr_new
    push rax
    sub rsp, 8
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_k_children]
    mov rdx, rax
    call arr_set_cstr
    add rsp, 8
    pop rax
    jmp .push_cid
.have_clist:
    mov rax, [rax + ZVAL_VAL]
.push_cid:
    mov rbx, rax
    mov rdi, r12
    call zval_int
    mov rdi, rbx
    mov rsi, rax
    call arr_push

.tree_next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .tree_loop

.tree_done:
    ; _page_level_out(child_of, page_tree, $r, 0, false)
    mov rdi, [rsp + 64]
    mov rsi, r14
    mov rdx, [rsp + 40]
    xor ecx, ecx
    xor r8d, r8d
    call _page_level_out
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, [rsp + 48]
    call _tfp_is_empty
    test rax, rax
    jnz .apply_flt
    mov rdi, rsp
    lea rsi, [s_ul_li_close]
    call buf_append_cstr

.apply_flt:
    mov rdi, rsp
    call buf_to_str
    lea rdi, [s_wp_list_pages_flt]
    mov rsi, rax
    call _tfp_filter1
    mov rbx, rax

    cmp qword [rsp + 72], 0
    je .ret_str
    mov rdi, rbx
    call http_echo
    xor eax, eax
    jmp .done
.ret_str:
    mov rax, rbx
.done:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
