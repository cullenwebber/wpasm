; ============================================================================
; src/wp-trackback.asm — WPASM 1.5.2 (Patched) wp-trackback.php
; Ported from reference/wp-patched/wp-trackback.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_COMMENTS_ROOT
%include "wp_api.inc"

section .rodata

; Keys & option names
k_tb_id:                db "tb_id", 0
k_REQUEST_URI:          db "REQUEST_URI", 0
k_PATH_INFO:            db "PATH_INFO", 0
k_url:                  db "url", 0
k_title:                db "title", 0
k_excerpt:              db "excerpt", 0
k_blog_name:            db "blog_name", 0
k_charset:              db "charset", 0
k_ID:                   db "ID", 0
k_comment_post_ID:      db "comment_post_ID", 0
k_comment_author:       db "comment_author", 0
k_comment_author_email: db "comment_author_email", 0
k_comment_author_url:   db "comment_author_url", 0
k_comment_content:      db "comment_content", 0
k_comment_type:         db "comment_type", 0
opt_blog_charset:       db "blog_charset", 0

; XML & headers
hdr_ct_xml_pfx:         db "Content-Type: text/xml; charset=", 0
xml_err_1:              db '<?xml version="1.0" encoding="utf-8"?>', 10, "<response>", 10, "<error>1</error>", 10, "<message>", 0
xml_err_2:              db "</message>", 10, "</response>", 0
xml_ok:                 db '<?xml version="1.0" encoding="utf-8"?>', 10, "<response>", 10, "<error>0</error>", 10, "</response>", 0

; Error messages (exact WP 1.5.2 strings)
msg_need_id:            db "I really need an ID for this to work.", 0
msg_tb_closed:          db "Sorry, trackbacks are closed for this item.", 0
msg_tb_dupe:            db "We already have a ping from that URI for this post.", 0

; Constants & patterns
s_slash:                db "/", 0
s_comma:                db ",", 0
s_comma_sp:             db ", ", 0
s_def_charset:          db "ASCII, UTF-8, ISO-8859-1, JIS, EUC-JP, SJIS", 0
s_open:                 db "open", 0
s_dots:                 db "...", 0
s_strong_open:          db "<strong>", 0
s_strong_close_nl:      db "</strong>", 10, 10, 0
s_trackback:            db "trackback", 0
act_trackback_post:     db "trackback_post", 0

; PATCHED charset whitelist regex (explicitly rejects UTF-7)
re_valid_charset:       db "/^(ASCII|UTF-8|ISO-8859-[0-9]{1,2}|JIS|EUC-JP|SJIS|SHIFT_JIS|WINDOWS-125[0-8]|CP125[0-8]|KOI8-R|BIG5|GB2312|GBK|EUC-KR)$/", 0

; SQL fragments
sql_ping_1:             db "SELECT ping_status FROM ", 0
sql_ping_2:             db " WHERE ID = ", 0
sql_dupe_1:             db "SELECT * FROM ", 0
sql_dupe_2:             db " WHERE comment_post_ID = '", 0
sql_dupe_3:             db "' AND comment_author_url = '", 0
sql_quote_end:          db "'", 0

section .text

; Internal helper: _tb_arr_str(PhpArray *arr, const char *key_cstr) -> Str*
_tb_arr_str:
    sub rsp, 8
    test rdi, rdi
    jz .empty
    call arr_get_cstr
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

; Internal helper: _tb_send_xml_ct_header(void)
_tb_send_xml_ct_header:
    sub rsp, BUF_SIZE + 8
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [hdr_ct_xml_pfx]
    call buf_append_cstr
    lea rdi, [opt_blog_charset]
    call str_from_cstr
    mov rdi, rax
    call get_option
    test rax, rax
    jz .no_cs
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.no_cs:
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header
    add rsp, BUF_SIZE + 8
    ret

; ============================================================================
; trackback_response(int64_t error, Str *error_message) -> void
; source: wp-trackback.php:10-25
; ============================================================================
global trackback_response
trackback_response:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; error
    mov r12, rsi                ; error_message Str*

    call _tb_send_xml_ct_header

    test rbx, rbx
    jz .ok

    lea rdi, [xml_err_1]
    call http_echo_cstr
    test r12, r12
    jz .no_msg
    mov rdi, r12
    call http_echo
.no_msg:
    lea rdi, [xml_err_2]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.ok:
    lea rdi, [xml_ok]
    call http_echo_cstr
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_trackback_handler(void) -> void
; source: wp-trackback.php:1-109 (PATCHED: charset whitelist, (int) $tb_id, wpdb_escape)
; ============================================================================
global wp_trackback_handler
wp_trackback_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=tb_id, [40]=tb_url, [48]=title,
    ;        [56]=excerpt, [64]=blog_name, [72]=charset
    sub rsp, 80

    ; if ( empty($doing_trackback) ) { $doing_trackback = true; $tb = true; require_once('wp-blog-header.php'); }
    ; When wp_blog_header runs with g_tb=1, it dispatches back into wp_trackback_handler
    ; with WPQ_QUERY != 0 and then calls wp_die_abort. On that inner call (or when entered
    ; via /?p=1&tb=1), skip wp_blog_header and execute the trackback body directly.
    cmp qword [g_wp_query + WPQ_QUERY], 0
    jne .after_header
    cmp qword [g_tb], 0
    jne .after_header
    mov qword [g_tb], 1
    ; Unset PATH_INFO before wp_blog_header so /wp-trackback.php/<id> does not trigger
    ; wp_blog_header's PATH_INFO 404 rewrite block (matching PHP 4.4 cgi.fix_pathinfo=1).
    cmp qword [g_SERVER], 0
    je .call_bh
    lea rdi, [k_PATH_INFO]
    call str_from_cstr
    mov rdi, [g_SERVER]
    mov rsi, rax
    call arr_unset_str
.call_bh:
    call wp_blog_header
.after_header:

    ; Determine $tb_id (lines 30-35)
    mov rdi, [g_GET]
    lea rsi, [k_tb_id]
    call _tb_arr_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .have_tb_id

    ; Fallback: last '/' segment of $_SERVER['REQUEST_URI']
    mov rdi, [g_SERVER]
    lea rsi, [k_REQUEST_URI]
    call _tb_arr_str
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r12, rax
    mov rcx, [r12 + ARR_COUNT]
    test rcx, rcx
    jz .zero_tb_id
    dec rcx
    mov rdi, r12
    mov rsi, rcx
    call arr_get_int
    test rax, rax
    jz .zero_tb_id
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    jmp .have_tb_id
.zero_tb_id:
    xor eax, eax
.have_tb_id:
    mov [rsp + 32], rax

    ; Read & stripslashes POST fields (lines 37-41)
    mov rdi, [g_POST]
    lea rsi, [k_url]
    call _tb_arr_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 40], rax         ; tb_url

    mov rdi, [g_POST]
    lea rsi, [k_title]
    call _tb_arr_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 48], rax         ; title

    mov rdi, [g_POST]
    lea rsi, [k_excerpt]
    call _tb_arr_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 56], rax         ; excerpt

    mov rdi, [g_POST]
    lea rsi, [k_blog_name]
    call _tb_arr_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 64], rax         ; blog_name

    mov rdi, [g_POST]
    lea rsi, [k_charset]
    call _tb_arr_str
    mov rdi, rax
    call str_stripslashes
    mov rbx, rax                ; raw charset

    ; PATCHED charset whitelist (lines 43-55): rejects UTF-7
    cmp qword [rbx + STR_LEN], 0
    je .use_def_cs

    mov rdi, rbx
    xor esi, esi
    call str_trim
    mov rdi, rax
    call str_toupper
    mov rbx, rax

    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call str_explode
    mov r12, [rax + ARR_HEAD]   ; entry cursor

    call arr_new
    mov r13, rax                ; $valid_charsets

    lea rdi, [re_valid_charset]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r14, rax                ; compiled whitelist regex

.cs_loop:
    test r12, r12
    jz .cs_done
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r15, rax
    mov rdi, r14
    mov rsi, r15
    xor edx, edx
    call regex_match
    test rax, rax
    jz .cs_next
    mov rdi, r15
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
.cs_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .cs_loop

.cs_done:
    cmp qword [r13 + ARR_COUNT], 0
    je .use_def_cs
    lea rdi, [s_comma_sp]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    call str_implode
    mov [rsp + 72], rax
    jmp .after_cs

.use_def_cs:
    lea rdi, [s_def_charset]
    call str_from_cstr
    mov [rsp + 72], rax

.after_cs:
    ; if ( is_single() || is_page() ) $tb_id = $posts[0]->ID;
    xor edi, edi
    call is_single
    test rax, rax
    jnz .from_posts0
    xor edi, edi
    call is_page
    test rax, rax
    jz .chk_tb_id
.from_posts0:
    mov qword [rsp + 32], 0
    mov rdi, [g_posts]
    test rdi, rdi
    jz .chk_tb_id
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .chk_tb_id
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .p0_arr
    cmp qword [rax + ZVAL_TYPE], Z_OBJ
    jne .chk_tb_id
.p0_arr:
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [k_ID]
    call _tb_arr_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 32], rax

.chk_tb_id:
    ; if ( !$tb_id ) trackback_response(1, 'I really need an ID for this to work.');
    cmp qword [rsp + 32], 0
    jne .chk_empty_req
    lea rdi, [msg_need_id]
    call str_from_cstr
    mov rdi, 1
    mov rsi, rax
    call trackback_response

.chk_empty_req:
    ; if (empty($title) && empty($tb_url) && empty($blog_name)) { wp_redirect(get_permalink($tb_id)); exit; }
    mov rax, [rsp + 48]         ; title
    cmp qword [rax + STR_LEN], 0
    jne .chk_valid_tb
    mov rax, [rsp + 40]         ; tb_url
    cmp qword [rax + STR_LEN], 0
    jne .chk_valid_tb
    mov rax, [rsp + 64]         ; blog_name
    cmp qword [rax + STR_LEN], 0
    jne .chk_valid_tb

    mov rdi, [rsp + 32]
    call get_permalink
    mov rdi, rax
    call wp_redirect
    xor edi, edi
    call wp_die_abort

.chk_valid_tb:
    ; if ( !empty($tb_url) && !empty($title) )
    mov rax, [rsp + 40]
    cmp qword [rax + STR_LEN], 0
    je .done
    mov rax, [rsp + 48]
    cmp qword [rax + STR_LEN], 0
    je .done

    call _tb_send_xml_ct_header

    ; $pingstatus = $wpdb->get_var("SELECT ping_status FROM $wpdb->posts WHERE ID = $tb_id");
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_ping_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_ping_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .tb_closed
    mov rbx, rax
    lea rdi, [s_open]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .tb_is_open
.tb_closed:
    lea rdi, [msg_tb_closed]
    call str_from_cstr
    mov rdi, 1
    mov rsi, rax
    call trackback_response

.tb_is_open:
    ; $title = wp_specialchars(strip_tags($title)); truncate > 250 -> substr(0,250).'...'
    mov rdi, [rsp + 48]
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r12, rax
    cmp qword [r12 + STR_LEN], 250
    jbe .title_ok
    mov rdi, r12
    xor esi, esi
    mov edx, 250
    mov ecx, 1
    call str_substr
    mov r12, rax
    lea rdi, [s_dots]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov r12, rax
.title_ok:

    ; $excerpt = strip_tags($excerpt); truncate > 255 -> substr(0,252).'...'
    mov rdi, [rsp + 56]
    xor esi, esi
    call str_strip_tags
    mov r13, rax
    cmp qword [r13 + STR_LEN], 255
    jbe .excerpt_ok
    mov rdi, r13
    xor esi, esi
    mov edx, 252
    mov ecx, 1
    call str_substr
    mov r13, rax
    lea rdi, [s_dots]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_concat
    mov r13, rax
.excerpt_ok:

    ; Duplicate check (PATCHED: wpdb_escape($tb_url))
    mov rdi, [rsp + 40]
    call wpdb_escape
    mov r14, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_dupe_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_dupe_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [sql_dupe_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_quote_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .not_dupe
    cmp qword [rax + ARR_COUNT], 0
    je .not_dupe
    lea rdi, [msg_tb_dupe]
    call str_from_cstr
    mov rdi, 1
    mov rsi, rax
    call trackback_response

.not_dupe:
    ; Build "<strong>$title</strong>\n\n$excerpt"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_strong_open]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_strong_close_nl]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call str_addslashes
    mov r15, rax                ; comment_content

    ; Build $commentdata
    call arr_new
    mov rbx, rax

    mov rdi, [rsp + 32]
    call zval_int
    mov rdi, rbx
    lea rsi, [k_comment_post_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 64]         ; blog_name
    call str_addslashes
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_author]
    mov rdx, rax
    call arr_set_cstr

    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_author_email]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 40]         ; tb_url
    call str_addslashes
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_author_url]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15                ; comment_content
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_content]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_trackback]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_type]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    call wp_new_comment

    ; do_action('trackback_post', $wpdb->insert_id)
    sub rsp, 16
    mov rdi, [g_wpdb + WPDB_INSERT_ID]
    call zval_int
    mov [rsp + 0], rax
    lea rdi, [act_trackback_post]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rsp
    mov edx, 1
    call do_action
    add rsp, 16

    ; trackback_response(0)
    xor edi, edi
    xor esi, esi
    call trackback_response

.done:
    add rsp, 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
