; ============================================================================
; src/wp-admin/install-helper.asm — Port of wp-admin/install-helper.php (WP 1.5.2)
; Canonical definitions of maybe_create_table, maybe_add_column,
; maybe_drop_column, check_column.
; System V AMD64 ABI | NASM 64-bit | Zero libc
; ============================================================================
bits 64
default rel

%define WP_IMPL_INSTALL_A7
%define WP_IMPL_A7_INSTALL_HELPER
%include "wp_api.inc"
%include "a7_internal.inc"

section .rodata
s_show_tables:  db "SHOW TABLES", 0
s_desc_pfx:     db "DESC ", 0
s_col_Field:    db "Field", 0
s_col_Type:     db "Type", 0
s_col_Null:     db "Null", 0
s_col_Key:      db "Key", 0
s_col_Default:  db "Default", 0
s_col_Extra:    db "Extra", 0

section .text

; Internal helper: _col_list_contains(PhpArray *col_arr, Str *target) -> 1 or 0
_col_list_contains:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    test rbx, rbx
    jz .not_found
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .not_found
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    mov rsi, r12
    call str_eq
    test eax, eax
    jnz .found
    jmp .loop
.found:
    mov eax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret
.not_found:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; Internal helper: _build_desc_sql(Str *table_name) -> Str* ("DESC <table_name>")
_build_desc_sql:
    push rbx
    mov rbx, rdi
    lea rdi, [s_desc_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    pop rbx
    ret

; ============================================================================
; maybe_create_table(Str *table_name, Str *create_ddl) -> int64_t (1 or 0)
; source: wp-admin/install-helper.php:11
; ============================================================================
global maybe_create_table
maybe_create_table:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; table_name
    mov r12, rsi                ; create_ddl

    lea rdi, [s_show_tables]
    call str_from_cstr
    mov r13, rax                ; "SHOW TABLES"

    ; Check if table already exists
    mov rdi, r13
    xor esi, esi
    call wpdb_get_col
    mov rdi, rax
    mov rsi, rbx
    call _col_list_contains
    test eax, eax
    jnz .ret_true

    ; Didn't find it, try to create it
    mov rdi, r12
    call wpdb_query

    ; Verify creation via SHOW TABLES
    mov rdi, r13
    xor esi, esi
    call wpdb_get_col
    mov rdi, rax
    mov rsi, rbx
    call _col_list_contains
    test eax, eax
    jnz .ret_true

    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.ret_true:
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; maybe_add_column(Str *table_name, Str *column_name, Str *create_ddl) -> int64_t (1 or 0)
; source: wp-admin/install-helper.php:35
; ============================================================================
global maybe_add_column
maybe_add_column:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; table_name
    mov r12, rsi                ; column_name
    mov r13, rdx                ; create_ddl

    mov rdi, rbx
    call _build_desc_sql
    mov r14, rax                ; "DESC <table_name>"

    ; Check if column already exists
    mov rdi, r14
    xor esi, esi
    call wpdb_get_col
    mov rdi, rax
    mov rsi, r12
    call _col_list_contains
    test eax, eax
    jnz .ret_true

    ; Try to add column
    mov rdi, r13
    call wpdb_query

    ; Verify column now exists
    mov rdi, r14
    xor esi, esi
    call wpdb_get_col
    mov rdi, rax
    mov rsi, r12
    call _col_list_contains
    test eax, eax
    jnz .ret_true

    xor eax, eax
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_true:
    mov eax, 1
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; maybe_drop_column(Str *table_name, Str *column_name, Str *drop_ddl) -> int64_t (1 or 0)
; source: wp-admin/install-helper.php:61
; ============================================================================
global maybe_drop_column
maybe_drop_column:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; table_name
    mov r12, rsi                ; column_name
    mov r13, rdx                ; drop_ddl

    mov rdi, rbx
    call _build_desc_sql
    mov r14, rax                ; "DESC <table_name>"

    mov rdi, r14
    xor esi, esi
    call wpdb_get_col
    mov rdi, rax
    mov rsi, r12
    call _col_list_contains
    test eax, eax
    jz .ret_true                ; didn't find it -> return true

    ; Found it, try to drop it
    mov rdi, r13
    call wpdb_query

    ; Verify it is gone
    mov rdi, r14
    xor esi, esi
    call wpdb_get_col
    mov rdi, rax
    mov rsi, r12
    call _col_list_contains
    test eax, eax
    jnz .ret_false              ; still present -> error

.ret_true:
    mov eax, 1
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; check_column(Str *table_name, Str *col_name, Str *col_type,
;              Str *is_null, Str *key, Str *default_val, Str *extra) -> int64_t (1 or 0)
; 7th arg (extra) at [rsp + 8] on entry.
; source: wp-admin/install-helper.php:94
; ============================================================================
global check_column
check_column:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    ; Stack slots:
    ; [rbp - 48] = table_name (rdi)
    ; [rbp - 56] = col_name (rsi)
    ; [rbp - 64] = col_type (rdx)
    ; [rbp - 72] = is_null (rcx)
    ; [rbp - 80] = key (r8)
    ; [rbp - 88] = default_val (r9)
    ; [rbp + 16] = extra (7th arg on caller stack)
    mov [rbp - 48], rdi
    mov [rbp - 56], rsi
    mov [rbp - 64], rdx
    mov [rbp - 72], rcx
    mov [rbp - 80], r8
    mov [rbp - 88], r9

    ; $results = $wpdb->get_results("DESC $table_name")
    call _build_desc_sql
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax                ; results PhpArray*
    test rbx, rbx
    jz .ret_false

    mov rdi, rbx
    call arr_iter_reset

.row_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .ret_false

    mov rcx, [rax + ENTRY_VAL]
    test rcx, rcx
    jz .row_loop
    mov rax, [rcx + ZVAL_TYPE]
    cmp rax, Z_ARRAY
    je .have_row
    cmp rax, Z_OBJ
    jne .row_loop
.have_row:
    mov r12, [rcx + ZVAL_VAL]   ; row PhpArray*
    test r12, r12
    jz .row_loop

    ; Compare row->Field == col_name
    mov rdi, r12
    lea rsi, [s_col_Field]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, [rbp - 56]
    call str_eq
    test eax, eax
    jz .row_loop

    ; Found our column; count diffs in r13
    xor r13d, r13d

    ; Check col_type
    mov r14, [rbp - 64]
    test r14, r14
    jz .chk_null
    mov rdi, r12
    lea rsi, [s_col_Type]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .chk_null
    inc r13

.chk_null:
    mov r14, [rbp - 72]
    test r14, r14
    jz .chk_key
    mov rdi, r12
    lea rsi, [s_col_Null]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .chk_key
    inc r13

.chk_key:
    mov r14, [rbp - 80]
    test r14, r14
    jz .chk_default
    mov rdi, r12
    lea rsi, [s_col_Key]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .chk_default
    inc r13

.chk_default:
    mov r14, [rbp - 88]
    test r14, r14
    jz .chk_extra
    mov rdi, r12
    lea rsi, [s_col_Default]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .chk_extra
    inc r13

.chk_extra:
    mov r14, [rbp + 16]
    test r14, r14
    jz .chk_done
    mov rdi, r12
    lea rsi, [s_col_Extra]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .chk_done
    inc r13

.chk_done:
    test r13, r13
    jnz .ret_false
    mov eax, 1
    jmp .epilogue

.ret_false:
    xor eax, eax
.epilogue:
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
