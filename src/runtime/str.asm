; ============================================================================
; str.asm — Binary-Safe Str Type & PHP 4.4 String Primitives
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern g_arena_req
extern arena_alloc, req_alloc
extern rt_memcpy, rt_memcmp, rt_strlen
extern buf_init, buf_append, buf_append_byte, buf_append_str, buf_append_i64
extern buf_append_hex_u64, buf_to_str
extern arr_new, arr_push, arr_iter_reset, arr_iter_next
extern zval_str, zval_to_str

section .rodata
default_trim_mask: db " ", 9, 10, 13, 0, 11
default_trim_len   equ 6
base36_digits:     db "0123456789abcdefghijklmnopqrstuvwxyz"
dot_str:           db ".", 0
slash_str:         db "/", 0

section .text

; ----------------------------------------------------------------------------
; str_from_arena(Arena *arena, const uint8_t *ptr, uint64_t len) -> Str*
; Copies len bytes + trailing NUL sentinel into arena.
; ----------------------------------------------------------------------------
global str_from_arena
str_from_arena:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8                  ; 4 pushes + 8 = 40 (+8 entry = 48, 16-aligned)
    mov rbx, rdi                ; arena
    mov r12, rsi                ; src ptr
    mov r13, rdx                ; len
    mov rax, 0x3FFFFFFFFFFFFFFF
    cmp r13, rax
    ja .fail

    mov rdi, rbx
    mov rsi, STR_SIZE
    call arena_alloc
    test rax, rax
    jz .fail
    mov r14, rax                ; Str*

    mov rdi, rbx
    lea rsi, [r13 + 1]
    call arena_alloc
    test rax, rax
    jz .fail

    mov [r14 + STR_LEN], r13
    mov [r14 + STR_PTR], rax
    test r13, r13
    jz .nul
    test r12, r12
    jz .nul
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call rt_memcpy
    mov rax, [r14 + STR_PTR]
.nul:
    mov byte [rax + r13], 0
    mov rax, r14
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

; ----------------------------------------------------------------------------
; str_new(const uint8_t *ptr, uint64_t len) -> Str* in g_arena_req
; ----------------------------------------------------------------------------
global str_new
str_new:
    mov rdx, rsi
    mov rsi, rdi
    lea rdi, [g_arena_req]
    jmp str_from_arena

; ----------------------------------------------------------------------------
; str_from_cstr(const char *cstr) -> Str* in g_arena_req
; ----------------------------------------------------------------------------
global str_from_cstr
str_from_cstr:
    push rbx
    mov rbx, rdi
    test rbx, rbx
    jz .empty
    call rt_strlen
    mov rdi, rbx
    mov rsi, rax
    pop rbx
    jmp str_new
.empty:
    pop rbx
    jmp str_empty

; ----------------------------------------------------------------------------
; str_empty() -> Str* (len=0, ptr="")
; ----------------------------------------------------------------------------
global str_empty
str_empty:
    xor edi, edi
    xor esi, esi
    jmp str_new

; ----------------------------------------------------------------------------
; str_clone(const Str *s) -> Str*
; ----------------------------------------------------------------------------
global str_clone
str_clone:
    test rdi, rdi
    jz str_empty
    mov rsi, [rdi + STR_LEN]
    mov rdi, [rdi + STR_PTR]
    jmp str_new

; ----------------------------------------------------------------------------
; str_concat(const Str *a, const Str *b) -> Str*
; ----------------------------------------------------------------------------
global str_concat
str_concat:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; a
    mov r12, rsi                ; b
    xor r13d, r13d              ; len_a
    test rbx, rbx
    jz .no_a
    mov r13, [rbx + STR_LEN]
.no_a:
    xor r14d, r14d              ; len_b
    test r12, r12
    jz .no_b
    mov r14, [r12 + STR_LEN]
.no_b:
    mov rdi, r13
    add rdi, r14
    jc .fail
    mov rax, 0x3FFFFFFFFFFFFFFF
    cmp rdi, rax
    ja .fail
    mov [rsp], rdi              ; save total len in aligned stack slot
    mov rdi, STR_SIZE
    call req_alloc
    mov rcx, [rsp]              ; total len
    test rax, rax
    jz .fail
    push rax                    ; Str*
    push rcx                    ; total len
    lea rdi, [rcx + 1]
    call req_alloc
    pop rcx
    pop rdx                     ; Str*
    test rax, rax
    jz .fail
    mov [rdx + STR_LEN], rcx
    mov [rdx + STR_PTR], rax
    push rdx
    push rax
    test r13, r13
    jz .cp_b
    mov rdi, rax
    mov rsi, [rbx + STR_PTR]
    mov rdx, r13
    call rt_memcpy
.cp_b:
    mov rax, [rsp]              ; dst ptr
    test r14, r14
    jz .term
    lea rdi, [rax + r13]
    mov rsi, [r12 + STR_PTR]
    mov rdx, r14
    call rt_memcpy
.term:
    pop rax                     ; dst ptr
    pop rdx                     ; Str*
    add r13, r14
    mov byte [rax + r13], 0
    mov rax, rdx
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

; ----------------------------------------------------------------------------
; str_eq(const Str *a, const Str *b) -> 1 if equal, 0 otherwise
; ----------------------------------------------------------------------------
global str_eq
str_eq:
    cmp rdi, rsi
    je .yes
    test rdi, rdi
    jz .no
    test rsi, rsi
    jz .no
    mov rdx, [rdi + STR_LEN]
    cmp rdx, [rsi + STR_LEN]
    jne .no
    test rdx, rdx
    jz .yes
    mov rdi, [rdi + STR_PTR]
    mov rsi, [rsi + STR_PTR]
    sub rsp, 8
    call rt_memcmp
    add rsp, 8
    test rax, rax
    jnz .no
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; Internal: ASCII tolower on al
%macro TOLOWER_AL 0
    cmp al, 'A'
    jb %%skip
    cmp al, 'Z'
    ja %%skip
    add al, 32
%%skip:
%endmacro

%macro TOLOWER_CL 0
    cmp cl, 'A'
    jb %%skip
    cmp cl, 'Z'
    ja %%skip
    add cl, 32
%%skip:
%endmacro

; ----------------------------------------------------------------------------
; str_ieq(const Str *a, const Str *b) -> 1 if ASCII case-insensitive equal, 0 else
; ----------------------------------------------------------------------------
global str_ieq
str_ieq:
    cmp rdi, rsi
    je .yes
    test rdi, rdi
    jz .no
    test rsi, rsi
    jz .no
    mov rdx, [rdi + STR_LEN]
    cmp rdx, [rsi + STR_LEN]
    jne .no
    mov r8, [rdi + STR_PTR]
    mov r9, [rsi + STR_PTR]
    xor r10d, r10d
.loop:
    cmp r10, rdx
    jae .yes
    mov al, [r8 + r10]
    mov cl, [r9 + r10]
    TOLOWER_AL
    TOLOWER_CL
    cmp al, cl
    jne .no
    inc r10
    jmp .loop
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; str_cmp(const Str *a, const Str *b) -> <0, 0, >0 (binary-safe strcmp)
; ----------------------------------------------------------------------------
global str_cmp
str_cmp:
    xor r8d, r8d
    xor r9d, r9d
    xor r10d, r10d
    xor r11d, r11d
    test rdi, rdi
    jz .a_done
    mov r8, [rdi + STR_LEN]
    mov r10, [rdi + STR_PTR]
.a_done:
    test rsi, rsi
    jz .b_done
    mov r9, [rsi + STR_LEN]
    mov r11, [rsi + STR_PTR]
.b_done:
    mov rdx, r8
    cmp r9, rdx
    jae .min_ok
    mov rdx, r9
.min_ok:
    push r8
    push r9
    sub rsp, 8
    mov rdi, r10
    mov rsi, r11
    call rt_memcmp
    add rsp, 8
    pop r9
    pop r8
    test rax, rax
    jnz .done
    mov rax, r8
    sub rax, r9
.done:
    ret

; ----------------------------------------------------------------------------
; str_casecmp(const Str *a, const Str *b) -> <0, 0, >0
; ----------------------------------------------------------------------------
global str_casecmp
str_casecmp:
    xor r8d, r8d
    xor r9d, r9d
    xor r10d, r10d
    xor r11d, r11d
    test rdi, rdi
    jz .a_done
    mov r8, [rdi + STR_LEN]
    mov r10, [rdi + STR_PTR]
.a_done:
    test rsi, rsi
    jz .b_done
    mov r9, [rsi + STR_LEN]
    mov r11, [rsi + STR_PTR]
.b_done:
    mov rdx, r8
    cmp r9, rdx
    jae .min_ok
    mov rdx, r9
.min_ok:
    xor ecx, ecx
.loop:
    cmp rcx, rdx
    jae .by_len
    movzx eax, byte [r10 + rcx]
    movzx esi, byte [r11 + rcx]
    cmp al, 'A'
    jb .no1
    cmp al, 'Z'
    ja .no1
    add al, 32
.no1:
    cmp sil, 'A'
    jb .no2
    cmp sil, 'Z'
    ja .no2
    add sil, 32
.no2:
    cmp eax, esi
    jne .diff
    inc rcx
    jmp .loop
.diff:
    sub rax, rsi
    ret
.by_len:
    mov rax, r8
    sub rax, r9
    ret

; ----------------------------------------------------------------------------
; str_pos(const Str *hay, const Str *needle, int64_t offset) -> index or -1
; ----------------------------------------------------------------------------
global str_pos
str_pos:
    test rdi, rdi
    jz .not_found
    test rsi, rsi
    jz .not_found
    mov r8, [rdi + STR_LEN]     ; hay_len
    mov r9, [rsi + STR_LEN]     ; needle_len
    test rdx, rdx
    jns .off_ok
    add rdx, r8
    js .not_found
.off_ok:
    test r9, r9
    jz .not_found               ; PHP 4.4 empty needle returns false
    cmp r9, r8
    ja .not_found
    mov r10, r8
    sub r10, r9                 ; max_pos = hay_len - needle_len
    cmp rdx, r10
    ja .not_found

    push rbx
    push r12
    push r13
    mov rbx, [rdi + STR_PTR]
    mov r12, [rsi + STR_PTR]
    mov r13, rdx                ; cur_pos
    movzx eax, byte [r12]       ; needle[0]
    ; Broadcast needle[0] to xmm1 for 16-byte SSE2 scan
    movd xmm1, eax
    punpcklbw xmm1, xmm1
    punpcklwd xmm1, xmm1
    pshufd xmm1, xmm1, 0

.vec_loop:
    lea rax, [r13 + 15]
    cmp rax, r10
    ja .outer
    movdqu xmm0, [rbx + r13]
    pcmpeqb xmm0, xmm1
    pmovmskb eax, xmm0
    test eax, eax
    jnz .vec_hit
    add r13, 16
    jmp .vec_loop

.vec_hit:
    bsf ecx, eax
    lea r11, [r13 + rcx]        ; candidate pos
    cmp r9, 1
    je .found_r11
    lea rdx, [rbx + r11]
    mov r8d, 1
.v_inner:
    cmp r8, r9
    jae .found_r11
    mov sil, [r12 + r8]
    cmp [rdx + r8], sil
    jne .vec_next_bit
    inc r8
    jmp .v_inner
.vec_next_bit:
    btr eax, ecx
    test eax, eax
    jnz .vec_hit
    add r13, 16
    jmp .vec_loop
.found_r11:
    mov rax, r11
    pop r13
    pop r12
    pop rbx
    ret

.outer:
    cmp r13, r10
    ja .nf_pop
    mov al, [r12]
    cmp [rbx + r13], al
    jne .next
    lea rdx, [rbx + r13]
    xor ecx, ecx
.inner:
    inc rcx
    cmp rcx, r9
    jae .found
    mov al, [r12 + rcx]
    cmp [rdx + rcx], al
    je .inner
.next:
    inc r13
    jmp .outer
.found:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.nf_pop:
    pop r13
    pop r12
    pop rbx
.not_found:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; str_ipos(const Str *hay, const Str *needle, int64_t offset) -> index or -1
; Case-insensitive search
; ----------------------------------------------------------------------------
global str_ipos
str_ipos:
    test rdi, rdi
    jz .not_found
    test rsi, rsi
    jz .not_found
    mov r8, [rdi + STR_LEN]
    mov r9, [rsi + STR_LEN]
    test rdx, rdx
    jns .off_ok
    add rdx, r8
    js .not_found
.off_ok:
    test r9, r9
    jz .not_found
    cmp r9, r8
    ja .not_found
    mov r10, r8
    sub r10, r9
    cmp rdx, r10
    ja .not_found

    push rbx
    push r12
    push r13
    mov rbx, [rdi + STR_PTR]
    mov r12, [rsi + STR_PTR]
    mov r13, rdx
.outer:
    cmp r13, r10
    ja .nf_pop
    lea r11, [rbx + r13]
    xor ecx, ecx
.inner:
    cmp rcx, r9
    jae .found
    mov al, [r11 + rcx]
    mov dl, [r12 + rcx]
    TOLOWER_AL
    cmp dl, 'A'
    jb .d_ok
    cmp dl, 'Z'
    ja .d_ok
    add dl, 32
.d_ok:
    cmp al, dl
    jne .next
    inc rcx
    jmp .inner
.next:
    inc r13
    jmp .outer
.found:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.nf_pop:
    pop r13
    pop r12
    pop rbx
.not_found:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; str_rpos(const Str *hay, const Str *needle, int64_t offset) -> last index or -1
; ----------------------------------------------------------------------------
global str_rpos
str_rpos:
    test rdi, rdi
    jz .not_found
    test rsi, rsi
    jz .not_found
    mov r8, [rdi + STR_LEN]
    mov r9, [rsi + STR_LEN]
    test r9, r9
    jz .not_found
    cmp r9, r8
    ja .not_found
    ; Compute search start from right
    mov r10, r8
    sub r10, r9                 ; default start = hay_len - needle_len
    xor r11d, r11d              ; min_pos = 0
    test rdx, rdx
    jz .bounds_ok
    js .neg_off
    mov r11, rdx
    cmp r11, r10
    ja .not_found
    jmp .bounds_ok
.neg_off:
    add rdx, r8
    js .not_found
    cmp rdx, r10
    jae .bounds_ok
    mov r10, rdx
.bounds_ok:
    push rbx
    push r12
    push r13
    mov rbx, [rdi + STR_PTR]
    mov r12, [rsi + STR_PTR]
    mov r13, r10                ; pos descending
.outer:
    cmp r13, r11
    jl .nf_pop
    lea rdx, [rbx + r13]
    xor ecx, ecx
.inner:
    cmp rcx, r9
    jae .found
    mov al, [r12 + rcx]
    cmp [rdx + rcx], al
    jne .next
    inc rcx
    jmp .inner
.next:
    dec r13
    jmp .outer
.found:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret
.nf_pop:
    pop r13
    pop r12
    pop rbx
.not_found:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; str_strstr(const Str *hay, const Str *needle) -> Str* from match to end, or NULL
; ----------------------------------------------------------------------------
global str_strstr
str_strstr:
    push rbx
    mov rbx, rdi
    xor edx, edx
    call str_pos
    test rax, rax
    js .nf
    mov rcx, [rbx + STR_LEN]
    sub rcx, rax
    mov rdi, [rbx + STR_PTR]
    add rdi, rax
    mov rsi, rcx
    pop rbx
    jmp str_new
.nf:
    xor eax, eax
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_istr(const Str *hay, const Str *needle) -> Str* from ci-match to end, or NULL
; ----------------------------------------------------------------------------
global str_istr
str_istr:
    push rbx
    mov rbx, rdi
    xor edx, edx
    call str_ipos
    test rax, rax
    js .nf
    mov rcx, [rbx + STR_LEN]
    sub rcx, rax
    mov rdi, [rbx + STR_PTR]
    add rdi, rax
    mov rsi, rcx
    pop rbx
    jmp str_new
.nf:
    xor eax, eax
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_substr(const Str *s, int64_t start, int64_t len, int64_t has_len) -> Str*
; Exact PHP 4.4 substr() clamping and negative offset/length semantics.
; ----------------------------------------------------------------------------
global str_substr
str_substr:
    test rdi, rdi
    jz str_empty
    mov r8, [rdi + STR_LEN]     ; slen
    mov r9, [rdi + STR_PTR]     ; sptr

    ; Adjust negative start
    test rsi, rsi
    jns .start_pos
    add rsi, r8
    jns .start_pos
    xor esi, esi                ; clamp to 0
.start_pos:
    cmp rsi, r8
    jae str_empty

    ; Determine slice end
    test rcx, rcx
    jnz .have_len
    mov rax, r8
    sub rax, rsi
    jmp .do_slice
.have_len:
    test rdx, rdx
    jns .pos_len
    ; Negative length: omit |len| chars from end
    mov rax, r8
    add rax, rdx                ; end = slen + len (len < 0)
    cmp rax, rsi
    jle str_empty
    sub rax, rsi
    jmp .do_slice
.pos_len:
    mov rax, r8
    sub rax, rsi                ; max available
    cmp rdx, rax
    jae .do_slice
    mov rax, rdx
.do_slice:
    test rax, rax
    jle str_empty
    lea rdi, [r9 + rsi]
    mov rsi, rax
    jmp str_new

; ----------------------------------------------------------------------------
; Internal helper: byte_in_mask(al, rsi=mask_ptr, rdx=mask_len) -> eax=1 if found
; Preserves rcx (caller's do_right flag in _str_trim_impl).
; ----------------------------------------------------------------------------
_byte_in_mask:
    xor r8d, r8d
.loop:
    cmp r8, rdx
    jae .no
    cmp al, [rsi + r8]
    je .yes
    inc r8
    jmp .loop
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; Internal trim(Str *s, Str *mask, int do_left, int do_right) -> Str*
_str_trim_impl:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, [rdi + STR_PTR]
    mov r12, [rdi + STR_LEN]
    test rsi, rsi
    jz .use_default
    mov r13, [rsi + STR_PTR]
    mov r14, [rsi + STR_LEN]
    jmp .mask_ok
.use_default:
    lea r13, [default_trim_mask]
    mov r14, default_trim_len
.mask_ok:
    xor r15d, r15d              ; left = 0
    ; r12 = right = len
    test edx, edx
    jz .skip_left
.left_loop:
    cmp r15, r12
    jae .done
    mov al, [rbx + r15]
    mov rsi, r13
    mov rdx, r14
    call _byte_in_mask
    test eax, eax
    jz .skip_left
    inc r15
    jmp .left_loop
.skip_left:
    test ecx, ecx
    jz .done
.right_loop:
    cmp r12, r15
    jbe .done
    mov al, [rbx + r12 - 1]
    mov rsi, r13
    mov rdx, r14
    call _byte_in_mask
    test eax, eax
    jz .done
    dec r12
    jmp .right_loop
.done:
    lea rdi, [rbx + r15]
    mov rsi, r12
    sub rsi, r15
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    jmp str_new

global str_trim
; str_trim(const Str *s, const Str *mask) -> Str*
str_trim:
    mov edx, 1
    mov ecx, 1
    jmp _str_trim_impl

global str_ltrim
str_ltrim:
    mov edx, 1
    xor ecx, ecx
    jmp _str_trim_impl

global str_rtrim
str_rtrim:
    xor edx, edx
    mov ecx, 1
    jmp _str_trim_impl

; ----------------------------------------------------------------------------
; str_tolower(const Str *s) -> Str*
; ----------------------------------------------------------------------------
global str_tolower
str_tolower:
    push rbx
    call str_clone
    test rax, rax
    jz .ret_null
    mov rbx, rax
    mov rcx, [rbx + STR_LEN]
    mov rdx, [rbx + STR_PTR]
    xor r8d, r8d
.loop:
    cmp r8, rcx
    jae .done
    mov al, [rdx + r8]
    cmp al, 'A'
    jb .next
    cmp al, 'Z'
    ja .next
    add al, 32
    mov [rdx + r8], al
.next:
    inc r8
    jmp .loop
.done:
    mov rax, rbx
.ret_null:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_toupper(const Str *s) -> Str*
; ----------------------------------------------------------------------------
global str_toupper
str_toupper:
    push rbx
    call str_clone
    test rax, rax
    jz .ret_null
    mov rbx, rax
    mov rcx, [rbx + STR_LEN]
    mov rdx, [rbx + STR_PTR]
    xor r8d, r8d
.loop:
    cmp r8, rcx
    jae .done
    mov al, [rdx + r8]
    cmp al, 'a'
    jb .next
    cmp al, 'z'
    ja .next
    sub al, 32
    mov [rdx + r8], al
.next:
    inc r8
    jmp .loop
.done:
    mov rax, rbx
.ret_null:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_replace(const Str *search, const Str *replace, const Str *subject) -> Str*
; ----------------------------------------------------------------------------
global str_replace
str_replace:
    test rdx, rdx
    jz str_empty
    test rdi, rdi
    jz .clone_subj
    cmp qword [rdi + STR_LEN], 0
    je .clone_subj

    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE           ; 5 pushes (40) + 32 = 72 (+8 entry = 80, 16-aligned!)
    mov r12, rdi                ; search
    mov r13, rsi                ; replace
    mov r14, rdx                ; subject
    xor r15d, r15d              ; pos = 0

    ; Fast no-match path: run first str_pos BEFORE allocating output buffer!
    mov rdi, r14
    mov rsi, r12
    xor edx, edx
    call str_pos
    test rax, rax
    jns .first_hit
    mov rax, r14                ; zero matches -> return subject directly (zero alloc, zero copy!)
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.first_hit:
    mov rbx, rax                ; first match pos
    mov rdi, rsp
    mov rsi, [r14 + STR_LEN]
    add rsi, 16
    call buf_init
    test rax, rax
    js .oom
    jmp .got_match

.loop:
    mov rdi, r14
    mov rsi, r12
    mov rdx, r15
    call str_pos
    test rax, rax
    js .tail
    mov rbx, rax                ; match pos
.got_match:
    ; Append [pos .. match_pos)
    mov rdx, rbx
    sub rdx, r15
    jz .emit_rep
    mov rdi, rsp
    mov rsi, [r14 + STR_PTR]
    add rsi, r15
    call buf_append
.emit_rep:
    test r13, r13
    jz .adv
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
.adv:
    mov r15, rbx
    add r15, [r12 + STR_LEN]
    jmp .loop
.tail:
    mov rdx, [r14 + STR_LEN]
    sub rdx, r15
    jbe .finish
    mov rdi, rsp
    mov rsi, [r14 + STR_PTR]
    add rsi, r15
    call buf_append
.finish:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.clone_subj:
    mov rdi, rdx
    jmp str_clone

; ----------------------------------------------------------------------------
; str_tr(const Str *s, const Str *from, const Str *to) -> Str*
; Single-byte character translation (PHP strtr 3-arg form).
; ----------------------------------------------------------------------------
global str_tr
str_tr:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    sub rsp, 256                ; 256-byte translation table (3 pushes + 256 = 280; +8 = 288, 16-aligned!)
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx

    ; Identity table
    xor ecx, ecx
.id:
    mov [rsp + rcx], cl
    inc ecx
    cmp ecx, 256
    jb .id

    test r12, r12
    jz .apply
    test r13, r13
    jz .apply
    mov r8, [r12 + STR_LEN]
    mov r9, [r13 + STR_LEN]
    cmp r9, r8
    jae .mlen_ok
    mov r8, r9
.mlen_ok:
    mov r10, [r12 + STR_PTR]
    mov r11, [r13 + STR_PTR]
    xor ecx, ecx
.fill:
    cmp rcx, r8
    jae .apply
    movzx eax, byte [r10 + rcx]
    mov dl, [r11 + rcx]
    mov [rsp + rax], dl
    inc rcx
    jmp .fill

.apply:
    mov rdi, rbx
    call str_clone
    test rax, rax
    jz .done
    mov r8, [rax + STR_LEN]
    mov r9, [rax + STR_PTR]
    xor ecx, ecx
.tr_loop:
    cmp rcx, r8
    jae .done
    movzx edx, byte [r9 + rcx]
    mov dl, [rsp + rdx]
    mov [r9 + rcx], dl
    inc rcx
    jmp .tr_loop
.done:
    add rsp, 256
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_tr_array(const Str *s, PhpArray *pairs) -> Str*
; PHP strtr($str, $array) — longest-key match at each position!
; ----------------------------------------------------------------------------
global str_tr_array
str_tr_array:
    test rdi, rdi
    jz str_empty
    test rsi, rsi
    jz str_clone
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [rsp+0..31]=Buf, [rsp+32]=best_len, [rsp+40]=best_val, [rsp+48..79]=256-bit first-byte bitmap
    sub rsp, BUF_SIZE + 48      ; 5 pushes (40) + 80 = 120 (+8 = 128, 16-aligned!)
    mov r12, rdi                ; subject Str*
    mov r13, rsi                ; pairs PhpArray*
    mov r15, [r12 + STR_LEN]    ; slen

    ; Build 256-bit first-byte bitmap of all non-empty string keys in pairs
    mov qword [rsp + BUF_SIZE + 16], 0
    mov qword [rsp + BUF_SIZE + 24], 0
    mov qword [rsp + BUF_SIZE + 32], 0
    mov qword [rsp + BUF_SIZE + 40], 0
    mov rbx, [r13 + ARR_HEAD]
    xor ecx, ecx                ; any_key = 0
.bm_build:
    test rbx, rbx
    jz .bm_ready
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    jne .bm_next
    mov rdi, [rbx + ENTRY_KEY_STR]
    test rdi, rdi
    jz .bm_next
    cmp qword [rdi + STR_LEN], 0
    je .bm_next
    mov rax, [rdi + STR_PTR]
    movzx eax, byte [rax]
    bts qword [rsp + BUF_SIZE + 16], rax
    mov ecx, 1
.bm_next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .bm_build

.bm_ready:
    test ecx, ecx
    jz .ret_unchanged
    ; Pre-scan subject against 256-bit first-byte bitmap BEFORE allocating buffer!
    mov r8, [r12 + STR_PTR]
    xor r14d, r14d
.prescan:
    cmp r14, r15
    jae .ret_unchanged
    movzx eax, byte [r8 + r14]
    bt qword [rsp + BUF_SIZE + 16], rax
    jc .need_buf
    inc r14
    jmp .prescan

.ret_unchanged:
    mov rax, r12
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.need_buf:
    mov rdi, rsp
    mov rsi, r15
    add rsi, 32
    call buf_init
    test rax, rax
    js .oom

    ; Copy already-verified unmatched prefix [0 .. r14) in one fast call
    test r14, r14
    jz .outer
    mov rdi, rsp
    mov rsi, [r12 + STR_PTR]
    mov rdx, r14
    call buf_append

.outer:
    cmp r14, r15
    jae .finish
    ; Fast skip: if subject[r14] is NOT in first-byte bitmap, batch-copy run of non-matching bytes!
    mov r8, [r12 + STR_PTR]
    movzx eax, byte [r8 + r14]
    bt qword [rsp + BUF_SIZE + 16], rax
    jc .try_keys
    mov rcx, r14
    inc r14
.skip_run:
    cmp r14, r15
    jae .emit_run
    movzx eax, byte [r8 + r14]
    bt qword [rsp + BUF_SIZE + 16], rax
    jc .emit_run
    inc r14
    jmp .skip_run
.emit_run:
    mov rdi, rsp
    lea rsi, [r8 + rcx]
    mov rdx, r14
    sub rdx, rcx
    call buf_append
    jmp .outer

.try_keys:
    ; Find longest matching key in pairs at [s->ptr + pos]
    mov qword [rsp + BUF_SIZE + 0], 0   ; best_len = 0
    mov qword [rsp + BUF_SIZE + 8], 0   ; best_val_zval = NULL

    mov rbx, [r13 + ARR_HEAD]
    mov r8, [r12 + STR_PTR]
    mov r9b, [r8 + r14]                 ; subject[pos] first byte
.scan:
    test rbx, rbx
    jz .scan_done
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    jne .scan_next
    mov rdi, [rbx + ENTRY_KEY_STR]
    test rdi, rdi
    jz .scan_next
    mov rcx, [rdi + STR_LEN]
    test rcx, rcx
    jz .scan_next
    cmp rcx, [rsp + BUF_SIZE + 0]
    jbe .scan_next
    mov rsi, [rdi + STR_PTR]
    cmp byte [rsi], r9b                 ; fast first-byte reject before rt_memcmp!
    jne .scan_next
    mov rax, r14
    add rax, rcx
    cmp rax, r15
    ja .scan_next
    cmp rcx, 1
    je .scan_hit
    ; Compare remaining bytes [1..rcx-1]
    push r9
    push rcx
    inc rsi
    lea rdi, [r8 + r14 + 1]
    lea rdx, [rcx - 1]
    call rt_memcmp
    pop rcx
    pop r9
    mov r8, [r12 + STR_PTR]
    test rax, rax
    jnz .scan_next
.scan_hit:
    mov [rsp + BUF_SIZE + 0], rcx
    mov rax, [rbx + ENTRY_VAL]
    mov [rsp + BUF_SIZE + 8], rax
.scan_next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .scan

.scan_done:
    mov rcx, [rsp + BUF_SIZE + 0]
    test rcx, rcx
    jz .emit_one
    mov rdi, [rsp + BUF_SIZE + 8]
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    add r14, [rsp + BUF_SIZE + 0]
    jmp .outer
.emit_one:
    mov rax, [r12 + STR_PTR]
    movzx esi, byte [rax + r14]
    mov rdi, rsp
    call buf_append_byte
    inc r14
    jmp .outer

.finish:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_repeat(const Str *s, int64_t mult) -> Str*
; ----------------------------------------------------------------------------
global str_repeat
str_repeat:
    test rdi, rdi
    jz str_empty
    test rsi, rsi
    jle str_empty
    cmp qword [rdi + STR_LEN], 0
    je str_empty
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; 3 pushes (24) + ret (8) + 48 = 80 (16-aligned!)
    mov r12, rdi
    mov r13, rsi
    mov rax, [r12 + STR_LEN]
    imul rax, r13
    jo .oom
    test rax, rax
    js .oom
    mov rdi, rsp
    mov rsi, rax
    call buf_init
    test rax, rax
    js .oom
.loop:
    test r13, r13
    jz .done
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    test rax, rax
    js .oom
    dec r13
    jmp .loop
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_pad(const Str *s, int64_t pad_len, const Str *pad_str, int64_t pad_type) -> Str*
; ----------------------------------------------------------------------------
global str_pad
str_pad:
    test rdi, rdi
    jz str_empty
    cmp rsi, [rdi + STR_LEN]
    jle str_clone
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE           ; 5 pushes (40) + 32 = 72 (+8 = 80, 16-aligned)
    mov r12, rdi                ; s
    mov r13, rsi                ; target len
    mov r14, rdx                ; pad_str (may be NULL -> " ")
    mov r15, rcx                ; pad_type

    mov rdi, rsp
    mov rsi, r13
    call buf_init
    test rax, rax
    js .oom

    ; Compute total_pad = target - s->len
    mov rbx, r13
    sub rbx, [r12 + STR_LEN]

    ; Determine left_pad and right_pad
    xor r8d, r8d                ; left_pad
    mov r9, rbx                 ; right_pad
    cmp r15, STR_PAD_LEFT
    je .is_left
    cmp r15, STR_PAD_BOTH
    je .is_both
    jmp .emit
.is_left:
    mov r8, rbx
    xor r9d, r9d
    jmp .emit
.is_both:
    mov r8, rbx
    shr r8, 1                   ; floor(total / 2)
    mov r9, rbx
    sub r9, r8                  ; ceil(total / 2)

.emit:
    ; Emit left_pad bytes from pad_str (repeating)
    push r9
    push r8
    ; stack adjusted by 16 (still 16-aligned!)
    mov rcx, r8
    call ._emit_pad_n
    lea rdi, [rsp + 16]
    mov rsi, r12
    call buf_append_str
    pop r8
    pop rcx                     ; right_pad
    sub rsp, 16                 ; keep [rsp+16] = buf for helper!
    call ._emit_pad_n
    add rsp, 16

    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

._emit_pad_n:
    ; rcx = count, r14 = pad_str, buf is at [rsp + 24] (16 + 8 ret addr)
    push rbx
    push r15
    sub rsp, 8                  ; 2 pushes (16) + ret (8) + 8 = 32 (16-aligned!)
    mov rbx, rcx
    xor r15d, r15d              ; idx in pad_str
.ploop:
    test rbx, rbx
    jz .pdone
    test r14, r14
    jz .pspace
    cmp qword [r14 + STR_LEN], 0
    je .pspace
    mov rax, [r14 + STR_PTR]
    movzx esi, byte [rax + r15]
    inc r15
    cmp r15, [r14 + STR_LEN]
    jb .pput
    xor r15d, r15d
    jmp .pput
.pspace:
    mov esi, ' '
.pput:
    lea rdi, [rsp + 48]         ; 2 pushes (16) + pad (8) + ret (8) + 16 = 48
    call buf_append_byte
    test rax, rax
    js .pdone
    dec rbx
    jmp .ploop
.pdone:
    add rsp, 8
    pop r15
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_explode(const Str *delim, const Str *s, int64_t limit) -> PhpArray*
; limit == 0 means unlimited.
; ----------------------------------------------------------------------------
global str_explode
str_explode:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; delim
    mov r13, rsi                ; s
    mov r14, rdx                ; limit (0 = unlimited)

    call arr_new
    test rax, rax
    jz .done_null
    mov rbx, rax                ; result PhpArray*
    test r13, r13
    jz .done
    test r12, r12
    jz .push_whole
    cmp qword [r12 + STR_LEN], 0
    je .push_whole

    xor r15d, r15d              ; pos = 0
    mov r8, 1                   ; count_so_far
.loop:
    ; If limit > 0 and count == limit, push rest as final element
    test r14, r14
    jle .search
    cmp r8, r14
    jae .push_rest
.search:
    sub rsp, 8
    push r8
    mov rdi, r13
    mov rsi, r12
    mov rdx, r15
    call str_pos
    pop r8
    add rsp, 8
    test rax, rax
    js .push_rest

    push r8
    push rax
    mov rdi, [r13 + STR_PTR]
    add rdi, r15
    mov rsi, rax
    sub rsi, r15
    call str_new
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    pop rax
    pop r8

    mov r15, rax
    add r15, [r12 + STR_LEN]
    inc r8
    jmp .loop

.push_rest:
    mov rdi, [r13 + STR_PTR]
    add rdi, r15
    mov rsi, [r13 + STR_LEN]
    sub rsi, r15
    call str_new
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    jmp .done

.push_whole:
    mov rdi, r13
    call str_clone
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push

.done:
    mov rax, rbx
.done_null:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_implode(const Str *glue, PhpArray *arr) -> Str*
; ----------------------------------------------------------------------------
global str_implode
str_implode:
    test rsi, rsi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8       ; 4 pushes (32) + 40 = 72 (+8 = 80, 16-aligned)
    mov r12, rdi                ; glue
    mov r13, rsi                ; arr
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    test rax, rax
    js .oom

    mov rbx, [r13 + ARR_HEAD]
    xor r14d, r14d              ; first_done = 0
.loop:
    test rbx, rbx
    jz .done
    test r14d, r14d
    jz .no_glue
    test r12, r12
    jz .no_glue
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
.no_glue:
    mov r14d, 1
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_addslashes(const Str *s) -> Str*
; PHP 4.4 exact: escapes ', ", \, and NUL (\0 -> \ + '0').
; ----------------------------------------------------------------------------
global str_addslashes
str_addslashes:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; 3 pushes (24) + 48 = 72 (+8 = 80, 16-aligned)
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rdi, rsp
    lea rsi, [r13 + 16]
    call buf_init
    test rax, rax
    js .oom

    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    cmp al, 0
    je .esc_nul
    cmp al, "'"
    je .esc
    cmp al, '"'
    je .esc
    cmp al, '\'
    je .esc
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    inc rbx
    jmp .loop
.esc_nul:
    mov rdi, rsp
    mov esi, '\'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    inc rbx
    jmp .loop
.esc:
    push rax
    sub rsp, 8
    mov rdi, rsp
    add rdi, 16
    mov esi, '\'
    call buf_append_byte
    add rsp, 8
    pop rsi
    mov rdi, rsp
    call buf_append_byte
    inc rbx
    jmp .loop
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_stripslashes(const Str *s) -> Str*
; PHP 4.4 exact: \0 -> NUL, \\ -> \, \x -> x.
; ----------------------------------------------------------------------------
global str_stripslashes
str_stripslashes:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rdi, rsp
    lea rsi, [r13 + 8]
    call buf_init
    test rax, rax
    js .oom

    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    cmp al, '\'
    jne .put
    inc rbx
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    cmp al, '0'
    jne .put
    xor eax, eax                ; \0 -> NUL byte
.put:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    inc rbx
    jmp .loop
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_strip_tags(const Str *s, const Str *allowable_tags) -> Str*
; Exact PHP 4.4 php_strip_tags() state machine (ext/standard/string.c):
;   - NUL bytes (\x00) are always stripped
;   - '<' followed by ASCII whitespace stays literal text
;   - State 1: HTML tag (<...>) with nested '<' depth counter (br), no quote
;     tracking, '<?' -> State 2 (PHP tag), '<!--' -> State 4 (HTML comment)
;   - Tag name stops at ASCII whitespace or '>' (NOT '/'), so <br/> != <br>
; ----------------------------------------------------------------------------
global str_strip_tags
str_strip_tags:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (112B): 5 pushes (40) + 112 + 8 = 160 (16-aligned!)
    ;   [rsp + 0]   = out StrBuf (32B)
    ;   [rsp + 32]  = tag StrBuf (32B)
    ;   [rsp + 64]  = tname[32] scratch
    ;   [rsp + 96]  = state (0=text, 1=tag, 2=php, 4=comment)
    ;   [rsp + 100] = br (nested '<' count in state 1)
    ;   [rsp + 104] = in_q (byte, state 2)
    ;   [rsp + 105] = lc (byte)
    ;   [rsp + 106] = lc2 (byte)
    sub rsp, 112
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov r14, rsi                ; allowable_tags (may be NULL)

    mov rdi, rsp
    lea rsi, [r13 + 16]
    call buf_init
    test rax, rax
    js .oom

    lea rdi, [rsp + 32]
    mov rsi, 64
    call buf_init
    test rax, rax
    js .oom

    mov dword [rsp + 96], 0     ; state = 0
    mov dword [rsp + 100], 0    ; br = 0
    mov byte [rsp + 104], 0     ; in_q = 0
    mov byte [rsp + 105], 0     ; lc = 0
    mov byte [rsp + 106], 0     ; lc2 = 0

    xor ebx, ebx                ; i = 0
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    inc rbx
    test al, al
    jz .loop                    ; PHP 4.4 always strips NUL bytes

    mov ecx, [rsp + 96]
    test ecx, ecx
    jz .st0
    cmp ecx, 1
    je .st1
    cmp ecx, 2
    je .st2
    jmp .st4

; --- State 0: normal text ---
.st0:
    cmp al, '<'
    jne .st0_emit
    ; Check if next byte is ASCII whitespace (' ', '\t', '\n', '\r', '\f', '\v')
    cmp rbx, r13
    jae .st0_enter_tag          ; trailing '<' at EOF is stripped (enter state 1)
    movzx edx, byte [r12 + rbx]
    cmp dl, ' '
    je .st0_emit
    cmp dl, 9                   ; '\t'
    jb .st0_enter_tag
    cmp dl, 13                  ; '\t'..'\r' (9..13 covers \t \n \v \f \r)
    jbe .st0_emit
.st0_enter_tag:
    mov dword [rsp + 96], 1     ; state = 1
    mov dword [rsp + 100], 0    ; br = 0
    mov byte [rsp + 105], '<'   ; lc = '<'
    mov byte [rsp + 106], 0     ; lc2 = 0
    mov qword [rsp + 32 + BUF_LEN], 0
    lea rdi, [rsp + 32]
    mov esi, '<'
    call buf_append_byte
    jmp .loop
.st0_emit:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop

; --- State 1: HTML tag ---
.st1:
    cmp al, '<'
    je .st1_lt
    cmp al, '>'
    je .st1_gt
    cmp al, '?'
    je .st1_qmark
    cmp al, '-'
    je .st1_dash
    jmp .st1_acc

.st1_lt:
    ; PHP 4.4: '<' followed by ASCII whitespace does NOT increment nested tag depth!
    cmp rbx, r13
    jae .st1_lt_inc
    movzx edx, byte [r12 + rbx]
    cmp dl, ' '
    je .st1_acc
    cmp dl, 9
    jb .st1_lt_inc
    cmp dl, 13
    jbe .st1_acc
.st1_lt_inc:
    inc dword [rsp + 100]       ; br++
    jmp .st1_acc

.st1_qmark:
    cmp dword [rsp + 100], 0
    jne .st1_acc
    cmp qword [rsp + 32 + BUF_LEN], 1
    jne .st1_acc
    ; "<?" -> enter PHP tag state 2
    mov dword [rsp + 96], 2
    mov byte [rsp + 104], 0     ; in_q = 0
    mov byte [rsp + 105], '?'
    jmp .loop

.st1_dash:
    ; Check if tag buffer is currently "<!-" (len == 3) -> "<!--" enters comment state 4
    cmp qword [rsp + 32 + BUF_LEN], 3
    jne .st1_acc
    mov r8, [rsp + 32 + BUF_PTR]
    cmp byte [r8 + 1], '!'
    jne .st1_acc
    cmp byte [r8 + 2], '-'
    jne .st1_acc
    mov dword [rsp + 96], 4
    mov byte [rsp + 105], '-'   ; lc = '-'
    mov byte [rsp + 106], '-'   ; lc2 = '-'
    jmp .loop

.st1_acc:
    mov r15d, eax
    mov dl, [rsp + 105]
    mov [rsp + 106], dl
    mov [rsp + 105], al
    lea rdi, [rsp + 32]
    mov esi, r15d
    call buf_append_byte
    jmp .loop

.st1_gt:
    cmp dword [rsp + 100], 0
    jz .st1_close
    dec dword [rsp + 100]       ; br--
    jmp .st1_acc

.st1_close:
    mov dword [rsp + 96], 0     ; back to state 0
    ; Check allowable_tags
    test r14, r14
    jz .loop
    cmp qword [r14 + STR_LEN], 0
    je .loop
    ; Append '>' to tag buffer
    lea rdi, [rsp + 32]
    mov esi, '>'
    call buf_append_byte
    test rax, rax
    js .loop

    ; Extract normalized "<lowername>" into [rsp + 64]
    ; PHP 4.4 php_tag_find: skips '<', optional '/', stops ONLY at whitespace or '>'
    mov r8, [rsp + 32 + BUF_PTR]
    mov r15, [rsp + 32 + BUF_LEN]
    cmp r15, 3                  ; minimum "<x>"
    jb .loop
    mov rcx, 1                  ; idx in tbuf (past '<')
    cmp byte [r8 + rcx], '/'
    jne .tn_start
    inc rcx
.tn_start:
    lea rdi, [rsp + 64]
    mov byte [rdi], '<'
    mov r9, 1
.tn_cp:
    cmp rcx, r15
    jae .tn_end
    cmp r9, 30
    jae .tn_end
    mov al, [r8 + rcx]
    cmp al, '>'
    je .tn_end
    cmp al, ' '
    je .tn_end
    cmp al, 9
    jb .tn_keep
    cmp al, 13
    jbe .tn_end
.tn_keep:
    TOLOWER_AL
    mov [rdi + r9], al
    inc r9
    inc rcx
    jmp .tn_cp
.tn_end:
    cmp r9, 1
    jbe .loop
    mov byte [rdi + r9], '>'
    inc r9

    ; Case-insensitive substring search for [rdi, r9] in r14
    mov r10, [r14 + STR_PTR]
    mov r11, [r14 + STR_LEN]
    cmp r9, r11
    ja .loop
    sub r11, r9
    xor ecx, ecx
.allow_outer:
    cmp rcx, r11
    ja .loop
    lea r8, [r10 + rcx]
    xor edx, edx
.allow_inner:
    cmp rdx, r9
    jae .allowed
    mov al, [r8 + rdx]
    TOLOWER_AL
    cmp al, [rdi + rdx]
    jne .allow_next
    inc rdx
    jmp .allow_inner
.allow_next:
    inc rcx
    jmp .allow_outer

.allowed:
    mov rdi, rsp
    mov rsi, [rsp + 32 + BUF_PTR]
    mov rdx, [rsp + 32 + BUF_LEN]
    call buf_append
    jmp .loop

; --- State 2: PHP tag (<? ... ?>) ---
.st2:
    mov dl, [rsp + 104]         ; in_q
    test dl, dl
    jnz .st2_inq
    cmp al, "'"
    je .st2_setq
    cmp al, '"'
    je .st2_setq
    cmp al, '>'
    jne .st2_setlc
    cmp byte [rsp + 105], '?'
    jne .st2_setlc
    mov dword [rsp + 96], 0
    jmp .loop
.st2_setq:
    mov [rsp + 104], al
    mov [rsp + 105], al
    jmp .loop
.st2_inq:
    cmp byte [rsp + 105], '\'
    jne .st2_inq_chk
    ; Escaped char inside quote: clear lc so '\\' followed by quote closes quote!
    mov byte [rsp + 105], 0
    jmp .loop
.st2_inq_chk:
    cmp al, dl
    jne .st2_setlc
    mov byte [rsp + 104], 0
.st2_setlc:
    mov [rsp + 105], al
    jmp .loop

; --- State 4: HTML comment (<!-- ... -->) ---
.st4:
    cmp al, '>'
    jne .st4_upd
    cmp byte [rsp + 105], '-'
    jne .st4_upd
    cmp byte [rsp + 106], '-'
    jne .st4_upd
    mov dword [rsp + 96], 0
    jmp .loop
.st4_upd:
    mov dl, [rsp + 105]
    mov [rsp + 106], dl
    mov [rsp + 105], al
    jmp .loop

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, 112
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, 112
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_intval(const Str *s, int64_t base) -> int64_t
; PHP 4.4 intval() / C strtol() semantics: skips leading whitespace, optional +/-,
; base 10 default (if base==0, 0x -> 16, 0 -> 8, else 10; base==16 skips 0x/0X).
; Saturates to INT64_MAX (0x7FFFFFFFFFFFFFFF) on positive overflow and
; INT64_MIN (0x8000000000000000) on negative overflow.
; ----------------------------------------------------------------------------
global str_intval
str_intval:
    test rdi, rdi
    jz .zero
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    xor ecx, ecx
    ; Skip leading whitespace (C isspace: ' ', \t, \n, \v, \f, \r)
.ws:
    cmp rcx, r9
    jae .zero
    mov al, [r8 + rcx]
    cmp al, ' '
    je .ws_inc
    cmp al, 9
    jb .sign
    cmp al, 13
    jbe .ws_inc
    jmp .sign
.ws_inc:
    inc rcx
    jmp .ws
.sign:
    xor r10d, r10d              ; neg = 0
    cmp al, '-'
    jne .chk_plus
    mov r10d, 1
    inc rcx
    jmp .base_chk
.chk_plus:
    cmp al, '+'
    jne .base_chk
    inc rcx
.base_chk:
    test rsi, rsi
    jnz .check_explicit_base
    mov rsi, 10
    cmp rcx, r9
    jae .zero
    cmp byte [r8 + rcx], '0'
    jne .have_base
    inc rcx
    cmp rcx, r9
    jae .zero
    mov al, [r8 + rcx]
    cmp al, 'x'
    je .is_hex
    cmp al, 'X'
    je .is_hex
    mov rsi, 8
    jmp .have_base
.is_hex:
    mov rsi, 16
    inc rcx
    jmp .have_base
.check_explicit_base:
    cmp rsi, 2
    jl .zero
    cmp rsi, 36
    jg .zero
    cmp rsi, 16
    jne .have_base
    ; For explicit base 16, skip optional 0x/0X prefix (matching C strtol / PHP intval)
    lea rdx, [rcx + 1]
    cmp rdx, r9
    jae .have_base
    cmp byte [r8 + rcx], '0'
    jne .have_base
    mov al, [r8 + rdx]
    cmp al, 'x'
    je .skip_hex_pfx
    cmp al, 'X'
    jne .have_base
.skip_hex_pfx:
    add rcx, 2
.have_base:
    ; Unsigned magnitude saturation limit:
    ;   pos -> INT64_MAX (0x7FFFFFFFFFFFFFFF)
    ;   neg -> |INT64_MIN| (0x8000000000000000)
    mov r11, 0x7FFFFFFFFFFFFFFF
    test r10d, r10d
    jz .lim_ok
    inc r11
.lim_ok:
    xor eax, eax                ; acc = 0
.dloop:
    cmp rcx, r9
    jae .finish
    movzx edx, byte [r8 + rcx]
    cmp dl, '0'
    jb .finish
    cmp dl, '9'
    jbe .d_num
    cmp dl, 'A'
    jb .finish
    cmp dl, 'Z'
    jbe .d_up
    cmp dl, 'a'
    jb .finish
    cmp dl, 'z'
    ja .finish
    sub dl, 'a' - 10
    jmp .d_chk
.d_up:
    sub dl, 'A' - 10
    jmp .d_chk
.d_num:
    sub dl, '0'
.d_chk:
    cmp rdx, rsi
    jae .finish
    mov rdi, rdx                ; save digit (0..base-1)
    mul rsi                     ; unsigned rdx:rax = acc * base
    test rdx, rdx
    jnz .overflow
    add rax, rdi                ; rax = acc * base + digit
    jc .overflow
    cmp rax, r11
    ja .overflow
    inc rcx
    jmp .dloop
.overflow:
    mov rax, r11                ; 0x7FFFFFFFFFFFFFFF (pos) or 0x8000000000000000 (neg)
    ret
.finish:
    test r10d, r10d
    jz .ret
    neg rax
.ret:
    ret
.zero:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; str_is_numeric(const Str *s) -> 1 if numeric string (PHP 4.4 is_numeric), 0 else
; ----------------------------------------------------------------------------
global str_is_numeric
str_is_numeric:
    test rdi, rdi
    jz .no
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    test r9, r9
    jz .no
    xor ecx, ecx
.ws:
    cmp rcx, r9
    jae .no
    mov al, [r8 + rcx]
    cmp al, ' '
    je .ws_n
    cmp al, 9
    je .ws_n
    cmp al, 10
    je .ws_n
    cmp al, 13
    je .ws_n
    jmp .sign
.ws_n:
    inc rcx
    jmp .ws
.sign:
    cmp al, '+'
    je .sign_n
    cmp al, '-'
    jne .body
.sign_n:
    inc rcx
    cmp rcx, r9
    jae .no
.body:
    ; Check 0x hex
    cmp byte [r8 + rcx], '0'
    jne .dec
    lea rax, [rcx + 1]
    cmp rax, r9
    jae .dec
    mov dl, [r8 + rax]
    cmp dl, 'x'
    je .hex
    cmp dl, 'X'
    jne .dec
.hex:
    add rcx, 2
    cmp rcx, r9
    jae .no
.hloop:
    cmp rcx, r9
    jae .yes
    mov al, [r8 + rcx]
    cmp al, '0'
    jb .no
    cmp al, '9'
    jbe .hnext
    cmp al, 'A'
    jb .no
    cmp al, 'F'
    jbe .hnext
    cmp al, 'a'
    jb .no
    cmp al, 'f'
    ja .no
.hnext:
    inc rcx
    jmp .hloop

.dec:
    xor r10d, r10d              ; digits_seen
    xor r11d, r11d              ; dot_seen
.dloop:
    cmp rcx, r9
    jae .check_end
    mov al, [r8 + rcx]
    cmp al, '0'
    jb .not_d
    cmp al, '9'
    ja .not_d
    mov r10d, 1
    inc rcx
    jmp .dloop
.not_d:
    cmp al, '.'
    jne .chk_exp
    test r11d, r11d
    jnz .no
    mov r11d, 1
    inc rcx
    jmp .dloop
.chk_exp:
    cmp al, 'e'
    je .exp
    cmp al, 'E'
    jne .no
.exp:
    test r10d, r10d
    jz .no
    inc rcx
    cmp rcx, r9
    jae .no
    mov al, [r8 + rcx]
    cmp al, '+'
    je .exp_s
    cmp al, '-'
    jne .exp_d
.exp_s:
    inc rcx
    cmp rcx, r9
    jae .no
.exp_d:
    xor r10d, r10d
.eloop:
    cmp rcx, r9
    jae .check_end
    mov al, [r8 + rcx]
    cmp al, '0'
    jb .no
    cmp al, '9'
    ja .no
    mov r10d, 1
    inc rcx
    jmp .eloop
.check_end:
    test r10d, r10d
    jz .no
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; str_base_convert(const Str *s, int64_t frombase, int64_t tobase) -> Str*
; Supports bases 2..36 (up to 64-bit unsigned value).
; ----------------------------------------------------------------------------
global str_base_convert
str_base_convert:
    push rbx
    push r12
    push r13
    sub rsp, 80                 ; tmp[64] + align (3 pushes + 80 = 104, +8=112)
    mov r12, rsi                ; frombase
    mov r13, rdx                ; tobase
    test rdi, rdi
    jz .emit_zero
    cmp r12, 2
    jb .emit_zero
    cmp r12, 36
    ja .emit_zero

    ; Parse digits ignoring invalid chars (PHP base_convert skips non-base chars)
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    xor ecx, ecx
    xor eax, eax                ; acc = 0
.ploop:
    cmp rcx, r9
    jae .encode
    movzx edx, byte [r8 + rcx]
    inc rcx
    cmp dl, '0'
    jb .ploop
    cmp dl, '9'
    jbe .pd_num
    cmp dl, 'A'
    jb .ploop
    cmp dl, 'Z'
    jbe .pd_up
    cmp dl, 'a'
    jb .ploop
    cmp dl, 'z'
    ja .ploop
    sub dl, 'a' - 10
    jmp .pd_chk
.pd_up:
    sub dl, 'A' - 10
    jmp .pd_chk
.pd_num:
    sub dl, '0'
.pd_chk:
    cmp rdx, r12
    jae .ploop
    imul rax, r12
    add rax, rdx
    jmp .ploop

.encode:
    cmp r13, 2
    jb .emit_zero
    cmp r13, 36
    ja .emit_zero
    lea r8, [rsp + 68]
    mov r9, r8
    lea r10, [base36_digits]
    test rax, rax
    jnz .eloop
.emit_zero:
    lea r8, [rsp + 67]
    lea r9, [rsp + 68]
    mov byte [r8], '0'
    jmp .mkstr
.eloop:
    xor edx, edx
    div r13
    mov cl, [r10 + rdx]
    dec r8
    mov [r8], cl
    test rax, rax
    jnz .eloop
.mkstr:
    mov rdi, r8
    mov rsi, r9
    sub rsi, r8
    call str_new
    add rsp, 80
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_dechex(uint64_t val) -> Str*
; ----------------------------------------------------------------------------
global str_dechex
str_dechex:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 24
    call buf_init
    test rax, rax
    js .oom
    mov rdi, rsp
    mov rsi, rbx
    xor edx, edx
    call buf_append_hex_u64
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

; ----------------------------------------------------------------------------
; str_hexdec(const Str *s) -> uint64_t (skips non-hex chars per PHP 4.4)
; ----------------------------------------------------------------------------
global str_hexdec
str_hexdec:
    xor eax, eax
    test rdi, rdi
    jz .done
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    xor ecx, ecx
.loop:
    cmp rcx, r9
    jae .done
    movzx edx, byte [r8 + rcx]
    inc rcx
    cmp dl, '0'
    jb .loop
    cmp dl, '9'
    jbe .num
    cmp dl, 'A'
    jb .loop
    cmp dl, 'F'
    jbe .up
    cmp dl, 'a'
    jb .loop
    cmp dl, 'f'
    ja .loop
    sub dl, 'a' - 10
    jmp .acc
.up:
    sub dl, 'A' - 10
    jmp .acc
.num:
    sub dl, '0'
.acc:
    shl rax, 4
    or rax, rdx
    jmp .loop
.done:
    ret

; ----------------------------------------------------------------------------
; str_ord(const Str *s) -> uint64_t (first byte unsigned, or 0 if empty)
; ----------------------------------------------------------------------------
global str_ord
str_ord:
    xor eax, eax
    test rdi, rdi
    jz .done
    cmp qword [rdi + STR_LEN], 0
    je .done
    mov rcx, [rdi + STR_PTR]
    movzx eax, byte [rcx]
.done:
    ret

; ----------------------------------------------------------------------------
; str_chr(uint64_t byte_val) -> Str* (1-byte string)
; ----------------------------------------------------------------------------
global str_chr
str_chr:
    sub rsp, 24
    mov [rsp], dil
    mov rdi, rsp
    mov rsi, 1
    call str_new
    add rsp, 24
    ret

; ----------------------------------------------------------------------------
; str_from_i64(int64_t val) -> Str*
; ----------------------------------------------------------------------------
global str_from_i64
str_from_i64:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    test rax, rax
    js .oom
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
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

; ----------------------------------------------------------------------------
; str_dirname(const Str *s) -> Str*
; ----------------------------------------------------------------------------
global str_dirname
str_dirname:
    test rdi, rdi
    jz .dot
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    test r9, r9
    jz .dot
    ; Strip trailing slashes (unless all slashes)
.strip_tail:
    cmp r9, 1
    jbe .find_slash
    cmp byte [r8 + r9 - 1], '/'
    jne .find_slash
    dec r9
    jmp .strip_tail
.find_slash:
    dec r9
.scan:
    js .dot
    cmp byte [r8 + r9], '/'
    je .found
    dec r9
    jmp .scan
.found:
    ; Strip multiple slashes before last component
.strip_mid:
    test r9, r9
    jz .root
    cmp byte [r8 + r9 - 1], '/'
    jne .ret_slice
    dec r9
    jmp .strip_mid
.root:
    lea rdi, [slash_str]
    mov rsi, 1
    jmp str_new
.ret_slice:
    mov rdi, r8
    mov rsi, r9
    jmp str_new
.dot:
    lea rdi, [dot_str]
    mov rsi, 1
    jmp str_new

; ----------------------------------------------------------------------------
; str_basename(const Str *s, const Str *suffix) -> Str*
; ----------------------------------------------------------------------------
global str_basename
str_basename:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    mov r12, rsi                ; suffix (may be NULL)
    test r9, r9
    jz .empty
    ; Strip trailing slashes
.strip:
    test r9, r9
    jz .empty
    cmp byte [r8 + r9 - 1], '/'
    jne .find
    dec r9
    jmp .strip
.find:
    mov rcx, r9
.scan:
    test rcx, rcx
    jz .slice
    cmp byte [r8 + rcx - 1], '/'
    je .slice
    dec rcx
    jmp .scan
.slice:
    lea rbx, [r8 + rcx]         ; start
    sub r9, rcx                 ; len
    ; Strip suffix if present and len >= suffix->len
    test r12, r12
    jz .mk
    mov rdx, [r12 + STR_LEN]
    test rdx, rdx
    jz .mk
    cmp r9, rdx
    jb .mk
    push r9
    push rdx
    mov rdi, rbx
    add rdi, r9
    sub rdi, rdx
    mov rsi, [r12 + STR_PTR]
    call rt_memcmp
    pop rdx
    pop r9
    test rax, rax
    jnz .mk
    sub r9, rdx
.mk:
    mov rdi, rbx
    mov rsi, r9
    call str_new
    add rsp, 8
    pop r12
    pop rbx
    ret
.empty:
    call str_empty
    add rsp, 8
    pop r12
    pop rbx
    ret
