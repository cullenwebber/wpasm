; ============================================================================
; buf.asm — Dynamic Arena-Backed String Buffer (StrBuf)
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern g_arena_req
extern arena_alloc
extern rt_memcpy, rt_strlen

section .rodata
hex_lower: db "0123456789abcdef"
hex_upper: db "0123456789ABCDEF"

section .text

; ----------------------------------------------------------------------------
; buf_init_arena(StrBuf *buf, Arena *arena, uint64_t initial_cap) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_init_arena
buf_init_arena:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; buf
    mov r12, rsi                ; arena
    mov r13, rdx                ; cap
    ; Zero buf fields upfront so OOM never leaves uninitialized stack garbage
    mov qword [rbx + BUF_LEN], 0
    mov qword [rbx + BUF_PTR], 0
    mov qword [rbx + BUF_CAP], 0
    mov qword [rbx + BUF_ARENA], 0
    test r12, r12
    jz .fail
    mov rax, 0x3FFFFFFFFFFFFFFF
    cmp r13, rax
    ja .fail
    cmp r13, 64
    jae .cap_ok
    mov r13, 64
.cap_ok:
    mov rdi, r12
    lea rsi, [r13 + 1]          ; +1 for NUL sentinel
    call arena_alloc
    test rax, rax
    jz .fail
    mov qword [rbx + BUF_LEN], 0
    mov [rbx + BUF_PTR], rax
    mov [rbx + BUF_CAP], r13
    mov [rbx + BUF_ARENA], r12
    mov byte [rax], 0
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; buf_init(StrBuf *buf, uint64_t initial_cap) -> 0 or -1 (uses g_arena_req)
; ----------------------------------------------------------------------------
global buf_init
buf_init:
    mov rdx, rsi
    lea rsi, [g_arena_req]
    jmp buf_init_arena

; ----------------------------------------------------------------------------
; buf_reserve(StrBuf *buf, uint64_t extra) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_reserve
buf_reserve:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    cmp qword [rbx + BUF_ARENA], 0
    je .fail
    mov r12, [rbx + BUF_LEN]
    add r12, rsi                ; needed = len + extra
    jc .fail
    mov rax, 0x3FFFFFFFFFFFFFFF
    cmp r12, rax
    ja .fail
    cmp r12, [rbx + BUF_CAP]
    jbe .ok

    ; new_cap = max(cap * 2, needed), overflow-safe
    mov r13, [rbx + BUF_CAP]
    test r13, r13
    jnz .double
    mov r13, 64
.double:
    cmp r13, r12
    jae .cap_ready
    shl r13, 1
    jc .use_needed
    jz .use_needed
    mov rax, 0x3FFFFFFFFFFFFFFF
    cmp r13, rax
    ja .use_needed
    jmp .double
.use_needed:
    mov r13, r12
.cap_ready:

    mov rdi, [rbx + BUF_ARENA]
    lea rsi, [r13 + 1]
    call arena_alloc
    test rax, rax
    jz .fail

    mov r12, rax                ; new ptr
    mov rdx, [rbx + BUF_LEN]
    test rdx, rdx
    jz .skip_cp
    mov rdi, r12
    mov rsi, [rbx + BUF_PTR]
    call rt_memcpy
.skip_cp:
    mov rdx, [rbx + BUF_LEN]
    mov byte [r12 + rdx], 0
    mov [rbx + BUF_PTR], r12
    mov [rbx + BUF_CAP], r13
.ok:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; buf_append(StrBuf *buf, const uint8_t *ptr, uint64_t len) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append
buf_append:
    test rdx, rdx
    jz .ret_ok
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx

    mov rdi, rbx
    mov rsi, r13
    call buf_reserve
    test rax, rax
    js .fail

    mov rdi, [rbx + BUF_PTR]
    mov rcx, [rbx + BUF_LEN]
    add rdi, rcx
    mov rsi, r12
    mov rdx, r13
    call rt_memcpy

    mov rcx, [rbx + BUF_LEN]
    add rcx, r13
    mov [rbx + BUF_LEN], rcx
    mov rax, [rbx + BUF_PTR]
    mov byte [rax + rcx], 0
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret
.ret_ok:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; buf_append_str(StrBuf *buf, const Str *s) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append_str
buf_append_str:
    test rsi, rsi
    jz .ok
    mov rdx, [rsi + STR_LEN]
    mov rsi, [rsi + STR_PTR]
    jmp buf_append
.ok:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; buf_append_cstr(StrBuf *buf, const char *cstr) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append_cstr
buf_append_cstr:
    test rsi, rsi
    jz .ok
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rdi, r12
    call rt_strlen
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call buf_append
    add rsp, 8
    pop r12
    pop rbx
    ret
.ok:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; buf_append_byte(StrBuf *buf, uint8_t b) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append_byte
buf_append_byte:
    mov rcx, [rdi + BUF_LEN]
    cmp rcx, [rdi + BUF_CAP]
    jae .grow
    mov rax, [rdi + BUF_PTR]
    mov [rax + rcx], sil
    inc rcx
    mov [rdi + BUF_LEN], rcx
    mov byte [rax + rcx], 0
    xor eax, eax
    ret
.grow:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    mov rsi, 1
    call buf_reserve
    test rax, rax
    js .fail
    mov rcx, [rbx + BUF_LEN]
    mov rax, [rbx + BUF_PTR]
    mov [rax + rcx], r12b
    inc rcx
    mov [rbx + BUF_LEN], rcx
    mov byte [rax + rcx], 0
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; buf_append_u64(StrBuf *buf, uint64_t val) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append_u64
buf_append_u64:
    push rbx
    sub rsp, 32                 ; tmp[24] + align (1 push + 32 -> wait: entry%16==8, +8+32=48 -> 16-aligned!)
    mov rbx, rdi
    mov rax, rsi
    lea r8, [rsp + 24]          ; write backwards
    mov r9, r8
    mov rcx, 10
    test rax, rax
    jnz .digits
    dec r8
    mov byte [r8], '0'
    jmp .emit
.digits:
    xor edx, edx
    div rcx
    add dl, '0'
    dec r8
    mov [r8], dl
    test rax, rax
    jnz .digits
.emit:
    mov rdi, rbx
    mov rsi, r8
    mov rdx, r9
    sub rdx, r8
    call buf_append
    add rsp, 32
    pop rbx
    ret

; ----------------------------------------------------------------------------
; buf_append_i64(StrBuf *buf, int64_t val) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append_i64
buf_append_i64:
    test rsi, rsi
    jns buf_append_u64
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov sil, '-'
    call buf_append_byte
    test rax, rax
    js .fail
    mov rdi, rbx
    mov rsi, r12
    neg rsi                     ; works for INT64_MIN too as unsigned 2^63!
    call buf_append_u64
    add rsp, 8
    pop r12
    pop rbx
    ret
.fail:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; buf_append_hex_u64(StrBuf *buf, uint64_t val, int uppercase) -> 0 or -1
; ----------------------------------------------------------------------------
global buf_append_hex_u64
buf_append_hex_u64:
    push rbx
    sub rsp, 32
    mov rbx, rdi
    mov rax, rsi
    lea r10, [hex_lower]
    test edx, edx
    jz .tbl_ok
    lea r10, [hex_upper]
.tbl_ok:
    lea r8, [rsp + 24]
    mov r9, r8
    test rax, rax
    jnz .loop
    dec r8
    mov byte [r8], '0'
    jmp .emit
.loop:
    mov rcx, rax
    and rcx, 15
    mov dl, [r10 + rcx]
    dec r8
    mov [r8], dl
    shr rax, 4
    jnz .loop
.emit:
    mov rdi, rbx
    mov rsi, r8
    mov rdx, r9
    sub rdx, r8
    call buf_append
    add rsp, 32
    pop rbx
    ret

; ----------------------------------------------------------------------------
; buf_clear(StrBuf *buf)
; ----------------------------------------------------------------------------
global buf_clear
buf_clear:
    mov qword [rdi + BUF_LEN], 0
    mov rax, [rdi + BUF_PTR]
    test rax, rax
    jz .done
    mov byte [rax], 0
.done:
    ret

; ----------------------------------------------------------------------------
; buf_to_str(StrBuf *buf) -> Str* (allocated in buf->arena, shares ptr or NUL-terminated)
; ----------------------------------------------------------------------------
global buf_to_str
buf_to_str:
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + BUF_ARENA]
    test rdi, rdi
    jz .null_ret
    cmp qword [rbx + BUF_PTR], 0
    je .null_ret
    mov rsi, STR_SIZE
    call arena_alloc
    test rax, rax
    jz .done
    mov rcx, [rbx + BUF_LEN]
    mov rdx, [rbx + BUF_PTR]
    mov byte [rdx + rcx], 0
    mov [rax + STR_LEN], rcx
    mov [rax + STR_PTR], rdx
.done:
    pop rbx
    ret
.null_ret:
    xor eax, eax
    pop rbx
    ret
