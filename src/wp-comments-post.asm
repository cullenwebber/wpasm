; ============================================================================
; src/wp-comments-post.asm — WPASM 1.5.2 (Patched) wp-comments-post.php
; Ported from reference/wp-patched/wp-comments-post.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_COMMENTS_ROOT
%include "wp_api.inc"

section .rodata

; POST / SERVER / DB keys
k_comment_post_ID:      db "comment_post_ID", 0
k_author:               db "author", 0
k_email:                db "email", 0
k_url:                  db "url", 0
k_comment:              db "comment", 0
k_redirect_to:          db "redirect_to", 0
k_HTTP_REFERER:         db "HTTP_REFERER", 0
k_post_status:          db "post_status", 0
k_comment_status:       db "comment_status", 0
k_comment_author:       db "comment_author", 0
k_comment_author_email: db "comment_author_email", 0
k_comment_author_url:   db "comment_author_url", 0
k_comment_content:      db "comment_content", 0
k_comment_type:         db "comment_type", 0
k_user_ID:              db "user_ID", 0

; Status & option strings
s_closed:               db "closed", 0
s_draft:                db "draft", 0
opt_comment_reg:        db "comment_registration", 0
opt_req_name_email:     db "require_name_email", 0

; Action hooks
act_comment_not_found:  db "comment_id_not_found", 0
act_comment_closed:     db "comment_closed", 0
act_comment_on_draft:   db "comment_on_draft", 0

; Error messages (exact WP 1.5.2 strings passed through __())
msg_comments_closed:    db "Sorry, comments are closed for this item.", 0
msg_must_login:         db "Sorry, you must be logged in to post a comment.", 0
msg_fill_required:      db "Error: please fill the required fields (name, email).", 0
msg_valid_email:        db "Error: please enter a valid email address.", 0
msg_type_comment:       db "Error: please type a comment.", 0

; Cookie prefixes
pfx_c_author:           db "comment_author_", 0
pfx_c_email:            db "comment_author_email_", 0
pfx_c_url:              db "comment_author_url_", 0

; Headers & date format
hdr_expires:            db "Expires: Wed, 11 Jan 1984 05:00:00 GMT", 0
hdr_lastmod_pfx:        db "Last-Modified: ", 0
hdr_gmt_sfx:            db " GMT", 0
fmt_http_date:          db "D, d M Y H:i:s", 0
hdr_cache_ctrl:         db "Cache-Control: no-cache, must-revalidate, max-age=0", 0
hdr_pragma:             db "Pragma: no-cache", 0

; SQL fragments
sql_sel_status_1:       db "SELECT post_status, comment_status FROM ", 0
sql_sel_status_2:       db " WHERE ID = '", 0
sql_quote_end:          db "'", 0

section .text

; Internal helper: _wcp_arr_str(PhpArray *arr, const char *key_cstr) -> Str*
_wcp_arr_str:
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

; Internal helper: _wcp_die_i18n(const char *msg_cstr) — translates, echoes, aborts request
_wcp_die_i18n:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call http_echo
    xor edi, edi
    call wp_die_abort
    add rsp, 8
    ret

; Internal helper: _wcp_do_action_id(const char *tag_cstr, int64_t post_id)
_wcp_do_action_id:
    push rbx
    sub rsp, 16
    mov rbx, rdi
    mov rdi, rsi
    call zval_int
    mov [rsp + 0], rax
    mov rdi, rbx
    call str_from_cstr
    mov rdi, rax
    mov rsi, rsp
    mov edx, 1
    call do_action
    add rsp, 16
    pop rbx
    ret

; Internal helper: _wcp_set_comment_cookie(const char *pfx_cstr, Str *slashed_val, int64_t expire)
_wcp_set_comment_cookie:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi                ; pfx_cstr
    mov r13, rsi                ; slashed_val
    mov rbx, rdx                ; expire

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov rsi, r12
    call buf_append_cstr
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .no_hash
    mov rdi, rsp
    call buf_append_str
.no_hash:
    mov rdi, rsp
    call buf_to_str
    mov r12, rax                ; cookie name Str*

    mov rdi, r13
    call str_stripslashes
    mov rsi, rax                ; unslashed cookie value
    mov rdi, r12                ; name
    mov rdx, rbx                ; expire
    mov rcx, [g_cookiepath]     ; path
    xor r8d, r8d                ; domain = NULL
    xor r9d, r9d                ; secure = 0
    call http_setcookie

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; wp_comments_post_handler(void) -> void
; source: wp-comments-post.php:1-64 (PATCHED)
; ============================================================================
global wp_comments_post_handler
wp_comments_post_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=comment_post_ID, [40]=author, [48]=email,
    ;        [56]=url, [64]=content, [72]=comment_type, [80]=expire
    sub rsp, 96

    ; $comment_post_ID = (int) $_POST['comment_post_ID'];
    mov rdi, [g_POST]
    lea rsi, [k_comment_post_ID]
    call _wcp_arr_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [rsp + 32], rax
    mov r12, rax

    ; $status = $wpdb->get_row("SELECT post_status, comment_status FROM $wpdb->posts WHERE ID = '$comment_post_ID'");
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [sql_sel_status_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [sql_sel_status_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [sql_quote_end]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov r13, rax                ; $status

    ; if ( empty($status->comment_status) )
    test r13, r13
    jz .not_found
    mov rdi, r13
    lea rsi, [k_comment_status]
    call _wcp_arr_str
    mov r14, rax                ; comment_status
    cmp qword [r14 + STR_LEN], 0
    je .not_found

    ; elseif ( 'closed' == $status->comment_status )
    lea rdi, [s_closed]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .is_closed

    ; elseif ( 'draft' == $status->post_status )
    mov rdi, r13
    lea rsi, [k_post_status]
    call _wcp_arr_str
    mov r14, rax
    lea rdi, [s_draft]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .is_draft
    jmp .read_fields

.not_found:
    lea rdi, [act_comment_not_found]
    mov rsi, r12
    call _wcp_do_action_id
    xor edi, edi
    call wp_die_abort

.is_closed:
    lea rdi, [act_comment_closed]
    mov rsi, r12
    call _wcp_do_action_id
    lea rdi, [msg_comments_closed]
    call _wcp_die_i18n

.is_draft:
    lea rdi, [act_comment_on_draft]
    mov rsi, r12
    call _wcp_do_action_id
    xor edi, edi
    call wp_die_abort

.read_fields:
    ; Trim POST fields
    mov rdi, [g_POST]
    lea rsi, [k_author]
    call _wcp_arr_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 40], rax

    mov rdi, [g_POST]
    lea rsi, [k_email]
    call _wcp_arr_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 48], rax

    mov rdi, [g_POST]
    lea rsi, [k_url]
    call _wcp_arr_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 56], rax

    mov rdi, [g_POST]
    lea rsi, [k_comment]
    call _wcp_arr_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 64], rax

    ; Logged-in check
    call get_currentuserinfo
    cmp qword [g_user_ID], 0
    je .not_logged_in

    ; Logged-in user overrides author/email/url with addslashes($user_*)
    mov rdi, [g_user_identity]
    call str_addslashes
    mov [rsp + 40], rax
    mov rdi, [g_user_email]
    call str_addslashes
    mov [rsp + 48], rax
    mov rdi, [g_user_url]
    call str_addslashes
    mov [rsp + 56], rax
    jmp .after_auth

.not_logged_in:
    lea rdi, [opt_comment_reg]
    call str_from_cstr
    mov rdi, rax
    call get_option
    test rax, rax
    jz .after_auth
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .after_auth
    lea rdi, [msg_must_login]
    call _wcp_die_i18n

.after_auth:
    call str_empty
    mov [rsp + 72], rax         ; $comment_type = ''

    ; if ( get_settings('require_name_email') && !$user_ID )
    cmp qword [g_user_ID], 0
    jne .chk_content
    lea rdi, [opt_req_name_email]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .chk_content
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .chk_content

    mov r14, [rsp + 40]         ; author
    mov r15, [rsp + 48]         ; email
    cmp qword [r15 + STR_LEN], 6
    jb .err_req
    cmp qword [r14 + STR_LEN], 0
    je .err_req
    mov rdi, r15
    call is_email
    test rax, rax
    jnz .chk_content
    lea rdi, [msg_valid_email]
    call _wcp_die_i18n
.err_req:
    lea rdi, [msg_fill_required]
    call _wcp_die_i18n

.chk_content:
    mov rax, [rsp + 64]
    cmp qword [rax + STR_LEN], 0
    jne .build_commentdata
    lea rdi, [msg_type_comment]
    call _wcp_die_i18n

.build_commentdata:
    call arr_new
    mov rbx, rax                ; $commentdata

    mov rdi, [rsp + 32]
    call zval_int
    mov rdi, rbx
    lea rsi, [k_comment_post_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 40]
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_author]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 48]
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_author_email]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 56]
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_author_url]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 64]
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_content]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 72]
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_type]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [g_user_ID]
    call zval_int
    mov rdi, rbx
    lea rsi, [k_user_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    call wp_new_comment

    ; Set commenter cookies (time() + 30000000)
    call rt_time
    add rax, 30000000
    mov [rsp + 80], rax

    lea rdi, [pfx_c_author]
    mov rsi, [rsp + 40]
    mov rdx, [rsp + 80]
    call _wcp_set_comment_cookie

    lea rdi, [pfx_c_email]
    mov rsi, [rsp + 48]
    mov rdx, [rsp + 80]
    call _wcp_set_comment_cookie

    lea rdi, [pfx_c_url]
    mov rsi, [rsp + 56]
    mov rdx, [rsp + 80]
    call _wcp_set_comment_cookie

    ; Send cache-control headers (lines 55-58)
    lea rdi, [hdr_expires]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header

    ; Last-Modified: gmdate('D, d M Y H:i:s') . ' GMT'
    call rt_time
    mov r14, rax
    lea rdi, [fmt_http_date]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    call rt_gmdate
    mov r15, rax

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [hdr_lastmod_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [hdr_gmt_sfx]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header

    lea rdi, [hdr_cache_ctrl]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header

    lea rdi, [hdr_pragma]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    xor edx, edx
    call http_header

    ; $location = empty($_POST['redirect_to']) ? stripslashes($_SERVER['HTTP_REFERER']) : stripslashes($_POST['redirect_to']);
    mov rdi, [g_POST]
    lea rsi, [k_redirect_to]
    call _wcp_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .have_loc
    mov rdi, [g_SERVER]
    lea rsi, [k_HTTP_REFERER]
    call _wcp_arr_str
.have_loc:
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wp_redirect

    xor edi, edi
    call wp_die_abort

    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
