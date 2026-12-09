; ============================================================================
; src/wp-includes/wp-db.asm — WPASM 1.5.2 (PATCHED) Database Abstraction
; Port of reference/wp-patched/wp-includes/wp-db.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_WPDB
%include "wp_api.inc"

section .rodata
s_wp_default_pfx:   db "wp_", 0
s_tbl_posts:        db "posts", 0
s_tbl_users:        db "users", 0
s_tbl_categories:   db "categories", 0
s_tbl_post2cat:     db "post2cat", 0
s_tbl_comments:     db "comments", 0
s_tbl_links:        db "links", 0
s_tbl_linkcats:     db "linkcategories", 0
s_tbl_options:      db "options", 0
s_tbl_postmeta:     db "postmeta", 0

; Regexes matching wp-db.php:159 & 162
re_dml_query:       db "/^\s*(insert|delete|update|replace) /i", 0
re_ins_query:       db "/^\s*(insert|replace) /i", 0

; Column info keys
k_col_name:         db "name", 0
k_col_table:        db "table", 0
k_col_max_length:   db "max_length", 0
k_col_type:         db "type", 0
k_col_flags:        db "flags", 0

; Error HTML strings — exact parity with wp-db.php:100-103 (PATCHED)
s_err_p1:           db "<div id='error'>", 10
                    db 9, 9, 9, "<p class='wpdberror'><strong>WPASM database error:</strong> [", 0
s_err_p2:           db "]<br />", 10
                    db 9, 9, 9, "<code>", 0
s_err_p3:           db "</code></p>", 10
                    db 9, 9, 9, "</div>", 0

s_bad_output_err:   db " $db->get_row(string query, output type, int offset) -- Output type must be one of: OBJECT, ARRAY_A, ARRAY_N", 0

; Bail HTML strings — exact parity with wp-db.php:309-358
s_ct_utf8:          db "Content-Type: text/html; charset=utf-8", 0
s_bail_head:
    db 9, '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10
    db 9, '<html xmlns="http://www.w3.org/1999/xhtml">', 10
    db 9, '<head>', 10
    db 9, 9, '<title>WPASM &rsaquo; Error</title>', 10
    db 9, 9, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10
    db 9, 9, '<style media="screen" type="text/css">', 10
    db 9, 9, '<!--', 10
    db 9, 9, 'html {', 10
    db 9, 9, 9, 'background: #eee;', 10
    db 9, 9, '}', 10
    db 9, 9, 'body {', 10
    db 9, 9, 9, 'background: #fff;', 10
    db 9, 9, 9, 'color: #000;', 10
    db 9, 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10
    db 9, 9, 9, 'margin-left: 25%;', 10
    db 9, 9, 9, 'margin-right: 25%;', 10
    db 9, 9, 9, 'padding: .2em 2em;', 10
    db 9, 9, '}', 10
    db 9, 9, 10
    db 9, 9, 'h1 {', 10
    db 9, 9, 9, 'color: #006;', 10
    db 9, 9, 9, 'font-size: 18px;', 10
    db 9, 9, 9, 'font-weight: lighter;', 10
    db 9, 9, '}', 10
    db 9, 9, 10
    db 9, 9, 'h2 {', 10
    db 9, 9, 9, 'font-size: 16px;', 10
    db 9, 9, '}', 10
    db 9, 9, 10
    db 9, 9, 'p, li, dt {', 10
    db 9, 9, 9, 'line-height: 140%;', 10
    db 9, 9, 9, 'padding-bottom: 2px;', 10
    db 9, 9, '}', 10
    db 9, 10
    db 9, 9, 'ul, ol {', 10
    db 9, 9, 9, 'padding: 5px 5px 5px 20px;', 10
    db 9, 9, '}', 10
    db 9, 9, '#logo {', 10
    db 9, 9, 9, 'margin-bottom: 2em;', 10
    db 9, 9, '}', 10
    db 9, 9, '-->', 10
    db 9, 9, '</style>', 10
    db 9, '</head>', 10
    db 9, '<body>', 10
    db 9, '<h1 id="logo"><img alt="WPASM" src="http://static.wordpress.org/logo.png" /></h1>', 0
s_bail_foot:        db "</body></html>", 0

s_conn_err_p1:
    db 10, "<h1>Error establishing a database connection</h1>", 10
    db "<p>This either means that the username and password information in your <code>wp-config.php</code> file is incorrect or we can't contact the database server at <code>", 0
s_conn_err_p2:
    db "</code>. This could mean your host's database server is down.</p>", 10
    db "<ul>", 10
    db 9, "<li>Are you sure you have the correct username and password?</li>", 10
    db 9, "<li>Are you sure that you have typed the correct hostname?</li>", 10
    db 9, "<li>Are you sure that the database server is running?</li>", 10
    db "</ul>", 10
    db "<p>If you're unsure what these terms mean you should probably contact your host. If you still need help you can always visit the <a href='http://wordpress.org/support/'>WPASM Support Forums</a>.</p>", 10, 0

s_sel_err_p1:
    db 10, "<h1>Can&#8217;t select database</h1>", 10
    db "<p>We were able to connect to the database server (which means your username and password is okay) but not able to select the <code>", 0
s_sel_err_p2:
    db "</code> database.</p>", 10
    db "<ul>", 10
    db "<li>Are you sure it exists?</li>", 10
    db "<li>On some systems the name of your database is prefixed with your username, so it would be like username_wordpress. Could that be the problem?</li>", 10
    db "</ul>", 10
    db "<p>If you don't know how to setup a database you should <strong>contact your host</strong>. If all else fails you may find help at the <a href='http://wordpress.org/support/'>WPASM Support Forums</a>.</p>", 0

section .text

; ----------------------------------------------------------------------------
; Internal helper: _wpdb_bail(Str* message)
; source: wp-includes/wp-db.php:306
; ----------------------------------------------------------------------------
_wpdb_bail:
    push rbx
    mov rbx, rdi
    cmp qword [g_wpdb + WPDB_SHOW_ERRORS], 0
    je .ret_false

    lea rdi, [s_ct_utf8]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_bail_head]
    call http_echo_cstr
    test rbx, rbx
    jz .no_msg
    mov rdi, rbx
    call http_echo
.no_msg:
    lea rdi, [s_bail_foot]
    call http_echo_cstr

    xor edi, edi
    call wp_die_abort

.ret_false:
    xor eax, eax
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Internal helper: _wpdb_make_tbl(Str* prefix, const char* suffix) -> Str*
; ----------------------------------------------------------------------------
_wpdb_make_tbl:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    pop rbx
    ret

; ----------------------------------------------------------------------------
; void wpdb_set_prefix(Str* prefix)
; Sets WPDB_PREFIX and all 9 table Str* fields.
; source: wp-settings.php:62
; ----------------------------------------------------------------------------
global wpdb_set_prefix
wpdb_set_prefix:
    push rbx
    mov rbx, rdi
    test rbx, rbx
    jnz .have_pfx
    mov rbx, [g_table_prefix]
    test rbx, rbx
    jnz .have_pfx
    lea rdi, [s_wp_default_pfx]
    call str_from_cstr
    mov rbx, rax
.have_pfx:
    mov [g_wpdb + WPDB_PREFIX], rbx

    mov rdi, rbx
    lea rsi, [s_tbl_posts]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_POSTS], rax

    mov rdi, rbx
    lea rsi, [s_tbl_users]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_USERS], rax

    mov rdi, rbx
    lea rsi, [s_tbl_categories]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_CATEGORIES], rax

    mov rdi, rbx
    lea rsi, [s_tbl_post2cat]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_POST2CAT], rax

    mov rdi, rbx
    lea rsi, [s_tbl_comments]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_COMMENTS], rax

    mov rdi, rbx
    lea rsi, [s_tbl_links]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_LINKS], rax

    mov rdi, rbx
    lea rsi, [s_tbl_linkcats]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_LINKCATEGORIES], rax

    mov rdi, rbx
    lea rsi, [s_tbl_options]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_OPTIONS], rax

    mov rdi, rbx
    lea rsi, [s_tbl_postmeta]
    call _wpdb_make_tbl
    mov [g_wpdb + WPDB_POSTMETA], rax

    pop rbx
    ret

; ----------------------------------------------------------------------------
; int64_t wpdb_init(void)
; Connects to MySQL 4.1 (reusing persistent connection if alive via mysql_ping),
; selects database, and initializes prefix & table names.
; source: wp-includes/wp-db.php:42
; ----------------------------------------------------------------------------
global wpdb_init
wpdb_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; 5 pushes (40) + 48 = 88 (+8=96, 16-aligned)

    ; Copy config pointers into g_wpdb
    mov rax, [g_db_host]
    mov [g_wpdb + WPDB_DBHOST], rax
    mov rax, [g_db_user]
    mov [g_wpdb + WPDB_DBUSER], rax
    mov rax, [g_db_pass]
    mov [g_wpdb + WPDB_DBPASS], rax
    mov rax, [g_db_name]
    mov [g_wpdb + WPDB_DBNAME], rax

    ; Always set table names for this request (in g_arena_req)
    mov rdi, [g_table_prefix]
    call wpdb_set_prefix

    ; Check if existing persistent connection is alive (zero-timeout poll on
    ; the idle socket; no COM_PING round trip)
    mov rbx, [g_wpdb + WPDB_CONN]
    test rbx, rbx
    jz .need_connect

    mov rdi, rbx
    call mysql_is_alive
    test rax, rax
    jnz .close_stale

    ; Persistent connection already selected DB on initial connect
    mov qword [g_wpdb + WPDB_DBH_READY], 1
    jmp .ok

.close_stale:
    mov rdi, rbx
    call mysql_close
    mov qword [g_wpdb + WPDB_CONN], 0
    mov qword [g_wpdb + WPDB_DBH_READY], 0

.need_connect:
    ; Parse host[:port] if g_db_host contains ':' (and isn't a unix socket path)
    mov r12, [g_db_host]        ; host Str*
    mov r13, [g_db_port]        ; port int64_t
    test r12, r12
    jz .do_connect
    cmp qword [r12 + STR_LEN], 0
    je .do_connect
    mov rax, [r12 + STR_PTR]
    cmp byte [rax], '/'
    je .do_connect

    ; Look for ':' in host string
    mov rcx, [r12 + STR_LEN]
    xor edx, edx
.colon_scan:
    cmp rdx, rcx
    jae .do_connect
    cmp byte [rax + rdx], ':'
    je .found_colon
    inc rdx
    jmp .colon_scan

.found_colon:
    ; rdx = index of ':'
    mov [rsp + BUF_SIZE], rdx
    mov rdi, r12
    xor esi, esi
    mov ecx, 1
    call str_substr
    mov r14, rax                ; host part
    mov rdx, [rsp + BUF_SIZE]
    inc rdx                     ; after ':'
    mov rdi, r12
    mov rsi, rdx
    xor edx, edx
    xor ecx, ecx
    call str_substr             ; port Str*
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jle .use_host_part
    mov r13, rax
.use_host_part:
    mov r12, r14

.do_connect:
    ; mysql_connect(host, port, user, pass, NULL)
    mov rdi, r12
    mov rsi, r13
    mov rdx, [g_db_user]
    mov rcx, [g_db_pass]
    xor r8d, r8d                ; select db separately for exact bail message
    call mysql_connect
    mov rbx, rax
    test rbx, rbx
    jnz .connected

    ; Build connection error message & bail (wp-db.php:45-54)
    mov rdi, rsp
    mov rsi, 1024
    call buf_init
    mov rdi, rsp
    lea rsi, [s_conn_err_p1]
    call buf_append_cstr
    mov rax, [g_db_host]
    test rax, rax
    jz .ce_p2
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.ce_p2:
    mov rdi, rsp
    lea rsi, [s_conn_err_p2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call _wpdb_bail
    xor eax, eax
    jmp .ret

.connected:
    mov [g_wpdb + WPDB_CONN], rbx

.select_db:
    ; source: wp-includes/wp-db.php:63
    mov rdi, rbx
    mov rsi, [g_db_name]
    call mysql_select_db
    test rax, rax
    jz .db_selected

    ; Build select-db error message & bail (wp-db.php:65-72)
    mov rdi, rsp
    mov rsi, 1024
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sel_err_p1]
    call buf_append_cstr
    mov rax, [g_db_name]
    test rax, rax
    jz .se_p2
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.se_p2:
    mov rdi, rsp
    lea rsi, [s_sel_err_p2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call _wpdb_bail
    xor eax, eax
    jmp .ret

.db_selected:
    mov qword [g_wpdb + WPDB_DBH_READY], 1

.ok:
    mov eax, 1
.ret:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wpdb_escape(Str* str)
; PATCHED: uses mysql_escape_string when connected, else str_addslashes.
; source: wp-includes/wp-db.php:79
; ----------------------------------------------------------------------------
global wpdb_escape
wpdb_escape:
    test rdi, rdi
    jz str_empty
    cmp qword [g_wpdb + WPDB_CONN], 0
    je str_addslashes
    jmp mysql_escape_string

; ----------------------------------------------------------------------------
; void wpdb_print_error(Str* str_or_null)
; PATCHED: htmlspecialchars($str, ENT_QUOTES) and htmlspecialchars($last_query, ENT_QUOTES)
; source: wp-includes/wp-db.php:89
; ----------------------------------------------------------------------------
global wpdb_print_error
wpdb_print_error:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; str_or_null

    ; if (!$str) $str = mysql_error();
    test rbx, rbx
    jz .fetch_myerr
    cmp qword [rbx + STR_LEN], 0
    jne .have_err
.fetch_myerr:
    mov rdi, [g_wpdb + WPDB_CONN]
    call mysql_error
    mov rbx, rax
.have_err:
    mov [g_wpdb + WPDB_LAST_ERROR], rbx

    cmp qword [g_wpdb + WPDB_SHOW_ERRORS], 0
    je .done

    ; $str_esc = htmlspecialchars($str, ENT_QUOTES);
    mov rdi, rbx
    mov rsi, ENT_QUOTES
    call htmlspecialchars
    mov r12, rax

    ; $query_esc = htmlspecialchars($this->last_query, ENT_QUOTES);
    mov rdi, [g_wpdb + WPDB_LAST_QUERY]
    test rdi, rdi
    jnz .esc_q
    call str_empty
    mov r13, rax
    jmp .emit
.esc_q:
    mov rsi, ENT_QUOTES
    call htmlspecialchars
    mov r13, rax

.emit:
    lea rdi, [s_err_p1]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [s_err_p2]
    call http_echo_cstr
    mov rdi, r13
    call http_echo
    lea rdi, [s_err_p3]
    call http_echo_cstr

.done:
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; void wpdb_show_errors(void)
; source: wp-includes/wp-db.php:112
; ----------------------------------------------------------------------------
global wpdb_show_errors
wpdb_show_errors:
    mov qword [g_wpdb + WPDB_SHOW_ERRORS], 1
    ret

; ----------------------------------------------------------------------------
; void wpdb_hide_errors(void)
; source: wp-includes/wp-db.php:116
; ----------------------------------------------------------------------------
global wpdb_hide_errors
wpdb_hide_errors:
    mov qword [g_wpdb + WPDB_SHOW_ERRORS], 0
    ret

; ----------------------------------------------------------------------------
; void wpdb_flush(void)
; source: wp-includes/wp-db.php:123
; ----------------------------------------------------------------------------
global wpdb_flush
wpdb_flush:
    mov qword [g_wpdb + WPDB_LAST_RESULT], 0
    mov qword [g_wpdb + WPDB_COL_INFO], 0
    mov qword [g_wpdb + WPDB_LAST_QUERY], 0
    mov qword [g_wpdb + WPDB_LAST_ERROR], 0
    ret

; ----------------------------------------------------------------------------
; int64_t wpdb_query(Str* query)
; Executes SQL query against MySQL, caches results/col_info/affected/insert_id.
; Returns rows_affected (DML), num_rows (SELECT), or 0 on error/empty.
; source: wp-includes/wp-db.php:132
; ----------------------------------------------------------------------------
global wpdb_query
wpdb_query:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; 5 pushes + 16 = 56 (+8=64, 16-aligned)

    mov rbx, rdi                ; query Str*
    call wpdb_flush

    test rbx, rbx
    jz .ret_zero

    mov [g_wpdb + WPDB_LAST_QUERY], rbx

    mov r12, [g_wpdb + WPDB_CONN]
    test r12, r12
    jz .ret_zero

    ; Perform mysql_query
    mov rdi, r12
    mov rsi, rbx
    call mysql_query
    mov r13, rax                ; MysqlResult* / MYSQL_RESULT_OK / 0
    inc qword [g_wpdb + WPDB_NUM_QUERIES]

    ; Check for MySQL error
    mov rdi, r12
    call mysql_errno
    test rax, rax
    jnz .had_error
    test r13, r13
    jz .had_error

    ; Any non-resultset query (MYSQL_RESULT_OK == 1: INSERT/UPDATE/DELETE/REPLACE/DDL)
    ; atomically invalidates the shared-memory turbo cache across all workers (no-op if WP_TURBO=0).
    cmp r13, 2
    jae .after_turbo_inv
    call turbo_invalidate
.after_turbo_inv:

    ; Check if query matches /^\s*(insert|delete|update|replace) /i
    lea rdi, [re_dml_query]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test eax, eax
    jz .not_dml

    ; DML branch (wp-db.php:159-166)
    mov rdi, r12
    call mysql_affected_rows
    mov [g_wpdb + WPDB_ROWS_AFFECTED], rax
    mov r14, rax                ; return_val

    lea rdi, [re_ins_query]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test eax, eax
    jz .ret_val
    mov rdi, r12
    call mysql_insert_id
    mov [g_wpdb + WPDB_INSERT_ID], rax
    jmp .ret_val

.not_dml:
    ; Non-DML branch (SELECT, SHOW, DESCRIBE, CREATE, etc.)
    cmp r13, 2
    jb .no_resultset

    ; Populate WPDB_COL_INFO (wp-db.php:168-172)
    mov rdi, r13
    call mysql_num_fields
    mov r14, rax                ; num_fields
    test r14, r14
    jz .fetch_rows

    call arr_new
    mov [g_wpdb + WPDB_COL_INFO], rax
    xor r15d, r15d              ; i = 0
.col_loop:
    cmp r15, r14
    jae .fetch_rows
    mov rdi, r13
    mov rsi, r15
    call mysql_fetch_field
    test rax, rax
    jz .col_next
    mov [rsp], rax              ; MysqlField*

    call arr_new
    mov [rsp + 8], rax          ; col obj PhpArray*

    mov rcx, [rsp]
    mov rdi, [rcx + MYFLD_NAME]
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [k_col_name]
    mov rdx, rax
    call arr_set_cstr

    mov rcx, [rsp]
    mov rdi, [rcx + MYFLD_TABLE]
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [k_col_table]
    mov rdx, rax
    call arr_set_cstr

    mov rcx, [rsp]
    mov rdi, [rcx + MYFLD_LENGTH]
    call zval_int
    mov rdi, [rsp + 8]
    lea rsi, [k_col_max_length]
    mov rdx, rax
    call arr_set_cstr

    mov rcx, [rsp]
    mov rdi, [rcx + MYFLD_TYPE]
    call zval_int
    mov rdi, [rsp + 8]
    lea rsi, [k_col_type]
    mov rdx, rax
    call arr_set_cstr

    mov rcx, [rsp]
    mov rdi, [rcx + MYFLD_FLAGS]
    call zval_int
    mov rdi, [rsp + 8]
    lea rsi, [k_col_flags]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 8]
    call zval_array
    mov rdi, [g_wpdb + WPDB_COL_INFO]
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
.col_next:
    inc r15
    jmp .col_loop

.fetch_rows:
    ; Fetch all rows as associative PhpArray* (wp-db.php:173-185)
    xor r14d, r14d              ; num_rows = 0
    xor r15d, r15d              ; last_result = NULL until first row
.row_loop:
    mov rdi, r13
    call mysql_fetch_assoc
    test rax, rax
    jz .rows_done
    mov [rsp], rax
    test r15, r15
    jnz .have_res_arr
    call arr_new
    mov r15, rax
    mov [g_wpdb + WPDB_LAST_RESULT], r15
.have_res_arr:
    mov rdi, [rsp]
    call zval_array
    mov rdi, r15
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    inc r14
    jmp .row_loop

.rows_done:
    mov [g_wpdb + WPDB_NUM_ROWS], r14
    jmp .ret_val

.no_resultset:
    mov qword [g_wpdb + WPDB_NUM_ROWS], 0
    xor r14d, r14d
    jmp .ret_val

.had_error:
    xor edi, edi
    call wpdb_print_error
.ret_zero:
    xor r14d, r14d
.ret_val:
    mov rax, r14
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Str* wpdb_get_var(Str* query_or_null, int64_t x, int64_t y)
; Returns Str* value at column x, row y, or NULL if unset/empty/NULL.
; source: wp-includes/wp-db.php:194
; ----------------------------------------------------------------------------
global wpdb_get_var
wpdb_get_var:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; query
    mov r12, rsi                ; x (col index)
    mov r13, rdx                ; y (row index)

    test rbx, rbx
    jz .no_q
    cmp qword [rbx + STR_LEN], 0
    je .no_q
    mov rdi, rbx
    call wpdb_query
.no_q:
    mov rdi, [g_wpdb + WPDB_LAST_RESULT]
    test rdi, rdi
    jz .ret_null

    mov rsi, r13
    call arr_get_int
    test rax, rax
    jz .ret_null
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_null
    mov rdi, [rax + ZVAL_VAL]   ; row PhpArray*
    test rdi, rdi
    jz .ret_null

    ; Walk row entries to index x (r12)
    cmp r12, 0
    jl .ret_null
    mov rcx, [rdi + ARR_HEAD]
    xor edx, edx
.walk_col:
    test rcx, rcx
    jz .ret_null
    cmp rdx, r12
    je .found_col
    mov rcx, [rcx + ENTRY_NEXT]
    inc rdx
    jmp .walk_col

.found_col:
    mov rax, [rcx + ENTRY_VAL]
    test rax, rax
    jz .ret_null
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .ret_null
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .ret_null
    ; wp-db.php:205: return (isset($values[$x]) && $values[$x]!=='') ? $values[$x] : null;
    cmp qword [rax + STR_LEN], 0
    je .ret_null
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

; ----------------------------------------------------------------------------
; PhpArray* wpdb_get_row(Str* query_or_null, int64_t output_type, int64_t y)
; source: wp-includes/wp-db.php:211
; ----------------------------------------------------------------------------
global wpdb_get_row
wpdb_get_row:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; query
    mov r12, rsi                ; output_type (WPDB_OBJECT=0, ARRAY_A=1, ARRAY_N=2)
    mov r13, rdx                ; y (row index)

    test rbx, rbx
    jz .no_q
    cmp qword [rbx + STR_LEN], 0
    je .no_q
    mov rdi, rbx
    call wpdb_query
.no_q:
    cmp r12, WPDB_OBJECT
    je .valid_type
    cmp r12, WPDB_ARRAY_A
    je .valid_type
    cmp r12, WPDB_ARRAY_N
    je .valid_type

    lea rdi, [s_bad_output_err]
    call str_from_cstr
    mov rdi, rax
    call wpdb_print_error
    xor eax, eax
    jmp .done

.valid_type:
    mov rdi, [g_wpdb + WPDB_LAST_RESULT]
    test rdi, rdi
    jz .ret_null

    mov rsi, r13
    call arr_get_int
    test rax, rax
    jz .ret_null
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_null
    mov rdi, [rax + ZVAL_VAL]   ; row PhpArray*
    test rdi, rdi
    jz .ret_null

    cmp r12, WPDB_OBJECT
    je .ret_obj
    cmp r12, WPDB_ARRAY_A
    je .ret_assoc
    ; WPDB_ARRAY_N -> array_values
    call arr_values
    jmp .done

.ret_assoc:
    call arr_clone
    jmp .done

.ret_obj:
    mov rax, rdi
    jmp .done

.ret_null:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wpdb_get_col(Str* query_or_null, int64_t x)
; source: wp-includes/wp-db.php:231
; ----------------------------------------------------------------------------
global wpdb_get_col
wpdb_get_col:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov rbx, rdi                ; query
    mov r12, rsi                ; x (col index)

    test rbx, rbx
    jz .no_q
    cmp qword [rbx + STR_LEN], 0
    je .no_q
    mov rdi, rbx
    call wpdb_query
.no_q:
    call arr_new
    mov r13, rax                ; new_array

    mov rdi, [g_wpdb + WPDB_LAST_RESULT]
    test rdi, rdi
    jz .done
    call arr_count
    mov r14, rax                ; count
    xor r15d, r15d              ; i = 0
.loop:
    cmp r15, r14
    jae .done
    xor edi, edi
    mov rsi, r12
    mov rdx, r15
    call wpdb_get_var
    test rax, rax
    jz .push_null
    mov rdi, rax
    call zval_str
    jmp .do_set
.push_null:
    call zval_null
.do_set:
    mov rdi, r13
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    inc r15
    jmp .loop

.done:
    mov rax, r13
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; PhpArray* wpdb_get_results(Str* query_or_null, int64_t output_type)
; source: wp-includes/wp-db.php:245
; ----------------------------------------------------------------------------
global wpdb_get_results
wpdb_get_results:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov rbx, rdi                ; query
    mov r12, rsi                ; output_type

    test rbx, rbx
    jz .no_q
    cmp qword [rbx + STR_LEN], 0
    je .no_q
    mov rdi, rbx
    call wpdb_query
.no_q:
    mov r13, [g_wpdb + WPDB_LAST_RESULT]
    cmp r12, WPDB_OBJECT
    je .ret_last

    cmp r12, WPDB_ARRAY_A
    je .build_arr
    cmp r12, WPDB_ARRAY_N
    je .build_arr
    xor eax, eax
    jmp .done

.build_arr:
    test r13, r13
    jz .ret_null
    call arr_new
    mov r14, rax                ; new_array
    xor r15d, r15d              ; i = 0
    mov rbx, [r13 + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .ret_new
    mov rax, [rbx + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]   ; row PhpArray*
    cmp r12, WPDB_ARRAY_N
    je .as_num
    call arr_clone
    jmp .wrap
.as_num:
    call arr_values
.wrap:
    mov rdi, rax
    call zval_array
    mov rdi, r14
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    inc r15
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop

.ret_new:
    mov rax, r14
    jmp .done
.ret_last:
    mov rax, r13
    jmp .done
.ret_null:
    xor eax, eax
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
