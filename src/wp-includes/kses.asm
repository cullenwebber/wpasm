; ============================================================================
; src/wp-includes/kses.asm — WPASM 1.5.2 (Patched) KSES HTML/XHTML Filter
; Ported from reference/wp-patched/wp-includes/kses.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_KSES
%include "wp_api.inc"

; ----------------------------------------------------------------------------
; Read-only data: tag tables, regex patterns, strings
; ----------------------------------------------------------------------------
section .rodata

; Exact $allowedtags from reference/wp-patched/wp-includes/kses.php:17-45
; Format: tag_cstr, attr1_cstr, ..., 0, next_tag_cstr, ..., 0 (table end)
tbl_allowedtags:
    db "a", 0, "href", 0, "title", 0, 0
    db "abbr", 0, "title", 0, 0
    db "acronym", 0, "title", 0, 0
    db "b", 0, 0
    db "blockquote", 0, "cite", 0, 0
    db "code", 0, 0
    db "em", 0, 0
    db "i", 0, 0
    db "strike", 0, 0
    db "strong", 0, 0
    db 0

; Full WPASM $allowedposttags table
tbl_allowedposttags:
    db "address", 0, 0
    db "a", 0, "href", 0, "id", 0, "class", 0, "title", 0, "rel", 0, "rev", 0, "name", 0, 0
    db "abbr", 0, "title", 0, 0
    db "acronym", 0, "title", 0, 0
    db "b", 0, 0
    db "big", 0, 0
    db "blockquote", 0, "cite", 0, 0
    db "br", 0, 0
    db "button", 0, "disabled", 0, "name", 0, "type", 0, "value", 0, 0
    db "caption", 0, "align", 0, 0
    db "code", 0, 0
    db "col", 0, "align", 0, "char", 0, "charoff", 0, "span", 0, "valign", 0, "width", 0, 0
    db "colgroup", 0, "align", 0, "char", 0, "charoff", 0, "span", 0, "valign", 0, "width", 0, 0
    db "del", 0, "datetime", 0, 0
    db "dd", 0, 0
    db "div", 0, "align", 0, 0
    db "dl", 0, 0
    db "dt", 0, 0
    db "em", 0, 0
    db "fieldset", 0, 0
    db "font", 0, "color", 0, "face", 0, "size", 0, 0
    db "form", 0, "action", 0, "accept", 0, "accept-charset", 0, "enctype", 0, "method", 0, "name", 0, "target", 0, 0
    db "h1", 0, "align", 0, 0
    db "h2", 0, "align", 0, 0
    db "h3", 0, "align", 0, 0
    db "h4", 0, "align", 0, 0
    db "h5", 0, "align", 0, 0
    db "h6", 0, "align", 0, 0
    db "hr", 0, "align", 0, "noshade", 0, "size", 0, "width", 0, 0
    db "i", 0, 0
    db "img", 0, "alt", 0, "align", 0, "border", 0, "height", 0, "hspace", 0, "longdesc", 0, "vspace", 0, "src", 0, "width", 0, 0
    db "ins", 0, "datetime", 0, "cite", 0, 0
    db "kbd", 0, 0
    db "label", 0, "for", 0, 0
    db "legend", 0, "align", 0, 0
    db "li", 0, 0
    db "p", 0, "align", 0, 0
    db "pre", 0, "width", 0, 0
    db "q", 0, "cite", 0, 0
    db "s", 0, 0
    db "strike", 0, 0
    db "strong", 0, 0
    db "sub", 0, 0
    db "sup", 0, 0
    db "table", 0, "align", 0, "bgcolor", 0, "border", 0, "cellpadding", 0, "cellspacing", 0, "rules", 0, "summary", 0, "width", 0, 0
    db "tbody", 0, "align", 0, "char", 0, "charoff", 0, "valign", 0, 0
    db "td", 0, "abbr", 0, "align", 0, "axis", 0, "bgcolor", 0, "char", 0, "charoff", 0, "colspan", 0, "headers", 0, "height", 0, "nowrap", 0, "rowspan", 0, "scope", 0, "valign", 0, "width", 0, 0
    db "textarea", 0, "cols", 0, "rows", 0, "disabled", 0, "name", 0, "readonly", 0, 0
    db "tfoot", 0, "align", 0, "char", 0, "charoff", 0, "valign", 0, 0
    db "th", 0, "abbr", 0, "align", 0, "axis", 0, "bgcolor", 0, "char", 0, "charoff", 0, "colspan", 0, "headers", 0, "height", 0, "nowrap", 0, "rowspan", 0, "scope", 0, "valign", 0, "width", 0, 0
    db "thead", 0, "align", 0, "char", 0, "charoff", 0, "valign", 0, 0
    db "title", 0, 0
    db "tr", 0, "align", 0, "bgcolor", 0, "char", 0, "charoff", 0, "valign", 0, 0
    db "tt", 0, 0
    db "u", 0, 0
    db "ul", 0, 0
    db "ol", 0, 0
    db "var", 0, 0
    db 0

; Default allowed protocols (kses.php:48)
tbl_default_protocols:
    db "http", 0
    db "https", 0
    db "ftp", 0
    db "news", 0
    db "nntp", 0
    db "feed", 0
    db "gopher", 0
    db "mailto", 0
    db 0

; Strings & keys
s_kses_ver:         db "0.2.1", 0
s_gt_ent:           db "&gt;", 0
s_xhtml_slash:      db " /", 0
s_k_name:           db "name", 0
s_k_value:          db "value", 0
s_k_whole:          db "whole", 0
s_k_vless:          db "vless", 0
s_y:                db "y", 0
s_n:                db "n", 0
s_maxlen:           db "maxlen", 0
s_minlen:           db "minlen", 0
s_maxval:           db "maxval", 0
s_minval:           db "minval", 0
s_valueless:        db "valueless", 0
s_amp:              db "&", 0
s_amp_ent:          db "&amp;", 0
s_amp_hash:         db "&amp;#", 0
s_hash_ent:         db "&#", 0
s_semi:             db ";", 0
s_bs_dquote:        db 0x5c, '"', 0
s_dquote:           db '"', 0

; Hook names for kses_init_filters / kses_remove_filters
s_hk_pre_comment_content:   db "pre_comment_content", 0
s_hk_pre_comment_author:    db "pre_comment_author_name", 0
s_hk_pre_comment_email:     db "pre_comment_author_email", 0
s_hk_pre_comment_url:       db "pre_comment_author_url", 0

; Regex patterns (exact matches to reference/wp-patched/wp-includes/kses.php)
re_split:           db "%(<[^>]*", "(>|$)|>)%", 0
re_split2:          db "%^<\s*(/\s*)?([a-zA-Z0-9]+)([^>]*)>?$%", 0
re_xhtml_slash:     db "%\s/\s*$%", 0
re_hair_name:       db "/^([-a-zA-Z]+)/", 0
re_hair_eq:         db "/^\s*=\s*/", 0
re_hair_ws:         db "/^\s+/", 0
re_hair_dquote:     db '/^"([^"]*)"(\s+|$)/', 0
re_hair_squote:     db "/^'([^']*)'(\s+|$)/", 0
re_hair_unquoted:   db "%^([^\s", '"', "']+)(\s+|$)%", 0
re_val_num:         db "/^\s{0,6}[0-9]{1,6}\s{0,6}$/", 0
re_js_entities:     db "%&\s*\{[^}]*(\}\s*;?|$)%", 0
re_html_error:      db '/^("[^"]*("|$)|', "'[^']*('|$)|\S)*\s*/", 0
re_bad_proto_once:  db "/^((&[^;]*;|&#0*[0-9]+;?|&#[Xx]0*[0-9A-Fa-f]+;?|[\sA-Za-z0-9])*)(:|&#0*58;?|&#[Xx]0*3[Aa];?|&colon;?)\s*/i", 0
re_ws_single:       db "/\s/", 0
re_norm_named:      db "/&amp;([A-Za-z][A-Za-z0-9]{0,19});/", 0
re_norm_named_rep:  db "&\1;", 0
re_norm_dec:        db "/&amp;#0*([0-9]{1,5});/", 0
re_norm_hex:        db "/&amp;#([Xx])0*(([0-9A-Fa-f]{2}){1,2});/", 0
re_norm_hex_rep:    db "&#\1\2;", 0
re_dec_ent:         db "/&#0*([0-9]+);?/", 0
re_hex_ent:         db "/&#[Xx]0*([0-9A-Fa-f]+);?/", 0

section .text

; ----------------------------------------------------------------------------
; Internal helper: _kses_build_tag_table(const char *tbl) -> PhpArray*
; Builds nested tag => array(attr => array()) in g_arena_req.
; ----------------------------------------------------------------------------
_kses_build_tag_table:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; tbl cursor

    call arr_new
    mov r12, rax                ; outer PhpArray*

.tag_loop:
    cmp byte [rbx], 0
    je .done

    ; Tag name
    mov rdi, rbx
    call str_from_cstr
    mov r13, rax                ; tag Str*
    ; Advance cursor past tag NUL
    mov rdi, rbx
    call rt_strlen
    lea rbx, [rbx + rax + 1]

    ; Inner attr array
    call arr_new
    mov r14, rax                ; inner PhpArray*

.attr_loop:
    cmp byte [rbx], 0
    je .attr_end

    mov rdi, rbx
    call str_from_cstr
    push rax                    ; save attr Str* (rsp - 8; keep aligned below!)
    sub rsp, 8
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdx, rax                ; ZVal(empty array)
    add rsp, 8
    pop rsi                     ; attr Str*
    mov rdi, r14
    call arr_set_str

    mov rdi, rbx
    call rt_strlen
    lea rbx, [rbx + rax + 1]
    jmp .attr_loop

.attr_end:
    inc rbx                     ; skip trailing NUL of attr list
    mov rdi, r14
    call zval_array
    mov rdi, r12
    mov rsi, r13
    mov rdx, rax
    call arr_set_str
    jmp .tag_loop

.done:
    mov rax, r12
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _kses_default_protocols(void) -> PhpArray*
; Builds array('http', 'https', 'ftp', 'news', 'nntp', 'feed', 'gopher', 'mailto')
; ----------------------------------------------------------------------------
_kses_default_protocols:
    push rbx
    push r12
    sub rsp, 8
    call arr_new
    mov r12, rax
    lea rbx, [tbl_default_protocols]
.loop:
    cmp byte [rbx], 0
    je .done
    mov rdi, rbx
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    mov rdi, rbx
    call rt_strlen
    lea rbx, [rbx + rax + 1]
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _kses_compile_cstr(const char *pat_cstr) -> Regex*
; ----------------------------------------------------------------------------
_kses_compile_cstr:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    add rsp, 8
    ret

; ----------------------------------------------------------------------------
; Internal helper: _kses_match_group(PhpArray *matches, int64_t idx) -> Str*
; Returns matches[idx] as Str*, or str_empty() if missing/NULL.
; ----------------------------------------------------------------------------
_kses_match_group:
    sub rsp, 8
    call arr_get_int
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

; ============================================================================
; wp_kses_init(void) -> void
; source: wp-includes/kses.php:17
; Initializes g_allowedtags and g_allowedposttags for the current request.
; ============================================================================
global wp_kses_init
wp_kses_init:
    sub rsp, 8
    lea rdi, [tbl_allowedtags]
    call _kses_build_tag_table
    mov [g_allowedtags], rax

    lea rdi, [tbl_allowedposttags]
    call _kses_build_tag_table
    mov [g_allowedposttags], rax
    add rsp, 8
    ret

; ============================================================================
; wp_kses(Str *string, PhpArray *allowed_html, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:47
; ============================================================================
global wp_kses
wp_kses:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; string
    mov r12, rsi                ; allowed_html
    mov r13, rdx                ; allowed_protocols

    test rbx, rbx
    jnz .have_str
    call str_empty
    mov rbx, rax
.have_str:
    test r13, r13
    jnz .have_proto
    call _kses_default_protocols
    mov r13, rax
.have_proto:
    ; 1. wp_kses_no_null
    mov rdi, rbx
    call wp_kses_no_null
    ; 2. wp_kses_js_entities
    mov rdi, rax
    call wp_kses_js_entities
    ; 3. wp_kses_normalize_entities
    mov rdi, rax
    call wp_kses_normalize_entities
    ; 4. wp_kses_hook
    mov rdi, rax
    call wp_kses_hook
    mov rbx, rax
    ; 5. wp_kses_array_lc
    mov rdi, r12
    call wp_kses_array_lc
    mov r12, rax
    ; 6. wp_kses_split
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call wp_kses_split

    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_hook(Str *string) -> Str*
; source: wp-includes/kses.php:65
; ============================================================================
global wp_kses_hook
wp_kses_hook:
    mov rax, rdi
    test rax, rax
    jnz .ret
    jmp str_empty
.ret:
    ret

; ============================================================================
; wp_kses_version(void) -> Str*
; source: wp-includes/kses.php:74
; ============================================================================
global wp_kses_version
wp_kses_version:
    lea rdi, [s_kses_ver]
    jmp str_from_cstr

; ============================================================================
; _wp_kses_split_cb(PhpArray *matches, void *ctx) -> Str*
; source: wp-includes/kses.php:83
; ctx layout: [0]=allowed_html, [8]=allowed_protocols
; ============================================================================
_wp_kses_split_cb:
    push rbx
    mov rbx, rsi                ; ctx
    mov rsi, 1
    call _kses_match_group      ; rax = matches[1]
    mov rdi, rax
    mov rsi, [rbx + 0]          ; allowed_html
    mov rdx, [rbx + 8]          ; allowed_protocols
    call wp_kses_split2
    pop rbx
    ret

; ============================================================================
; wp_kses_split(Str *string, PhpArray *allowed_html, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:89
; ============================================================================
global wp_kses_split
wp_kses_split:
    push rbx
    sub rsp, 16                 ; [0]=allowed_html, [8]=allowed_protocols
    mov rbx, rdi                ; string
    mov [rsp + 0], rsi
    mov [rsp + 8], rdx

    test rbx, rbx
    jnz .ok
    call str_empty
    jmp .done
.ok:
    lea rdi, [re_split]
    call _kses_compile_cstr
    mov rdi, rax                ; re
    lea rsi, [_wp_kses_split_cb]
    mov rdx, rsp                ; ctx
    mov rcx, rbx                ; subject
    xor r8d, r8d                ; limit = 0 (unlimited)
    call regex_replace_cb
.done:
    add rsp, 16
    pop rbx
    ret

; ============================================================================
; wp_kses_split2(Str *string, PhpArray *allowed_html, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:112
; ============================================================================
global wp_kses_split2
wp_kses_split2:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rsi                ; allowed_html
    mov r13, rdx                ; allowed_protocols

    ; $string = wp_kses_stripslashes($string);
    call wp_kses_stripslashes
    mov rbx, rax

    ; if (substr($string, 0, 1) != '<') return '&gt;';
    cmp qword [rbx + STR_LEN], 0
    je .ret_gt
    mov rax, [rbx + STR_PTR]
    cmp byte [rax], '<'
    jne .ret_gt

    ; if (!preg_match('%^<\s*(/\s*)?([a-zA-Z0-9]+)([^>]*)>?$%', $string, $matches)) return '';
    lea rdi, [re_split2]
    call _kses_compile_cstr
    mov r14, rax                ; re
    call arr_new
    mov r15, rax                ; matches
    mov rdi, r14
    mov rsi, rbx
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .ret_empty

    ; $slash = trim($matches[1]);
    mov rdi, r15
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rbx, rax                ; rbx = slash

    ; $elem = $matches[2];
    mov rdi, r15
    mov rsi, 2
    call _kses_match_group
    mov r14, rax                ; r14 = elem

    ; $attrlist = $matches[3];
    mov rdi, r15
    mov rsi, 3
    call _kses_match_group
    mov r15, rax                ; r15 = attrlist

    ; if (!is_array($allowed_html[strtolower($elem)])) return '';
    test r12, r12
    jz .ret_empty
    mov rdi, r14
    call str_tolower
    mov rdi, r12
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .ret_empty
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_empty

    ; return wp_kses_attr("$slash$elem", $attrlist, $allowed_html, $allowed_protocols);
    mov rdi, rbx
    mov rsi, r14
    call str_concat
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    mov rcx, r13
    call wp_kses_attr
    jmp .done

.ret_gt:
    lea rdi, [s_gt_ent]
    call str_from_cstr
    jmp .done

.ret_empty:
    call str_empty

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_attr(Str *element, Str *attr, PhpArray *allowed_html, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:143
; ============================================================================
global wp_kses_attr
wp_kses_attr:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf attr2, [32]=xhtml_slash Str*, [40]=elem_allowed PhpArray*,
    ;        [48]=attrarr entry ptr, [56]=arreach PhpArray*
    sub rsp, 64
    mov r12, rdi                ; element
    mov r13, rsi                ; attr
    mov r14, rdx                ; allowed_html
    mov r15, rcx                ; allowed_protocols

    ; Check closing XHTML slash: preg_match('%\s/\s*$%', $attr)
    call str_empty
    mov [rsp + 32], rax         ; xhtml_slash = ""
    test r13, r13
    jz .no_slash
    lea rdi, [re_xhtml_slash]
    call _kses_compile_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call regex_match
    test rax, rax
    jz .no_slash
    lea rdi, [s_xhtml_slash]
    call str_from_cstr
    mov [rsp + 32], rax         ; xhtml_slash = " /"
.no_slash:

    ; Check count($allowed_html[strtolower($element)]) == 0
    test r14, r14
    jz .no_attrs
    mov rdi, r12
    call str_tolower
    mov rdi, r14
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .no_attrs
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .no_attrs
    mov rbx, [rax + ZVAL_VAL]   ; elem_allowed PhpArray*
    cmp qword [rbx + ARR_COUNT], 0
    je .no_attrs
    mov [rsp + 40], rbx         ; save elem_allowed

    ; $attrarr = wp_kses_hair($attr, $allowed_protocols);
    mov rdi, r13
    mov rsi, r15
    call wp_kses_hair
    mov rbx, [rax + ARR_HEAD]   ; entry cursor

    ; Init attr2 StrBuf at [rsp + 0]
    mov rdi, rsp
    mov rsi, 64
    call buf_init

.attr_loop:
    test rbx, rbx
    jz .attr_loop_done
    mov [rsp + 48], rbx

    mov rax, [rbx + ENTRY_VAL]
    test rax, rax
    jz .attr_next
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .attr_next
    mov r14, [rax + ZVAL_VAL]   ; r14 = arreach PhpArray*
    mov [rsp + 56], r14

    ; $current = $allowed_html[strtolower($element)][strtolower($arreach['name'])];
    mov rdi, r14
    lea rsi, [s_k_name]
    call arr_get_cstr
    test rax, rax
    jz .attr_next
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_tolower
    mov rdi, [rsp + 40]         ; elem_allowed
    mov rsi, rax
    call arr_get_str
    ; PHP: if ($current == '') continue;
    ; NULL, false, int 0, empty string "" all == '' in PHP 4.4; array() != ''
    test rax, rax
    jz .attr_next
    mov rcx, [rax + ZVAL_TYPE]
    cmp rcx, Z_NULL
    je .attr_next
    cmp rcx, Z_BOOL
    jne .chk_int
    cmp qword [rax + ZVAL_VAL], 0
    je .attr_next
    jmp .append_whole
.chk_int:
    cmp rcx, Z_INT
    jne .chk_str
    cmp qword [rax + ZVAL_VAL], 0
    je .attr_next
    jmp .append_whole
.chk_str:
    cmp rcx, Z_STR
    jne .chk_arr
    mov rdx, [rax + ZVAL_VAL]
    cmp qword [rdx + STR_LEN], 0
    je .attr_next
    jmp .append_whole
.chk_arr:
    cmp rcx, Z_ARRAY
    jne .append_whole

    ; $current is an array of checks: iterate foreach ($current as $currkey => $currval)
    mov r15, [rax + ZVAL_VAL]   ; current PhpArray*
    mov r15, [r15 + ARR_HEAD]   ; check entry cursor
.chk_loop:
    test r15, r15
    jz .append_whole            ; all checks passed

    ; Get checkname Str*
    cmp qword [r15 + ENTRY_KEY_IS_INT], 0
    jne .chk_int_key
    mov rdx, [r15 + ENTRY_KEY_STR]
    jmp .chk_have_key
.chk_int_key:
    mov rdi, [r15 + ENTRY_KEY_INT]
    call str_from_i64
    mov rdx, rax
.chk_have_key:
    push rdx                    ; save checkname
    sub rsp, 8

    ; Fetch arreach['value'] and arreach['vless']
    mov rdi, [rsp + 56 + 16]    ; arreach
    lea rsi, [s_k_value]
    call arr_get_cstr
    test rax, rax
    jz .v_empty
    mov rdi, rax
    call zval_to_str
    jmp .v_ok
.v_empty:
    call str_empty
.v_ok:
    mov rbx, rax                ; value Str*

    mov rdi, [rsp + 56 + 16]    ; arreach
    lea rsi, [s_k_vless]
    call arr_get_cstr
    test rax, rax
    jz .vl_empty
    mov rdi, rax
    call zval_to_str
    jmp .vl_ok
.vl_empty:
    call str_empty
.vl_ok:
    mov rsi, rax                ; vless Str*
    add rsp, 8
    pop rdx                     ; checkname Str*
    mov rdi, rbx                ; value Str*
    mov rcx, [r15 + ENTRY_VAL]  ; checkvalue ZVal*
    call wp_kses_check_attr_val
    test rax, rax
    jz .attr_next               ; failed check -> skip attribute

    mov r15, [r15 + ENTRY_NEXT]
    jmp .chk_loop

.append_whole:
    mov rdi, rsp
    mov sil, ' '
    call buf_append_byte
    mov rdi, [rsp + 56]         ; arreach
    lea rsi, [s_k_whole]
    call arr_get_cstr
    test rax, rax
    jz .attr_next
    mov rdi, rax
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

.attr_next:
    mov rbx, [rsp + 48]
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .attr_loop

.attr_loop_done:
    ; Strip any '<' or '>' characters from attr2
    mov rdi, rsp
    call buf_to_str
    mov r14, rax                ; raw attr2 Str*

    ; Build final "<element" + stripped(attr2) + xhtml_slash + ">"
    ; Allocate a fresh buffer so we do not alias r14's backing memory!
    mov rdi, rsp
    mov rsi, [r14 + STR_LEN]
    add rsi, 64
    call buf_init
    mov rdi, rsp
    mov sil, '<'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12                ; element
    call buf_append_str

    ; Append attr2 bytes excluding '<' and '>'
    mov r15, [r14 + STR_PTR]
    mov rbx, [r14 + STR_LEN]
.strip_ltgt:
    test rbx, rbx
    jz .strip_done
    movzx esi, byte [r15]
    cmp sil, '<'
    je .skip_ch
    cmp sil, '>'
    je .skip_ch
    mov rdi, rsp
    call buf_append_byte
.skip_ch:
    inc r15
    dec rbx
    jmp .strip_ltgt
.strip_done:
    mov rdi, rsp
    mov rsi, [rsp + 32]         ; xhtml_slash
    call buf_append_str
    mov rdi, rsp
    mov sil, '>'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    jmp .done

.no_attrs:
    ; Return "<$element$xhtml_slash>"
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    mov sil, '<'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r12                ; element
    call buf_append_str
    mov rdi, rsp
    mov rsi, [rsp + 32]         ; xhtml_slash
    call buf_append_str
    mov rdi, rsp
    mov sil, '>'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str

.done:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _kses_push_attr(PhpArray *attrarr, Str *name, Str *val, Str *whole, int is_vless)
; ----------------------------------------------------------------------------
_kses_push_attr:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; attrarr
    mov r13, rsi                ; name
    mov r14, rdx                ; value
    mov r15, rcx                ; whole
    mov rbx, r8                 ; is_vless (1='y', 0='n')

    call arr_new
    push rax                    ; save item PhpArray* (rsp%16==8)
    sub rsp, 8

    ; 'name' => name
    mov rdi, r13
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_name]
    mov rdx, rax
    call arr_set_cstr

    ; 'value' => value
    mov rdi, r14
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_value]
    mov rdx, rax
    call arr_set_cstr

    ; 'whole' => whole
    mov rdi, r15
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_whole]
    mov rdx, rax
    call arr_set_cstr

    ; 'vless' => 'y' or 'n'
    lea rdi, [s_n]
    test rbx, rbx
    jz .set_vl
    lea rdi, [s_y]
.set_vl:
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [s_k_vless]
    mov rdx, rax
    call arr_set_cstr

    add rsp, 8
    pop rdi                     ; item PhpArray*
    call zval_array
    mov rdi, r12
    mov rsi, rax
    call arr_push

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _kses_make_whole(Str *name, Str *val, uint8_t quote_ch) -> Str*
; Builds "$name=$quote$val$quote"
; ----------------------------------------------------------------------------
_kses_make_whole:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi                ; name
    mov r13, rsi                ; val
    movzx ebx, dl               ; quote char

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    mov sil, '='
    call buf_append_byte
    mov rdi, rsp
    mov sil, bl
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    mov sil, bl
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_hair(Str *attr, PhpArray *allowed_protocols) -> PhpArray*
; source: wp-includes/kses.php:206
; ============================================================================
global wp_kses_hair
wp_kses_hair:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0]=re_name, [8]=re_eq, [16]=re_ws, [24]=re_dq, [32]=re_sq, [40]=re_uq,
    ;        [48]=mode, [56]=attrname Str*, [64]=working
    sub rsp, 80
    mov r12, rdi                ; attr Str*
    mov r13, rsi                ; allowed_protocols

    call arr_new
    mov r14, rax                ; attrarr

    test r12, r12
    jz .ret_arr

    ; Compile regexes once for this call
    lea rdi, [re_hair_name]
    call _kses_compile_cstr
    mov [rsp + 0], rax
    lea rdi, [re_hair_eq]
    call _kses_compile_cstr
    mov [rsp + 8], rax
    lea rdi, [re_hair_ws]
    call _kses_compile_cstr
    mov [rsp + 16], rax
    lea rdi, [re_hair_dquote]
    call _kses_compile_cstr
    mov [rsp + 24], rax
    lea rdi, [re_hair_squote]
    call _kses_compile_cstr
    mov [rsp + 32], rax
    lea rdi, [re_hair_unquoted]
    call _kses_compile_cstr
    mov [rsp + 40], rax

    mov qword [rsp + 48], 0     ; mode = 0
    call str_empty
    mov [rsp + 56], rax         ; attrname = ""

.loop:
    cmp qword [r12 + STR_LEN], 0
    je .loop_end

    mov qword [rsp + 64], 0     ; working = 0
    mov rax, [rsp + 48]         ; mode
    cmp rax, 0
    je .mode0
    cmp rax, 1
    je .mode1
    cmp rax, 2
    je .mode2
    jmp .chk_working

.mode0:
    call arr_new
    mov r15, rax                ; matches
    mov rdi, [rsp + 0]          ; re_name
    mov rsi, r12
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .chk_working

    mov rdi, r15
    mov rsi, 1
    call _kses_match_group
    mov [rsp + 56], rax         ; attrname = match[1]
    mov qword [rsp + 64], 1     ; working = 1
    mov qword [rsp + 48], 1     ; mode = 1

    mov rdi, r15
    xor esi, esi
    call _kses_match_group
    mov rsi, [rax + STR_LEN]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
    jmp .chk_working

.mode1:
    ; Try equals sign: /^\s*=\s*/
    call arr_new
    mov r15, rax
    mov rdi, [rsp + 8]          ; re_eq
    mov rsi, r12
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .mode1_ws

    mov qword [rsp + 64], 1     ; working = 1
    mov qword [rsp + 48], 2     ; mode = 2
    mov rdi, r15
    xor esi, esi
    call _kses_match_group
    mov rsi, [rax + STR_LEN]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
    jmp .chk_working

.mode1_ws:
    ; Try valueless whitespace: /^\s+/
    call arr_new
    mov r15, rax
    mov rdi, [rsp + 16]         ; re_ws
    mov rsi, r12
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .chk_working

    mov qword [rsp + 64], 1     ; working = 1
    mov qword [rsp + 48], 0     ; mode = 0
    call str_empty
    mov rdx, rax                ; value = ""
    mov rdi, r14                ; attrarr
    mov rsi, [rsp + 56]         ; name = attrname
    mov rcx, rsi                ; whole = attrname
    mov r8d, 1                  ; vless = 'y'
    call _kses_push_attr

    mov rdi, r15
    xor esi, esi
    call _kses_match_group
    mov rsi, [rax + STR_LEN]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
    jmp .chk_working

.mode2:
    ; 1) Double-quoted: /^"([^"]*)"(\s+|$)/
    call arr_new
    mov r15, rax
    mov rdi, [rsp + 24]
    mov rsi, r12
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .mode2_sq

    mov rdi, r15
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    mov rsi, r13
    call wp_kses_bad_protocol
    mov rbx, rax                ; thisval
    mov rdi, [rsp + 56]
    mov rsi, rbx
    mov dl, '"'
    call _kses_make_whole
    mov rdi, r14
    mov rsi, [rsp + 56]
    mov rdx, rbx
    mov rcx, rax
    xor r8d, r8d                ; vless = 'n'
    call _kses_push_attr

    mov qword [rsp + 64], 1
    mov qword [rsp + 48], 0
    mov rdi, r15
    xor esi, esi
    call _kses_match_group
    mov rsi, [rax + STR_LEN]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
    jmp .chk_working

.mode2_sq:
    ; 2) Single-quoted: /^'([^']*)'(\s+|$)/
    call arr_new
    mov r15, rax
    mov rdi, [rsp + 32]
    mov rsi, r12
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .mode2_uq

    mov rdi, r15
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    mov rsi, r13
    call wp_kses_bad_protocol
    mov rbx, rax
    mov rdi, [rsp + 56]
    mov rsi, rbx
    mov dl, "'"
    call _kses_make_whole
    mov rdi, r14
    mov rsi, [rsp + 56]
    mov rdx, rbx
    mov rcx, rax
    xor r8d, r8d
    call _kses_push_attr

    mov qword [rsp + 64], 1
    mov qword [rsp + 48], 0
    mov rdi, r15
    xor esi, esi
    call _kses_match_group
    mov rsi, [rax + STR_LEN]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
    jmp .chk_working

.mode2_uq:
    ; 3) Unquoted: %^([^\s"']+)(\s+|$)%
    call arr_new
    mov r15, rax
    mov rdi, [rsp + 40]
    mov rsi, r12
    mov rdx, r15
    call regex_match
    test rax, rax
    jz .chk_working

    mov rdi, r15
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    mov rsi, r13
    call wp_kses_bad_protocol
    mov rbx, rax
    mov rdi, [rsp + 56]
    mov rsi, rbx
    mov dl, '"'                 ; W3C quotes added
    call _kses_make_whole
    mov rdi, r14
    mov rsi, [rsp + 56]
    mov rdx, rbx
    mov rcx, rax
    xor r8d, r8d
    call _kses_push_attr

    mov qword [rsp + 64], 1
    mov qword [rsp + 48], 0
    mov rdi, r15
    xor esi, esi
    call _kses_match_group
    mov rsi, [rax + STR_LEN]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax

.chk_working:
    cmp qword [rsp + 64], 0
    jne .loop
    mov rdi, r12
    call wp_kses_html_error
    mov r12, rax
    mov qword [rsp + 48], 0     ; mode = 0
    jmp .loop

.loop_end:
    cmp qword [rsp + 48], 1
    jne .ret_arr
    call str_empty
    mov rdx, rax
    mov rdi, r14
    mov rsi, [rsp + 56]
    mov rcx, rsi
    mov r8d, 1                  ; vless = 'y'
    call _kses_push_attr

.ret_arr:
    mov rax, r14
    add rsp, 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_check_attr_val(Str *value, Str *vless, Str *checkname, ZVal *checkvalue) -> int64_t (1/0)
; source: wp-includes/kses.php:331
; ============================================================================
global wp_kses_check_attr_val
wp_kses_check_attr_val:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi                ; value
    mov r13, rsi                ; vless
    mov r14, rcx                ; checkvalue ZVal*

    mov rdi, rdx
    call str_tolower
    mov rbx, rax                ; lower(checkname)

    ; maxlen
    lea rdi, [s_maxlen]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_maxlen

    ; minlen
    lea rdi, [s_minlen]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_minlen

    ; maxval
    lea rdi, [s_maxval]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_maxval

    ; minval
    lea rdi, [s_minval]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_minval

    ; valueless
    lea rdi, [s_valueless]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_valueless

    ; Unknown check -> true
    mov eax, 1
    jmp .done

.do_maxlen:
    mov rdi, r14
    call zval_to_int
    cmp [r12 + STR_LEN], rax
    jg .ret_false
    mov eax, 1
    jmp .done

.do_minlen:
    mov rdi, r14
    call zval_to_int
    cmp [r12 + STR_LEN], rax
    jl .ret_false
    mov eax, 1
    jmp .done

.do_maxval:
    lea rdi, [re_val_num]
    call _kses_compile_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call regex_match
    test rax, rax
    jz .ret_false
    mov rdi, r12
    mov rsi, 10
    call str_intval
    mov rbx, rax
    mov rdi, r14
    call zval_to_int
    cmp rbx, rax
    jg .ret_false
    mov eax, 1
    jmp .done

.do_minval:
    lea rdi, [re_val_num]
    call _kses_compile_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call regex_match
    test rax, rax
    jz .ret_false
    mov rdi, r12
    mov rsi, 10
    call str_intval
    mov rbx, rax
    mov rdi, r14
    call zval_to_int
    cmp rbx, rax
    jl .ret_false
    mov eax, 1
    jmp .done

.do_valueless:
    mov rdi, r14
    call zval_to_str
    mov rdi, rax
    mov rsi, r13
    call str_ieq
    jmp .done

.ret_false:
    xor eax, eax
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_bad_protocol(Str *string, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:397
; ============================================================================
global wp_kses_bad_protocol
wp_kses_bad_protocol:
    push rbx
    push r12
    push r13
    mov r12, rsi                ; allowed_protocols

    test rdi, rdi
    jnz .have_s
    call str_empty
    jmp .done
.have_s:
    test r12, r12
    jnz .have_p
    push rdi
    sub rsp, 8
    call _kses_default_protocols
    mov r12, rax
    add rsp, 8
    pop rdi
.have_p:
    call wp_kses_no_null
    mov rbx, rax                ; $string

.loop:
    mov r13, rbx                ; $string2 = $string
    mov rdi, rbx
    mov rsi, r12
    call wp_kses_bad_protocol_once
    mov rbx, rax                ; $string = wp_kses_bad_protocol_once(...)
    mov rdi, rbx
    mov rsi, r13
    call str_eq
    test rax, rax
    jz .loop

    mov rax, rbx
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_no_null(Str *string) -> Str*
; source: wp-includes/kses.php:418 (PATCHED: strips \x00-\x08\x0b\x0c\x0e-\x1f\xad and \0)
; ============================================================================
global wp_kses_no_null
wp_kses_no_null:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]

    ; Pass 1: strip bytes in [\x00-\x08\x0b\x0c\x0e-\x1f\xad]
    mov rdi, rsp
    lea rsi, [r13 + 16]
    call buf_init

    xor ebx, ebx
.p1_loop:
    cmp rbx, r13
    jae .p1_done
    movzx eax, byte [r12 + rbx]
    cmp al, 0x08
    jbe .p1_skip
    cmp al, 0x0b
    je .p1_skip
    cmp al, 0x0c
    je .p1_skip
    cmp al, 0x0e
    jb .p1_keep
    cmp al, 0x1f
    jbe .p1_skip
    cmp al, 0xad
    je .p1_skip
.p1_keep:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
.p1_skip:
    inc rbx
    jmp .p1_loop

.p1_done:
    mov rdi, rsp
    call buf_to_str
    mov r12, [rax + STR_PTR]
    mov r13, [rax + STR_LEN]

    ; Pass 2: strip literal \0 sequences (preg_replace('/(\\\\0)+/', '', $string))
    mov rdi, rsp
    lea rsi, [r13 + 16]
    call buf_init

    xor ebx, ebx
.p2_loop:
    cmp rbx, r13
    jae .p2_done
    movzx eax, byte [r12 + rbx]
    cmp al, 0x5c                ; '\'
    jne .p2_emit
    lea rcx, [rbx + 1]
    cmp rcx, r13
    jae .p2_emit
    cmp byte [r12 + rcx], '0'
    jne .p2_emit
    add rbx, 2
    jmp .p2_loop
.p2_emit:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    inc rbx
    jmp .p2_loop

.p2_done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_stripslashes(Str *string) -> Str*
; source: wp-includes/kses.php:430
; Replaces \" with ", leaving all other backslashes untouched.
; ============================================================================
global wp_kses_stripslashes
wp_kses_stripslashes:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [s_bs_dquote]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_dquote]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_array_lc(PhpArray *inarray) -> PhpArray*
; source: wp-includes/kses.php:441
; ============================================================================
global wp_kses_array_lc
wp_kses_array_lc:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; inarray

    call arr_new
    mov r13, rax                ; outarray
    test r12, r12
    jz .done

    mov rbx, [r12 + ARR_HEAD]
.outer_loop:
    test rbx, rbx
    jz .done

    ; Lowercase outer key
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    jne .outer_int
    mov rdi, [rbx + ENTRY_KEY_STR]
    call str_tolower
    jmp .outer_have_k
.outer_int:
    mov rdi, [rbx + ENTRY_KEY_INT]
    call str_from_i64
.outer_have_k:
    mov r14, rax                ; outkey

    ; Create inner outarray
    call arr_new
    mov r15, rax                ; inner PhpArray*

    mov rax, [rbx + ENTRY_VAL]
    test rax, rax
    jz .store_outer
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .store_outer

    ; Iterate inner array
    mov rax, [rax + ZVAL_VAL]
    mov r12, [rax + ARR_HEAD]   ; reuse r12 for inner cursor
.inner_loop:
    test r12, r12
    jz .store_outer
    cmp qword [r12 + ENTRY_KEY_IS_INT], 0
    jne .inner_int
    mov rdi, [r12 + ENTRY_KEY_STR]
    call str_tolower
    jmp .inner_have_k
.inner_int:
    mov rdi, [r12 + ENTRY_KEY_INT]
    call str_from_i64
.inner_have_k:
    mov rdi, r15
    mov rsi, rax
    mov rdx, [r12 + ENTRY_VAL]
    call arr_set_str
    mov r12, [r12 + ENTRY_NEXT]
    jmp .inner_loop

.store_outer:
    mov rdi, r15
    call zval_array
    mov rdi, r13
    mov rsi, r14
    mov rdx, rax
    call arr_set_str

    mov rbx, [rbx + ENTRY_NEXT]
    jmp .outer_loop

.done:
    mov rax, r13
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_js_entities(Str *string) -> Str*
; source: wp-includes/kses.php:464
; ============================================================================
global wp_kses_js_entities
wp_kses_js_entities:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [re_js_entities]
    call _kses_compile_cstr
    mov r12, rax
    call str_empty
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_html_error(Str *string) -> Str*
; source: wp-includes/kses.php:474
; ============================================================================
global wp_kses_html_error
wp_kses_html_error:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [re_html_error]
    call _kses_compile_cstr
    mov r12, rax
    call str_empty
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; _wp_kses_bad_protocol_once_cb(PhpArray *matches, void *ctx) -> Str*
; source: wp-includes/kses.php:485
; ctx = allowed_protocols PhpArray*
; ============================================================================
_wp_kses_bad_protocol_once_cb:
    push rbx
    mov rbx, rsi                ; allowed_protocols
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    mov rsi, rbx
    call wp_kses_bad_protocol_once2
    pop rbx
    ret

; ============================================================================
; wp_kses_bad_protocol_once(Str *string, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:491 (PATCHED: optional-semicolon colon entities & &colon;)
; ============================================================================
global wp_kses_bad_protocol_once
wp_kses_bad_protocol_once:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; string
    mov r12, rsi                ; allowed_protocols

    lea rdi, [re_bad_proto_once]
    call _kses_compile_cstr
    mov rdi, rax
    lea rsi, [_wp_kses_bad_protocol_once_cb]
    mov rdx, r12                ; ctx = allowed_protocols
    mov rcx, rbx                ; subject
    xor r8d, r8d                ; limit = 0
    call regex_replace_cb

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_bad_protocol_once2(Str *string, PhpArray *allowed_protocols) -> Str*
; source: wp-includes/kses.php:509
; ============================================================================
global wp_kses_bad_protocol_once2
wp_kses_bad_protocol_once2:
    push rbx
    push r12
    push r13
    mov r12, rsi                ; allowed_protocols

    ; $string2 = wp_kses_decode_entities($string);
    call wp_kses_decode_entities
    ; $string2 = preg_replace('/\s/', '', $string2);
    mov rbx, rax
    lea rdi, [re_ws_single]
    call _kses_compile_cstr
    mov r13, rax
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    ; $string2 = wp_kses_no_null($string2);
    mov rdi, rax
    call wp_kses_no_null
    ; $string2 = strtolower($string2);
    mov rdi, rax
    call str_tolower
    mov rbx, rax                ; string2

    ; Check against $allowed_protocols
    test r12, r12
    jz .not_allowed
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .not_allowed
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    mov rsi, rbx
    call str_ieq
    test rax, rax
    jnz .allowed
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop

.allowed:
    ; return "$string2:";
    sub rsp, BUF_SIZE
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov sil, ':'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    jmp .done

.not_allowed:
    call str_empty
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_kses_normalize_entities(Str *string) -> Str*
; source: wp-includes/kses.php:535
; ============================================================================
global wp_kses_normalize_entities
wp_kses_normalize_entities:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; string

    ; 1. $string = str_replace('&', '&amp;', $string);
    lea rdi, [s_amp]
    call str_from_cstr
    mov r12, rax
    lea rdi, [s_amp_ent]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    mov rbx, rax

    ; 2. preg_replace('/&amp;([A-Za-z][A-Za-z0-9]{0,19});/', '&\\1;', $string)
    lea rdi, [re_norm_named]
    call _kses_compile_cstr
    mov r12, rax
    lea rdi, [re_norm_named_rep]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax

    ; 3. preg_replace_callback('/&amp;#0*([0-9]{1,5});/', _wp_kses_normalize_entities2_cb, $string)
    lea rdi, [re_norm_dec]
    call _kses_compile_cstr
    mov rdi, rax
    lea rsi, [_wp_kses_normalize_entities2_cb]
    xor edx, edx
    mov rcx, rbx
    xor r8d, r8d
    call regex_replace_cb
    mov rbx, rax

    ; 4. preg_replace('/&amp;#([Xx])0*(([0-9A-Fa-f]{2}){1,2});/', '&#\\1\\2;', $string)
    lea rdi, [re_norm_hex]
    call _kses_compile_cstr
    mov r12, rax
    lea rdi, [re_norm_hex_rep]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace

    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; _wp_kses_normalize_entities2_cb(PhpArray *matches, void *ctx) -> Str*
; source: wp-includes/kses.php:558
; ============================================================================
_wp_kses_normalize_entities2_cb:
    sub rsp, 8
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    call wp_kses_normalize_entities2
    add rsp, 8
    ret

; ============================================================================
; wp_kses_normalize_entities2(Str *i_str) -> Str*
; source: wp-includes/kses.php:563
; Returns (($i > 65535) ? "&amp;#$i;" : "&#$i;")
; ============================================================================
global wp_kses_normalize_entities2
wp_kses_normalize_entities2:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi                ; i_str
    mov rsi, 10
    call str_intval             ; rax = int($i)

    push rax
    sub rsp, 8
    lea rdi, [rsp + 16]
    mov rsi, 32
    call buf_init
    add rsp, 8
    pop rax

    cmp rax, 65535
    jg .too_big
    mov rdi, rsp
    lea rsi, [s_hash_ent]
    call buf_append_cstr
    jmp .append_num
.too_big:
    mov rdi, rsp
    lea rsi, [s_amp_hash]
    call buf_append_cstr
.append_num:
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov sil, ';'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str

    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; _wp_kses_decode_dec_cb(PhpArray *matches, void *ctx) -> Str*
; source: wp-includes/kses.php:573
; ============================================================================
_wp_kses_decode_dec_cb:
    sub rsp, 8
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    mov rsi, 10
    call str_intval
    movzx edi, al
    call str_chr
    add rsp, 8
    ret

; ============================================================================
; _wp_kses_decode_hex_cb(PhpArray *matches, void *ctx) -> Str*
; source: wp-includes/kses.php:578
; ============================================================================
_wp_kses_decode_hex_cb:
    sub rsp, 8
    mov rsi, 1
    call _kses_match_group
    mov rdi, rax
    call str_hexdec
    movzx edi, al
    call str_chr
    add rsp, 8
    ret

; ============================================================================
; wp_kses_decode_entities(Str *string) -> Str*
; source: wp-includes/kses.php:583 (PATCHED: optional semicolons)
; ============================================================================
global wp_kses_decode_entities
wp_kses_decode_entities:
    test rdi, rdi
    jz str_empty
    push rbx
    mov rbx, rdi

    ; 1. /&#0*([0-9]+);?/
    lea rdi, [re_dec_ent]
    call _kses_compile_cstr
    mov rdi, rax
    lea rsi, [_wp_kses_decode_dec_cb]
    xor edx, edx
    mov rcx, rbx
    xor r8d, r8d
    call regex_replace_cb
    mov rbx, rax

    ; 2. /&#[Xx]0*([0-9A-Fa-f]+);?/
    lea rdi, [re_hex_ent]
    call _kses_compile_cstr
    mov rdi, rax
    lea rsi, [_wp_kses_decode_hex_cb]
    xor edx, edx
    mov rcx, rbx
    xor r8d, r8d
    call regex_replace_cb

    pop rbx
    ret

; ============================================================================
; wp_filter_kses(Str *data) -> Str*
; source: wp-includes/kses.php:597
; ============================================================================
global wp_filter_kses
wp_filter_kses:
    push rbx
    mov rbx, rdi
    cmp qword [g_allowedtags], 0
    jne .ready
    call wp_kses_init
.ready:
    mov rdi, rbx
    mov rsi, [g_allowedtags]
    xor edx, edx                ; default allowed_protocols
    call wp_kses
    pop rbx
    ret

; ============================================================================
; wp_filter_post_kses(Str *data) -> Str*
; source: wp-includes/kses.php:597 (post-level counterpart using g_allowedposttags)
; ============================================================================
global wp_filter_post_kses
wp_filter_post_kses:
    push rbx
    mov rbx, rdi
    cmp qword [g_allowedposttags], 0
    jne .ready
    call wp_kses_init
.ready:
    mov rdi, rbx
    mov rsi, [g_allowedposttags]
    xor edx, edx
    call wp_kses
    pop rbx
    ret

; ----------------------------------------------------------------------------
; ZVal hook adapter for wp_filter_kses (used by kses_init_filters / kses_remove_filters)
; ----------------------------------------------------------------------------
_kses_hook_filter_cb:
    sub rsp, 8
    call zval_to_str
    mov rdi, rax
    call wp_filter_kses
    mov rdi, rax
    call zval_str
    add rsp, 8
    ret

; ============================================================================
; kses_init_filters(void) -> void
; source: wp-includes/default-filters.php:28,33-35
; ============================================================================
global kses_init_filters
kses_init_filters:
    sub rsp, 8
    cmp qword [g_allowedtags], 0
    jne .hook
    call wp_kses_init
.hook:
    lea rdi, [s_hk_pre_comment_content]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    mov rcx, 1
    call add_filter

    lea rdi, [s_hk_pre_comment_author]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    mov rcx, 1
    call add_filter

    lea rdi, [s_hk_pre_comment_email]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    mov rcx, 1
    call add_filter

    lea rdi, [s_hk_pre_comment_url]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    mov rcx, 1
    call add_filter

    add rsp, 8
    ret

; ============================================================================
; kses_remove_filters(void) -> void
; source: wp-includes/default-filters.php:28,33-35
; ============================================================================
global kses_remove_filters
kses_remove_filters:
    sub rsp, 8
    lea rdi, [s_hk_pre_comment_content]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    call remove_filter

    lea rdi, [s_hk_pre_comment_author]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    call remove_filter

    lea rdi, [s_hk_pre_comment_email]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    call remove_filter

    lea rdi, [s_hk_pre_comment_url]
    call str_from_cstr
    mov rdi, rax
    lea rsi, [_kses_hook_filter_cb]
    mov rdx, 10
    call remove_filter

    add rsp, 8
    ret
