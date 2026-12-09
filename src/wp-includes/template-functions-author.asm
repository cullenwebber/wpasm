; ============================================================================
; src/wp-includes/template-functions-author.asm
; WPASM 1.5.2 Template Functions — Author
; Source: reference/wp-patched/wp-includes/template-functions-author.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_TF_AUTHOR
%include "wp_api.inc"

section .rodata
s_user_idmode:          db "user_idmode", 0
s_nickname:             db "nickname", 0
s_login:                db "login", 0
s_firstname:            db "firstname", 0
s_lastname:             db "lastname", 0
s_namefl:               db "namefl", 0
s_namelf:               db "namelf", 0
s_user_nickname:        db "user_nickname", 0
s_user_login:           db "user_login", 0
s_user_firstname:       db "user_firstname", 0
s_user_lastname:        db "user_lastname", 0
s_user_nicename:        db "user_nicename", 0
s_user_description:     db "user_description", 0
s_user_email:           db "user_email", 0
s_user_url:             db "user_url", 0
s_user_icq:             db "user_icq", 0
s_user_aim:             db "user_aim", 0
s_user_yim:             db "user_yim", 0
s_user_msn:             db "user_msn", 0
s_ID:                   db "ID", 0
s_post_author:          db "post_author", 0
s_space:                db " ", 0
s_plus:                 db "+", 0
s_the_author_email_flt: db "the_author_email", 0
s_posts_by_fmt:         db "Posts by %s", 0

s_a_href_1:             db '<a href="', 0
s_a_title_2:            db '" title="', 0
s_a_gt_3:               db '">', 0
s_a_close:              db "</a>", 0
s_li_open:              db "<li>", 0
s_li_close:             db "</li>", 0
s_img_1:                db '<img src="', 0
s_img_2:                db '" border="0"', 0
s_img_close:            db " />", 0
s_title_attr:           db ' title="', 0
s_alt_attr:             db ' alt="', 0
s_dquote:               db '"', 0
s_sp_lparen:            db " (", 0
s_rparen:               db ")", 0

; wp_list_authors args
s_optioncount:          db "optioncount", 0
s_exclude_admin:        db "exclude_admin", 0
s_show_fullname:        db "show_fullname", 0
s_hide_empty:           db "hide_empty", 0
s_feed:                 db "feed", 0
s_feed_image:           db "feed_image", 0

; SQL
s_sql_numposts_1:       db "SELECT COUNT(*) FROM ", 0
s_sql_numposts_2:       db " WHERE post_author = '", 0
s_sql_numposts_3:       db "' AND post_status = 'publish'", 0
s_sql_authors_1:        db "SELECT ID, user_nickname, user_firstname, user_lastname, user_nicename from ", 0
s_sql_authors_excl:     db " WHERE user_login <> 'admin' ", 0
s_sql_authors_ord:      db " ORDER BY user_nickname", 0

section .text

; Local helper: _tfa_obj_str(PhpArray *obj, const char *key_cstr) -> Str*
_tfa_obj_str:
    push rbx
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jnz .done
.empty:
    call str_empty
.done:
    pop rbx
    ret

; Local helper: _tfa_obj_int(PhpArray *obj, const char *key_cstr) -> int64_t
_tfa_obj_int:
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

; Local helper: _tfa_str_eq_cstr(Str *s, const char *cstr) -> 1/0
_tfa_str_eq_cstr:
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

; Local helper: _tfa_get_usernumposts(int64_t userid) -> int64_t
; source: wp-includes/functions.php:176
_tfa_get_usernumposts:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_numposts_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_numposts_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_numposts_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .zero
    mov rdi, rax
    mov rsi, 10
    call str_intval
    add rsp, BUF_SIZE
    pop rbx
    ret
.zero:
    xor eax, eax
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:2
; Str* get_the_author(Str *idmode)
; ============================================================================
global get_the_author
get_the_author:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE

    mov r12, rdi                ; idmode
    test r12, r12
    jz .load_mode
    cmp qword [r12 + STR_LEN], 0
    jne .have_mode
.load_mode:
    mov rdi, [g_authordata]
    lea rsi, [s_user_idmode]
    call _tfa_obj_str
    mov r12, rax
.have_mode:
    ; If empty idmode -> user_nickname
    test r12, r12
    jz .do_nick
    cmp qword [r12 + STR_LEN], 0
    je .do_nick

    mov rdi, r12
    lea rsi, [s_nickname]
    call _tfa_str_eq_cstr
    test rax, rax
    jnz .do_nick

    mov rdi, r12
    lea rsi, [s_login]
    call _tfa_str_eq_cstr
    test rax, rax
    jnz .do_login

    mov rdi, r12
    lea rsi, [s_firstname]
    call _tfa_str_eq_cstr
    test rax, rax
    jnz .do_first

    mov rdi, r12
    lea rsi, [s_lastname]
    call _tfa_str_eq_cstr
    test rax, rax
    jnz .do_last

    mov rdi, r12
    lea rsi, [s_namefl]
    call _tfa_str_eq_cstr
    test rax, rax
    jnz .do_fl

    mov rdi, r12
    lea rsi, [s_namelf]
    call _tfa_str_eq_cstr
    test rax, rax
    jnz .do_lf

    ; Unknown idmode returns empty
    call str_empty
    jmp .done

.do_nick:
    mov rdi, [g_authordata]
    lea rsi, [s_user_nickname]
    call _tfa_obj_str
    jmp .done
.do_login:
    mov rdi, [g_authordata]
    lea rsi, [s_user_login]
    call _tfa_obj_str
    jmp .done
.do_first:
    mov rdi, [g_authordata]
    lea rsi, [s_user_firstname]
    call _tfa_obj_str
    jmp .done
.do_last:
    mov rdi, [g_authordata]
    lea rsi, [s_user_lastname]
    call _tfa_obj_str
    jmp .done
.do_fl:
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, [g_authordata]
    lea rsi, [s_user_firstname]
    call _tfa_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, [g_authordata]
    lea rsi, [s_user_lastname]
    call _tfa_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    jmp .done
.do_lf:
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, [g_authordata]
    lea rsi, [s_user_lastname]
    call _tfa_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, [g_authordata]
    lea rsi, [s_user_firstname]
    call _tfa_obj_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str

.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:18
; Str* the_author(Str *idmode, int64_t echo)
; ============================================================================
global the_author
the_author:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi                ; echo
    call get_the_author
    mov rbx, rax
    test r12, r12
    jz .ret
    mov rdi, rbx
    call http_echo
.ret:
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:23-108
; Author field getters & template tags
; ============================================================================
global the_author_description
the_author_description:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_description]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_login
the_author_login:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_login]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_firstname
the_author_firstname:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_firstname]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_lastname
the_author_lastname:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_lastname]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_nickname
the_author_nickname:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_nickname]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_ID
the_author_ID:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_ID]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_email
the_author_email:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_email]
    call _tfa_obj_str
    mov rbx, rax
    lea rdi, [s_the_author_email_flt]
    call str_from_cstr
    push rax
    mov rdi, rbx
    call zval_str
    pop rdi
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_url
the_author_url:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_url]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_icq
the_author_icq:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_icq]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_aim
the_author_aim:
    push rbx
    push r12
    sub rsp, 8
    mov rdi, [g_authordata]
    lea rsi, [s_user_aim]
    call _tfa_obj_str
    mov r12, rax
    lea rdi, [s_space]
    call str_from_cstr
    mov rbx, rax
    lea rdi, [s_plus]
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

global the_author_yim
the_author_yim:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_yim]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

global the_author_msn
the_author_msn:
    push rbx
    mov rdi, [g_authordata]
    lea rsi, [s_user_msn]
    call _tfa_obj_str
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:110
; void the_author_posts(void)
; ============================================================================
global the_author_posts
the_author_posts:
    push rbx
    mov rdi, [g_post]
    lea rsi, [s_post_author]
    call _tfa_obj_int
    mov rdi, rax
    call _tfa_get_usernumposts
    mov rdi, rax
    call str_from_i64
    mov rdi, rax
    call http_echo
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:118
; void the_author_posts_link(Str *idmode)
; ============================================================================
global the_author_posts_link
the_author_posts_link:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24

    mov r12, rdi                ; idmode
    mov rdi, r12
    call get_the_author
    mov r13, rax                ; author display name

    mov rdi, [g_authordata]
    lea rsi, [s_ID]
    call _tfa_obj_int
    mov rbx, rax
    mov rdi, [g_authordata]
    lea rsi, [s_user_nicename]
    call _tfa_obj_str
    xor edi, edi                ; echo = false
    mov rsi, rbx
    mov rdx, rax
    call get_author_link
    mov r14, rax                ; url

    lea rdi, [s_a_href_1]
    call http_echo_cstr
    mov rdi, r14
    call http_echo
    lea rdi, [s_a_title_2]
    call http_echo_cstr

    lea rdi, [s_posts_by_fmt]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    mov rdi, r13
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call zval_str
    mov [rsp], rax
    mov rdi, rbx
    mov rsi, rsp
    mov edx, 1
    call rt_sprintf
    mov rdi, rax
    call http_echo

    lea rdi, [s_a_gt_3]
    call http_echo_cstr
    mov rdi, r13
    call http_echo
    lea rdi, [s_a_close]
    call http_echo_cstr

    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:144
; void wp_list_authors(Str *args)
; ============================================================================
global wp_list_authors
wp_list_authors:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                 ; [0]=hide_empty, [8]=feed, [16]=feed_image

    mov rbx, rdi
    call arr_new
    mov r12, rax
    test rbx, rbx
    jz .parsed
    mov rdi, rbx
    mov rsi, r12
    call wp_parse_str
.parsed:
    ; optioncount (default false = 0)
    xor r13d, r13d
    mov rdi, r12
    lea rsi, [s_optioncount]
    call arr_get_cstr
    test rax, rax
    jz .chk_excl
    mov rdi, rax
    call zval_to_bool
    mov r13, rax

.chk_excl:
    ; exclude_admin (default true = 1)
    mov r14d, 1
    mov rdi, r12
    lea rsi, [s_exclude_admin]
    call arr_get_cstr
    test rax, rax
    jz .chk_full
    mov rdi, rax
    call zval_to_bool
    mov r14, rax

.chk_full:
    ; show_fullname (default false = 0)
    xor r15d, r15d
    mov rdi, r12
    lea rsi, [s_show_fullname]
    call arr_get_cstr
    test rax, rax
    jz .chk_hide
    mov rdi, rax
    call zval_to_bool
    mov r15, rax

.chk_hide:
    ; hide_empty (default true = 1)
    mov qword [rsp + 0], 1
    mov rdi, r12
    lea rsi, [s_hide_empty]
    call arr_get_cstr
    test rax, rax
    jz .chk_feed
    mov rdi, rax
    call zval_to_bool
    mov [rsp + 0], rax

.chk_feed:
    mov rdi, r12
    lea rsi, [s_feed]
    call _tfa_obj_str
    mov [rsp + 8], rax

    mov rdi, r12
    lea rsi, [s_feed_image]
    call _tfa_obj_str
    mov [rsp + 16], rax

    mov rdi, r13
    mov rsi, r14
    mov rdx, r15
    mov rcx, [rsp + 0]
    mov r8, [rsp + 8]
    mov r9, [rsp + 16]
    call list_authors

    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: template-functions-author.php:156
; void list_authors(int64_t optioncount, int64_t exclude_admin, int64_t show_fullname, int64_t hide_empty, Str *feed, Str *feed_image)
; ============================================================================
global list_authors
list_authors:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 80
    ; [rsp + 0..31] = StrBuf
    ; [rsp + 32] = optioncount
    ; [rsp + 40] = exclude_admin
    ; [rsp + 48] = show_fullname
    ; [rsp + 56] = hide_empty
    ; [rsp + 64] = feed Str*
    ; [rsp + 72] = feed_image Str*
    ; [rsp + 80] = scratch ZVal* for sprintf
    ; [rsp + 88] = author_id
    ; [rsp + 96] = author_nicename Str*
    ; [rsp + 104] = posts_count

    mov [rsp + 32], rdi
    mov [rsp + 40], rsi
    mov [rsp + 48], rdx
    mov [rsp + 56], rcx
    mov [rsp + 64], r8
    mov [rsp + 72], r9

    ; Build SQL
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_authors_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    cmp qword [rsp + 40], 0
    je .no_excl
    mov rdi, rsp
    lea rsi, [s_sql_authors_excl]
    call buf_append_cstr
.no_excl:
    mov rdi, rsp
    lea rsi, [s_sql_authors_ord]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .done

    mov r12, [rax + ARR_HEAD]
.loop:
    test r12, r12
    jz .done
    mov r13, [r12 + ENTRY_VAL]
    mov r13, [r13 + ZVAL_VAL]   ; author row

    mov rdi, r13
    lea rsi, [s_ID]
    call _tfa_obj_int
    mov [rsp + 88], rax
    mov rdi, rax
    call _tfa_get_usernumposts
    mov [rsp + 104], rax

    ; If posts == 0 && hide_empty != 0 -> skip
    test rax, rax
    jnz .show_author
    cmp qword [rsp + 56], 0
    jne .next_author

.show_author:
    mov rdi, r13
    lea rsi, [s_user_nickname]
    call _tfa_obj_str
    mov r14, rax                ; name = nickname
    mov r15, rax                ; nickname saved

    cmp qword [rsp + 48], 0
    je .name_ready
    mov rdi, r13
    lea rsi, [s_user_firstname]
    call _tfa_obj_str
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .name_ready
    mov rdi, r13
    lea rsi, [s_user_lastname]
    call _tfa_obj_str
    cmp qword [rax + STR_LEN], 0
    je .name_ready
    push rax
    mov rdi, rsp
    add rdi, 8                  ; buf at rsp+8 because of push
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    add rdi, 8
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    add rdi, 8
    mov esi, ' '
    call buf_append_byte
    pop rsi
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r14, rax

.name_ready:
    lea rdi, [s_li_open]
    call http_echo_cstr

    cmp qword [rsp + 104], 0
    jne .has_posts
    mov rdi, r14
    call http_echo
    lea rdi, [s_li_close]
    call http_echo_cstr
    jmp .next_author

.has_posts:
    mov rdi, r13
    lea rsi, [s_user_nicename]
    call _tfa_obj_str
    mov [rsp + 96], rax

    ; Build link in StrBuf
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_a_href_1]
    call buf_append_cstr
    xor edi, edi
    mov rsi, [rsp + 88]
    mov rdx, [rsp + 96]
    call get_author_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_title_2]
    call buf_append_cstr

    lea rdi, [s_posts_by_fmt]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rbx, rax
    mov rdi, r15
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call zval_str
    mov [rsp + 80], rax
    mov rdi, rbx
    lea rsi, [rsp + 80]
    mov edx, 1
    call rt_sprintf
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    lea rsi, [s_a_gt_3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr

    ; Optional feed / feed_image
    mov rbx, [rsp + 64]         ; feed
    mov r15, [rsp + 72]         ; feed_image
    test r15, r15
    jz .chk_f_only
    cmp qword [r15 + STR_LEN], 0
    jne .do_feed_link
.chk_f_only:
    test rbx, rbx
    jz .chk_optcnt
    cmp qword [rbx + STR_LEN], 0
    je .chk_optcnt

.do_feed_link:
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    test r15, r15
    jz .open_paren
    cmp qword [r15 + STR_LEN], 0
    jne .no_open_paren
.open_paren:
    mov rdi, rsp
    mov esi, '('
    call buf_append_byte
.no_open_paren:
    mov rdi, rsp
    lea rsi, [s_a_href_1]
    call buf_append_cstr
    xor edi, edi
    mov rsi, [rsp + 88]
    mov rdx, [rsp + 96]
    call get_author_rss_link
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    mov esi, '"'
    call buf_append_byte

    test rbx, rbx
    jz .close_feed_open
    cmp qword [rbx + STR_LEN], 0
    je .close_feed_open
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, '"'
    call buf_append_byte
.close_feed_open:
    mov rdi, rsp
    mov esi, '>'
    call buf_append_byte

    test r15, r15
    jz .feed_text_only
    cmp qword [r15 + STR_LEN], 0
    je .feed_text_only
    mov rdi, rsp
    lea rsi, [s_img_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_img_2]
    call buf_append_cstr
    test rbx, rbx
    jz .img_end
    cmp qword [rbx + STR_LEN], 0
    je .img_end
    mov rdi, rsp
    lea rsi, [s_alt_attr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, '"'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [s_title_attr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    mov esi, '"'
    call buf_append_byte
.img_end:
    mov rdi, rsp
    lea rsi, [s_img_close]
    call buf_append_cstr
    jmp .feed_a_end

.feed_text_only:
    test rbx, rbx
    jz .feed_a_end
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str

.feed_a_end:
    mov rdi, rsp
    lea rsi, [s_a_close]
    call buf_append_cstr
    test r15, r15
    jz .close_paren
    cmp qword [r15 + STR_LEN], 0
    jne .chk_optcnt
.close_paren:
    mov rdi, rsp
    mov esi, ')'
    call buf_append_byte

.chk_optcnt:
    cmp qword [rsp + 32], 0
    je .emit_li
    mov rdi, rsp
    lea rsi, [s_sp_lparen]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 104]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_rparen]
    call buf_append_cstr

.emit_li:
    mov rdi, rsp
    lea rsi, [s_li_close]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call http_echo

.next_author:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop

.done:
    add rsp, BUF_SIZE + 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
