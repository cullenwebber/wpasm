; ============================================================================
; src/wp-includes/rss-functions.asm — WPASM 1.5.2 MagpieRSS 0.51 + fetch_rss
; Ported from reference/wp-patched/wp-includes/rss-functions.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_RSS
%include "admin_internal.inc"

; Internal parser state struct (128 bytes)
%define MP_OBJ          0       ; PhpArray* (MagpieRSS object properties)
%define MP_CUR_ITEM     8       ; PhpArray*
%define MP_ITEMS        16      ; PhpArray*
%define MP_CHANNEL      24      ; PhpArray*
%define MP_TEXTINPUT    32      ; PhpArray*
%define MP_IMAGE        40      ; PhpArray*
%define MP_FEED_TYPE    48      ; Str* ("RSS" / "Atom" / NULL)
%define MP_FEED_VER     56      ; Str*
%define MP_STACK        64      ; PhpArray*
%define MP_INCHANNEL    72      ; int64_t
%define MP_INITEM       80      ; int64_t
%define MP_INCONTENT    88      ; Str* (NULL if false)
%define MP_INTEXTINPUT  96      ; int64_t
%define MP_INIMAGE      104     ; int64_t
%define MP_CUR_NS       112     ; Str* (NULL if false)
%define MP_ERROR        120     ; Str* (NULL if none)
%define MP_SIZE         128

section .rodata
DEFSTR s_rss_RSS,           "RSS"
DEFSTR s_rss_Atom,          "Atom"
DEFSTR s_rss_10,            "1.0"
DEFSTR s_rss_rdf,           "rdf"
DEFSTR s_rss_rss,           "rss"
DEFSTR s_rss_feed,          "feed"
DEFSTR s_rss_version,       "version"
DEFSTR s_rss_channel,       "channel"
DEFSTR s_rss_item,          "item"
DEFSTR s_rss_entry,         "entry"
DEFSTR s_rss_rdf_about,     "rdf:about"
DEFSTR s_rss_about,         "about"
DEFSTR s_rss_textinput,     "textinput"
DEFSTR s_rss_image,         "image"
DEFSTR s_rss_content,       "content"
DEFSTR s_rss_atom_content,  "atom_content"
DEFSTR s_rss_summary,       "summary"
DEFSTR s_rss_info,          "info"
DEFSTR s_rss_title,         "title"
DEFSTR s_rss_tagline,       "tagline"
DEFSTR s_rss_copyright,     "copyright"
DEFSTR s_rss_link,          "link"
DEFSTR s_rss_link_u,        "link_"
DEFSTR s_rss_rel,           "rel"
DEFSTR s_rss_alternate,     "alternate"
DEFSTR s_rss_href,          "href"
DEFSTR s_rss_description,   "description"
DEFSTR s_rss_descripton,    "descripton"
DEFSTR s_rss_encoded,       "encoded"
DEFSTR s_rss_items,         "items"
DEFSTR s_rss_feed_type,     "feed_type"
DEFSTR s_rss_feed_version,  "feed_version"
DEFSTR s_rss_etag,          "etag"
DEFSTR s_rss_last_modified, "last_modified"
DEFSTR s_rss_from_cache,    "from_cache"
DEFSTR s_rss_ERROR,         "ERROR"
DEFSTR s_rss_MagpieRSS,     "MagpieRSS"
DEFSTR s_rss_colon,         ":"
DEFSTR s_rss_colsp,         ": "
DEFSTR s_rss_uscore,        "_"
DEFSTR s_rss_ETag,          "ETag"
DEFSTR s_rss_LastMod,       "Last-Modified"
DEFSTR s_rss_IfNoneMatch,   "If-None-Match"
DEFSTR s_rss_IfLastMod,     "If-Last-Modified"
DEFSTR s_rss_HIT,           "HIT"
DEFSTR s_rss_STALE,         "STALE"
DEFSTR s_rss_MISS,          "MISS"
DEFSTR s_rss_pfx,           "rss_"
DEFSTR s_rss_ts_sfx,        "_ts"
DEFSTR s_rss_no,            "no"
DEFSTR s_rss_empty,         ""
DEFSTR s_rss_ua_pfx,        "WPASM/"
DEFSTR s_rss_xml_err,       "XML parse error"
DEFSTR s_rss_lt,            "<"
DEFSTR s_rss_lt_sl,         "</"
DEFSTR s_rss_gt,            ">"
DEFSTR s_rss_sp_sl_gt,      " />"
DEFSTR s_rss_sp,            " "
DEFSTR s_rss_eq_q,          '="'
DEFSTR s_rss_q,             '"'

DEFSTR s_rss_sql_chk1,      "SELECT option_name FROM "
DEFSTR s_rss_sql_chk2,      " WHERE option_name = '"
DEFSTR s_rss_sql_chk3,      "'"

DEFSTR s_rss_re_w3c,        "/(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(:(\d{2}))?(?:([-+])(\d{2}):?(\d{2})|(Z))?/"
DEFSTR s_rss_Z,             "Z"
DEFSTR s_rss_plus,          "+"

DEFSTR s_rss_ul_o,          "<ul>"
DEFSTR s_rss_ul_c,          "</ul>"
DEFSTR s_rss_li_o,          "<li>", 10, "<a href='"
DEFSTR s_rss_li_m,          "' title='"
DEFSTR s_rss_li_m2,         "'>"
DEFSTR s_rss_li_c,          "</a><br />", 10, "</li>", 10
DEFSTR s_rss_down,          "an error has occured the feed is probably down, try again later."

align 8
mp_content_constructs:
    dq s_rss_content, s_rss_summary, s_rss_info, s_rss_title, s_rss_tagline, s_rss_copyright, 0

section .text

; Internal helper: check if Str* rdi is in mp_content_constructs -> 1/0
_mp_is_content_construct:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea r12, [mp_content_constructs]
.loop:
    mov rsi, [r12]
    test rsi, rsi
    jz .no
    mov rdi, rbx
    call str_eq
    test rax, rax
    jnz .yes
    add r12, 8
    jmp .loop
.yes:
    mov rax, 1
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

; Internal helper: concat text into arr[key]
; rdi = PhpArray* arr, rsi = Str* key, rdx = Str* text
_mp_arr_concat:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, rbx
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .set_new
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov r13, rax
.set_new:
    mov rdi, r13
    call zval_str
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: concat text into arr[ns][key]
; rdi = PhpArray* arr, rsi = Str* ns, rdx = Str* key, rcx = Str* text
_mp_arr_ns_concat:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx

    mov rdi, rbx
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .mk_sub
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .mk_sub
    mov rdi, [rax + ZVAL_VAL]
    jmp .have_sub
.mk_sub:
    call arr_new
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    pop rdi
.have_sub:
    mov rsi, r13
    mov rdx, r14
    call _mp_arr_concat
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: append_content(MP* st, Str* text)
_mp_append_content:
    push rbx
    mov rbx, rdi
    mov rdx, rsi                ; text
    mov rsi, [rbx + MP_INCONTENT]
    test rsi, rsi
    jz .done
    cmp qword [rbx + MP_INITEM], 0
    je .chk_ch
    mov rdi, [rbx + MP_CUR_ITEM]
    call _mp_arr_concat
    jmp .done
.chk_ch:
    cmp qword [rbx + MP_INCHANNEL], 0
    je .done
    mov rdi, [rbx + MP_CHANNEL]
    call _mp_arr_concat
.done:
    pop rbx
    ret

; Internal helper: append(MP* st, Str* el, Str* text)
_mp_append:
    push rbx
    mov rbx, rdi
    test rsi, rsi
    jz .done
    cmp qword [rsi + STR_LEN], 0
    je .done
    mov rax, [rbx + MP_CUR_NS]
    test rax, rax
    jz .no_ns
    cmp qword [rax + STR_LEN], 0
    je .no_ns
    ; Namespaced append
    mov rcx, rdx                ; text
    mov rdx, rsi                ; el
    mov rsi, rax                ; ns
    cmp qword [rbx + MP_INITEM], 0
    je .ns_ch
    mov rdi, [rbx + MP_CUR_ITEM]
    call _mp_arr_ns_concat
    jmp .done
.ns_ch:
    cmp qword [rbx + MP_INCHANNEL], 0
    je .ns_ti
    mov rdi, [rbx + MP_CHANNEL]
    call _mp_arr_ns_concat
    jmp .done
.ns_ti:
    cmp qword [rbx + MP_INTEXTINPUT], 0
    je .ns_img
    mov rdi, [rbx + MP_TEXTINPUT]
    call _mp_arr_ns_concat
    jmp .done
.ns_img:
    cmp qword [rbx + MP_INIMAGE], 0
    je .done
    mov rdi, [rbx + MP_IMAGE]
    call _mp_arr_ns_concat
    jmp .done
.no_ns:
    cmp qword [rbx + MP_INITEM], 0
    je .nn_ti
    mov rdi, [rbx + MP_CUR_ITEM]
    call _mp_arr_concat
    jmp .done
.nn_ti:
    cmp qword [rbx + MP_INTEXTINPUT], 0
    je .nn_img
    mov rdi, [rbx + MP_TEXTINPUT]
    call _mp_arr_concat
    jmp .done
.nn_img:
    cmp qword [rbx + MP_INIMAGE], 0
    je .nn_ch
    mov rdi, [rbx + MP_IMAGE]
    call _mp_arr_concat
    jmp .done
.nn_ch:
    cmp qword [rbx + MP_INCHANNEL], 0
    je .done
    mov rdi, [rbx + MP_CHANNEL]
    call _mp_arr_concat
.done:
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:88
; XML start_element callback: void feed_start_element(void* ctx, Str* element, PhpArray* attrs)
; ============================================================================
feed_start_element:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; MP* st
    mov rdi, rsi
    call str_tolower
    mov r12, rax                ; element (lowercase)
    mov r13, rax                ; el = element

    mov rdi, rdx
    xor esi, esi                ; CASE_LOWER
    call arr_change_key_case
    mov r14, rax                ; attrs (lowercase keys)

    ; Check for namespace ':'
    mov rdi, r12
    lea rsi, [s_rss_colon]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jle .no_ns_split
    mov r15, rax
    mov rdi, r12
    xor esi, esi
    mov rdx, r15
    mov rcx, 1
    call str_substr
    push rax                    ; ns
    mov rdi, r12
    lea rsi, [r15 + 1]
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r13, rax                ; el
    pop rax                     ; ns
    mov rdi, rax
    lea rsi, [s_rss_rdf]
    call str_eq
    test rax, rax
    jnz .no_ns_split
    ; Re-extract ns
    mov rdi, r12
    xor esi, esi
    mov rdx, r15
    mov rcx, 1
    call str_substr
    mov [rbx + MP_CUR_NS], rax
.no_ns_split:
    ; If feed_type not set, identify from root element
    cmp qword [rbx + MP_FEED_TYPE], 0
    jne .have_type
    mov rdi, r13
    lea rsi, [s_rss_rdf]
    call str_eq
    test rax, rax
    jz .chk_rss
    lea rax, [s_rss_RSS]
    mov [rbx + MP_FEED_TYPE], rax
    lea rax, [s_rss_10]
    mov [rbx + MP_FEED_VER], rax
    jmp .ret
.chk_rss:
    mov rdi, r13
    lea rsi, [s_rss_rss]
    call str_eq
    test rax, rax
    jz .chk_feed
    lea rax, [s_rss_RSS]
    mov [rbx + MP_FEED_TYPE], rax
    mov rdi, r14
    lea rsi, [s_rss_version_bytes]
    call adm_arr_str
    mov [rbx + MP_FEED_VER], rax
    jmp .ret
.chk_feed:
    mov rdi, r13
    lea rsi, [s_rss_feed]
    call str_eq
    test rax, rax
    jz .ret
    lea rax, [s_rss_Atom]
    mov [rbx + MP_FEED_TYPE], rax
    mov rdi, r14
    lea rsi, [s_rss_version_bytes]
    call adm_arr_str
    mov [rbx + MP_FEED_VER], rax
    mov qword [rbx + MP_INCHANNEL], 1
    jmp .ret

.have_type:
    ; channel
    mov rdi, r13
    lea rsi, [s_rss_channel]
    call str_eq
    test rax, rax
    jz .chk_item
    mov qword [rbx + MP_INCHANNEL], 1
    jmp .ret
.chk_item:
    mov rdi, r13
    lea rsi, [s_rss_item]
    call str_eq
    test rax, rax
    jnz .is_item
    mov rdi, r13
    lea rsi, [s_rss_entry]
    call str_eq
    test rax, rax
    jz .chk_ti
.is_item:
    mov qword [rbx + MP_INITEM], 1
    mov rdi, r14
    lea rsi, [s_rss_rdf_about_bytes]
    call adm_arr_isset
    test rax, rax
    jz .ret
    mov rdi, r14
    lea rsi, [s_rss_rdf_about_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    mov rdi, [rbx + MP_CUR_ITEM]
    lea rsi, [s_rss_about]
    mov rdx, rax
    call arr_set_str
    jmp .ret

.chk_ti:
    ; RSS textinput / image in default namespace
    mov rdi, [rbx + MP_FEED_TYPE]
    lea rsi, [s_rss_RSS]
    call str_eq
    test rax, rax
    jz .chk_atom
    cmp qword [rbx + MP_CUR_NS], 0
    jne .push_stack
    mov rdi, r13
    lea rsi, [s_rss_textinput]
    call str_eq
    test rax, rax
    jz .chk_img
    mov qword [rbx + MP_INTEXTINPUT], 1
    jmp .ret
.chk_img:
    mov rdi, r13
    lea rsi, [s_rss_image]
    call str_eq
    test rax, rax
    jz .push_stack
    mov qword [rbx + MP_INIMAGE], 1
    jmp .ret

.chk_atom:
    mov rdi, [rbx + MP_FEED_TYPE]
    lea rsi, [s_rss_Atom]
    call str_eq
    test rax, rax
    jz .push_stack
    ; Atom content constructs
    mov rdi, r13
    call _mp_is_content_construct
    test rax, rax
    jz .chk_incontent
    mov rdi, r13
    lea rsi, [s_rss_content]
    call str_eq
    test rax, rax
    jz .set_incontent
    lea r13, [s_rss_atom_content]
.set_incontent:
    mov [rbx + MP_INCONTENT], r13
    jmp .ret
.chk_incontent:
    cmp qword [rbx + MP_INCONTENT], 0
    je .chk_atom_link
    ; Flatten inline HTML tag inside Atom content
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_rss_lt
    BUF_STR r15, r12
    mov rdi, r14
    call arr_iter_reset
.at_loop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .at_done
    push rax
    BUF_LIT r15, s_rss_sp
    pop rax
    push rax
    BUF_STR r15, [rax + ENTRY_KEY_STR]
    BUF_LIT r15, s_rss_eq_q
    pop rax
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    BUF_STR r15, rax
    BUF_LIT r15, s_rss_q
    jmp .at_loop
.at_done:
    BUF_LIT r15, s_rss_gt
    mov rdi, r15
    call buf_to_str
    mov rdi, rbx
    mov rsi, rax
    call _mp_append_content
    jmp .push_stack

.chk_atom_link:
    mov rdi, r13
    lea rsi, [s_rss_link]
    call str_eq
    test rax, rax
    jz .push_stack
    mov rdi, r14
    lea rsi, [s_rss_rel_bytes]
    call adm_arr_str
    mov r15, rax
    mov rdi, r15
    lea rsi, [s_rss_alternate]
    call str_eq
    test rax, rax
    jz .link_other
    lea r15, [s_rss_link]
    jmp .link_add
.link_other:
    lea rdi, [s_rss_link_u]
    mov rsi, r15
    call str_concat
    mov r15, rax
.link_add:
    mov rdi, r14
    lea rsi, [s_rss_href_bytes]
    call adm_arr_str
    mov rdi, rbx
    mov rsi, r15
    mov rdx, rax
    call _mp_append
    jmp .ret

.push_stack:
    mov rdi, r13
    call zval_str
    mov rdi, [rbx + MP_STACK]
    mov rsi, rax
    call arr_unshift
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:202
; XML cdata callback: void feed_cdata(void* ctx, Str* text)
; ============================================================================
feed_cdata:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; MP* st
    mov r12, rsi                ; text
    cmp qword [rbx + MP_FEED_TYPE], 0
    je .normal
    mov rdi, [rbx + MP_FEED_TYPE]
    lea rsi, [s_rss_Atom]
    call str_eq
    test rax, rax
    jz .normal
    cmp qword [rbx + MP_INCONTENT], 0
    je .normal
    mov rdi, rbx
    mov rsi, r12
    call _mp_append_content
    jmp .done
.normal:
    mov rdi, [rbx + MP_STACK]
    xor esi, esi
    call arr_reverse
    lea rdi, [s_rss_uscore]
    mov rsi, rax
    call str_implode
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call _mp_append
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:214
; XML end_element callback: void feed_end_element(void* ctx, Str* el)
; ============================================================================
feed_end_element:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov rdi, rsi
    call str_tolower
    mov r12, rax

    ; Strip namespace prefix on end tag too if present
    mov rdi, r12
    lea rsi, [s_rss_colon]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jle .chk_end
    lea rsi, [rax + 1]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax

.chk_end:
    mov rdi, r12
    lea rsi, [s_rss_item]
    call str_eq
    test rax, rax
    jnz .end_item
    mov rdi, r12
    lea rsi, [s_rss_entry]
    call str_eq
    test rax, rax
    jz .chk_ti
.end_item:
    mov rdi, [rbx + MP_CUR_ITEM]
    call zval_array
    mov rdi, [rbx + MP_ITEMS]
    mov rsi, rax
    call arr_push
    call arr_new
    mov [rbx + MP_CUR_ITEM], rax
    mov qword [rbx + MP_INITEM], 0
    jmp .clr_ns

.chk_ti:
    cmp qword [rbx + MP_FEED_TYPE], 0
    je .chk_ch
    mov rdi, [rbx + MP_FEED_TYPE]
    lea rsi, [s_rss_RSS]
    call str_eq
    test rax, rax
    jz .chk_atom_end
    cmp qword [rbx + MP_CUR_NS], 0
    jne .chk_ch
    mov rdi, r12
    lea rsi, [s_rss_textinput]
    call str_eq
    test rax, rax
    jz .chk_img
    mov qword [rbx + MP_INTEXTINPUT], 0
    jmp .clr_ns
.chk_img:
    mov rdi, r12
    lea rsi, [s_rss_image]
    call str_eq
    test rax, rax
    jz .chk_ch
    mov qword [rbx + MP_INIMAGE], 0
    jmp .clr_ns

.chk_atom_end:
    mov rdi, [rbx + MP_FEED_TYPE]
    lea rsi, [s_rss_Atom]
    call str_eq
    test rax, rax
    jz .chk_ch
    mov rdi, r12
    call _mp_is_content_construct
    test rax, rax
    jz .chk_ch
    mov qword [rbx + MP_INCONTENT], 0
    jmp .clr_ns

.chk_ch:
    mov rdi, r12
    lea rsi, [s_rss_channel]
    call str_eq
    test rax, rax
    jnz .end_ch
    mov rdi, r12
    lea rsi, [s_rss_feed]
    call str_eq
    test rax, rax
    jz .chk_incontent_end
.end_ch:
    mov qword [rbx + MP_INCHANNEL], 0
    jmp .clr_ns

.chk_incontent_end:
    cmp qword [rbx + MP_INCONTENT], 0
    je .pop_stack
    mov rdi, [rbx + MP_STACK]
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .self_close
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r12
    call str_eq
    test rax, rax
    jz .self_close
    lea rdi, [s_rss_lt_sl]
    mov rsi, r12
    lea rdx, [s_rss_gt]
    call adm_str_cat3
    jmp .app_close
.self_close:
    lea rdi, [s_rss_lt]
    mov rsi, r12
    lea rdx, [s_rss_sp_sl_gt]
    call adm_str_cat3
.app_close:
    mov rdi, rbx
    mov rsi, rax
    call _mp_append_content
.pop_stack:
    mov rdi, [rbx + MP_STACK]
    call arr_shift
.clr_ns:
    mov qword [rbx + MP_CUR_NS], 0
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:38
; PhpArray* magpie_rss_parse(Str* xml_source) -> MagpieRSS object PhpArray*
; ============================================================================
global magpie_rss_parse
magpie_rss_parse:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi                ; xml_source

    mov rdi, MP_SIZE
    call req_calloc
    mov rbx, rax                ; MP* st
    call arr_new
    mov [rbx + MP_OBJ], rax
    call arr_new
    mov [rbx + MP_CUR_ITEM], rax
    call arr_new
    mov [rbx + MP_ITEMS], rax
    call arr_new
    mov [rbx + MP_CHANNEL], rax
    call arr_new
    mov [rbx + MP_TEXTINPUT], rax
    call arr_new
    mov [rbx + MP_IMAGE], rax
    call arr_new
    mov [rbx + MP_STACK], rax

    call xml_parser_create
    mov r13, rax
    mov rdi, r13
    mov rsi, rbx
    call xml_set_user_data
    mov rdi, r13
    lea rsi, [feed_start_element]
    lea rdx, [feed_end_element]
    call xml_set_element_handler
    mov rdi, r13
    lea rsi, [feed_cdata]
    call xml_set_character_data_handler

    mov rdi, r13
    mov rsi, r12
    mov rdx, 1
    call xml_parse
    test rax, rax
    jnz .normalize
    mov rdi, r13
    call xml_get_error_code
    test rax, rax
    jz .normalize
    lea rax, [s_rss_xml_err]
    mov [rbx + MP_ERROR], rax

.normalize:
    ; Normalize Atom <-> RSS fields (rss-functions.php:320)
    cmp qword [rbx + MP_FEED_TYPE], 0
    je .build_obj
    mov rdi, [rbx + MP_FEED_TYPE]
    lea rsi, [s_rss_Atom]
    call str_eq
    test rax, rax
    jz .norm_rss

    ; Atom -> copy tagline to descripton, summary->description, atom_content->content[encoded]
    mov rdi, [rbx + MP_CHANNEL]
    lea rsi, [s_rss_tagline]
    call arr_get_str
    test rax, rax
    jz .atom_items
    mov rdi, [rbx + MP_CHANNEL]
    lea rsi, [s_rss_descripton]
    mov rdx, rax
    call arr_set_str
.atom_items:
    mov r13, [rbx + MP_ITEMS]
    mov rdi, r13
    call arr_iter_reset
.ai_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .build_obj
    mov rdi, [rax + ENTRY_VAL]
    cmp qword [rdi + ZVAL_TYPE], Z_ARRAY
    jne .ai_loop
    mov r14, [rdi + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_rss_summary]
    call arr_get_str
    test rax, rax
    jz .ai_cont
    mov rdi, r14
    lea rsi, [s_rss_description]
    mov rdx, rax
    call arr_set_str
.ai_cont:
    mov rdi, r14
    lea rsi, [s_rss_atom_content]
    call arr_get_str
    test rax, rax
    jz .ai_loop
    mov rdi, rax
    call zval_to_str
    mov rdi, r14
    lea rsi, [s_rss_content]
    lea rdx, [s_rss_encoded]
    mov rcx, rax
    call _mp_arr_ns_concat
    jmp .ai_loop

.norm_rss:
    mov rdi, [rbx + MP_CHANNEL]
    lea rsi, [s_rss_description]
    call arr_get_str
    test rax, rax
    jz .rss_items
    mov rdi, [rbx + MP_CHANNEL]
    lea rsi, [s_rss_tagline]
    mov rdx, rax
    call arr_set_str
.rss_items:
    mov r13, [rbx + MP_ITEMS]
    mov rdi, r13
    call arr_iter_reset
.ri_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .build_obj
    mov rdi, [rax + ENTRY_VAL]
    cmp qword [rdi + ZVAL_TYPE], Z_ARRAY
    jne .ri_loop
    mov r14, [rdi + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_rss_description]
    call arr_get_str
    test rax, rax
    jz .ri_cont
    mov rdi, r14
    lea rsi, [s_rss_summary]
    mov rdx, rax
    call arr_set_str
.ri_cont:
    mov rdi, r14
    lea rsi, [s_rss_content]
    call arr_get_str
    test rax, rax
    jz .ri_loop
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ri_loop
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_rss_encoded]
    call arr_get_str
    test rax, rax
    jz .ri_loop
    mov rdi, r14
    lea rsi, [s_rss_atom_content]
    mov rdx, rax
    call arr_set_str
    jmp .ri_loop

.build_obj:
    mov r13, [rbx + MP_OBJ]
    mov rdi, [rbx + MP_ITEMS]
    call zval_array
    mov rdi, r13
    lea rsi, [s_rss_items]
    mov rdx, rax
    call arr_set_str

    mov rdi, [rbx + MP_CHANNEL]
    call zval_array
    mov rdi, r13
    lea rsi, [s_rss_channel]
    mov rdx, rax
    call arr_set_str

    mov rdi, [rbx + MP_TEXTINPUT]
    call zval_array
    mov rdi, r13
    lea rsi, [s_rss_textinput]
    mov rdx, rax
    call arr_set_str

    mov rdi, [rbx + MP_IMAGE]
    call zval_array
    mov rdi, r13
    lea rsi, [s_rss_image]
    mov rdx, rax
    call arr_set_str

    cmp qword [rbx + MP_FEED_TYPE], 0
    je .no_ft
    mov rdi, [rbx + MP_FEED_TYPE]
    call zval_str
    mov rdi, r13
    lea rsi, [s_rss_feed_type]
    mov rdx, rax
    call arr_set_str
.no_ft:
    cmp qword [rbx + MP_FEED_VER], 0
    je .no_fv
    mov rdi, [rbx + MP_FEED_VER]
    call zval_str
    mov rdi, r13
    lea rsi, [s_rss_feed_version]
    mov rdx, rax
    call arr_set_str
.no_fv:
    cmp qword [rbx + MP_ERROR], 0
    je .done
    mov rdi, [rbx + MP_ERROR]
    call zval_str
    mov rdi, r13
    lea rsi, [s_rss_ERROR]
    mov rdx, rax
    call arr_set_str
.done:
    mov rax, r13
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:655
; Str* rss_cache_set(Str* url, PhpArray* rss)
; ============================================================================
global rss_cache_set
rss_cache_set:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; url
    mov r12, rsi                ; rss PhpArray*

    mov rdi, [rbx + STR_PTR]
    mov rsi, [rbx + STR_LEN]
    call md5_hex
    mov r13, rax                ; md5(url)

    lea rdi, [s_rss_pfx]
    mov rsi, r13
    call str_concat
    mov r14, rax                ; cache_option = 'rss_' . md5

    mov rdi, r14
    lea rsi, [s_rss_ts_sfx]
    call str_concat
    mov r13, rax                ; cache_timestamp = 'rss_' . md5 . '_ts'

    ; Ensure options exist (autoload='no')
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_rss_sql_chk1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_OPTIONS]
    mov rax, [rsp]
    BUF_LIT rax, s_rss_sql_chk2
    mov rax, [rsp]
    BUF_STR rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_rss_sql_chk3
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .chk_ts
    mov rdi, r14
    lea rsi, [s_rss_empty]
    lea rdx, [s_rss_empty]
    lea rcx, [s_rss_no]
    call add_option
.chk_ts:
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_rss_sql_chk1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_OPTIONS]
    mov rax, [rsp]
    BUF_LIT rax, s_rss_sql_chk2
    mov rax, [rsp]
    BUF_STR rax, r13
    mov rax, [rsp]
    BUF_LIT rax, s_rss_sql_chk3
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .do_upd
    mov rdi, r13
    lea rsi, [s_rss_empty]
    lea rdx, [s_rss_empty]
    lea rcx, [s_rss_no]
    call add_option
.do_upd:
    mov rdi, r12
    lea rsi, [s_rss_MagpieRSS]
    call zval_obj
    mov rdi, r14
    mov rsi, rax
    call update_option

    call rt_time
    mov rdi, rax
    call zval_int
    mov rdi, r13
    mov rsi, rax
    call update_option

    mov rax, r14
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:677
; PhpArray* rss_cache_get(Str* url) -> MagpieRSS PhpArray* or NULL
; ============================================================================
global rss_cache_get
rss_cache_get:
    push rbx
    mov rsi, [rdi + STR_LEN]
    mov rdi, [rdi + STR_PTR]
    call md5_hex
    lea rdi, [s_rss_pfx]
    mov rsi, rax
    call str_concat
    mov rdi, rax
    call get_option_zval
    test rax, rax
    jz .miss
    mov rdx, [rax + ZVAL_TYPE]
    cmp rdx, Z_OBJ
    je .ok
    cmp rdx, Z_ARRAY
    je .ok
.miss:
    xor eax, eax
    pop rbx
    ret
.ok:
    mov rax, [rax + ZVAL_VAL]
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:700
; Str* rss_cache_check(Str* url, int64_t max_age) -> "HIT" / "STALE" / "MISS"
; ============================================================================
global rss_cache_check
rss_cache_check:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi                ; max_age
    test rbx, rbx
    jnz .have_age
    mov rbx, 3600
.have_age:
    mov rsi, [rdi + STR_LEN]
    mov rdi, [rdi + STR_PTR]
    call md5_hex
    lea rdi, [s_rss_pfx]
    mov rsi, rax
    lea rdx, [s_rss_ts_sfx]
    call adm_str_cat3
    mov rdi, rax
    call get_option
    test rax, rax
    jz .miss
    cmp qword [rax + STR_LEN], 0
    je .miss
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .miss
    mov r12, rax
    call rt_time
    sub rax, r12                ; age = time() - mtime
    cmp rbx, rax
    jg .hit
    lea rax, [s_rss_STALE]
    jmp .ret
.hit:
    lea rax, [s_rss_HIT]
    jmp .ret
.miss:
    lea rax, [s_rss_MISS]
.ret:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:499
; Snoopy* _fetch_remote_file(Str* url, PhpArray* headers)
; ============================================================================
global _fetch_remote_file
_fetch_remote_file:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; url
    mov r13, rsi                ; headers
    call snoopy_new
    mov rbx, rax

    ; agent = "WPASM/" . g_wp_version
    lea rdi, [s_rss_ua_pfx]
    mov rsi, [g_wp_version]
    test rsi, rsi
    jnz .cat_ua
    lea rsi, [s_rss_empty]
.cat_ua:
    call str_concat
    mov [rbx + SNOOPY_AGENT], rax
    mov qword [rbx + SNOOPY_READ_TIMEOUT], 2
    mov qword [rbx + SNOOPY_FP_TIMEOUT], 2
    mov qword [rbx + SNOOPY_USE_GZIP], 1
    test r13, r13
    jz .do_fetch
    mov [rbx + SNOOPY_RAWHEADERS], r13
.do_fetch:
    mov rdi, rbx
    mov rsi, r12
    call snoopy_fetch
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:514
; PhpArray* _response_to_rss(Snoopy* resp)
; ============================================================================
global _response_to_rss
_response_to_rss:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; Snoopy* resp
    mov rdi, [rbx + SNOOPY_RESULTS]
    test rdi, rdi
    jz .fail
    call magpie_rss_parse
    mov r12, rax
    test r12, r12
    jz .fail
    ; Check ERROR
    mov rdi, r12
    lea rsi, [s_rss_ERROR_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .fail

    ; Extract ETag and Last-Modified headers
    mov r13, [rbx + SNOOPY_HEADERS]
    test r13, r13
    jz .ret_ok
    mov rdi, r13
    call arr_iter_reset
.h_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .ret_ok
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r14, rax
    mov rdi, r14
    lea rsi, [s_rss_colsp]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jle .h_loop
    push rax
    lea rdi, [s_rss_colsp]
    mov rsi, r14
    mov rdx, 2
    call str_explode
    pop rcx
    mov r14, rax
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .h_loop
    mov rdi, rax
    call zval_to_str
    push rax                    ; field
    mov rdi, r14
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .h_pop
    mov rdi, rax
    call zval_to_str
    mov r14, rax                ; val
    pop rax                     ; field
    push rax
    mov rdi, rax
    lea rsi, [s_rss_ETag]
    call str_eq
    test rax, rax
    jz .chk_lm
    mov rdi, r14
    call zval_str
    mov rdi, r12
    lea rsi, [s_rss_etag]
    mov rdx, rax
    call arr_set_str
.chk_lm:
    pop rax
    mov rdi, rax
    lea rsi, [s_rss_LastMod]
    call str_eq
    test rax, rax
    jz .h_loop
    mov rdi, r14
    call zval_str
    mov rdi, r12
    lea rsi, [s_rss_last_modified]
    mov rdx, rax
    call arr_set_str
    jmp .h_loop
.h_pop:
    pop rax
    jmp .h_loop
.ret_ok:
    mov rax, r12
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:372
; PhpArray* fetch_rss(Str* url) -> MagpieRSS PhpArray* or NULL
; ============================================================================
global fetch_rss
fetch_rss:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; url
    test rbx, rbx
    jz .fail
    cmp qword [rbx + STR_LEN], 0
    je .fail

    xor r12d, r12d              ; cached rss
    call arr_new
    mov r13, rax                ; request_headers

    mov rdi, rbx
    mov rsi, 3600               ; MAGPIE_CACHE_AGE
    call rss_cache_check
    mov r14, rax

    mov rdi, r14
    lea rsi, [s_rss_HIT]
    call str_eq
    test rax, rax
    jz .chk_stale
    mov rdi, rbx
    call rss_cache_get
    test rax, rax
    jz .chk_stale
    mov r12, rax
    mov rdi, 1
    call zval_int
    mov rdi, r12
    lea rsi, [s_rss_from_cache]
    mov rdx, rax
    call arr_set_str
    mov rax, r12
    jmp .ret

.chk_stale:
    mov rdi, r14
    lea rsi, [s_rss_STALE]
    call str_eq
    test rax, rax
    jz .do_remote
    mov rdi, rbx
    call rss_cache_get
    mov r12, rax
    test r12, r12
    jz .do_remote
    mov rdi, r12
    lea rsi, [s_rss_etag_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .do_remote
    push rax
    mov rdi, r12
    lea rsi, [s_rss_last_modified_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .pop_remote
    push rax
    mov rdi, [rsp + 8]
    call zval_str
    mov rdi, r13
    lea rsi, [s_rss_IfNoneMatch]
    mov rdx, rax
    call arr_set_str
    pop rdi
    call zval_str
    mov rdi, r13
    lea rsi, [s_rss_IfLastMod]
    mov rdx, rax
    call arr_set_str
    pop rax
    jmp .do_remote
.pop_remote:
    pop rax

.do_remote:
    mov rdi, rbx
    mov rsi, r13
    call _fetch_remote_file
    test rax, rax
    jz .fallback_stale
    mov r14, rax
    cmp qword [r14 + SNOOPY_STATUS], 304
    jne .chk_2xx
    test r12, r12
    jz .fallback_stale
    mov rdi, rbx
    mov rsi, r12
    call rss_cache_set
    mov rax, r12
    jmp .ret
.chk_2xx:
    mov rax, [r14 + SNOOPY_STATUS]
    cmp rax, 200
    jl .fallback_stale
    cmp rax, 300
    jge .fallback_stale
    mov rdi, r14
    call _response_to_rss
    test rax, rax
    jz .fallback_stale
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call rss_cache_set
    mov rax, r12
    jmp .ret

.fallback_stale:
    mov rax, r12
    test rax, rax
    jnz .ret
    ; wp-includes/rss-functions.php:492 calls undefined function error($errormsg),
    ; which aborts PHP 4.4 cleanly with no additional output (display_errors=Off).
    xor edi, edi
    call wp_die_abort
.fail:
    xor eax, eax
.ret:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:772
; int64_t parse_w3cdtf(Str* date_str) -> unix epoch or -1
; ============================================================================
global parse_w3cdtf
parse_w3cdtf:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    mov rbx, rdi
    call arr_new
    mov r12, rax

    lea rdi, [s_rss_re_w3c]
    mov rsi, rbx
    mov rdx, r12
    call regex_match_pat
    test rax, rax
    jz .fail

    ; Extract groups 1..5, 7 (seconds) — note PHP match[6] is ":SS", match[7] is "SS"
    ; Wait: PHP's rss-functions.php:779 literally passes $match[6] (which in PHP becomes 0 via intval(":SS")!).
    ; Check groups 1..5:
    mov rdi, r12
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 0], rax          ; year

    mov rdi, r12
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 8], rax          ; month

    mov rdi, r12
    mov rsi, 3
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 16], rax         ; day

    mov rdi, r12
    mov rsi, 4
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 24], rax         ; hours

    mov rdi, r12
    mov rsi, 5
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov [rsp + 32], rax         ; minutes

    xor eax, eax
    mov rdi, r12
    mov rsi, 7
    call arr_get_int
    test rax, rax
    jz .got_sec
    mov rdi, rax
    call zval_to_int
.got_sec:
    mov rdx, rax                ; seconds
    mov rdi, [rsp + 24]         ; hours
    mov rsi, [rsp + 32]         ; minutes
    mov rcx, [rsp + 8]          ; month
    mov r8, [rsp + 16]          ; day
    mov r9, [rsp + 0]           ; year
    call rt_gmmktime
    mov r13, rax                ; epoch

    ; Timezone offset: check group 11 == 'Z' or group 8 ('+'/'-'), 9 (hr), 10 (min)
    xor r14d, r14d              ; offset
    mov rdi, r12
    mov rsi, 11
    call arr_get_int
    test rax, rax
    jz .chk_tz
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    lea rsi, [s_rss_Z]
    call str_eq
    test rax, rax
    jnz .done_ok
.chk_tz:
    mov rdi, r12
    mov rsi, 8
    call arr_get_int
    test rax, rax
    jz .done_ok
    mov rdi, rax
    call zval_to_str
    mov r15, rax                ; tz_mod
    cmp qword [r15 + STR_LEN], 0
    je .done_ok

    xor ebx, ebx                ; tz_hour
    mov rdi, r12
    mov rsi, 9
    call arr_get_int
    test rax, rax
    jz .tz_m
    mov rdi, rax
    call zval_to_int
    mov rbx, rax
.tz_m:
    xor eax, eax
    mov rdi, r12
    mov rsi, 10
    call arr_get_int
    test rax, rax
    jz .tz_calc
    mov rdi, rax
    call zval_to_int
.tz_calc:
    imul rbx, rbx, 60
    add rbx, rax
    imul r14, rbx, 60           ; offset_secs
    mov rdi, r15
    lea rsi, [s_rss_plus]
    call str_eq
    test rax, rax
    jz .done_ok
    neg r14
.done_ok:
    mov rax, r13
    add rax, r14
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:813
; void wp_rss(Str* url, int64_t num)
; ============================================================================
global wp_rss
wp_rss:
    push rbx
    push r12
    push r13
    mov rbx, rsi                ; num
    call fetch_rss
    test rax, rax
    jz .err
    mov r12, rax
    ECHO_LIT s_rss_ul_o
    mov rdi, r12
    lea rsi, [s_rss_items]
    call arr_get_str
    test rax, rax
    jz .ul_close
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ul_close
    mov rdi, [rax + ZVAL_VAL]
    xor esi, esi
    mov rdx, rbx
    mov rcx, 1
    call arr_slice
    mov r13, rax
    mov rdi, r13
    call arr_iter_reset
.loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .ul_close
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .loop
    mov r12, [rax + ZVAL_VAL]
    ECHO_LIT s_rss_li_o
    mov rdi, r12
    lea rsi, [s_rss_link_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_rss_li_m
    mov rdi, r12
    lea rsi, [s_rss_description_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_rss_li_m2
    mov rdi, r12
    lea rsi, [s_rss_title_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlentities
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_rss_li_c
    jmp .loop
.ul_close:
    ECHO_LIT s_rss_ul_c
    pop r13
    pop r12
    pop rbx
    ret
.err:
    ECHO_LIT s_rss_down
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/rss-functions.php:834
; PhpArray* get_rss(Str* uri, int64_t num)
; ============================================================================
global get_rss
get_rss:
    ; Note: in WP 1.5.2, get_rss calls fetch_rss($url) (undefined var in PHP),
    ; returning false. Faithfully return NULL (0) when uri is empty, else fetch_rss(uri).
    push rbx
    push r12
    push r13
    mov rbx, rsi
    test rbx, rbx
    jnz .have_n
    mov rbx, 5
.have_n:
    test rdi, rdi
    jz .ret_null
    call fetch_rss
    test rax, rax
    jz .ret_null
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_rss_items]
    call arr_get_str
    test rax, rax
    jz .ret_null
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_null
    mov rdi, [rax + ZVAL_VAL]
    xor esi, esi
    mov rdx, rbx
    mov rcx, 1
    call arr_slice
    mov r13, rax
    mov rdi, r13
    call arr_iter_reset
.loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .done
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .loop
    mov r12, [rax + ZVAL_VAL]
    ECHO_LIT s_rss_li_o
    mov rdi, r12
    lea rsi, [s_rss_link_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_rss_li_m
    mov rdi, r12
    lea rsi, [s_rss_description_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_rss_li_m2
    mov rdi, r12
    lea rsi, [s_rss_title_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlentities
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_rss_li_c
    jmp .loop
.done:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
