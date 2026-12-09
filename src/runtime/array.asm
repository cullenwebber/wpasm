; ============================================================================
; array.asm — PHP ZVal, Ordered Hash Map (PhpArray) & serialize/unserialize
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern g_arena_req
extern arena_alloc, arena_calloc, req_alloc, req_calloc
extern rt_memcpy, rt_memcmp, rt_strlen
extern buf_init, buf_append, buf_append_byte, buf_append_str, buf_append_cstr
extern buf_append_i64, buf_append_u64, buf_to_str
extern str_new, str_from_cstr, str_from_arena, str_empty, str_eq, str_cmp, str_casecmp
extern str_intval, str_from_i64, str_tolower, str_toupper
extern _rt_f64_append_ser, _rt_f64_to_str_g14, _rt_strtod

section .rodata
s_true_1:   db "1", 0
s_array:    db "Array", 0
s_stdclass: db "stdClass", 0

section .text

; ============================================================================
; ZVal Constructors & Coercions
; ============================================================================
global zval_null
zval_null:
    sub rsp, 8
    mov rdi, ZVAL_SIZE
    call req_calloc
    add rsp, 8
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_NULL
.done:
    ret

global zval_bool
; zval_bool(int64_t b) -> ZVal*
zval_bool:
    push rbx
    xor ebx, ebx
    test rdi, rdi
    setnz bl
    mov rdi, ZVAL_SIZE
    call req_calloc
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_BOOL
    mov [rax + ZVAL_VAL], rbx
.done:
    pop rbx
    ret

global zval_int
; zval_int(int64_t v) -> ZVal*
zval_int:
    push rbx
    mov rbx, rdi
    mov rdi, ZVAL_SIZE
    call req_calloc
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_INT
    mov [rax + ZVAL_VAL], rbx
.done:
    pop rbx
    ret

global zval_float
; zval_float(double xmm0) -> ZVal*
zval_float:
    sub rsp, 24
    movsd [rsp], xmm0
    mov rdi, ZVAL_SIZE
    call req_calloc
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_FLOAT
    mov rcx, [rsp]
    mov [rax + ZVAL_VAL], rcx
.done:
    add rsp, 24
    ret

global zval_str
; zval_str(Str *s) -> ZVal*
zval_str:
    push rbx
    mov rbx, rdi
    test rbx, rbx
    jnz .have_s
    call str_empty
    test rax, rax
    jz .done
    mov rbx, rax
.have_s:
    mov rdi, ZVAL_SIZE
    call req_calloc
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_STR
    mov [rax + ZVAL_VAL], rbx
.done:
    pop rbx
    ret

global zval_array
; zval_array(PhpArray *arr) -> ZVal*
zval_array:
    push rbx
    mov rbx, rdi
    mov rdi, ZVAL_SIZE
    call req_calloc
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_ARRAY
    mov [rax + ZVAL_VAL], rbx
.done:
    pop rbx
    ret

global zval_obj
; zval_obj(PhpArray *props, Str *class_name) -> ZVal*
zval_obj:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, ZVAL_SIZE
    call req_calloc
    test rax, rax
    jz .done
    mov qword [rax + ZVAL_TYPE], Z_OBJ
    mov [rax + ZVAL_VAL], rbx
    mov [rax + ZVAL_EXTRA], r12
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

global zval_to_bool
; zval_to_bool(const ZVal *z) -> 1 or 0 (exact PHP 4.4 truthiness)
zval_to_bool:
    test rdi, rdi
    jz .false
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_NULL
    je .false
    cmp rax, Z_BOOL
    je .int_chk
    cmp rax, Z_INT
    je .int_chk
    cmp rax, Z_FLOAT
    je .flt_chk
    cmp rax, Z_STR
    je .str_chk
    cmp rax, Z_ARRAY
    je .arr_chk
    cmp rax, Z_OBJ
    je .arr_chk
    jmp .false
.int_chk:
    cmp qword [rdi + ZVAL_VAL], 0
    setne al
    movzx eax, al
    ret
.flt_chk:
    movsd xmm0, [rdi + ZVAL_VAL]
    xorpd xmm1, xmm1
    ucomisd xmm0, xmm1
    setne al
    movzx eax, al
    ret
.str_chk:
    mov rcx, [rdi + ZVAL_VAL]
    test rcx, rcx
    jz .false
    mov rdx, [rcx + STR_LEN]
    test rdx, rdx
    jz .false
    cmp rdx, 1
    jne .true
    mov r8, [rcx + STR_PTR]
    cmp byte [r8], '0'          ; PHP: "0" is false!
    je .false
.true:
    mov eax, 1
    ret
.arr_chk:
    mov rcx, [rdi + ZVAL_VAL]
    test rcx, rcx
    jz .false
    cmp qword [rcx + ARR_COUNT], 0
    setne al
    movzx eax, al
    ret
.false:
    xor eax, eax
    ret

global zval_to_int
; zval_to_int(const ZVal *z) -> int64_t
zval_to_int:
    test rdi, rdi
    jz .zero
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_NULL
    je .zero
    cmp rax, Z_BOOL
    je .val
    cmp rax, Z_INT
    je .val
    cmp rax, Z_FLOAT
    je .flt
    cmp rax, Z_STR
    je .str
    cmp rax, Z_ARRAY
    je .arr
    cmp rax, Z_OBJ
    je .arr
.zero:
    xor eax, eax
    ret
.val:
    mov rax, [rdi + ZVAL_VAL]
    ret
.flt:
    cvttsd2si rax, [rdi + ZVAL_VAL]
    ret
.str:
    mov rdi, [rdi + ZVAL_VAL]
    mov rsi, 10
    jmp str_intval
.arr:
    mov rcx, [rdi + ZVAL_VAL]
    test rcx, rcx
    jz .zero
    cmp qword [rcx + ARR_COUNT], 0
    setne al
    movzx eax, al
    ret

global zval_to_str
; zval_to_str(const ZVal *z) -> Str*
zval_to_str:
    test rdi, rdi
    jz str_empty
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_NULL
    je str_empty
    cmp rax, Z_STR
    je .is_str
    cmp rax, Z_INT
    je .is_int
    cmp rax, Z_BOOL
    je .is_bool
    cmp rax, Z_FLOAT
    je .is_flt
    cmp rax, Z_ARRAY
    je .is_arr
    jmp str_empty
.is_str:
    mov rax, [rdi + ZVAL_VAL]
    test rax, rax
    jz str_empty
    ret
.is_int:
    mov rdi, [rdi + ZVAL_VAL]
    jmp str_from_i64
.is_bool:
    cmp qword [rdi + ZVAL_VAL], 0
    je str_empty
    lea rdi, [s_true_1]
    mov rsi, 1
    jmp str_new
.is_flt:
    ; Exact PHP 4.4 (string)$float formatting (precision=14, %.14G)
    movsd xmm0, [rdi + ZVAL_VAL]
    jmp _rt_f64_to_str_g14
.is_arr:
    lea rdi, [s_array]
    mov rsi, 5
    jmp str_new

global zval_eq
; zval_eq(const ZVal *a, const ZVal *b, int64_t strict) -> 1 or 0
zval_eq:
    cmp rdi, rsi
    je .yes
    test rdi, rdi
    jz .chk_b_null
    test rsi, rsi
    jz .chk_a_null
    test rdx, rdx
    jz .loose
    ; Strict comparison
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, [rsi + ZVAL_TYPE]
    jne .no
    cmp rax, Z_NULL
    je .yes
    cmp rax, Z_STR
    je .str_eq
    cmp rax, Z_FLOAT
    je .flt_eq
    mov rcx, [rdi + ZVAL_VAL]
    cmp rcx, [rsi + ZVAL_VAL]
    je .yes
    jmp .no
.flt_eq:
    movsd xmm0, [rdi + ZVAL_VAL]
    ucomisd xmm0, [rsi + ZVAL_VAL]
    jne .no
    jp .no
    jmp .yes
.str_eq:
    mov rdi, [rdi + ZVAL_VAL]
    mov rsi, [rsi + ZVAL_VAL]
    jmp str_eq
.loose:
    ; If both are int/bool/null, compare ints; if both strings, compare strings (or numeric)
    mov rax, [rdi + ZVAL_TYPE]
    mov rcx, [rsi + ZVAL_TYPE]
    cmp rax, Z_STR
    jne .loose_non_both_str
    cmp rcx, Z_STR
    jne .loose_non_both_str
    mov rdi, [rdi + ZVAL_VAL]
    mov rsi, [rsi + ZVAL_VAL]
    jmp str_eq
.loose_non_both_str:
    cmp rax, Z_INT
    je .cmp_as_int
    cmp rcx, Z_INT
    je .cmp_as_int
    cmp rax, Z_BOOL
    je .cmp_as_bool
    cmp rcx, Z_BOOL
    je .cmp_as_bool
    ; Fallback: string compare
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    call zval_to_str
    mov rbx, rax
    mov rdi, r12
    call zval_to_str
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    add rsp, 8
    pop r12
    pop rbx
    ret
.cmp_as_int:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    call zval_to_int
    mov rbx, rax
    mov rdi, r12
    call zval_to_int
    cmp rbx, rax
    sete al
    movzx eax, al
    add rsp, 8
    pop r12
    pop rbx
    ret
.cmp_as_bool:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    call zval_to_bool
    mov rbx, rax
    mov rdi, r12
    call zval_to_bool
    cmp rbx, rax
    sete al
    movzx eax, al
    add rsp, 8
    pop r12
    pop rbx
    ret
.chk_b_null:
    test rdx, rdx
    jnz .no
    cmp qword [rsi + ZVAL_TYPE], Z_NULL
    je .yes
    jmp .no
.chk_a_null:
    test rdx, rdx
    jnz .no
    cmp qword [rdi + ZVAL_TYPE], Z_NULL
    je .yes
    jmp .no
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ============================================================================
; PHP 4.4 Key Canonicalization & Hashing
; ============================================================================
global php_key_canonicalize
; php_key_canonicalize(const uint8_t *ptr, uint64_t len)
; Returns: rax = 1 if canonical int (and rdx = int64_t val), else rax = 0.
; Rules: "0" -> 0; optional '-' + [1-9][0-9]* within signed int64 range.
php_key_canonicalize:
    test rsi, rsi
    jz .not_int
    test rdi, rdi
    jz .not_int
    ; Single char '0'
    cmp rsi, 1
    jne .multi
    movzx eax, byte [rdi]
    cmp al, '0'
    jb .not_int
    cmp al, '9'
    ja .not_int
    sub eax, '0'
    mov rdx, rax
    mov eax, 1
    ret
.multi:
    xor ecx, ecx                ; idx = 0
    xor r8d, r8d                ; neg = 0
    mov al, [rdi]
    cmp al, '-'
    jne .first_digit
    mov r8d, 1
    inc rcx
    cmp rcx, rsi
    jae .not_int
    mov al, [rdi + rcx]
.first_digit:
    ; First digit MUST be '1'..'9' (rejects "00", "01", "-0", "-01")
    cmp al, '1'
    jb .not_int
    cmp al, '9'
    ja .not_int
    ; Max digits for int64 is 19
    mov r9, rsi
    sub r9, rcx
    cmp r9, 19
    ja .not_int
    xor rdx, rdx                ; unsigned acc
    mov r10, 10
.dloop:
    cmp rcx, rsi
    jae .check_range
    movzx eax, byte [rdi + rcx]
    cmp al, '0'
    jb .not_int
    cmp al, '9'
    ja .not_int
    sub eax, '0'
    ; Check overflow before acc * 10 + digit
    mov r11, 0x1999999999999999 ; floor(UINT64_MAX / 10)
    cmp rdx, r11
    ja .not_int
    imul rdx, r10
    add rdx, rax
    jc .not_int
    inc rcx
    jmp .dloop
.check_range:
    test r8d, r8d
    jnz .neg_range
    ; Positive: must be <= 0x7FFFFFFFFFFFFFFF
    mov r11, 0x7FFFFFFFFFFFFFFF
    cmp rdx, r11
    ja .not_int
    mov eax, 1
    ret
.neg_range:
    ; Negative: magnitude must be <= 0x8000000000000000
    mov r11, 0x8000000000000000
    cmp rdx, r11
    ja .not_int
    neg rdx
    mov eax, 1
    ret
.not_int:
    xor eax, eax
    xor edx, edx
    ret

; Internal: FNV-1a 64-bit hash of bytes (rdi=ptr, rsi=len) -> rax
_hash_bytes:
    mov rax, 0xcbf29ce484222325
    mov r8,  0x00000100000001b3
    xor ecx, ecx
.loop:
    cmp rcx, rsi
    jae .done
    movzx edx, byte [rdi + rcx]
    xor rax, rdx
    imul rax, r8
    inc rcx
    jmp .loop
.done:
    ret

; Internal: hash int64 (rdi=key_int) -> rax
_hash_int:
    mov rax, rdi
    mov rcx, 0x9E3779B97F4A7C15
    imul rax, rcx
    mov rcx, rax
    shr rcx, 33
    xor rax, rcx
    ret

; ============================================================================
; PhpArray Core Operations
; ============================================================================
global arr_new_arena
; arr_new_arena(Arena *arena, uint64_t initial_cap) -> PhpArray*
arr_new_arena:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; arena
    mov r12, rsi                ; cap
    mov rax, 0x0100000000000000 ; max cap so cap*8 never overflows
    cmp r12, rax
    ja .fail
    ; Round cap up to power of 2 >= 16
    mov rcx, 16
.pow2:
    cmp rcx, r12
    jae .cap_ok
    shl rcx, 1
    jc .fail
    jz .fail
    jmp .pow2
.cap_ok:
    mov r12, rcx
    mov rdi, rbx
    mov rsi, ARR_SIZE
    call arena_calloc
    test rax, rax
    jz .fail
    mov r13, rax

    mov rdi, rbx
    mov rsi, r12
    shl rsi, 3                  ; cap * 8 bytes
    call arena_calloc
    test rax, rax
    jz .fail

    mov [r13 + ARR_BUCKET_CAP], r12
    mov [r13 + ARR_BUCKETS],    rax
    mov [r13 + ARR_ARENA],      rbx
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

global arr_new_cap
arr_new_cap:
    mov rsi, rdi
    lea rdi, [g_arena_req]
    jmp arr_new_arena

global arr_new
arr_new:
    lea rdi, [g_arena_req]
    mov rsi, 16
    jmp arr_new_arena

; Internal: rehash array (rdi=arr, rsi=new_cap)
_arr_rehash:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; arr
    mov r12, rsi                ; new_cap (power of 2)
    mov rax, 0x0100000000000000
    cmp r12, rax
    ja .done

    mov rdi, [rbx + ARR_ARENA]
    mov rsi, r12
    shl rsi, 3
    call arena_calloc
    test rax, rax
    jz .done
    mov r13, rax                ; new buckets
    mov [rbx + ARR_BUCKETS], r13
    mov [rbx + ARR_BUCKET_CAP], r12

    mov r8, r12
    dec r8                      ; mask = new_cap - 1
    mov rcx, [rbx + ARR_HEAD]
.loop:
    test rcx, rcx
    jz .done
    mov rdx, [rcx + ENTRY_HASH]
    and rdx, r8
    mov rax, [r13 + rdx*8]
    mov [rcx + ENTRY_HASH_NEXT], rax
    mov [r13 + rdx*8], rcx
    mov rcx, [rcx + ENTRY_NEXT]
    jmp .loop
.done:
    pop r13
    pop r12
    pop rbx
    ret

; Internal: find entry by int key (rdi=arr, rsi=key_int) -> Entry* or NULL
_arr_find_int:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, r12
    call _hash_int
    mov rcx, [rbx + ARR_BUCKET_CAP]
    dec rcx
    and rax, rcx
    mov rdx, [rbx + ARR_BUCKETS]
    mov rax, [rdx + rax*8]
.loop:
    test rax, rax
    jz .done
    cmp qword [rax + ENTRY_KEY_IS_INT], 1
    jne .next
    cmp [rax + ENTRY_KEY_INT], r12
    je .done
.next:
    mov rax, [rax + ENTRY_HASH_NEXT]
    jmp .loop
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; Internal: find entry by canonicalized string key (rdi=arr, rsi=ptr, rdx=len) -> Entry* or NULL
_arr_find_str_raw:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; arr
    mov r12, rsi                ; ptr
    mov r13, rdx                ; len
    mov rdi, r12
    mov rsi, r13
    call _hash_bytes
    mov r14, rax                ; hash
    mov rcx, [rbx + ARR_BUCKET_CAP]
    dec rcx
    and rax, rcx
    mov rdx, [rbx + ARR_BUCKETS]
    mov rbx, [rdx + rax*8]
.loop:
    test rbx, rbx
    jz .nf
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    jne .next
    cmp [rbx + ENTRY_HASH], r14
    jne .next
    mov r8, [rbx + ENTRY_KEY_STR]
    cmp [r8 + STR_LEN], r13
    jne .next
    test r13, r13
    jz .found
    mov rdi, [r8 + STR_PTR]
    mov rsi, r12
    mov rdx, r13
    call rt_memcmp
    test rax, rax
    jz .found
.next:
    mov rbx, [rbx + ENTRY_HASH_NEXT]
    jmp .loop
.found:
    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.nf:
    xor eax, eax
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; arr_set_int(PhpArray *arr, int64_t key, ZVal *val)
; ----------------------------------------------------------------------------
global arr_set_int
arr_set_int:
    test rdi, rdi
    jz .ret_early
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; arr
    mov r12, rsi                ; key_int
    mov r13, rdx                ; val

    ; Update next_int if key >= next_int
    cmp r12, [rbx + ARR_NEXT_INT]
    jl .no_next_upd
    lea rax, [r12 + 1]
    mov [rbx + ARR_NEXT_INT], rax
.no_next_upd:
    mov rdi, rbx
    mov rsi, r12
    call _arr_find_int
    test rax, rax
    jz .insert
    mov [rax + ENTRY_VAL], r13
    jmp .done

.insert:
    ; Rehash if load >= 0.5
    mov rax, [rbx + ARR_COUNT]
    inc rax
    shl rax, 1
    cmp rax, [rbx + ARR_BUCKET_CAP]
    jb .no_grow
    mov rdi, rbx
    mov rsi, [rbx + ARR_BUCKET_CAP]
    shl rsi, 1
    call _arr_rehash
.no_grow:
    mov rdi, [rbx + ARR_ARENA]
    mov rsi, ENTRY_SIZE
    call arena_calloc
    test rax, rax
    jz .done
    mov r14, rax
    mov qword [r14 + ENTRY_KEY_IS_INT], 1
    mov [r14 + ENTRY_KEY_INT], r12
    mov [r14 + ENTRY_VAL], r13
    mov rdi, r12
    call _hash_int
    mov [r14 + ENTRY_HASH], rax

    ; Insert into hash bucket
    mov rcx, [rbx + ARR_BUCKET_CAP]
    dec rcx
    and rax, rcx
    mov rdx, [rbx + ARR_BUCKETS]
    mov r8, [rdx + rax*8]
    mov [r14 + ENTRY_HASH_NEXT], r8
    mov [rdx + rax*8], r14

    ; Append to insertion-order doubly-linked list
    mov r8, [rbx + ARR_TAIL]
    mov [r14 + ENTRY_PREV], r8
    mov qword [r14 + ENTRY_NEXT], 0
    test r8, r8
    jz .first
    mov [r8 + ENTRY_NEXT], r14
    jmp .set_tail
.first:
    mov [rbx + ARR_HEAD], r14
.set_tail:
    mov [rbx + ARR_TAIL], r14
    inc qword [rbx + ARR_COUNT]

.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_early:
    ret

; ----------------------------------------------------------------------------
; arr_set_str(PhpArray *arr, const Str *key, ZVal *val)
; Applies exact PHP 4.4 int/string key coercion!
; ----------------------------------------------------------------------------
global arr_set_str
arr_set_str:
    test rdi, rdi
    jz .ret_early
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; arr
    mov r12, rsi                ; key Str*
    mov r13, rdx                ; val

    test r12, r12
    jnz .have_k
    call str_empty
    test rax, rax
    jz .done
    mov r12, rax
.have_k:
    mov rdi, [r12 + STR_PTR]
    mov rsi, [r12 + STR_LEN]
    call php_key_canonicalize
    test rax, rax
    jz .is_str_key
    ; Canonical integer key!
    mov rdi, rbx
    mov rsi, rdx
    mov rdx, r13
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    jmp arr_set_int

.is_str_key:
    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call _arr_find_str_raw
    test rax, rax
    jz .insert
    mov [rax + ENTRY_VAL], r13
    jmp .done

.insert:
    mov rax, [rbx + ARR_COUNT]
    inc rax
    shl rax, 1
    cmp rax, [rbx + ARR_BUCKET_CAP]
    jb .no_grow
    mov rdi, rbx
    mov rsi, [rbx + ARR_BUCKET_CAP]
    shl rsi, 1
    call _arr_rehash
.no_grow:
    ; Copy key string into array's arena so key lifetime matches array
    mov rdi, [rbx + ARR_ARENA]
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call str_from_arena
    test rax, rax
    jz .done
    mov r15, rax                ; copied key Str*

    mov rdi, [rbx + ARR_ARENA]
    mov rsi, ENTRY_SIZE
    call arena_calloc
    test rax, rax
    jz .done
    mov r14, rax
    mov qword [r14 + ENTRY_KEY_IS_INT], 0
    mov [r14 + ENTRY_KEY_STR], r15
    mov [r14 + ENTRY_VAL], r13

    mov rdi, [r15 + STR_PTR]
    mov rsi, [r15 + STR_LEN]
    call _hash_bytes
    mov [r14 + ENTRY_HASH], rax

    mov rcx, [rbx + ARR_BUCKET_CAP]
    dec rcx
    and rax, rcx
    mov rdx, [rbx + ARR_BUCKETS]
    mov r8, [rdx + rax*8]
    mov [r14 + ENTRY_HASH_NEXT], r8
    mov [rdx + rax*8], r14

    mov r8, [rbx + ARR_TAIL]
    mov [r14 + ENTRY_PREV], r8
    mov qword [r14 + ENTRY_NEXT], 0
    test r8, r8
    jz .first
    mov [r8 + ENTRY_NEXT], r14
    jmp .set_tail
.first:
    mov [rbx + ARR_HEAD], r14
.set_tail:
    mov [rbx + ARR_TAIL], r14
    inc qword [rbx + ARR_COUNT]
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_early:
    ret

global arr_set_cstr
; arr_set_cstr(PhpArray *arr, const char *cstr_key, ZVal *val)
arr_set_cstr:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rdx
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    call arr_set_str
    add rsp, 8
    pop r12
    pop rbx
    ret

global arr_push
; arr_push(PhpArray *arr, ZVal *val)
arr_push:
    test rdi, rdi
    jz .ret_early
    mov rdx, rsi
    mov rsi, [rdi + ARR_NEXT_INT]
    jmp arr_set_int
.ret_early:
    ret

; ----------------------------------------------------------------------------
; Lookups: arr_get_int, arr_get_str, arr_get_cstr -> ZVal* or NULL
; ----------------------------------------------------------------------------
global arr_get_int
arr_get_int:
    test rdi, rdi
    jz .null
    sub rsp, 8
    call _arr_find_int
    add rsp, 8
    test rax, rax
    jz .null
    mov rax, [rax + ENTRY_VAL]
    ret
.null:
    xor eax, eax
    ret

global arr_get_str
arr_get_str:
    test rdi, rdi
    jz .null
    test rsi, rsi
    jz .null
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, [r12 + STR_PTR]
    mov rsi, [r12 + STR_LEN]
    call php_key_canonicalize
    test rax, rax
    jz .str_lookup
    mov rdi, rbx
    mov rsi, rdx
    call _arr_find_int
    jmp .ret_e
.str_lookup:
    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call _arr_find_str_raw
.ret_e:
    test rax, rax
    jz .ret_null
    mov rax, [rax + ENTRY_VAL]
    add rsp, 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global arr_get_cstr
arr_get_cstr:
    test rdi, rdi
    jz .null
    test rsi, rsi
    jz .null
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, r12
    call rt_strlen
    mov rdx, rax
    mov rdi, r12
    mov rsi, rdx
    mov [rsp], rdx
    call php_key_canonicalize
    mov r8, [rsp]               ; len
    test rax, rax
    jz .str_l
    mov rdi, rbx
    mov rsi, rdx
    call _arr_find_int
    jmp .done
.str_l:
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r8
    call _arr_find_str_raw
.done:
    test rax, rax
    jz .ret_null
    mov rax, [rax + ENTRY_VAL]
    add rsp, 8
    pop r12
    pop rbx
    ret
.ret_null:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; isset & array_key_exists
; ----------------------------------------------------------------------------
global arr_key_exists_int
arr_key_exists_int:
    test rdi, rdi
    jz .no
    sub rsp, 8
    call _arr_find_int
    add rsp, 8
    test rax, rax
    setnz al
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

global arr_key_exists_str
arr_key_exists_str:
    test rdi, rdi
    jz .no
    test rsi, rsi
    jz .no
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, [r12 + STR_PTR]
    mov rsi, [r12 + STR_LEN]
    call php_key_canonicalize
    test rax, rax
    jz .sl
    mov rdi, rbx
    mov rsi, rdx
    call _arr_find_int
    jmp .chk
.sl:
    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call _arr_find_str_raw
.chk:
    test rax, rax
    setnz al
    movzx eax, al
    add rsp, 8
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    ret

global arr_isset_int
arr_isset_int:
    sub rsp, 8
    call arr_get_int
    add rsp, 8
    test rax, rax
    jz .no
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    setne al
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

global arr_isset_str
arr_isset_str:
    sub rsp, 8
    call arr_get_str
    add rsp, 8
    test rax, rax
    jz .no
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    setne al
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; Unlink helper & arr_unset_int / arr_unset_str
; ----------------------------------------------------------------------------
; Internal: _arr_unlink_entry(PhpArray *arr, Entry *e)
_arr_unlink_entry:
    ; Remove from hash bucket chain
    mov rax, [rsi + ENTRY_HASH]
    mov rcx, [rdi + ARR_BUCKET_CAP]
    dec rcx
    and rax, rcx
    mov rdx, [rdi + ARR_BUCKETS]
    lea r8, [rdx + rax*8]       ; ptr to prev link
.hloop:
    mov r9, [r8]
    test r9, r9
    jz .hdone
    cmp r9, rsi
    je .hfound
    lea r8, [r9 + ENTRY_HASH_NEXT]
    jmp .hloop
.hfound:
    mov r10, [rsi + ENTRY_HASH_NEXT]
    mov [r8], r10
.hdone:
    ; Remove from doubly-linked list
    mov r8, [rsi + ENTRY_PREV]
    mov r9, [rsi + ENTRY_NEXT]
    test r8, r8
    jz .was_head
    mov [r8 + ENTRY_NEXT], r9
    jmp .chk_tail
.was_head:
    mov [rdi + ARR_HEAD], r9
.chk_tail:
    test r9, r9
    jz .was_tail
    mov [r9 + ENTRY_PREV], r8
    jmp .dec_cnt
.was_tail:
    mov [rdi + ARR_TAIL], r8
.dec_cnt:
    cmp [rdi + ARR_ITER], rsi
    jne .no_iter_upd
    mov [rdi + ARR_ITER], r9
.no_iter_upd:
    dec qword [rdi + ARR_COUNT]
    ret

global arr_unset_int
arr_unset_int:
    test rdi, rdi
    jz .done
    push rbx
    mov rbx, rdi
    call _arr_find_int
    test rax, rax
    jz .pop_done
    mov rdi, rbx
    mov rsi, rax
    call _arr_unlink_entry
.pop_done:
    pop rbx
.done:
    ret

global arr_unset_str
arr_unset_str:
    test rdi, rdi
    jz .done
    test rsi, rsi
    jz .done
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, [r12 + STR_PTR]
    mov rsi, [r12 + STR_LEN]
    call php_key_canonicalize
    test rax, rax
    jz .sl
    mov rdi, rbx
    mov rsi, rdx
    call _arr_find_int
    jmp .un
.sl:
    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call _arr_find_str_raw
.un:
    test rax, rax
    jz .ret
    mov rdi, rbx
    mov rsi, rax
    call _arr_unlink_entry
.ret:
    add rsp, 8
    pop r12
    pop rbx
.done:
    ret

; ----------------------------------------------------------------------------
; Count, Iteration, Clone, Keys, Values
; ----------------------------------------------------------------------------
global arr_count
arr_count:
    xor eax, eax
    test rdi, rdi
    jz .done
    mov rax, [rdi + ARR_COUNT]
.done:
    ret

global arr_iter_reset
arr_iter_reset:
    test rdi, rdi
    jz .done
    mov rax, [rdi + ARR_HEAD]
    mov [rdi + ARR_ITER], rax
.done:
    ret

global arr_iter_next
; arr_iter_next(PhpArray *arr) -> PhpArrayEntry* or NULL
arr_iter_next:
    xor eax, eax
    test rdi, rdi
    jz .done
    mov rax, [rdi + ARR_ITER]
    test rax, rax
    jz .done
    mov rcx, [rax + ENTRY_NEXT]
    mov [rdi + ARR_ITER], rcx
.done:
    ret

global arr_clone
arr_clone:
    push rbx
    push r12
    push r13
    mov r12, rdi
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    cmp qword [r13 + ENTRY_KEY_IS_INT], 1
    je .is_i
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_KEY_STR]
    mov rdx, [r13 + ENTRY_VAL]
    call arr_set_str
    jmp .next
.is_i:
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_KEY_INT]
    mov rdx, [r13 + ENTRY_VAL]
    call arr_set_int
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

global arr_keys
arr_keys:
    push rbx
    push r12
    push r13
    mov r12, rdi
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    cmp qword [r13 + ENTRY_KEY_IS_INT], 1
    je .is_i
    mov rdi, [r13 + ENTRY_KEY_STR]
    call zval_str
    jmp .push
.is_i:
    mov rdi, [r13 + ENTRY_KEY_INT]
    call zval_int
.push:
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

global arr_values
arr_values:
    push rbx
    push r12
    push r13
    mov r12, rdi
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    mov rdi, rbx
    mov rsi, [r13 + ENTRY_VAL]
    call arr_push
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; arr_merge(PhpArray *a, PhpArray *b) -> PhpArray*
; Exact PHP array_merge: int keys renumbered from 0; string keys overwritten by b.
; ----------------------------------------------------------------------------
global arr_merge
arr_merge:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi
    mov r13, rsi
    call arr_new
    mov rbx, rax

    ; Process a then b
    mov r14, r12
    call ._merge_one
    mov r14, r13
    call ._merge_one

    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

._merge_one:
    test r14, r14
    jz .m_ret
    push r15
    mov r15, [r14 + ARR_HEAD]
.m_loop:
    test r15, r15
    jz .m_done
    cmp qword [r15 + ENTRY_KEY_IS_INT], 1
    je .m_int
    mov rdi, rbx
    mov rsi, [r15 + ENTRY_KEY_STR]
    mov rdx, [r15 + ENTRY_VAL]
    call arr_set_str
    jmp .m_next
.m_int:
    mov rdi, rbx
    mov rsi, [r15 + ENTRY_VAL]
    call arr_push
.m_next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .m_loop
.m_done:
    pop r15
.m_ret:
    ret

; ----------------------------------------------------------------------------
; arr_slice(PhpArray *arr, int64_t offset, int64_t length, int64_t has_len) -> PhpArray*
; ----------------------------------------------------------------------------
global arr_slice
arr_slice:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; arr
    mov r13, rsi                ; offset
    mov r14, rdx                ; length
    mov r15, rcx                ; has_len
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r8, [r12 + ARR_COUNT]
    test r13, r13
    jns .off_ok
    add r13, r8
    jns .off_ok
    xor r13d, r13d
.off_ok:
    cmp r13, r8
    jae .done
    ; Compute end index in r9
    test r15, r15
    jnz .have_len
    mov r9, r8
    jmp .walk
.have_len:
    test r14, r14
    jns .pos_len
    mov r9, r8
    add r9, r14
    jmp .walk
.pos_len:
    lea r9, [r13 + r14]
    cmp r9, r8
    jbe .walk
    mov r9, r8
.walk:
    cmp r9, r13
    jle .done
    mov r14, [r12 + ARR_HEAD]
    xor r15d, r15d              ; idx = 0
.loop:
    test r14, r14
    jz .done
    cmp r15, r9
    jae .done
    cmp r15, r13
    jb .next
    sub rsp, 8
    push r9
    cmp qword [r14 + ENTRY_KEY_IS_INT], 1
    je .is_i
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_KEY_STR]
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_str
    jmp .after_set
.is_i:
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_VAL]
    call arr_push
.after_set:
    pop r9
    add rsp, 8
.next:
    inc r15
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; arr_pop, arr_shift, arr_unshift
; ----------------------------------------------------------------------------
global arr_pop
; arr_pop(PhpArray *arr) -> ZVal* or NULL
arr_pop:
    test rdi, rdi
    jz .null
    mov rsi, [rdi + ARR_TAIL]
    test rsi, rsi
    jz .null
    push rbx
    mov rbx, [rsi + ENTRY_VAL]
    call _arr_unlink_entry
    mov rax, rbx
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global arr_shift
; arr_shift(PhpArray *arr) -> ZVal* or NULL (reindexes int keys per PHP 4.4)
arr_shift:
    test rdi, rdi
    jz .null
    mov rsi, [rdi + ARR_HEAD]
    test rsi, rsi
    jz .null
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, [rsi + ENTRY_VAL]
    call _arr_unlink_entry
    ; Renumber all int keys from 0 and rehash
    xor ecx, ecx
    mov r8, [rbx + ARR_HEAD]
.reidx:
    test r8, r8
    jz .rehash
    cmp qword [r8 + ENTRY_KEY_IS_INT], 1
    jne .rnext
    mov [r8 + ENTRY_KEY_INT], rcx
    push rcx
    push r8
    mov rdi, rcx
    call _hash_int
    pop r8
    pop rcx
    mov [r8 + ENTRY_HASH], rax
    inc rcx
.rnext:
    mov r8, [r8 + ENTRY_NEXT]
    jmp .reidx
.rehash:
    mov [rbx + ARR_NEXT_INT], rcx
    mov rdi, rbx
    mov rsi, [rbx + ARR_BUCKET_CAP]
    call _arr_rehash
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global arr_unshift
; arr_unshift(PhpArray *arr, ZVal *val) -> new count
arr_unshift:
    test rdi, rdi
    jz .ret_zero
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; arr
    mov r12, rsi                ; val

    ; Allocate new entry and prepend to head
    mov rdi, [rbx + ARR_ARENA]
    mov rsi, ENTRY_SIZE
    call arena_calloc
    test rax, rax
    jz .oom
    mov r13, rax
    mov qword [r13 + ENTRY_KEY_IS_INT], 1
    mov qword [r13 + ENTRY_KEY_INT], 0
    mov [r13 + ENTRY_VAL], r12
    mov r8, [rbx + ARR_HEAD]
    mov [r13 + ENTRY_NEXT], r8
    mov qword [r13 + ENTRY_PREV], 0
    test r8, r8
    jz .empty
    mov [r8 + ENTRY_PREV], r13
    jmp .set_h
.empty:
    mov [rbx + ARR_TAIL], r13
.set_h:
    mov [rbx + ARR_HEAD], r13
    inc qword [rbx + ARR_COUNT]

    ; Renumber all int keys from 0 and rehash
    xor ecx, ecx
    mov r8, [rbx + ARR_HEAD]
.reidx:
    test r8, r8
    jz .rehash
    cmp qword [r8 + ENTRY_KEY_IS_INT], 1
    jne .rnext
    mov [r8 + ENTRY_KEY_INT], rcx
    push rcx
    push r8
    mov rdi, rcx
    call _hash_int
    pop r8
    pop rcx
    mov [r8 + ENTRY_HASH], rax
    inc rcx
.rnext:
    mov r8, [r8 + ENTRY_NEXT]
    jmp .reidx
.rehash:
    mov [rbx + ARR_NEXT_INT], rcx
    mov rax, [rbx + ARR_COUNT]
    shl rax, 1
    mov rsi, [rbx + ARR_BUCKET_CAP]
    cmp rax, rsi
    jb .do_rh
    shl rsi, 1
.do_rh:
    mov rdi, rbx
    call _arr_rehash
    mov rax, [rbx + ARR_COUNT]
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    mov rax, [rbx + ARR_COUNT]
    pop r13
    pop r12
    pop rbx
    ret
.ret_zero:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; arr_in_array, arr_search, arr_unique, arr_reverse, arr_diff, arr_flip, arr_change_key_case
; ----------------------------------------------------------------------------
global arr_in_array
; arr_in_array(const ZVal *needle, PhpArray *arr, int64_t strict) -> 1 or 0
arr_in_array:
    test rsi, rsi
    jz .no
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rdx
    mov rbx, [rsi + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .not_found
    mov rdi, r12
    mov rsi, [rbx + ENTRY_VAL]
    mov rdx, r13
    call zval_eq
    test eax, eax
    jnz .found
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.found:
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret
.not_found:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    ret

global arr_search
; arr_search(const ZVal *needle, PhpArray *arr, int64_t strict) -> ZVal* (matching key) or NULL
arr_search:
    test rsi, rsi
    jz .null
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rdx
    mov rbx, [rsi + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .nf
    mov rdi, r12
    mov rsi, [rbx + ENTRY_VAL]
    mov rdx, r13
    call zval_eq
    test eax, eax
    jnz .found
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.found:
    cmp qword [rbx + ENTRY_KEY_IS_INT], 1
    je .ki
    mov rdi, [rbx + ENTRY_KEY_STR]
    call zval_str
    pop r13
    pop r12
    pop rbx
    ret
.ki:
    mov rdi, [rbx + ENTRY_KEY_INT]
    call zval_int
    pop r13
    pop r12
    pop rbx
    ret
.nf:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global arr_unique
; arr_unique(PhpArray *arr) -> PhpArray* (compares string representations, preserves first keys)
arr_unique:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi
    call arr_new
    mov rbx, rax                ; result
    call arr_new
    mov r13, rax                ; seen set (keyed by string val)
    test r12, r12
    jz .done
    mov r14, [r12 + ARR_HEAD]
.loop:
    test r14, r14
    jz .done
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov [rsp], rax
    mov rdi, r13
    mov rsi, rax
    call arr_key_exists_str
    mov rsi, [rsp]              ; str_val
    test eax, eax
    jnz .next
    ; Mark seen
    mov [rsp], rsi
    mov rdi, 1
    call zval_int
    mov rsi, [rsp]
    mov rdi, r13
    mov rdx, rax
    call arr_set_str
    ; Add to result with original key
    cmp qword [r14 + ENTRY_KEY_IS_INT], 1
    je .is_i
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_KEY_STR]
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_str
    jmp .next
.is_i:
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_KEY_INT]
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_int
.next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global arr_reverse
; arr_reverse(PhpArray *arr, int64_t preserve_keys) -> PhpArray*
arr_reverse:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi
    mov r13, rsi
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r14, [r12 + ARR_TAIL]
.loop:
    test r14, r14
    jz .done
    cmp qword [r14 + ENTRY_KEY_IS_INT], 1
    je .is_i
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_KEY_STR]
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_str
    jmp .next
.is_i:
    test r13, r13
    jz .push_i
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_KEY_INT]
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_int
    jmp .next
.push_i:
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_VAL]
    call arr_push
.next:
    mov r14, [r14 + ENTRY_PREV]
    jmp .loop
.done:
    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global arr_diff
; arr_diff(PhpArray *a, PhpArray *b) -> PhpArray* (elements in a whose string repr not in b)
arr_diff:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13, rsi
    call arr_new
    mov rbx, rax
    call arr_new
    mov r14, rax                ; set of stringified vals in b
    test r13, r13
    jz .scan_a
    mov r15, [r13 + ARR_HEAD]
.fill_b:
    test r15, r15
    jz .scan_a
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    sub rsp, 8
    push rax
    mov rdi, 1
    call zval_int
    pop rsi
    add rsp, 8
    mov rdi, r14
    mov rdx, rax
    call arr_set_str
    mov r15, [r15 + ENTRY_NEXT]
    jmp .fill_b
.scan_a:
    test r12, r12
    jz .done
    mov r15, [r12 + ARR_HEAD]
.aloop:
    test r15, r15
    jz .done
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    mov rdi, r14
    mov rsi, rax
    call arr_key_exists_str
    test eax, eax
    jnz .anext
    cmp qword [r15 + ENTRY_KEY_IS_INT], 1
    je .ai
    mov rdi, rbx
    mov rsi, [r15 + ENTRY_KEY_STR]
    mov rdx, [r15 + ENTRY_VAL]
    call arr_set_str
    jmp .anext
.ai:
    mov rdi, rbx
    mov rsi, [r15 + ENTRY_KEY_INT]
    mov rdx, [r15 + ENTRY_VAL]
    call arr_set_int
.anext:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .aloop
.done:
    mov rax, rbx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global arr_flip
; arr_flip(PhpArray *arr) -> PhpArray*
arr_flip:
    push rbx
    push r12
    push r13
    mov r12, rdi
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    ; Build new value from old key
    cmp qword [r13 + ENTRY_KEY_IS_INT], 1
    je .k_int
    mov rdi, [r13 + ENTRY_KEY_STR]
    call zval_str
    jmp .have_nv
.k_int:
    mov rdi, [r13 + ENTRY_KEY_INT]
    call zval_int
.have_nv:
    sub rsp, 8
    push rax                    ; new val
    mov r8, [r13 + ENTRY_VAL]
    cmp qword [r8 + ZVAL_TYPE], Z_INT
    je .v_int
    mov rdi, r8
    call zval_to_str
    pop rdx
    add rsp, 8
    mov rdi, rbx
    mov rsi, rax
    call arr_set_str
    jmp .next
.v_int:
    pop rdx
    add rsp, 8
    mov rdi, rbx
    mov rsi, [r8 + ZVAL_VAL]
    call arr_set_int
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

global arr_change_key_case
; arr_change_key_case(PhpArray *arr, int64_t to_upper) -> PhpArray*
arr_change_key_case:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi
    mov r13, rsi
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov r14, [r12 + ARR_HEAD]
.loop:
    test r14, r14
    jz .done
    cmp qword [r14 + ENTRY_KEY_IS_INT], 1
    je .ki
    mov rdi, [r14 + ENTRY_KEY_STR]
    test r13, r13
    jnz .up
    call str_tolower
    jmp .set_s
.up:
    call str_toupper
.set_s:
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_str
    jmp .next
.ki:
    mov rdi, rbx
    mov rsi, [r14 + ENTRY_KEY_INT]
    mov rdx, [r14 + ENTRY_VAL]
    call arr_set_int
.next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Sorting: Merge Sort on PhpArray Doubly-Linked List
; ============================================================================
; Internal: _list_merge_sort(Entry *head, int64_t (*cmp)(Entry *a, Entry *b, void *ctx), void *ctx) -> Entry*
_list_merge_sort:
    test rdi, rdi
    jz .ret_head
    cmp qword [rdi + ENTRY_NEXT], 0
    je .ret_head

    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rsi                ; cmp
    mov r13, rdx                ; ctx

    ; Split list in half using slow/fast pointers
    mov rbx, rdi                ; slow
    mov r8, [rdi + ENTRY_NEXT]  ; fast
.split:
    test r8, r8
    jz .split_done
    mov r8, [r8 + ENTRY_NEXT]
    test r8, r8
    jz .split_done
    mov rbx, [rbx + ENTRY_NEXT]
    mov r8, [r8 + ENTRY_NEXT]
    jmp .split
.split_done:
    mov r14, [rbx + ENTRY_NEXT] ; right half
    mov qword [rbx + ENTRY_NEXT], 0
    mov r15, rdi                ; left half

    ; Sort left
    mov rdi, r15
    mov rsi, r12
    mov rdx, r13
    call _list_merge_sort
    mov r15, rax

    ; Sort right
    mov rdi, r14
    mov rsi, r12
    mov rdx, r13
    call _list_merge_sort
    mov r14, rax

    ; Merge r15 and r14
    sub rsp, 16                 ; [rsp]=dummy.next, [rsp+8]=tail
    mov qword [rsp], 0
    lea rbx, [rsp]              ; tail_next_ptr = &dummy_head
.mloop:
    test r15, r15
    jz .append_r
    test r14, r14
    jz .append_l
    mov rdi, r15
    mov rsi, r14
    mov rdx, r13
    call r12
    test rax, rax
    jg .take_r
    mov [rbx], r15
    lea rbx, [r15 + ENTRY_NEXT]
    mov r15, [r15 + ENTRY_NEXT]
    jmp .mloop
.take_r:
    mov [rbx], r14
    lea rbx, [r14 + ENTRY_NEXT]
    mov r14, [r14 + ENTRY_NEXT]
    jmp .mloop
.append_r:
    mov [rbx], r14
    jmp .mdone
.append_l:
    mov [rbx], r15
.mdone:
    mov rax, [rsp]
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_head:
    mov rax, rdi
    ret

; Internal: repair prev pointers and arr->head / arr->tail after sorting
_arr_fix_links:
    ; rdi = arr, rsi = new_head
    mov [rdi + ARR_HEAD], rsi
    xor r8d, r8d                ; prev = NULL
    mov rcx, rsi
.loop:
    test rcx, rcx
    jz .done
    mov [rcx + ENTRY_PREV], r8
    mov r8, rcx
    mov rcx, [rcx + ENTRY_NEXT]
    jmp .loop
.done:
    mov [rdi + ARR_TAIL], r8
    ret

; Comparators for sort / ksort / natcasesort / uksort
_cmp_val_default:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, [rdi + ENTRY_VAL]
    mov r12, [rsi + ENTRY_VAL]
    mov rax, [rbx + ZVAL_TYPE]
    mov rcx, [r12 + ZVAL_TYPE]
    cmp rax, Z_INT
    jne .as_str
    cmp rcx, Z_INT
    jne .as_str
    mov rax, [rbx + ZVAL_VAL]
    mov rdx, [r12 + ZVAL_VAL]
    cmp rax, rdx
    jl .int_lt
    jg .int_gt
    xor eax, eax
    jmp .int_ret
.int_lt:
    mov rax, -1
    jmp .int_ret
.int_gt:
    mov eax, 1
.int_ret:
    add rsp, 8
    pop r12
    pop rbx
    ret
.as_str:
    mov rdi, rbx
    call zval_to_str
    mov rbx, rax
    mov rdi, r12
    call zval_to_str
    mov rdi, rbx
    mov rsi, rax
    call str_cmp
    add rsp, 8
    pop r12
    pop rbx
    ret

_cmp_key_default:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rax, [rbx + ENTRY_KEY_IS_INT]
    cmp rax, [r12 + ENTRY_KEY_IS_INT]
    jne .mixed
    test rax, rax
    jz .both_str
    ; Both int
    mov rax, [rbx + ENTRY_KEY_INT]
    cmp rax, [r12 + ENTRY_KEY_INT]
    jl .lt
    jg .gt
    xor eax, eax
    jmp .ret
.both_str:
    mov rdi, [rbx + ENTRY_KEY_STR]
    mov rsi, [r12 + ENTRY_KEY_STR]
    call str_cmp
    jmp .ret
.mixed:
    ; Convert both to strings and compare (or int < str)
    cmp qword [rbx + ENTRY_KEY_IS_INT], 1
    je .a_int
    mov rbx, [rbx + ENTRY_KEY_STR]
    jmp .b_key
.a_int:
    mov rdi, [rbx + ENTRY_KEY_INT]
    call str_from_i64
    mov rbx, rax
.b_key:
    cmp qword [r12 + ENTRY_KEY_IS_INT], 1
    je .b_int
    mov rsi, [r12 + ENTRY_KEY_STR]
    jmp .cmp_s
.b_int:
    mov rdi, [r12 + ENTRY_KEY_INT]
    call str_from_i64
    mov rsi, rax
.cmp_s:
    mov rdi, rbx
    call str_cmp
    jmp .ret
.lt:
    mov rax, -1
    jmp .ret
.gt:
    mov eax, 1
.ret:
    add rsp, 8
    pop r12
    pop rbx
    ret

; Natural case-insensitive comparator on values
_cmp_val_natcase:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, [rsi + ENTRY_VAL]
    mov rdi, [rdi + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax                ; s1
    mov rdi, r12
    call zval_to_str
    mov r12, rax                ; s2

    mov r8, [rbx + STR_PTR]
    mov r9, [rbx + STR_LEN]
    mov r10, [r12 + STR_PTR]
    mov r11, [r12 + STR_LEN]
    xor r13d, r13d              ; i1
    xor r14d, r14d              ; i2
.loop:
    cmp r13, r9
    jae .end1
    cmp r14, r11
    jae .gt
    movzx eax, byte [r8 + r13]
    movzx ecx, byte [r10 + r14]
    ; Check if both are ASCII digits
    cmp al, '0'
    jb .ch_cmp
    cmp al, '9'
    ja .ch_cmp
    cmp cl, '0'
    jb .ch_cmp
    cmp cl, '9'
    ja .ch_cmp
    ; Parse numeric runs
    xor edx, edx                ; num1
.n1:
    cmp r13, r9
    jae .n2_init
    movzx eax, byte [r8 + r13]
    cmp al, '0'
    jb .n2_init
    cmp al, '9'
    ja .n2_init
    sub eax, '0'
    imul rdx, 10
    add rdx, rax
    inc r13
    jmp .n1
.n2_init:
    xor r15d, r15d              ; num2
.n2:
    cmp r14, r11
    jae .ncmp
    movzx ecx, byte [r10 + r14]
    cmp cl, '0'
    jb .ncmp
    cmp cl, '9'
    ja .ncmp
    sub ecx, '0'
    imul r15, 10
    add r15, rcx
    inc r14
    jmp .n2
.ncmp:
    cmp rdx, r15
    jb .lt
    ja .gt
    jmp .loop
.ch_cmp:
    cmp al, 'A'
    jb .c1
    cmp al, 'Z'
    ja .c1
    add al, 32
.c1:
    cmp cl, 'A'
    jb .c2
    cmp cl, 'Z'
    ja .c2
    add cl, 32
.c2:
    cmp eax, ecx
    jb .lt
    ja .gt
    inc r13
    inc r14
    jmp .loop
.end1:
    cmp r14, r11
    jb .lt
    xor eax, eax
    jmp .ret
.lt:
    mov rax, -1
    jmp .ret
.gt:
    mov eax, 1
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; User key comparator wrapper: ctx = user_fn(Str *k1, Str *k2) -> int64_t
_cmp_uksort_wrap:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx                ; user fn
    cmp qword [rbx + ENTRY_KEY_IS_INT], 1
    je .k1i
    mov rbx, [rbx + ENTRY_KEY_STR]
    jmp .k2
.k1i:
    mov rdi, [rbx + ENTRY_KEY_INT]
    call str_from_i64
    mov rbx, rax
.k2:
    cmp qword [r12 + ENTRY_KEY_IS_INT], 1
    je .k2i
    mov rsi, [r12 + ENTRY_KEY_STR]
    jmp .call_u
.k2i:
    mov rdi, [r12 + ENTRY_KEY_INT]
    call str_from_i64
    mov rsi, rax
.call_u:
    mov rdi, rbx
    call r13
    pop r13
    pop r12
    pop rbx
    ret

global arr_sort
; arr_sort(PhpArray *arr) — sorts values ascending and reindexes keys 0..N-1
arr_sort:
    test rdi, rdi
    jz .done
    cmp qword [rdi + ARR_COUNT], 1
    jbe .reidx_only
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + ARR_HEAD]
    lea rsi, [_cmp_val_default]
    xor edx, edx
    call _list_merge_sort
    mov rdi, rbx
    mov rsi, rax
    call _arr_fix_links
    ; Reindex all entries as int keys 0..N-1
    xor ecx, ecx
    mov r8, [rbx + ARR_HEAD]
.loop:
    test r8, r8
    jz .rehash
    mov qword [r8 + ENTRY_KEY_IS_INT], 1
    mov [r8 + ENTRY_KEY_INT], rcx
    mov qword [r8 + ENTRY_KEY_STR], 0
    push rcx
    push r8
    mov rdi, rcx
    call _hash_int
    pop r8
    pop rcx
    mov [r8 + ENTRY_HASH], rax
    inc rcx
    mov r8, [r8 + ENTRY_NEXT]
    jmp .loop
.rehash:
    mov [rbx + ARR_NEXT_INT], rcx
    mov rdi, rbx
    mov rsi, [rbx + ARR_BUCKET_CAP]
    call _arr_rehash
    pop rbx
.done:
    ret
.reidx_only:
    ; Even with 1 element, PHP sort() resets key to 0
    cmp qword [rdi + ARR_COUNT], 0
    je .done
    push rbx
    mov rbx, rdi
    mov r8, [rbx + ARR_HEAD]
    mov qword [r8 + ENTRY_KEY_IS_INT], 1
    mov qword [r8 + ENTRY_KEY_INT], 0
    mov qword [r8 + ENTRY_KEY_STR], 0
    xor edi, edi
    call _hash_int
    mov r8, [rbx + ARR_HEAD]
    mov [r8 + ENTRY_HASH], rax
    mov qword [rbx + ARR_NEXT_INT], 1
    mov rdi, rbx
    mov rsi, [rbx + ARR_BUCKET_CAP]
    call _arr_rehash
    pop rbx
    ret

global arr_ksort
arr_ksort:
    test rdi, rdi
    jz .done
    cmp qword [rdi + ARR_COUNT], 1
    jbe .done
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + ARR_HEAD]
    lea rsi, [_cmp_key_default]
    xor edx, edx
    call _list_merge_sort
    mov rdi, rbx
    mov rsi, rax
    call _arr_fix_links
    pop rbx
.done:
    ret

global arr_natcasesort
arr_natcasesort:
    test rdi, rdi
    jz .done
    cmp qword [rdi + ARR_COUNT], 1
    jbe .done
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + ARR_HEAD]
    lea rsi, [_cmp_val_natcase]
    xor edx, edx
    call _list_merge_sort
    mov rdi, rbx
    mov rsi, rax
    call _arr_fix_links
    pop rbx
.done:
    ret

global arr_uksort
; arr_uksort(PhpArray *arr, int64_t (*cmp)(Str *a, Str *b))
arr_uksort:
    test rdi, rdi
    jz .done
    cmp qword [rdi + ARR_COUNT], 1
    jbe .done
    push rbx
    mov rbx, rdi
    mov rdx, rsi
    mov rdi, [rbx + ARR_HEAD]
    lea rsi, [_cmp_uksort_wrap]
    call _list_merge_sort
    mov rdi, rbx
    mov rsi, rax
    call _arr_fix_links
    pop rbx
.done:
    ret

; ============================================================================
; PHP serialize() / unserialize()
; ============================================================================
; Internal: _ser_zval(StrBuf *buf, const ZVal *z, uint64_t depth)
_ser_zval:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; buf
    mov r12, rsi                ; zval
    mov r14, rdx                ; depth
    cmp r14, 256
    jae .ser_null
    test r12, r12
    jz .ser_null
    mov rax, [r12 + ZVAL_TYPE]
    cmp rax, Z_NULL
    je .ser_null
    cmp rax, Z_BOOL
    je .ser_bool
    cmp rax, Z_INT
    je .ser_int
    cmp rax, Z_FLOAT
    je .ser_float
    cmp rax, Z_STR
    je .ser_str
    cmp rax, Z_ARRAY
    je .ser_arr
    cmp rax, Z_OBJ
    je .ser_obj

.ser_null:
    mov rdi, rbx
    mov esi, 'N'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ';'
    call buf_append_byte
    jmp .done

.ser_bool:
    mov rdi, rbx
    mov esi, 'b'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov esi, '0'
    cmp qword [r12 + ZVAL_VAL], 0
    je .b_emit
    mov esi, '1'
.b_emit:
    mov rdi, rbx
    call buf_append_byte
    mov rdi, rbx
    mov esi, ';'
    call buf_append_byte
    jmp .done

.ser_int:
    mov rdi, rbx
    mov esi, 'i'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, [r12 + ZVAL_VAL]
    call buf_append_i64
    mov rdi, rbx
    mov esi, ';'
    call buf_append_byte
    jmp .done

.ser_float:
    mov rdi, rbx
    mov esi, 'd'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    movsd xmm0, [r12 + ZVAL_VAL]
    mov rdi, rbx
    call _rt_f64_append_ser
    mov rdi, rbx
    mov esi, ';'
    call buf_append_byte
    jmp .done

.ser_str:
    mov r13, [r12 + ZVAL_VAL]
    call ._emit_str_token
    jmp .done

._emit_str_token:
    ; rbx = buf, r13 = Str*
    sub rsp, 8
    mov rdi, rbx
    mov esi, 's'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, [r13 + STR_LEN]
    call buf_append_u64
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov esi, '"'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, r13
    call buf_append_str
    mov rdi, rbx
    mov esi, '"'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ';'
    call buf_append_byte
    add rsp, 8
    ret

.ser_arr:
    mov r13, [r12 + ZVAL_VAL]   ; PhpArray*
    mov rdi, rbx
    mov esi, 'a'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, [r13 + ARR_COUNT]
    call buf_append_u64
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov esi, '{'
    call buf_append_byte
    jmp .ser_entries

.ser_obj:
    mov r13, [r12 + ZVAL_EXTRA] ; class name Str*
    test r13, r13
    jnz .have_cls
    lea rdi, [s_stdclass]
    call str_from_cstr
    mov r13, rax
.have_cls:
    mov rdi, rbx
    mov esi, 'O'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, [r13 + STR_LEN]
    call buf_append_u64
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov esi, '"'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, r13
    call buf_append_str
    mov rdi, rbx
    mov esi, '"'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov r13, [r12 + ZVAL_VAL]   ; props PhpArray*
    mov rdi, rbx
    mov rsi, [r13 + ARR_COUNT]
    call buf_append_u64
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov esi, '{'
    call buf_append_byte

.ser_entries:
    mov r12, [r13 + ARR_HEAD]
.eloop:
    test r12, r12
    jz .eend
    cmp qword [r12 + ENTRY_KEY_IS_INT], 1
    je .ek_int
    mov r13, [r12 + ENTRY_KEY_STR]
    call ._emit_str_token
    jmp .eval
.ek_int:
    mov rdi, rbx
    mov esi, 'i'
    call buf_append_byte
    mov rdi, rbx
    mov esi, ':'
    call buf_append_byte
    mov rdi, rbx
    mov rsi, [r12 + ENTRY_KEY_INT]
    call buf_append_i64
    mov rdi, rbx
    mov esi, ';'
    call buf_append_byte
.eval:
    mov rdi, rbx
    mov rsi, [r12 + ENTRY_VAL]
    lea rdx, [r14 + 1]
    call _ser_zval
    mov r12, [r12 + ENTRY_NEXT]
    jmp .eloop
.eend:
    mov rdi, rbx
    mov esi, '}'
    call buf_append_byte
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global php_serialize
; php_serialize(const ZVal *z) -> Str*
php_serialize:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    test rax, rax
    js .oom
    mov rdi, rsp
    mov rsi, rbx
    xor edx, edx
    call _ser_zval
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE
    pop rbx
    ret

; --- php_unserialize ---
; State struct on stack: [0]=ptr, [8]=end
; _unser_read_i64(state) -> rax=val, rdx=1 ok / 0 fail
_unser_read_i64:
    mov r8, [rdi]
    mov r9, [rdi + 8]
    cmp r8, r9
    jae .fail
    xor r10d, r10d              ; neg
    mov al, [r8]
    cmp al, '-'
    jne .chk_p
    mov r10d, 1
    inc r8
    jmp .digs
.chk_p:
    cmp al, '+'
    jne .digs
    inc r8
.digs:
    xor eax, eax
    xor ecx, ecx                ; count
    mov r11, 0x0CCCCCCCCCCCCCCC ; INT64_MAX / 10 = 922337203685477580
.loop:
    cmp r8, r9
    jae .done
    movzx edx, byte [r8]
    cmp dl, '0'
    jb .done
    cmp dl, '9'
    ja .done
    sub edx, '0'
    cmp rax, r11
    ja .fail
    imul rax, 10
    add rax, rdx
    jc .fail
    inc r8
    inc ecx
    jmp .loop
.done:
    test ecx, ecx
    jz .fail
    test r10d, r10d
    jz .pos_chk
    mov r11, 0x8000000000000000
    cmp rax, r11
    ja .fail
    neg rax
    jmp .pos
.pos_chk:
    test rax, rax
    js .fail
.pos:
    mov [rdi], r8
    mov edx, 1
    ret
.fail:
    xor eax, eax
    xor edx, edx
    ret

; _unser_val(state) -> ZVal* or NULL
; state: [0]=ptr, [8]=end, [16]=depth
_unser_val:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; state
    cmp qword [rbx + 16], 256
    jae .fail_nodec
    inc qword [rbx + 16]
    mov r8, [rbx]
    mov r9, [rbx + 8]
    cmp r8, r9
    jae .fail
    movzx eax, byte [r8]
    inc r8
    mov [rbx], r8

    cmp al, 'N'
    je .u_null
    cmp al, 'b'
    je .u_bool
    cmp al, 'i'
    je .u_int
    cmp al, 'd'
    je .u_float
    cmp al, 's'
    je .u_str
    cmp al, 'a'
    je .u_arr
    cmp al, 'O'
    je .u_obj
    jmp .fail

.u_null:
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ';'
    jne .fail
    inc qword [rbx]
    call zval_null
    jmp .done

.u_bool:
    mov r8, [rbx]
    lea rcx, [r8 + 3]
    cmp rcx, [rbx + 8]
    ja .fail
    cmp byte [r8], ':'
    jne .fail
    cmp byte [r8 + 2], ';'
    jne .fail
    movzx edi, byte [r8 + 1]
    sub edi, '0'
    add qword [rbx], 3
    call zval_bool
    jmp .done

.u_int:
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ':'
    jne .fail
    inc qword [rbx]
    mov rdi, rbx
    call _unser_read_i64
    test edx, edx
    jz .fail
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ';'
    jne .fail
    inc qword [rbx]
    mov rdi, rax
    call zval_int
    jmp .done

.u_float:
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ':'
    jne .fail
    inc r8
    mov rdi, r8                 ; start of float token
    mov rcx, [rbx + 8]
.f_find_semi:
    cmp r8, rcx
    jae .fail
    cmp byte [r8], ';'
    je .f_got_semi
    inc r8
    jmp .f_find_semi
.f_got_semi:
    mov rsi, r8
    sub rsi, rdi                ; token len
    jz .fail
    lea r9, [r8 + 1]
    mov [rbx], r9               ; advance past ';'
    call _rt_strtod             ; xmm0 = double, edx = ok
    test edx, edx
    jz .fail
    call zval_float
    jmp .done

.u_str:
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ':'
    jne .fail
    inc qword [rbx]
    mov rdi, rbx
    call _unser_read_i64
    test edx, edx
    jz .fail
    test rax, rax
    js .fail
    mov r12, rax                ; slen
    mov r8, [rbx]
    lea rcx, [r8 + 2]
    cmp rcx, [rbx + 8]
    ja .fail
    cmp byte [r8], ':'
    jne .fail
    cmp byte [r8 + 1], '"'
    jne .fail
    add r8, 2
    mov rcx, [rbx + 8]
    sub rcx, r8
    cmp rcx, 2
    jb .fail
    sub rcx, 2
    cmp r12, rcx
    ja .fail
    lea rcx, [r8 + r12 + 2]
    cmp byte [r8 + r12], '"'
    jne .fail
    cmp byte [r8 + r12 + 1], ';'
    jne .fail
    mov [rbx], rcx
    mov rdi, r8
    mov rsi, r12
    call str_new
    test rax, rax
    jz .fail
    mov rdi, rax
    call zval_str
    jmp .done

.u_arr:
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ':'
    jne .fail
    inc qword [rbx]
    mov rdi, rbx
    call _unser_read_i64
    test edx, edx
    jz .fail
    test rax, rax
    js .fail
    mov r12, rax                ; count
    mov r8, [rbx]
    lea rcx, [r8 + 2]
    cmp rcx, [rbx + 8]
    ja .fail
    cmp byte [r8], ':'
    jne .fail
    cmp byte [r8 + 1], '{'
    jne .fail
    add qword [rbx], 2

    call arr_new
    test rax, rax
    jz .fail
    mov r13, rax                ; PhpArray*
    xor r14d, r14d              ; cls_name = NULL (means array)
    jmp .u_entries

.u_obj:
    ; O:<clslen>:"<cls>":<count>:{...}
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], ':'
    jne .fail
    inc qword [rbx]
    mov rdi, rbx
    call _unser_read_i64
    test edx, edx
    jz .fail
    test rax, rax
    js .fail
    mov r12, rax                ; clslen
    mov r8, [rbx]
    lea rcx, [r8 + 2]
    cmp rcx, [rbx + 8]
    ja .fail
    cmp byte [r8], ':'
    jne .fail
    cmp byte [r8 + 1], '"'
    jne .fail
    add r8, 2
    mov rcx, [rbx + 8]
    sub rcx, r8
    cmp rcx, 2
    jb .fail
    sub rcx, 2
    cmp r12, rcx
    ja .fail
    lea rcx, [r8 + r12 + 2]
    cmp byte [r8 + r12], '"'
    jne .fail
    cmp byte [r8 + r12 + 1], ':'
    jne .fail
    mov [rbx], rcx
    mov rdi, r8
    mov rsi, r12
    call str_new
    test rax, rax
    jz .fail
    mov r14, rax                ; cls_name Str*

    mov rdi, rbx
    call _unser_read_i64
    test edx, edx
    jz .fail
    test rax, rax
    js .fail
    mov r12, rax                ; prop count
    mov r8, [rbx]
    lea rcx, [r8 + 2]
    cmp rcx, [rbx + 8]
    ja .fail
    cmp byte [r8], ':'
    jne .fail
    cmp byte [r8 + 1], '{'
    jne .fail
    add qword [rbx], 2

    call arr_new
    test rax, rax
    jz .fail
    mov r13, rax

.u_entries:
    test r12, r12
    jz .u_end_brace
.u_eloop:
    mov rdi, rbx
    call _unser_val
    test rax, rax
    jz .fail
    mov r15, rax                ; key ZVal*
    mov rdi, rbx
    call _unser_val
    test rax, rax
    jz .fail
    ; Set into r13
    cmp qword [r15 + ZVAL_TYPE], Z_INT
    je .uk_int
    cmp qword [r15 + ZVAL_TYPE], Z_STR
    jne .fail
    mov rdi, r13
    mov rsi, [r15 + ZVAL_VAL]
    mov rdx, rax
    call arr_set_str
    jmp .u_enext
.uk_int:
    mov rdi, r13
    mov rsi, [r15 + ZVAL_VAL]
    mov rdx, rax
    call arr_set_int
.u_enext:
    dec r12
    jnz .u_eloop
.u_end_brace:
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .fail
    cmp byte [r8], '}'
    jne .fail
    inc qword [rbx]
    test r14, r14
    jnz .mk_obj
    mov rdi, r13
    call zval_array
    jmp .done
.mk_obj:
    mov rdi, r13
    mov rsi, r14
    call zval_obj
    jmp .done

.fail_nodec:
    xor eax, eax
    jmp .ret_pop
.fail:
    xor eax, eax
.done:
    dec qword [rbx + 16]
.ret_pop:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

align 8
.flt_one: dq 1.0
.flt_ten: dq 10.0

global php_unserialize
; php_unserialize(const Str *s) -> ZVal* or NULL
php_unserialize:
    test rdi, rdi
    jz .null
    sub rsp, 24
    mov rax, [rdi + STR_PTR]
    mov [rsp], rax
    add rax, [rdi + STR_LEN]
    mov [rsp + 8], rax
    mov qword [rsp + 16], 0
    mov rdi, rsp
    call _unser_val
    add rsp, 24
    ret
.null:
    xor eax, eax
    ret
