; ============================================================================
; src/index.asm — WPASM 1.5.2 Front Controller & Template Hierarchy Loader
; Source: reference/wp-patched/index.php
;         reference/wp-patched/wp-blog-header.php:210-265
;         reference/wp-patched/wp-includes/template-functions-general.php:5-24
;         reference/wp-patched/wp-includes/functions.php:1859
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_INDEX
%include "wp_api.inc"

section .rodata
s_template_redirect:    db "template_redirect", 0
s_classic:              db "classic", 0
s_slash_classic_slash:  db "/classic/", 0
s_slash_default_slash:  db "/default/", 0
s_f_header:             db "header.php", 0
s_f_footer:             db "footer.php", 0
s_f_sidebar:            db "sidebar.php", 0
s_f_index:              db "index.php", 0
s_f_single:             db "single.php", 0
s_f_page:               db "page.php", 0
s_f_archive:            db "archive.php", 0
s_f_archives:           db "archives.php", 0
s_f_search:             db "search.php", 0
s_f_searchform:         db "searchform.php", 0
s_f_links:              db "links.php", 0
s_f_404:                db "404.php", 0
s_f_comments:           db "comments.php", 0
s_f_comments_popup:     db "comments-popup.php", 0

section .text

; Local helper: _idx_is_classic_theme() -> 1 if active theme is "classic", else 0
_idx_is_classic_theme:
    push rbx
    call get_template
    test rax, rax
    jz .no
    mov rbx, rax
    lea rdi, [s_classic]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_ieq
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret

; Local helper: _idx_str_eq_cstr(Str *s, const char *cstr) -> 1/0
_idx_str_eq_cstr:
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

; Local helper: _idx_nonempty(Str *s) -> 1 if non-NULL and len > 0
_idx_nonempty:
    test rdi, rdi
    jz .no
    cmp qword [rdi + STR_LEN], 0
    je .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ============================================================================
; source: index.php:1-5
; void wp_index_handler(void)
; ============================================================================
global wp_index_handler
wp_index_handler:
    mov qword [g_wp_use_themes], 1
    jmp wp_blog_header

; ============================================================================
; source: template-functions-general.php:5
; void get_header(void)
; ============================================================================
global get_header
get_header:
    push rbx
    call _idx_is_classic_theme
    pop rbx
    test rax, rax
    jnz theme_classic_header
    jmp theme_default_header

; ============================================================================
; source: template-functions-general.php:19
; void get_sidebar(void)
; ============================================================================
global get_sidebar
get_sidebar:
    push rbx
    call _idx_is_classic_theme
    pop rbx
    test rax, rax
    jnz theme_classic_sidebar
    jmp theme_default_sidebar

; ============================================================================
; source: template-functions-general.php:12
; void get_footer(void)
; ============================================================================
global get_footer
get_footer:
    push rbx
    call _idx_is_classic_theme
    pop rbx
    test rax, rax
    jnz theme_classic_footer
    jmp theme_default_footer

; ============================================================================
; source: wp-includes/functions.php:1859
; void load_template(Str *template_file)
; Dispatches a template path (e.g. ".../themes/default/single.php") to the
; corresponding compiled theme render module.
; ============================================================================
global load_template
load_template:
    push rbx
    push r12
    push r13

    mov r12, rdi                ; full path Str*
    test r12, r12
    jz .fallback_index

    ; Determine theme: check if path contains "/classic/" or "/default/", else get_template()
    xor r13d, r13d              ; 0 = default, 1 = classic
    lea rdi, [s_slash_classic_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .set_classic

    lea rdi, [s_slash_default_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .theme_ready

    call _idx_is_classic_theme
    mov r13, rax
    jmp .theme_ready

.set_classic:
    mov r13d, 1

.theme_ready:
    mov rdi, r12
    xor esi, esi
    call str_basename
    mov rbx, rax                ; basename Str*

    test r13, r13
    jnz .dispatch_classic

; ---- Default (Kubrick) theme dispatch ----
    mov rdi, rbx
    lea rsi, [s_f_header]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_header

    mov rdi, rbx
    lea rsi, [s_f_footer]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_footer

    mov rdi, rbx
    lea rsi, [s_f_sidebar]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_sidebar

    mov rdi, rbx
    lea rsi, [s_f_index]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_index

    mov rdi, rbx
    lea rsi, [s_f_single]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_single

    mov rdi, rbx
    lea rsi, [s_f_page]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_page

    mov rdi, rbx
    lea rsi, [s_f_archive]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_archive

    mov rdi, rbx
    lea rsi, [s_f_archives]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_archives

    mov rdi, rbx
    lea rsi, [s_f_search]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_search

    mov rdi, rbx
    lea rsi, [s_f_searchform]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_searchform

    mov rdi, rbx
    lea rsi, [s_f_links]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_links

    mov rdi, rbx
    lea rsi, [s_f_404]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_404

    mov rdi, rbx
    lea rsi, [s_f_comments]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_comments

    mov rdi, rbx
    lea rsi, [s_f_comments_popup]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_def_comments_popup

.call_def_index:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_index
.call_def_header:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_header
.call_def_footer:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_footer
.call_def_sidebar:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_sidebar
.call_def_single:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_single
.call_def_page:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_page
.call_def_archive:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_archive
.call_def_archives:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_archives
.call_def_search:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_search
.call_def_searchform:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_searchform
.call_def_links:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_links
.call_def_404:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_404
.call_def_comments:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_comments
.call_def_comments_popup:
    pop r13
    pop r12
    pop rbx
    jmp theme_default_comments_popup

; ---- Classic theme dispatch ----
.dispatch_classic:
    mov rdi, rbx
    lea rsi, [s_f_header]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_cls_header

    mov rdi, rbx
    lea rsi, [s_f_footer]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_cls_footer

    mov rdi, rbx
    lea rsi, [s_f_sidebar]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_cls_sidebar

    mov rdi, rbx
    lea rsi, [s_f_comments]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_cls_comments

    mov rdi, rbx
    lea rsi, [s_f_comments_popup]
    call _idx_str_eq_cstr
    test rax, rax
    jnz .call_cls_comments_popup

.call_cls_index:
    pop r13
    pop r12
    pop rbx
    jmp theme_classic_index
.call_cls_header:
    pop r13
    pop r12
    pop rbx
    jmp theme_classic_header
.call_cls_footer:
    pop r13
    pop r12
    pop rbx
    jmp theme_classic_footer
.call_cls_sidebar:
    pop r13
    pop r12
    pop rbx
    jmp theme_classic_sidebar
.call_cls_comments:
    pop r13
    pop r12
    pop rbx
    jmp theme_classic_comments
.call_cls_comments_popup:
    pop r13
    pop r12
    pop rbx
    jmp theme_classic_comments_popup

.fallback_index:
    call _idx_is_classic_theme
    pop r13
    pop r12
    pop rbx
    test rax, rax
    jnz theme_classic_index
    jmp theme_default_index

; ============================================================================
; source: wp-blog-header.php:210-265
; void wp_template_loader(void)
; Exact WPASM 1.5.2 template hierarchy dispatch.
; ============================================================================
global wp_template_loader
wp_template_loader:
    push rbx

    cmp qword [g_wp_use_themes], 0
    je .no_themes

    ; do_action('template_redirect')
    lea rdi, [s_template_redirect]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call do_action

    ; 1. is_feed() && empty($doing_rss)
    call is_feed
    test rax, rax
    jz .chk_tb
    cmp qword [g_doing_rss], 0
    jne .chk_tb
    pop rbx
    jmp wp_feed_handler

.chk_tb:
    ; 2. is_trackback()
    call is_trackback
    test rax, rax
    jz .chk_404
    pop rbx
    jmp wp_trackback_handler

.chk_404:
    ; 3. is_404() && get_404_template()
    call is_404
    test rax, rax
    jz .chk_search
    call get_404_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_search:
    ; 4. is_search() && get_search_template()
    call is_search
    test rax, rax
    jz .chk_home
    call get_search_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_home:
    ; 5. is_home() && get_home_template()
    call is_home
    test rax, rax
    jz .chk_single
    call get_home_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_single:
    ; 6. is_single() && get_single_template()
    xor edi, edi
    call is_single
    test rax, rax
    jz .chk_page
    call get_single_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_page:
    ; 7. is_page() && get_page_template()
    xor edi, edi
    call is_page
    test rax, rax
    jz .chk_cat
    call get_page_template
    mov rdi, rax
    call _idx_nonempty
    test rax, rax
    jz .chk_cat
    ; Match PHP wp-blog-header.php:231: else if ( is_page() && get_page_template() ) include(get_page_template());
    call get_page_template
    mov rbx, rax
    jmp .load_rbx

.chk_cat:
    ; 8. is_category() && get_category_template()
    xor edi, edi
    call is_category
    test rax, rax
    jz .chk_author
    call get_category_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_author:
    ; 9. is_author() && get_author_template()
    xor edi, edi
    call is_author
    test rax, rax
    jz .chk_date
    call get_author_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_date:
    ; 10. is_date() && get_date_template()
    call is_date
    test rax, rax
    jz .chk_archive
    call get_date_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_archive:
    ; 11. is_archive() && get_archive_template()
    call is_archive
    test rax, rax
    jz .chk_popup
    call get_archive_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_popup:
    ; 12. is_comments_popup() && get_comments_popup_template()
    call is_comments_popup
    test rax, rax
    jz .chk_paged
    call get_comments_popup_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.chk_paged:
    ; 13. is_paged() && get_paged_template()
    call is_paged
    test rax, rax
    jz .fallback_index
    call get_paged_template
    mov rbx, rax
    mov rdi, rbx
    call _idx_nonempty
    test rax, rax
    jnz .load_rbx

.fallback_index:
    ; 14. TEMPLATEPATH . "/index.php"
    call _idx_is_classic_theme
    pop rbx
    test rax, rax
    jnz theme_classic_index
    jmp theme_default_index

.load_rbx:
    mov rdi, rbx
    pop rbx
    jmp load_template

.no_themes:
    call is_feed
    test rax, rax
    jz .nt_tb
    cmp qword [g_doing_rss], 0
    jne .nt_tb
    pop rbx
    jmp wp_feed_handler
.nt_tb:
    call is_trackback
    test rax, rax
    jz .done
    pop rbx
    jmp wp_trackback_handler
.done:
    pop rbx
    ret
