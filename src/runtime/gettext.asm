; ============================================================================
; gettext.asm — GNU gettext .mo Binary Loader & Plural-Forms Evaluator
; Supports little-endian (0x950412de) and big-endian (0xde120495) .mo files.
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern g_arena_req
extern arena_alloc, arena_calloc
extern rt_memcpy, rt_memcmp
extern sys_read_file_all
extern str_new, str_from_arena, str_empty

section .rodata
s_def_plural:   db "n != 1", 0
s_plural_hdr:   db "plural-forms:", 0
s_nplurals_eq:  db "nplurals=", 0
s_plural_eq:    db "plural=", 0

section .text

; Internal: _mo_read_u32(MoFile *mo, uint64_t offset) -> eax
_mo_read_u32:
    mov rcx, [rdi + MO_DATA]
    mov eax, [rcx + rsi]
    cmp qword [rdi + MO_BIG_ENDIAN], 0
    je .done
    bswap eax
.done:
    ret

; Internal: _mo_get_entry(MoFile *mo, uint64_t table_off, uint64_t idx) -> rax=ptr, rdx=len (0 on bounds err)
_mo_get_entry:
    push rbx
    push r12
    sub rsp, 24                 ; [0]=len (2 pushes+24+ret=48, 16-aligned!)
    mov rbx, rdi
    lea r12, [rsi + rdx*8]
    lea rax, [r12 + 8]
    cmp rax, [rbx + MO_LEN]
    ja .bad
    mov rdi, rbx
    mov rsi, r12
    call _mo_read_u32
    mov [rsp], rax              ; len
    mov rdi, rbx
    lea rsi, [r12 + 4]
    call _mo_read_u32           ; off
    mov rdx, [rsp]              ; len
    lea rcx, [rax + rdx]
    cmp rcx, [rbx + MO_LEN]
    ja .bad
    add rax, [rbx + MO_DATA]
    add rsp, 24
    pop r12
    pop rbx
    ret
.bad:
    xor eax, eax
    xor edx, edx
    add rsp, 24
    pop r12
    pop rbx
    ret

; Internal: case-insensitive search for cstr needle (rsi, len rdx) in [rdi .. rdi+rcx) -> ptr or NULL
_find_ci:
    cmp rdx, rcx
    ja .nf
    sub rcx, rdx
    xor r8d, r8d
.outer:
    cmp r8, rcx
    ja .nf
    xor r9d, r9d
.inner:
    cmp r9, rdx
    jae .found
    lea r10, [r8 + r9]
    mov al, [rdi + r10]
    mov r11b, [rsi + r9]
    cmp al, 'A'
    jb .c1
    cmp al, 'Z'
    ja .c1
    add al, 32
.c1:
    cmp al, r11b
    jne .next
    inc r9
    jmp .inner
.next:
    inc r8
    jmp .outer
.found:
    lea rax, [rdi + r8]
    ret
.nf:
    xor eax, eax
    ret

; ============================================================================
; mo_load_buf(const uint8_t *data, uint64_t len, Arena *arena) -> MoFile* or NULL
; ============================================================================
global mo_load_buf
mo_load_buf:
    test rdi, rdi
    jz .fail
    cmp rsi, 20
    jb .fail
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi                ; data
    mov r13, rsi                ; len
    mov r14, rdx                ; arena
    test r14, r14
    jnz .ar_ok
    lea r14, [g_arena_req]
.ar_ok:
    mov eax, [r12]
    cmp eax, 0x950412DE
    je .is_le
    cmp eax, 0xDE120495
    je .is_be
    jmp .fail_pop
.is_le:
    xor ebx, ebx                ; be = 0
    jmp .alloc
.is_be:
    mov ebx, 1                  ; be = 1
.alloc:
    mov rdi, r14
    mov rsi, MO_SIZE
    call arena_calloc
    test rax, rax
    jz .fail_pop
    mov [rax + MO_BIG_ENDIAN], rbx
    mov rbx, rax                ; MoFile*

    ; Copy raw data into arena so caller buffer need not persist
    mov rdi, r14
    mov rsi, r13
    call arena_alloc
    test rax, rax
    jz .fail_pop
    mov [rbx + MO_DATA], rax
    mov [rbx + MO_LEN], r13
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call rt_memcpy

    ; Read header fields: count(+8), orig_off(+12), trans_off(+16)
    mov rdi, rbx
    mov rsi, 8
    call _mo_read_u32
    mov [rbx + MO_COUNT], rax
    mov rdi, rbx
    mov rsi, 12
    call _mo_read_u32
    mov [rbx + MO_ORIG_OFF], rax
    mov rdi, rbx
    mov rsi, 16
    call _mo_read_u32
    mov [rbx + MO_TRANS_OFF], rax

    ; Defaults for plural forms
    mov qword [rbx + MO_NPLURALS], 2
    mov rdi, r14
    lea rsi, [s_def_plural]
    mov rdx, 6
    call str_from_arena
    mov [rbx + MO_PLURAL_EXPR], rax

    ; Parse Plural-Forms from header (entry 0 if original len == 0)
    cmp qword [rbx + MO_COUNT], 0
    je .done
    mov rdi, rbx
    mov rsi, [rbx + MO_ORIG_OFF]
    xor edx, edx
    call _mo_get_entry
    test rax, rax
    jz .done
    test rdx, rdx
    jnz .done                   ; entry 0 is not ""
    mov rdi, rbx
    mov rsi, [rbx + MO_TRANS_OFF]
    xor edx, edx
    call _mo_get_entry          ; rax = header ptr, rdx = header len
    test rax, rax
    jz .done

    mov r12, rax                ; hdr ptr
    mov r13, rdx                ; hdr len
    mov rdi, r12
    lea rsi, [s_plural_hdr]
    mov rdx, 13
    mov rcx, r13
    call _find_ci
    test rax, rax
    jz .done

    ; Limit search to end of line
    mov r8, rax
    mov r9, r12
    add r9, r13
    mov r10, r8
.eol:
    cmp r10, r9
    jae .parse_pf
    cmp byte [r10], 10
    je .parse_pf
    inc r10
    jmp .eol
.parse_pf:
    ; Find nplurals=
    mov r12, r8                 ; line_start
    mov r13, r10
    sub r13, r8                 ; line_len
    mov rdi, r12
    lea rsi, [s_nplurals_eq]
    mov rdx, 9
    mov rcx, r13
    call _find_ci
    test rax, rax
    jz .find_expr
    add rax, 9
    lea r10, [r12 + r13]
    xor ecx, ecx
.np_d:
    cmp rax, r10
    jae .np_set
    movzx edx, byte [rax]
    cmp dl, '0'
    jb .np_set
    cmp dl, '9'
    ja .np_set
    sub edx, '0'
    imul rcx, 10
    add rcx, rdx
    inc rax
    jmp .np_d
.np_set:
    test rcx, rcx
    jz .find_expr
    mov [rbx + MO_NPLURALS], rcx

.find_expr:
    mov rdi, r12
    lea rsi, [s_plural_eq]
    mov rdx, 7
    mov rcx, r13
    call _find_ci
    test rax, rax
    jz .done
    add rax, 7
    lea r10, [r12 + r13]
    mov r8, rax
.pe_end:
    cmp rax, r10
    jae .pe_mk
    cmp byte [rax], ';'
    je .pe_mk
    inc rax
    jmp .pe_end
.pe_mk:
    mov rdi, r14
    mov rsi, r8
    mov rdx, rax
    sub rdx, r8
    call str_from_arena
    mov [rbx + MO_PLURAL_EXPR], rax

.done:
    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail_pop:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
.fail:
    xor eax, eax
    ret

global mo_load_file
; mo_load_file(const char *path, Arena *arena) -> MoFile* or NULL
mo_load_file:
    push rbx
    mov rbx, rsi
    call sys_read_file_all
    test rax, rax
    jz .fail
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    mov rdx, rbx
    pop rbx
    jmp mo_load_buf
.fail:
    xor eax, eax
    pop rbx
    ret

; ============================================================================
; Binary Search Lookup: _mo_find(MoFile *mo, const uint8_t *key, uint64_t klen) -> idx or -1
; ============================================================================
_mo_find:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov rbx, rdi                ; mo
    mov r12, rsi                ; key ptr
    mov r13, rdx                ; key len
    xor r14d, r14d              ; lo = 0
    mov r15, [rbx + MO_COUNT]   ; hi = count (exclusive)

.loop:
    cmp r14, r15
    jae .nf
    lea rax, [r14 + r15]
    shr rax, 1                  ; mid
    mov [rsp], rax
    mov rdi, rbx
    mov rsi, [rbx + MO_ORIG_OFF]
    mov rdx, rax
    call _mo_get_entry          ; rax = orig_ptr, rdx = orig_len
    mov r8, [rsp]               ; mid
    test rax, rax
    jz .nf

    ; Compare (key, klen) vs (orig_ptr, orig_len)
    mov rcx, r13
    cmp rdx, rcx
    jae .mlen_ok
    mov rcx, rdx
.mlen_ok:
    push r8
    push rdx
    mov rdi, r12
    mov rsi, rax
    mov rdx, rcx
    call rt_memcmp
    pop rdx                     ; orig_len
    pop r8                      ; mid
    test rax, rax
    jl .go_left
    jg .go_right
    cmp r13, rdx
    jb .go_left
    ja .go_right
    ; Exact match at r8!
    mov rax, r8
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.go_left:
    mov r15, r8
    jmp .loop
.go_right:
    lea r14, [r8 + 1]
    jmp .loop
.nf:
    mov rax, -1
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global mo_translate
; mo_translate(MoFile *mo, const Str *text) -> Str*
mo_translate:
    test rdi, rdi
    jz .ret_orig
    test rsi, rsi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call _mo_find
    test rax, rax
    js .orig_pop
    mov rdi, rbx
    mov rsi, [rbx + MO_TRANS_OFF]
    mov rdx, rax
    call _mo_get_entry
    test rax, rax
    jz .orig_pop
    mov rdi, rax
    mov rsi, rdx
    call str_new
    add rsp, 8
    pop r12
    pop rbx
    ret
.orig_pop:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret
.ret_orig:
    mov rax, rsi
    ret

; ============================================================================
; Plural-Forms C-Expression Evaluator (recursive descent)
; State: [rdi+0]=ptr, [rdi+8]=end, [rdi+16]=n
; Grammar: ternary -> or ('?' ternary ':' ternary)?
;          or -> and ('||' and)*
;          and -> eq ('&&' eq)*
;          eq -> rel (('=='|'!=') rel)*
;          rel -> add (('<'|'<='|'>'|'>=') add)*
;          add -> mul (('+'|'-') mul)*
;          mul -> unary (('*'|'/'|'%') unary)*
;          unary -> '!' unary | '(' ternary ')' | 'n' | uint
; ============================================================================
_pe_ws:
    mov rax, [rdi]
    mov rcx, [rdi + 8]
.l: cmp rax, rcx
    jae .d
    cmp byte [rax], ' '
    je .i
    cmp byte [rax], 9
    je .i
    jmp .d
.i: inc rax
    jmp .l
.d: mov [rdi], rax
    ret

_pe_unary:
    push rbx
    mov rbx, rdi
    call _pe_ws
    mov rax, [rbx]
    cmp rax, [rbx + 8]
    jae .z
    mov cl, [rax]
    cmp cl, '!'
    je .not
    cmp cl, '('
    je .paren
    cmp cl, 'n'
    je .var_n
    ; Number
    xor eax, eax
    mov r8, [rbx]
    mov r9, [rbx + 8]
.num:
    cmp r8, r9
    jae .nd
    movzx edx, byte [r8]
    cmp dl, '0'
    jb .nd
    cmp dl, '9'
    ja .nd
    sub edx, '0'
    imul rax, 10
    add rax, rdx
    inc r8
    jmp .num
.nd:
    mov [rbx], r8
    pop rbx
    ret
.var_n:
    inc qword [rbx]
    mov rax, [rbx + 16]
    pop rbx
    ret
.not:
    cmp qword [rbx + 24], 64
    jae .z
    inc qword [rbx + 24]
    inc qword [rbx]
    mov rdi, rbx
    call _pe_unary
    dec qword [rbx + 24]
    test rax, rax
    setz al
    movzx eax, al
    pop rbx
    ret
.paren:
    cmp qword [rbx + 24], 64
    jae .z
    inc qword [rbx + 24]
    inc qword [rbx]
    mov rdi, rbx
    call _pe_ternary
    dec qword [rbx + 24]
    sub rsp, 8
    push rax
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .p_pop
    cmp byte [r8], ')'
    jne .p_pop
    inc qword [rbx]
.p_pop:
    pop rax
    add rsp, 8
    pop rbx
    ret
.z: xor eax, eax
    pop rbx
    ret

_pe_mul:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call _pe_unary
    mov r12, rax
.loop:
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .done
    mov cl, [r8]
    cmp cl, '*'
    je .do
    cmp cl, '/'
    je .do
    cmp cl, '%'
    jne .done
.do:
    inc qword [rbx]
    mov [rsp], rcx
    mov rdi, rbx
    call _pe_unary
    mov rcx, [rsp]
    cmp cl, '*'
    je .m_mul
    test rax, rax
    jz .loop
    mov r8, rax
    mov rax, r12
    cmp r8, -1
    jne .do_idiv
    mov rdx, 0x8000000000000000
    cmp rax, rdx
    jne .do_idiv
    xor edx, edx                ; INT64_MIN / -1 -> avoid SIGFPE (#DE)
    jmp .div_done
.do_idiv:
    cqo
    idiv r8
.div_done:
    cmp cl, '/'
    je .m_div
    mov r12, rdx
    jmp .loop
.m_div:
    mov r12, rax
    jmp .loop
.m_mul:
    imul r12, rax
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

_pe_add:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call _pe_mul
    mov r12, rax
.loop:
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .done
    mov cl, [r8]
    cmp cl, '+'
    je .do
    cmp cl, '-'
    jne .done
.do:
    inc qword [rbx]
    mov [rsp], rcx
    mov rdi, rbx
    call _pe_mul
    mov rcx, [rsp]
    cmp cl, '+'
    je .a_p
    sub r12, rax
    jmp .loop
.a_p:
    add r12, rax
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

_pe_rel:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call _pe_add
    mov r12, rax
.loop:
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    mov r9, [rbx + 8]
    cmp r8, r9
    jae .done
    mov cl, [r8]
    cmp cl, '<'
    je .op_lt
    cmp cl, '>'
    je .op_gt
    jmp .done
.op_lt:
    xor edx, edx                ; 0=<, 1=<=
    inc r8
    cmp r8, r9
    jae .do_r
    cmp byte [r8], '='
    jne .do_r
    mov edx, 1
    inc r8
    jmp .do_r
.op_gt:
    mov edx, 2                  ; 2=>, 3=>=
    inc r8
    cmp r8, r9
    jae .do_r
    cmp byte [r8], '='
    jne .do_r
    mov edx, 3
    inc r8
.do_r:
    mov [rbx], r8
    mov [rsp], rdx
    mov rdi, rbx
    call _pe_add
    mov rdx, [rsp]
    cmp edx, 0
    je .r0
    cmp edx, 1
    je .r1
    cmp edx, 2
    je .r2
    cmp r12, rax
    setge cl
    jmp .rs
.r0: cmp r12, rax
    setl cl
    jmp .rs
.r1: cmp r12, rax
    setle cl
    jmp .rs
.r2: cmp r12, rax
    setg cl
.rs:
    movzx r12d, cl
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

_pe_eq:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call _pe_rel
    mov r12, rax
.loop:
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    lea r9, [r8 + 2]
    cmp r9, [rbx + 8]
    ja .done
    mov ax, [r8]
    cmp ax, 0x3D3D              ; "=="
    je .is_eq
    cmp ax, 0x3D21              ; "!="
    jne .done
    xor edx, edx                ; neq
    jmp .do
.is_eq:
    mov edx, 1
.do:
    add qword [rbx], 2
    mov [rsp], rdx
    mov rdi, rbx
    call _pe_rel
    mov rdx, [rsp]
    test edx, edx
    jz .neq
    cmp r12, rax
    sete cl
    movzx r12d, cl
    jmp .loop
.neq:
    cmp r12, rax
    setne cl
    movzx r12d, cl
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

_pe_and:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call _pe_eq
    mov r12, rax
.loop:
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    lea r9, [r8 + 2]
    cmp r9, [rbx + 8]
    ja .done
    cmp word [r8], 0x2626       ; "&&"
    jne .done
    add qword [rbx], 2
    mov rdi, rbx
    call _pe_eq
    test r12, r12
    jz .f
    test rax, rax
    setnz cl
    movzx r12d, cl
    jmp .loop
.f: xor r12d, r12d
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

_pe_or:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call _pe_and
    mov r12, rax
.loop:
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    lea r9, [r8 + 2]
    cmp r9, [rbx + 8]
    ja .done
    cmp word [r8], 0x7C7C       ; "||"
    jne .done
    add qword [rbx], 2
    mov rdi, rbx
    call _pe_and
    or r12, rax
    test r12, r12
    setnz cl
    movzx r12d, cl
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

_pe_ternary:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    call _pe_or
    mov r12, rax                ; cond
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .done
    cmp byte [r8], '?'
    jne .done
    cmp qword [rbx + 24], 64
    jae .done
    inc qword [rbx + 24]
    inc qword [rbx]
    mov rdi, rbx
    call _pe_ternary
    mov r13, rax                ; yes_val
    mov rdi, rbx
    call _pe_ws
    mov r8, [rbx]
    cmp r8, [rbx + 8]
    jae .t_dec_done
    cmp byte [r8], ':'
    jne .t_dec_done
    inc qword [rbx]
    mov rdi, rbx
    call _pe_ternary            ; no_val in rax
    dec qword [rbx + 24]
    test r12, r12
    jz .ret_rax
    mov rax, r13
.ret_rax:
    pop r13
    pop r12
    pop rbx
    ret
.t_dec_done:
    dec qword [rbx + 24]
.done:
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

global mo_eval_plural
; mo_eval_plural(const Str *expr, int64_t n) -> int64_t
mo_eval_plural:
    test rdi, rdi
    jz .def
    sub rsp, 40                 ; [0]=ptr, [8]=end, [16]=n, [24]=depth (40+ret=48, 16-aligned!)
    mov rax, [rdi + STR_PTR]
    mov [rsp + 0], rax
    add rax, [rdi + STR_LEN]
    mov [rsp + 8], rax
    mov [rsp + 16], rsi
    mov qword [rsp + 24], 0
    mov rdi, rsp
    call _pe_ternary
    add rsp, 40
    ret
.def:
    cmp rsi, 1
    setne al
    movzx eax, al
    ret

global mo_ngettext
; mo_ngettext(MoFile *mo, const Str *single, const Str *plural, int64_t n) -> Str*
mo_ngettext:
    test rdi, rdi
    jz .fallback
    test rsi, rsi
    jz .fallback
    test rdx, rdx
    jz .fallback
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov rbx, rdi                ; mo
    mov r12, rsi                ; single
    mov r13, rdx                ; plural
    mov r14, rcx                ; n

    ; Build lookup key: single + '\0' + plural
    mov r8, [r12 + STR_LEN]
    mov r9, [r13 + STR_LEN]
    lea rdi, [r8 + r9 + 1]
    mov r15, rdi                ; key_len
    lea rdi, [g_arena_req]
    mov rsi, r15
    call arena_alloc
    test rax, rax
    jz .fb_pop
    mov [rsp], rax
    mov rdi, rax
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call rt_memcpy
    mov rax, [rsp]
    mov rcx, [r12 + STR_LEN]
    mov byte [rax + rcx], 0
    lea rdi, [rax + rcx + 1]
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    call rt_memcpy
    mov rsi, [rsp]              ; key_ptr

    mov rdi, rbx
    mov rdx, r15
    call _mo_find
    test rax, rax
    js .fb_pop

    mov rdi, rbx
    mov rsi, [rbx + MO_TRANS_OFF]
    mov rdx, rax
    call _mo_get_entry          ; rax = trans_ptr, rdx = trans_len
    test rax, rax
    jz .fb_pop

    push rax
    push rdx
    mov rdi, [rbx + MO_PLURAL_EXPR]
    mov rsi, r14
    call mo_eval_plural
    cmp rax, [rbx + MO_NPLURALS]
    jb .idx_ok
    xor eax, eax
.idx_ok:
    pop rdx                     ; trans_len
    pop r8                      ; trans_ptr
    ; Split NUL-separated forms and pick index rax
    mov r9, r8
    add r9, rdx                 ; end
    mov rcx, rax                ; target idx
.find_form:
    mov r10, r8                 ; form_start
.ff_end:
    cmp r8, r9
    jae .got_form
    cmp byte [r8], 0
    je .got_form
    inc r8
    jmp .ff_end
.got_form:
    test rcx, rcx
    jz .mk_form
    cmp r8, r9
    jae .mk_form
    inc r8                      ; skip NUL
    dec rcx
    jmp .find_form
.mk_form:
    mov rdi, r10
    mov rsi, r8
    sub rsi, r10
    call str_new
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.fb_pop:
    mov rsi, r12
    mov rdx, r13
    mov rcx, r14
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.fallback:
    cmp rcx, 1
    je .ret_s
    mov rax, rdx
    ret
.ret_s:
    mov rax, rsi
    ret
