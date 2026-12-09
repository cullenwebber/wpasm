; ============================================================================
; src/wp-includes/default-filters.asm — Port of wp-includes/default-filters.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_DEFAULT_FILTERS
%include "wp_api.inc"

global wp_default_filters_init

section .rodata
t_bloginfo:                 db "bloginfo", 0
t_category_description:     db "category_description", 0
t_list_cats:                db "list_cats", 0
t_comment_author:           db "comment_author", 0
t_comment_text:             db "comment_text", 0
t_single_post_title:        db "single_post_title", 0
t_the_title:                db "the_title", 0
t_the_content:              db "the_content", 0
t_the_excerpt:              db "the_excerpt", 0
t_pre_comment_author_name:  db "pre_comment_author_name", 0
t_pre_comment_author_email: db "pre_comment_author_email", 0
t_pre_comment_author_url:   db "pre_comment_author_url", 0
t_pre_comment_content:      db "pre_comment_content", 0
t_comment_email:            db "comment_email", 0
t_comment_url:              db "comment_url", 0
t_comment_excerpt:          db "comment_excerpt", 0
t_content_save_pre:         db "content_save_pre", 0
t_excerpt_save_pre:         db "excerpt_save_pre", 0
t_comment_save_pre:         db "comment_save_pre", 0
t_get_the_excerpt:          db "get_the_excerpt", 0
t_sanitize_title:           db "sanitize_title", 0
t_the_title_rss:            db "the_title_rss", 0
t_the_content_rss:          db "the_content_rss", 0
t_the_excerpt_rss:          db "the_excerpt_rss", 0
t_comment_author_rss:       db "comment_author_rss", 0
t_comment_text_rss:         db "comment_text_rss", 0
t_bloginfo_rss:             db "bloginfo_rss", 0
t_the_author:               db "the_author", 0
t_publish_post:             db "publish_post", 0

section .text

; ----------------------------------------------------------------------------
; ZVal-wrapping filter/action adapters (hooks.asm passes ZVal*, expects ZVal*)
; ----------------------------------------------------------------------------
_flt_wp_specialchars:
    call zval_to_str
    mov rdi, rax
    xor esi, esi                ; quotes = 0
    call wp_specialchars
    mov rdi, rax
    jmp zval_str

_flt_wptexturize:
    call zval_to_str
    mov rdi, rax
    call wptexturize
    mov rdi, rax
    jmp zval_str

_flt_strip_tags:
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    jmp zval_str

_flt_trim:
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    jmp zval_str

_flt_sanitize_email:
    call zval_to_str
    mov rdi, rax
    call sanitize_email
    mov rdi, rax
    jmp zval_str

_flt_clean_url:
    call zval_to_str
    mov rdi, rax
    call clean_url
    mov rdi, rax
    jmp zval_str

_flt_stripslashes:
    call zval_to_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    jmp zval_str

_flt_addslashes:
    call zval_to_str
    mov rdi, rax
    call str_addslashes
    mov rdi, rax
    jmp zval_str

_flt_wp_filter_kses:
    call zval_to_str
    mov rdi, rax
    call wp_filter_kses
    mov rdi, rax
    jmp zval_str

_flt_wp_rel_nofollow:
    call zval_to_str
    mov rdi, rax
    call wp_rel_nofollow
    mov rdi, rax
    jmp zval_str

_flt_balanceTags:
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call balanceTags
    mov rdi, rax
    jmp zval_str

_flt_convert_chars:
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call convert_chars
    mov rdi, rax
    jmp zval_str

_flt_antispambot:
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call antispambot
    mov rdi, rax
    jmp zval_str

_flt_make_clickable:
    call zval_to_str
    mov rdi, rax
    call make_clickable
    mov rdi, rax
    jmp zval_str

_flt_wpautop:
    call zval_to_str
    mov rdi, rax
    mov rsi, 1                  ; default $br = 1
    call wpautop
    mov rdi, rax
    jmp zval_str

_flt_convert_smilies:
    call zval_to_str
    mov rdi, rax
    call convert_smilies
    mov rdi, rax
    jmp zval_str

_flt_wp_trim_excerpt:
    call zval_to_str
    mov rdi, rax
    call wp_trim_excerpt
    mov rdi, rax
    jmp zval_str

_flt_sanitize_title_with_dashes:
    call zval_to_str
    mov rdi, rax
    call sanitize_title_with_dashes
    mov rdi, rax
    jmp zval_str

_flt_ent2ncr:
    call zval_to_str
    mov rdi, rax
    call ent2ncr
    mov rdi, rax
    jmp zval_str

_flt_htmlspecialchars:
    call zval_to_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rax
    jmp zval_str

_act_generic_ping:
    test rdi, rdi
    jz .zero
    call zval_to_int
    mov rdi, rax
    jmp generic_ping
.zero:
    xor edi, edi
    jmp generic_ping

; Helper: _reg_flt(const char *tag_cstr, void *fn, int64_t prio)
_reg_flt:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi                ; fn
    mov r12, rdx                ; prio
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    mov rcx, 1                  ; accepted_args = 1
    call add_filter
    add rsp, 8
    pop r12
    pop rbx
    ret

%macro REG_FLT 3
    lea rdi, [%1]
    lea rsi, [%2]
    mov rdx, %3
    call _reg_flt
%endmacro

; source: wp-includes/default-filters.php:4
; void wp_default_filters_init(void)
wp_default_filters_init:
    sub rsp, 8

    ; Some default filters (lines 4-13)
    REG_FLT t_bloginfo,                 _flt_wp_specialchars, 10
    REG_FLT t_category_description,     _flt_wptexturize,     10
    REG_FLT t_list_cats,                _flt_wptexturize,     10
    REG_FLT t_comment_author,           _flt_wptexturize,     10
    REG_FLT t_comment_text,             _flt_wptexturize,     10
    REG_FLT t_single_post_title,        _flt_wptexturize,     10
    REG_FLT t_the_title,                _flt_wptexturize,     10
    REG_FLT t_the_content,              _flt_wptexturize,     10
    REG_FLT t_the_excerpt,              _flt_wptexturize,     10
    REG_FLT t_bloginfo,                 _flt_wptexturize,     10

    ; Comments, trackbacks, pingbacks (lines 16-35)
    REG_FLT t_pre_comment_author_name,  _flt_strip_tags,      10
    REG_FLT t_pre_comment_author_name,  _flt_trim,            10
    REG_FLT t_pre_comment_author_name,  _flt_wp_specialchars, 30

    REG_FLT t_pre_comment_author_email, _flt_trim,            10
    REG_FLT t_pre_comment_author_email, _flt_sanitize_email,  10

    REG_FLT t_pre_comment_author_url,   _flt_strip_tags,      10
    REG_FLT t_pre_comment_author_url,   _flt_trim,            10
    REG_FLT t_pre_comment_author_url,   _flt_clean_url,       10

    REG_FLT t_pre_comment_content,      _flt_stripslashes,     1
    REG_FLT t_pre_comment_content,      _flt_wp_filter_kses,  10
    REG_FLT t_pre_comment_content,      _flt_wp_rel_nofollow, 15
    REG_FLT t_pre_comment_content,      _flt_balanceTags,     30
    REG_FLT t_pre_comment_content,      _flt_addslashes,      50

    REG_FLT t_pre_comment_author_name,  _flt_wp_filter_kses,  10
    REG_FLT t_pre_comment_author_email, _flt_wp_filter_kses,  10
    REG_FLT t_pre_comment_author_url,   _flt_wp_filter_kses,  10

    ; Default filters for these functions (lines 38-51)
    REG_FLT t_comment_author,           _flt_wptexturize,     10
    REG_FLT t_comment_author,           _flt_convert_chars,   10
    REG_FLT t_comment_author,           _flt_wp_specialchars, 10

    REG_FLT t_comment_email,            _flt_antispambot,     10
    REG_FLT t_comment_url,              _flt_clean_url,       10

    REG_FLT t_comment_text,             _flt_convert_chars,   10
    REG_FLT t_comment_text,             _flt_make_clickable,  10
    REG_FLT t_comment_text,             _flt_wpautop,         30
    REG_FLT t_comment_text,             _flt_convert_smilies, 20

    REG_FLT t_comment_excerpt,          _flt_convert_chars,   10

    ; Places to balance tags on input (lines 54-56)
    REG_FLT t_content_save_pre,         _flt_balanceTags,     50
    REG_FLT t_excerpt_save_pre,         _flt_balanceTags,     50
    REG_FLT t_comment_save_pre,         _flt_balanceTags,     50

    ; Misc. title, content, and excerpt filters (lines 59-71)
    REG_FLT t_the_title,                _flt_convert_chars,   10
    REG_FLT t_the_title,                _flt_trim,            10

    REG_FLT t_the_content,              _flt_convert_smilies, 10
    REG_FLT t_the_content,              _flt_convert_chars,   10
    REG_FLT t_the_content,              _flt_wpautop,         10

    REG_FLT t_the_excerpt,              _flt_convert_smilies, 10
    REG_FLT t_the_excerpt,              _flt_convert_chars,   10
    REG_FLT t_the_excerpt,              _flt_wpautop,         10
    REG_FLT t_get_the_excerpt,          _flt_wp_trim_excerpt, 10

    REG_FLT t_sanitize_title,           _flt_sanitize_title_with_dashes, 10

    ; RSS filters (lines 74-83)
    REG_FLT t_the_title_rss,            _flt_strip_tags,      10
    REG_FLT t_the_title_rss,            _flt_ent2ncr,          8
    REG_FLT t_the_content_rss,          _flt_ent2ncr,          8
    REG_FLT t_the_excerpt_rss,          _flt_convert_chars,   10
    REG_FLT t_the_excerpt_rss,          _flt_ent2ncr,          8
    REG_FLT t_comment_author_rss,       _flt_ent2ncr,          8
    REG_FLT t_comment_text_rss,         _flt_htmlspecialchars,10
    REG_FLT t_comment_text_rss,         _flt_ent2ncr,          8
    REG_FLT t_bloginfo_rss,             _flt_ent2ncr,          8
    REG_FLT t_the_author,               _flt_ent2ncr,          8

    ; Actions (line 86)
    REG_FLT t_publish_post,             _act_generic_ping,    10

    add rsp, 8
    ret
