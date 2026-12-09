; ============================================================================
; fmt.asm — PHP 4.4 sprintf() & number_format()
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern buf_init, buf_append, buf_append_byte, buf_append_str, buf_append_u64
extern buf_to_str
extern str_new, str_empty
extern zval_to_int, zval_to_str

section .rodata
hex_lo:     db "0123456789abcdef"
hex_hi:     db "0123456789ABCDEF"
s_dot:      db ".", 0
s_comma:    db ",", 0
s_nan:      db "nan", 0
s_inf:      db "inf", 0
s_ninf:     db "-inf", 0
s_NAN_up:   db "NAN", 0
s_INF_up:   db "INF", 0
align 16
flt_signbit: dq 0x8000000000000000, 0
align 8
flt_half:   dq 0.5
flt_ten:    dq 10.0
flt_zero:   dq 0.0
flt_neg1:   dq -1.0
flt_inf:    dq 0x7FF0000000000000
pow10_f64:
    dq 1.0e0,  1.0e1,  1.0e2,  1.0e3,  1.0e4,  1.0e5,  1.0e6,  1.0e7
    dq 1.0e8,  1.0e9,  1.0e10, 1.0e11, 1.0e12, 1.0e13, 1.0e14, 1.0e15
    dq 1.0e16, 1.0e17, 1.0e18, 1.0e19, 1.0e20, 1.0e21, 1.0e22

section .text

; Internal: format unsigned int in base (2, 8, 10, 16) into stack buf
; _fmt_uint_base(uint64_t val, int base, int upper, uint8_t *buf_end) -> rax = start_ptr, rdx = len
_fmt_uint_base:
    mov rax, rdi
    mov r8, rcx                 ; buf_end
    mov r9, rcx
    lea r10, [hex_lo]
    test edx, edx
    jz .tbl_ok
    lea r10, [hex_hi]
.tbl_ok:
    test rax, rax
    jnz .loop
    dec r8
    mov byte [r8], '0'
    jmp .done
.loop:
    xor edx, edx
    div rsi
    mov cl, [r10 + rdx]
    dec r8
    mov [r8], cl
    test rax, rax
    jnz .loop
.done:
    mov rax, r8
    mov rdx, r9
    sub rdx, r8
    ret

; Internal: get float double from ZVal* (rdi) -> xmm0
_zval_to_f64:
    test rdi, rdi
    jz .zero
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_FLOAT
    je .is_f
    cmp rax, Z_INT
    je .is_i
    cmp rax, Z_BOOL
    je .is_i
    cmp rax, Z_STR
    je .is_s
.zero:
    xorpd xmm0, xmm0
    ret
.is_f:
    movsd xmm0, [rdi + ZVAL_VAL]
    ret
.is_i:
    cvtsi2sd xmm0, qword [rdi + ZVAL_VAL]
    ret
.is_s:
    ; Parse simple signed decimal float from string
    mov r8, [rdi + ZVAL_VAL]
    test r8, r8
    jz .zero
    mov r9, [r8 + STR_PTR]
    mov r10, [r8 + STR_LEN]
    xor ecx, ecx
    xor r11d, r11d              ; neg
    cmp rcx, r10
    jae .zero
    mov al, [r9]
    cmp al, '-'
    jne .sp
    mov r11d, 1
    inc rcx
    jmp .si
.sp:
    cmp al, '+'
    jne .si
    inc rcx
.si:
    xorpd xmm0, xmm0
    movsd xmm2, [flt_ten]
.iloop:
    cmp rcx, r10
    jae .sdone
    movzx eax, byte [r9 + rcx]
    cmp al, '0'
    jb .sdot
    cmp al, '9'
    ja .sdot
    sub eax, '0'
    mulsd xmm0, xmm2
    cvtsi2sd xmm1, eax
    addsd xmm0, xmm1
    inc rcx
    jmp .iloop
.sdot:
    cmp al, '.'
    jne .sdone
    inc rcx
    movsd xmm3, [flt_ten]       ; divisor = 10.0
.floop:
    cmp rcx, r10
    jae .sdone
    movzx eax, byte [r9 + rcx]
    cmp al, '0'
    jb .sdone
    cmp al, '9'
    ja .sdone
    sub eax, '0'
    cvtsi2sd xmm1, eax
    divsd xmm1, xmm3
    addsd xmm0, xmm1
    mulsd xmm3, xmm2
    inc rcx
    jmp .floop
.sdone:
    test r11d, r11d
    jz .sret
    mulsd xmm0, [flt_neg1]
.sret:
    ret

; ============================================================================
; rt_sprintf(const Str *fmt, ZVal **args, int64_t argc) -> Str*
; ============================================================================
global rt_sprintf
rt_sprintf:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack frame:
    ;   [rsp + 0]   = StrBuf out (32B)
    ;   [rsp + 32]  = args ptr
    ;   [rsp + 40]  = argc
    ;   [rsp + 48]  = next_arg_idx (0-based)
    ;   [rsp + 56]  = flags (bit0=left, bit1=plus, bit2=space, bit3=has_prec)
    ;   [rsp + 64]  = pad_char (default ' ')
    ;   [rsp + 72]  = width
    ;   [rsp + 80]  = prec
    ;   [rsp + 88]  = arg_idx (resolved)
    ;   [rsp + 96]  = tmp[128] (for formatting numbers)
    sub rsp, 224                ; 5 pushes (40) + 224 = 264 (+8=272, 16-aligned!)
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov [rsp + 32], rsi
    mov [rsp + 40], rdx
    mov qword [rsp + 48], 0

    mov rdi, rsp
    lea rsi, [r13 + 64]
    call buf_init
    test rax, rax
    js .oom

    xor r14d, r14d              ; pos = 0
.loop:
    cmp r14, r13
    jae .done
    movzx eax, byte [r12 + r14]
    inc r14
    cmp al, '%'
    jne .emit_lit
    cmp r14, r13
    jae .done
    cmp byte [r12 + r14], '%'
    jne .parse_spec
    inc r14
.emit_lit:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop

.parse_spec:
    mov qword [rsp + 56], 0     ; flags = 0
    mov qword [rsp + 64], ' '   ; pad_char = ' '
    mov qword [rsp + 72], 0     ; width = 0
    mov qword [rsp + 80], 0     ; prec = 0
    mov qword [rsp + 88], -1    ; explicit_arg = -1

    ; Check for positional arg: digits followed by '$'
    mov rcx, r14
    xor eax, eax
.pos_chk:
    cmp rcx, r13
    jae .parse_flags
    movzx edx, byte [r12 + rcx]
    cmp dl, '0'
    jb .pos_end
    cmp dl, '9'
    ja .pos_end
    sub edx, '0'
    imul rax, 10
    add rax, rdx
    inc rcx
    jmp .pos_chk
.pos_end:
    cmp rcx, r14
    je .parse_flags
    cmp dl, '$'
    jne .parse_flags
    dec rax                     ; 1-based -> 0-based
    mov [rsp + 88], rax
    lea r14, [rcx + 1]

.parse_flags:
    cmp r14, r13
    jae .done
    mov al, [r12 + r14]
    cmp al, '-'
    je .fl_left
    cmp al, '+'
    je .fl_plus
    cmp al, ' '
    je .fl_space
    cmp al, '0'
    je .fl_zero
    cmp al, "'"
    je .fl_custom
    jmp .parse_width
.fl_left:
    or qword [rsp + 56], 1
    inc r14
    jmp .parse_flags
.fl_plus:
    or qword [rsp + 56], 2
    inc r14
    jmp .parse_flags
.fl_space:
    or qword [rsp + 56], 4
    inc r14
    jmp .parse_flags
.fl_zero:
    mov qword [rsp + 64], '0'
    inc r14
    jmp .parse_flags
.fl_custom:
    inc r14
    cmp r14, r13
    jae .done
    movzx eax, byte [r12 + r14]
    mov [rsp + 64], rax
    inc r14
    jmp .parse_flags

.parse_width:
    xor eax, eax
.wloop:
    cmp r14, r13
    jae .done
    movzx edx, byte [r12 + r14]
    cmp dl, '0'
    jb .parse_prec
    cmp dl, '9'
    ja .parse_prec
    sub edx, '0'
    cmp rax, 1048576
    jae .w_cap
    imul rax, 10
    add rax, rdx
    cmp rax, 1048576
    jbe .w_next
.w_cap:
    mov rax, 1048576
.w_next:
    inc r14
    jmp .wloop
.parse_prec:
    mov [rsp + 72], rax
    cmp r14, r13
    jae .done
    cmp byte [r12 + r14], '.'
    jne .spec_char
    inc r14
    or qword [rsp + 56], 8      ; has_prec
    xor eax, eax
.ploop:
    cmp r14, r13
    jae .done
    movzx edx, byte [r12 + r14]
    cmp dl, '0'
    jb .prec_done
    cmp dl, '9'
    ja .prec_done
    sub edx, '0'
    imul rax, 10
    add rax, rdx
    inc r14
    jmp .ploop
.prec_done:
    mov [rsp + 80], rax

.spec_char:
    cmp r14, r13
    jae .done
    movzx r15d, byte [r12 + r14]
    inc r14

    ; Fetch argument ZVal* into rbx
    mov rax, [rsp + 88]
    test rax, rax
    jns .have_idx
    mov rax, [rsp + 48]
    inc qword [rsp + 48]
.have_idx:
    xor ebx, ebx
    cmp rax, [rsp + 40]
    jae .dispatch
    mov rcx, [rsp + 32]
    test rcx, rcx
    jz .dispatch
    mov rbx, [rcx + rax*8]

.dispatch:
    cmp r15b, 's'
    je .sp_s
    cmp r15b, 'd'
    je .sp_d
    cmp r15b, 'u'
    je .sp_u
    cmp r15b, 'x'
    je .sp_x
    cmp r15b, 'X'
    je .sp_X
    cmp r15b, 'o'
    je .sp_o
    cmp r15b, 'b'
    je .sp_b
    cmp r15b, 'c'
    je .sp_c
    cmp r15b, 'f'
    je .sp_f
    cmp r15b, 'F'
    je .sp_f
    jmp .loop

.sp_s:
    mov rdi, rbx
    call zval_to_str
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    test qword [rsp + 56], 8    ; has_prec?
    jz .emit_padded
    cmp rdx, [rsp + 80]
    jbe .emit_padded
    mov rdx, [rsp + 80]
    jmp .emit_padded

.sp_c:
    mov rdi, rbx
    call zval_to_int
    mov [rsp + 96], al
    lea rsi, [rsp + 96]
    mov rdx, 1
    jmp .emit_padded

.sp_d:
    mov rdi, rbx
    call zval_to_int
    xor r15d, r15d              ; sign char = 0
    test rax, rax
    jns .d_pos
    mov r15d, '-'
    neg rax
    jmp .d_fmt
.d_pos:
    test qword [rsp + 56], 2
    jz .d_sp
    mov r15d, '+'
    jmp .d_fmt
.d_sp:
    test qword [rsp + 56], 4
    jz .d_fmt
    mov r15d, ' '
.d_fmt:
    mov rdi, rax
    mov rsi, 10
    xor edx, edx
    lea rcx, [rsp + 220]
    call _fmt_uint_base         ; rax=start, rdx=len
    test r15d, r15d
    jz .d_no_sign
    ; If zero-padded & right-aligned, emit sign BEFORE padding? Standard printf/PHP: yes!
    cmp qword [rsp + 64], '0'
    jne .d_prep_sign
    test qword [rsp + 56], 1
    jnz .d_prep_sign
    ; Emit sign directly, decrement width by 1
    push rax
    push rdx
    lea rdi, [rsp + 16]
    mov esi, r15d
    call buf_append_byte
    pop rdx
    pop rsi
    cmp qword [rsp + 72], 0
    je .emit_padded
    dec qword [rsp + 72]
    jmp .emit_padded
.d_prep_sign:
    dec rax
    mov [rax], r15b
    inc rdx
.d_no_sign:
    mov rsi, rax
    jmp .emit_padded

.sp_u:
    mov rdi, rbx
    call zval_to_int
    mov edi, eax                ; PHP 4.4 %u casts to 32-bit unsigned int!
    mov rsi, 10
    xor edx, edx
    lea rcx, [rsp + 220]
    call _fmt_uint_base
    mov rsi, rax
    jmp .emit_padded

.sp_x:
    mov rdi, rbx
    call zval_to_int
    mov rdi, rax
    mov rsi, 16
    xor edx, edx
    lea rcx, [rsp + 220]
    call _fmt_uint_base
    mov rsi, rax
    jmp .emit_padded

.sp_X:
    mov rdi, rbx
    call zval_to_int
    mov rdi, rax
    mov rsi, 16
    mov edx, 1
    lea rcx, [rsp + 220]
    call _fmt_uint_base
    mov rsi, rax
    jmp .emit_padded

.sp_o:
    mov rdi, rbx
    call zval_to_int
    mov rdi, rax
    mov rsi, 8
    xor edx, edx
    lea rcx, [rsp + 220]
    call _fmt_uint_base
    mov rsi, rax
    jmp .emit_padded

.sp_b:
    mov rdi, rbx
    call zval_to_int
    mov rdi, rax
    mov rsi, 2
    xor edx, edx
    lea rcx, [rsp + 220]
    call _fmt_uint_base
    mov rsi, rax
    jmp .emit_padded

.sp_f:
    mov rdi, rbx
    call _zval_to_f64           ; xmm0
    mov rdi, 6                  ; default precision 6
    test qword [rsp + 56], 8
    jz .f_call
    mov rdi, [rsp + 80]
    cmp rdi, 64
    jbe .f_call
    mov rdi, 64
.f_call:
    ; Format magnitude into temporary StrBuf on stack (48B aligned)
    sub rsp, 48                 ; [rsp+0]=StrBuf(32), [rsp+32]=xmm0, [rsp+40]=prec
    movsd [rsp + 32], xmm0
    mov [rsp + 40], rdi
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    test rax, rax
    js .f_oom
    movsd xmm0, [rsp + 32]
    mov rdi, [rsp + 40]
    mov rsi, rsp
    call _rt_f64_format_f_buf   ; eax = sign (0 or 1)
    mov r15d, 0                 ; sign_char = 0
    test eax, eax
    jz .f_pos_sign
    mov r15d, '-'
    jmp .f_sign_ready
.f_pos_sign:
    test qword [rsp + 48 + 56], 2
    jz .f_chk_sp
    mov r15d, '+'
    jmp .f_sign_ready
.f_chk_sp:
    test qword [rsp + 48 + 56], 4
    jz .f_sign_ready
    mov r15d, ' '
.f_sign_ready:
    mov rdi, rsp
    call buf_to_str
    add rsp, 48
    test rax, rax
    jz .loop
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    test r15d, r15d
    jz .emit_padded
    ; If zero-padded & right-aligned, emit sign BEFORE padding (same as .sp_d!)
    cmp qword [rsp + 64], '0'
    jne .f_prep_sign
    test qword [rsp + 56], 1
    jnz .f_prep_sign
    sub rsp, 16
    mov [rsp], rsi
    mov [rsp + 8], rdx
    lea rdi, [rsp + 16]
    mov esi, r15d
    call buf_append_byte
    mov rsi, [rsp]
    mov rdx, [rsp + 8]
    add rsp, 16
    cmp qword [rsp + 72], 0
    je .emit_padded
    dec qword [rsp + 72]
    jmp .emit_padded
.f_prep_sign:
    ; Prepend sign char into a fresh StrBuf or emit via stack copy if small
    ; Easiest: allocate 1+rdx bytes via StrBuf on stack (48B)
    sub rsp, 48
    mov [rsp + 32], rsi
    mov [rsp + 40], rdx
    mov rdi, rsp
    lea rsi, [rdx + 2]
    call buf_init
    test rax, rax
    js .f_oom
    mov rdi, rsp
    mov esi, r15d
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 32]
    mov rdx, [rsp + 40]
    call buf_append
    mov rdi, rsp
    call buf_to_str
    add rsp, 48
    test rax, rax
    jz .loop
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    jmp .emit_padded
.f_oom:
    add rsp, 48
    jmp .loop

; Common padding emitter: rsi = ptr, rdx = len
.emit_padded:
    mov rbx, rsi                ; save ptr
    mov r15, rdx                ; save len
    mov rax, [rsp + 72]         ; width
    sub rax, r15                ; pad_cnt
    jle .ep_just_str
    test qword [rsp + 56], 1    ; left-align?
    jnz .ep_left
    ; Right-align: emit pad_cnt pad chars, then str
    sub rsp, 8
    push rax
.ep_rpad:
    cmp qword [rsp], 0
    jle .ep_rstr
    lea rdi, [rsp + 16]
    mov rsi, [rsp + 16 + 64]
    call buf_append_byte
    test rax, rax
    js .ep_rstr
    dec qword [rsp]
    jmp .ep_rpad
.ep_rstr:
    pop rax
    add rsp, 8
    mov rdi, rsp
    mov rsi, rbx
    mov rdx, r15
    call buf_append
    jmp .loop

.ep_left:
    sub rsp, 8
    push rax
    lea rdi, [rsp + 16]
    mov rsi, rbx
    mov rdx, r15
    call buf_append
.ep_lpad:
    cmp qword [rsp], 0
    jle .ep_ldone
    lea rdi, [rsp + 16]
    mov esi, ' '                ; left-align always pads with spaces on right
    call buf_append_byte
    test rax, rax
    js .ep_ldone
    dec qword [rsp]
    jmp .ep_lpad
.ep_ldone:
    pop rax
    add rsp, 8
    jmp .loop

.ep_just_str:
    mov rdi, rsp
    mov rsi, rbx
    mov rdx, r15
    call buf_append
    jmp .loop

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, 224
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, 224
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; rt_number_format(double xmm0, int64_t decimals, const Str *dec_point, const Str *thousands_sep) -> Str*
; ============================================================================
global rt_number_format
rt_number_format:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 128                ; [rsp+0]=StrBuf(32), [rsp+32]=digits[64], [rsp+96]=saved
    mov r12, rdi                ; decimals
    test r12, r12
    jns .dec_ok
    xor r12d, r12d
.dec_ok:
    cmp r12, 12
    jbe .dec_cap
    mov r12, 12
.dec_cap:
    mov r13, rsi                ; dec_point (NULL -> ".")
    mov r14, rdx                ; thousands_sep (NULL -> ",")
    movsd [rsp + 96], xmm0

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    test rax, rax
    js .oom

    ; Guard NaN / Inf before cvttsd2si
    movsd xmm0, [rsp + 96]
    ucomisd xmm0, xmm0
    jp .ret_nan
    xor r15d, r15d              ; neg = 0
    xorpd xmm1, xmm1
    ucomisd xmm0, xmm1
    jae .pos
    mov r15d, 1
    mulsd xmm0, [flt_neg1]
.pos:
    ucomisd xmm0, [flt_inf]
    jae .ret_inf
    ; Scale by exact 10^decimals (table lookup avoids cumulative rounding!) and round half up
    lea r8, [pow10_f64]
    mulsd xmm0, [r8 + r12*8]
    mov rcx, r12
    mov rax, 1                  ; integer pow10 = 1
.p10:
    test rcx, rcx
    jz .scaled
    imul rax, 10
    dec rcx
    jmp .p10
.scaled:
    addsd xmm0, [flt_half]
    cvttsd2si rbx, xmm0         ; total scaled integer
    mov rdx, 0x8000000000000000
    cmp rbx, rdx
    je .ret_inf

    ; Split into int_part = rbx / pow10, frac_part = rbx % pow10
    mov [rsp + 104], rax        ; save pow10
    mov rax, rbx
    xor edx, edx
    div qword [rsp + 104]       ; rax = int_part, rdx = frac_part
    mov [rsp + 112], rdx        ; frac_part

    ; Emit '-' if neg and (int_part != 0 || frac_part != 0)
    test r15d, r15d
    jz .fmt_int
    test rax, rax
    jnz .emit_neg
    cmp qword [rsp + 112], 0
    je .fmt_int
.emit_neg:
    mov [rsp + 120], rax
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    mov rax, [rsp + 120]

.fmt_int:
    ; Format int_part digits into [rsp+32 .. rsp+96) backwards
    mov rdi, rax
    mov rsi, 10
    xor edx, edx
    lea rcx, [rsp + 96]
    call _fmt_uint_base         ; rax=start, rdx=len
    mov rbx, rax                ; ptr
    mov r15, rdx                ; total int digits

    ; Emit int digits inserting thousands_sep every 3 digits from right
    xor ecx, ecx                ; i = 0
.iloop:
    cmp rcx, r15
    jae .do_frac
    ; If i > 0 and (len - i) % 3 == 0 -> emit thousands_sep
    test rcx, rcx
    jz .iput
    mov rax, r15
    sub rax, rcx
    xor edx, edx
    mov r8, 3
    div r8
    test rdx, rdx
    jnz .iput
    mov [rsp + 120], rcx
    test r14, r14
    jz .def_comma
    ; PHP 4.4 number_format uses ONLY the first byte of thousands_sep (and omits if empty or NUL!)
    cmp qword [r14 + STR_LEN], 0
    je .after_sep
    mov rax, [r14 + STR_PTR]
    movzx esi, byte [rax]
    test esi, esi
    jz .after_sep
    mov rdi, rsp
    call buf_append_byte
    jmp .after_sep
.def_comma:
    mov rdi, rsp
    mov esi, ','
    call buf_append_byte
.after_sep:
    mov rcx, [rsp + 120]
.iput:
    mov [rsp + 120], rcx
    movzx esi, byte [rbx + rcx]
    mov rdi, rsp
    call buf_append_byte
    mov rcx, [rsp + 120]
    inc rcx
    jmp .iloop

.do_frac:
    test r12, r12
    jz .done
    ; Emit dec_point: PHP 4.4 uses ONLY the first byte (omitted if empty or NUL!)
    test r13, r13
    jz .def_dot
    cmp qword [r13 + STR_LEN], 0
    je .emit_frac
    mov rax, [r13 + STR_PTR]
    movzx esi, byte [rax]
    test esi, esi
    jz .emit_frac
    mov rdi, rsp
    call buf_append_byte
    jmp .emit_frac
.def_dot:
    mov rdi, rsp
    mov esi, '.'
    call buf_append_byte
.emit_frac:
    ; Format frac_part zero-padded to r12 digits
    mov rdi, [rsp + 112]
    mov rsi, 10
    xor edx, edx
    lea rcx, [rsp + 96]
    call _fmt_uint_base         ; rax=start, rdx=len
    mov rbx, rax
    mov r15, rdx
    ; Leading zeros = r12 - r15
    mov rcx, r12
    sub rcx, r15
.zloop:
    test rcx, rcx
    jle .fdigits
    mov [rsp + 120], rcx
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    mov rcx, [rsp + 120]
    dec rcx
    jmp .zloop
.fdigits:
    mov rdi, rsp
    mov rsi, rbx
    mov rdx, r15
    call buf_append

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_nan:
    lea rdi, [s_nan]
    mov rsi, 3
    call str_new
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_inf:
    test r15d, r15d
    jnz .ret_ninf
    lea rdi, [s_inf]
    mov rsi, 3
    call str_new
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ret_ninf:
    lea rdi, [s_ninf]
    mov rsi, 4
    call str_new
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Exact IEEE-754 Binary64 <-> Decimal Engine
;   - _f64_to_dec:          exact decimal expansion of any finite binary64
;   - _dec_round:           round half away from zero
;   - _rt_f64_format_f_buf: exact PHP 4.4 sprintf %f magnitude formatter
;   - _rt_f64_append_ser:   exact PHP 4.4 serialize(float) formatter
;   - _rt_f64_to_str_g14:   exact PHP 4.4 (string)$float (%.14G) formatter
;   - _rt_strtod:           exact Clinger fast-path decimal -> binary64
; ============================================================================

; _f64_to_dec(xmm0=val, rdi=digits_out, rsi=&decpt_out, rdx=&sign_out, rcx=max_digits) -> rax=ndigits
_f64_to_dec:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (240B): 5 pushes (40) + 240 + 8 = 288 (16-aligned!)
    ;   [rsp + 0..159] = limbs (40 uint32s or 20 uint64s)
    ;   [rsp + 160]    = digits_out
    ;   [rsp + 168]    = decpt_out
    ;   [rsp + 176]    = sign_out
    ;   [rsp + 184]    = max_digits
    ;   [rsp + 192]    = e2 / k
    ;   [rsp + 200]    = frac / tmp
    ;   [rsp + 208]    = tmp2
    ;   [rsp + 216]    = tmp_dec[24]
    sub rsp, 240
    mov [rsp + 160], rdi
    mov [rsp + 168], rsi
    mov [rsp + 176], rdx
    mov [rsp + 184], rcx

    movq rax, xmm0
    mov r8, rax
    btr r8, 63                  ; abs bits
    test r8, r8
    jnz .nonzero
    ; Exact zero (including -0.0 -> sign=0 in PHP 4.4)
    mov qword [rdx], 0
    mov qword [rsi], 1
    mov byte [rdi], '0'
    mov eax, 1
    jmp .ret

.nonzero:
    shr rax, 63
    mov [rdx], rax              ; *sign_out = 0 or 1

    mov r9, r8
    shr r9, 52                  ; raw_exp (0..2046)
    mov r10, 0x000FFFFFFFFFFFFF
    and r8, r10                 ; raw_frac
    test r9, r9
    jz .subnormal
    bts r8, 52                  ; sig = (1<<52) | raw_frac
    sub r9, 1075                ; e2 = raw_exp - 1075
    jmp .split
.subnormal:
    mov r9, -1074               ; e2 = -1074

.split:
    test r9, r9
    js .neg_exp

; --- Case A: e2 >= 0 -> exact integer sig * 2^e2 in base 10^9 ---
    mov [rsp + 192], r9         ; e2
    mov rax, r8                 ; sig
    xor edx, edx
    mov r14, 1000000000
    div r14                     ; rax = hi, rdx = lo
    mov dword [rsp + 0], edx
    mov r15d, 1                 ; nlimbs = 1
    test rax, rax
    jz .pos_shift_loop
    mov dword [rsp + 4], eax
    mov r15d, 2

.pos_shift_loop:
    mov r10, [rsp + 192]
    test r10, r10
    jle .pos_emit
    cmp r10, 29
    jbe .ps_ok
    mov r10d, 29
.ps_ok:
    sub [rsp + 192], r10
    mov ecx, r10d               ; shift (1..29)
    xor r9d, r9d                ; carry = 0
    xor r11d, r11d              ; i = 0
.ps_inner:
    mov eax, [rsp + r11*4]
    shl rax, cl
    add rax, r9
    xor edx, edx
    div r14                     ; r14 = 1000000000
    mov [rsp + r11*4], edx
    mov r9, rax
    inc r11
    cmp r11, r15
    jb .ps_inner
    test r9, r9
    jz .pos_shift_loop
    mov [rsp + r15*4], r9d
    inc r15
    jmp .pos_shift_loop

.pos_emit:
    ; Emit limbs[nlimbs-1 .. 0] into digits_out
    mov r12, [rsp + 160]        ; digits_out
    xor r13d, r13d              ; out_len = 0
    mov rbx, r15
    dec rbx                     ; idx = nlimbs - 1
    ; Top limb without leading zeros
    mov edi, [rsp + rbx*4]
    mov rsi, 10
    xor edx, edx
    lea rcx, [rsp + 240]
    call _fmt_uint_base         ; rax=start, rdx=len
    xor ecx, ecx
.pe_top:
    cmp rcx, rdx
    jae .pe_next_limb
    cmp r13, [rsp + 184]
    jae .pe_done_limbs
    mov r8b, [rax + rcx]
    mov [r12 + r13], r8b
    inc r13
    inc rcx
    jmp .pe_top
.pe_next_limb:
    dec rbx
    js .pe_done_limbs
    ; Emit limb as 9 zero-padded digits
    mov eax, [rsp + rbx*4]
    mov r9, 100000000
.pe_9:
    xor edx, edx
    div r9                      ; rax = digit, rdx = rem
    mov r10, rdx
    cmp r13, [rsp + 184]
    jae .pe_done_limbs
    add al, '0'
    mov [r12 + r13], al
    inc r13
    mov rax, r9
    xor edx, edx
    mov rcx, 10
    div rcx
    mov r9, rax
    mov rax, r10
    test r9, r9
    jnz .pe_9
    jmp .pe_next_limb

.pe_done_limbs:
    ; decpt = total digits before stripping trailing zeros (if truncated, add remaining limbs*9)
    mov rax, r13
    test rbx, rbx
    js .pe_set_decpt
    inc rbx
    imul rbx, 9
    add rax, rbx
.pe_set_decpt:
    mov rdx, [rsp + 168]
    mov [rdx], rax              ; *decpt_out
    jmp .strip_zeros

; --- Case B: e2 < 0 (k = -e2, 1 <= k <= 1074) ---
.neg_exp:
    neg r9                      ; k = -e2 (1..1074)
    mov [rsp + 192], r9
    mov r12, [rsp + 160]        ; digits_out
    xor r13d, r13d              ; out_len = 0
    xor ebx, ebx                ; decpt = 0

    cmp r9, 53
    jae .ne_no_int
    ; int_part = sig >> k, frac = sig & ((1<<k) - 1)
    mov rax, r8
    mov ecx, r9d
    shr rax, cl                 ; int_part
    mov rdx, 1
    shl rdx, cl
    dec rdx
    and r8, rdx                 ; frac
    mov [rsp + 200], r8
    test rax, rax
    jz .ne_frac
    ; Format int_part into digits_out
    mov rdi, rax
    mov rsi, 10
    xor edx, edx
    lea rcx, [rsp + 240]
    call _fmt_uint_base         ; rax=start, rdx=len
    xor ecx, ecx
.ne_cp_int:
    cmp rcx, rdx
    jae .ne_int_done
    mov r8b, [rax + rcx]
    mov [r12 + r13], r8b
    inc r13
    inc rcx
    jmp .ne_cp_int
.ne_int_done:
    mov rbx, r13                ; decpt = int_digits
    mov r8, [rsp + 200]
    jmp .ne_frac

.ne_no_int:
    mov [rsp + 200], r8         ; frac = sig

.ne_frac:
    test r8, r8
    jz .ne_done
    ; nlimbs = (k + 63) >> 6 (1..17)
    mov r9, [rsp + 192]         ; k
    lea r15, [r9 + 63]
    shr r15, 6                  ; nlimbs (1..17)
    ; Zero limbs[0..nlimbs-1]
    xor ecx, ecx
    xor eax, eax
.ne_z:
    mov [rsp + rcx*8], rax
    inc rcx
    cmp rcx, r15
    jb .ne_z
    ; pad = (64 - (k & 63)) & 63
    mov eax, r9d
    and eax, 63
    mov ecx, 64
    sub ecx, eax
    and ecx, 63                 ; pad (0..63)
    mov rax, r8                 ; frac
    shl rax, cl
    mov [rsp + 0], rax
    test ecx, ecx
    jz .ne_mul_prep
    cmp r15, 1
    jbe .ne_mul_prep
    mov eax, 64
    sub eax, ecx
    mov ecx, eax
    mov rax, r8
    shr rax, cl
    mov [rsp + 8], rax

.ne_mul_prep:
    xor r14d, r14d              ; lo_limb = 0
    mov r11, [rsp + 184]        ; max_digits
.ne_loop:
    cmp r13, r11
    jae .ne_done
.ne_adv_lo:
    cmp r14, r15
    jae .ne_done
    cmp qword [rsp + r14*8], 0
    jne .ne_do_mul
    inc r14
    jmp .ne_adv_lo
.ne_do_mul:
    xor r8d, r8d                ; carry = 0
    mov r9, r14                 ; i = lo_limb
    mov r10, 10
.ne_mul10:
    mov rax, [rsp + r9*8]
    mul r10                     ; rdx:rax = limbs[i] * 10
    add rax, r8
    adc rdx, 0
    mov [rsp + r9*8], rax
    mov r8, rdx
    inc r9
    cmp r9, r15
    jb .ne_mul10
    ; r8 = next decimal digit (0..9)
    test r13, r13
    jnz .ne_store_dig
    test r8d, r8d
    jnz .ne_store_dig
    dec rbx                     ; leading zero after decimal point -> decpt--
    jmp .ne_loop
.ne_store_dig:
    add r8b, '0'
    mov [r12 + r13], r8b
    inc r13
    jmp .ne_loop

.ne_done:
    mov rdx, [rsp + 168]
    mov [rdx], rbx              ; *decpt_out

.strip_zeros:
    cmp r13, 1
    jbe .ret_len
    cmp byte [r12 + r13 - 1], '0'
    jne .ret_len
    dec r13
    jmp .strip_zeros
.ret_len:
    mov rax, r13
.ret:
    add rsp, 240
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _dec_round(rdi=digits, rsi=ndigits, rdx=keep) -> rax=carry (0 or 1), rdx=new_ndigits
; Rounds half away from zero (matching PHP 4.4)
_dec_round:
    cmp rdx, 0
    jg .keep_pos
    je .keep_zero
    ; keep < 0 -> rounds to 0
    xor eax, eax
    xor edx, edx
    ret
.keep_zero:
    test rsi, rsi
    jz .kz_zero
    cmp byte [rdi], '5'
    jb .kz_zero
    mov byte [rdi], '1'
    mov eax, 1
    mov edx, 1
    ret
.kz_zero:
    xor eax, eax
    xor edx, edx
    ret
.keep_pos:
    cmp rdx, rsi
    jae .no_round
    cmp byte [rdi + rdx], '5'
    jb .trunc
    ; Propagate +1 from keep-1 down to 0
    mov rcx, rdx
.prop:
    dec rcx
    js .overflow
    mov al, [rdi + rcx]
    cmp al, '9'
    jb .inc_done
    mov byte [rdi + rcx], '0'
    jmp .prop
.inc_done:
    inc byte [rdi + rcx]
    xor eax, eax
    ret
.overflow:
    mov byte [rdi], '1'
    mov eax, 1
    mov edx, 1
    ret
.trunc:
    xor eax, eax
    ret
.no_round:
    xor eax, eax
    mov rdx, rsi
    ret

; _rt_f64_format_f_buf(xmm0=val, rdi=prec, rsi=StrBuf *buf) -> eax = sign (0 or 1)
; Appends formatted unsigned fixed-point magnitude to buf; returns sign in eax.
_rt_f64_format_f_buf:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (832B): 5 pushes (40) + 832 + 8 = 880 (16-aligned!)
    ;   [rsp + 0..799] = digits[800]
    ;   [rsp + 800]    = decpt
    ;   [rsp + 808]    = sign
    ;   [rsp + 816]    = prec
    ;   [rsp + 824]    = buf
    sub rsp, 832
    mov [rsp + 816], rdi
    mov [rsp + 824], rsi
    mov qword [rsp + 808], 0

    ; Check NaN / Inf
    ucomisd xmm0, xmm0
    jp .is_nan
    movq rax, xmm0
    mov r8, rax
    btr r8, 63
    mov r9, 0x7FF0000000000000
    cmp r8, r9
    je .is_inf

    ; Convert exact decimal digits
    mov rdi, rsp
    lea rsi, [rsp + 800]
    lea rdx, [rsp + 808]
    mov rcx, 780
    call _f64_to_dec
    mov r12, rax                ; ndigits
    mov r13, [rsp + 800]        ; decpt

    ; PHP 4.4 php_cvt caps significant digits at 16 for huge numbers (> 1e16)
    cmp r13, 16
    jle .no_cap16
    mov rdi, rsp
    mov rsi, r12
    mov rdx, 16
    call _dec_round
    add r13, rax
    mov r12, rdx
.no_cap16:
    ; Round to keep = decpt + prec
    mov r14, [rsp + 816]        ; prec
    mov rdx, r13
    add rdx, r14                ; keep = decpt + prec
    mov rdi, rsp
    mov rsi, r12
    call _dec_round             ; rax = carry, rdx = new_ndigits
    mov r12, rdx
    test rax, rax
    jz .no_carry
    ; If original keep == 0 and carried -> value rounded from 0.5.. to 10^(-prec), i.e., decpt = 1 - prec
    mov rcx, r13
    add rcx, r14
    test rcx, rcx
    jz .carry_from_zero
    inc r13
    jmp .no_carry
.carry_from_zero:
    mov r13, 1
    sub r13, r14
.no_carry:
    mov rbx, [rsp + 824]        ; buf

    ; Emit integer part
    test r12, r12
    jz .emit_int_zero
    cmp r13, 0
    jle .emit_int_zero
    xor r15d, r15d              ; i = 0 .. decpt-1
.int_loop:
    cmp r15, r13
    jae .after_int
    mov esi, '0'
    cmp r15, r12
    jae .int_put
    movzx esi, byte [rsp + r15]
.int_put:
    mov rdi, rbx
    call buf_append_byte
    inc r15
    jmp .int_loop
.emit_int_zero:
    mov rdi, rbx
    mov esi, '0'
    call buf_append_byte

.after_int:
    test r14, r14
    jz .done
    mov rdi, rbx
    mov esi, '.'
    call buf_append_byte
    ; Emit prec fractional digits: position p = 0..prec-1 corresponds to digit index (decpt + p)
    xor r15d, r15d
.frac_loop:
    cmp r15, r14
    jae .done
    mov rax, r13
    add rax, r15                ; idx = decpt + p
    mov esi, '0'
    test rax, rax
    js .frac_put
    cmp rax, r12
    jae .frac_put
    movzx esi, byte [rsp + rax]
.frac_put:
    mov rdi, rbx
    call buf_append_byte
    inc r15
    jmp .frac_loop

.is_nan:
    mov rdi, [rsp + 824]
    lea rsi, [s_nan]
    mov rdx, 3
    call buf_append
    xor eax, eax
    jmp .ret
.is_inf:
    shr rax, 63
    mov [rsp + 808], rax
    mov rdi, [rsp + 824]
    lea rsi, [s_inf]
    mov rdx, 3
    call buf_append
.done:
    mov eax, [rsp + 808]
.ret:
    add rsp, 832
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; global _rt_f64_append_ser(xmm0=val, rdi=StrBuf *buf)
; Exact PHP 4.4 serialize(float) formatter (serialize_precision=100)
global _rt_f64_append_ser
_rt_f64_append_ser:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (832B): 5 pushes (40) + 832 + 8 = 880 (16-aligned!)
    sub rsp, 832
    mov rbx, rdi                ; buf
    mov qword [rsp + 808], 0

    ; Check NaN / Inf
    ucomisd xmm0, xmm0
    jp .nan
    movq rax, xmm0
    mov r8, rax
    btr r8, 63
    mov r9, 0x7FF0000000000000
    cmp r8, r9
    je .inf

    mov rdi, rsp
    lea rsi, [rsp + 800]
    lea rdx, [rsp + 808]
    mov rcx, 780
    call _f64_to_dec
    mov r12, rax                ; ndigits
    mov r13, [rsp + 800]        ; decpt

    cmp qword [rsp + 808], 0
    je .no_sign
    mov rdi, rbx
    mov esi, '-'
    call buf_append_byte
.no_sign:
    ; Scientific notation if decpt > 100 or decpt < -4
    cmp r13, 100
    jg .sci
    cmp r13, -4
    jl .sci

    ; Fixed-point exact output
    cmp r13, 0
    jle .frac_only
    cmp r13, r12
    jb .int_and_frac
    ; decpt >= ndigits: emit all digits then (decpt - ndigits) zeros
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, r12
    call buf_append
    mov r14, r13
    sub r14, r12
.z_int:
    test r14, r14
    jle .done
    mov rdi, rbx
    mov esi, '0'
    call buf_append_byte
    dec r14
    jmp .z_int

.int_and_frac:
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, r13
    call buf_append
    mov rdi, rbx
    mov esi, '.'
    call buf_append_byte
    mov rdi, rbx
    lea rsi, [rsp + r13]
    mov rdx, r12
    sub rdx, r13
    call buf_append
    jmp .done

.frac_only:
    mov rdi, rbx
    mov esi, '0'
    call buf_append_byte
    mov rdi, rbx
    mov esi, '.'
    call buf_append_byte
    mov r14, r13
    neg r14                     ; -decpt leading zeros
.z_frac:
    test r14, r14
    jle .z_frac_d
    mov rdi, rbx
    mov esi, '0'
    call buf_append_byte
    dec r14
    jmp .z_frac
.z_frac_d:
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, r12
    call buf_append
    jmp .done

.sci:
    ; d[.ddd]E+e / E-e (or d.0E±e if ndigits==1)
    mov rdi, rbx
    movzx esi, byte [rsp]
    call buf_append_byte
    mov rdi, rbx
    mov esi, '.'
    call buf_append_byte
    cmp r12, 1
    ja .sci_more
    mov rdi, rbx
    mov esi, '0'
    call buf_append_byte
    jmp .sci_exp
.sci_more:
    mov rdi, rbx
    lea rsi, [rsp + 1]
    mov rdx, r12
    dec rdx
    call buf_append
.sci_exp:
    mov rdi, rbx
    mov esi, 'E'
    call buf_append_byte
    mov r14, r13
    dec r14                     ; exp = decpt - 1
    mov esi, '+'
    test r14, r14
    jns .sci_sgn
    mov esi, '-'
    neg r14
.sci_sgn:
    mov rdi, rbx
    call buf_append_byte
    mov rdi, rbx
    mov rsi, r14
    call buf_append_u64
    jmp .done

.nan:
    mov rdi, rbx
    lea rsi, [s_NAN_up]
    mov rdx, 3
    call buf_append
    jmp .done
.inf:
    bt rax, 63
    jnc .pinf
    mov rdi, rbx
    mov esi, '-'
    call buf_append_byte
.pinf:
    mov rdi, rbx
    lea rsi, [s_INF_up]
    mov rdx, 3
    call buf_append
.done:
    add rsp, 832
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; global _rt_f64_to_str_g14(xmm0=val) -> Str*
; Exact PHP 4.4 (string)$float formatter (precision = 14, %.14G)
global _rt_f64_to_str_g14
_rt_f64_to_str_g14:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (864B): 5 pushes (40) + 864 + 8 = 912 (16-aligned!)
    ;   [rsp + 0..31]   = StrBuf (32B)
    ;   [rsp + 32..831] = digits[800]
    ;   [rsp + 832]     = decpt
    ;   [rsp + 840]     = sign
    ;   [rsp + 848]     = saved xmm0
    sub rsp, 864
    movsd [rsp + 848], xmm0
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    test rax, rax
    js .oom

    movsd xmm0, [rsp + 848]
    ucomisd xmm0, xmm0
    jp .nan
    movq rax, xmm0
    mov r8, rax
    btr r8, 63
    mov r9, 0x7FF0000000000000
    cmp r8, r9
    je .inf

    lea rdi, [rsp + 32]
    lea rsi, [rsp + 832]
    lea rdx, [rsp + 840]
    mov rcx, 64
    call _f64_to_dec
    mov r12, rax                ; ndigits
    mov r13, [rsp + 832]        ; decpt

    ; Round to 14 significant digits
    lea rdi, [rsp + 32]
    mov rsi, r12
    mov rdx, 14
    call _dec_round
    add r13, rax
    mov r12, rdx

    ; Strip trailing zeros (keep at least 1 digit)
.stz:
    cmp r12, 1
    jbe .stz_done
    cmp byte [rsp + 32 + r12 - 1], '0'
    jne .stz_done
    dec r12
    jmp .stz
.stz_done:
    cmp qword [rsp + 840], 0
    je .no_sgn
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
.no_sgn:
    ; Scientific notation if decpt > 14 or decpt <= -4
    cmp r13, 14
    jg .sci
    cmp r13, -4
    jle .sci

    ; Fixed-point
    cmp r13, 0
    jle .frac_only
    cmp r13, r12
    jb .int_and_frac
    mov rdi, rsp
    lea rsi, [rsp + 32]
    mov rdx, r12
    call buf_append
    mov r14, r13
    sub r14, r12
.zi:
    test r14, r14
    jle .done
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    dec r14
    jmp .zi
.int_and_frac:
    mov rdi, rsp
    lea rsi, [rsp + 32]
    mov rdx, r13
    call buf_append
    mov rdi, rsp
    mov esi, '.'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [rsp + 32 + r13]
    mov rdx, r12
    sub rdx, r13
    call buf_append
    jmp .done
.frac_only:
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '.'
    call buf_append_byte
    mov r14, r13
    neg r14
.zf:
    test r14, r14
    jle .zfd
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    dec r14
    jmp .zf
.zfd:
    mov rdi, rsp
    lea rsi, [rsp + 32]
    mov rdx, r12
    call buf_append
    jmp .done

.sci:
    mov rdi, rsp
    movzx esi, byte [rsp + 32]
    call buf_append_byte
    cmp r12, 1
    jbe .sci_e
    mov rdi, rsp
    mov esi, '.'
    call buf_append_byte
    mov rdi, rsp
    lea rsi, [rsp + 33]
    mov rdx, r12
    dec rdx
    call buf_append
.sci_e:
    mov rdi, rsp
    mov esi, 'E'
    call buf_append_byte
    mov r14, r13
    dec r14
    mov esi, '+'
    test r14, r14
    jns .sci_s
    mov esi, '-'
    neg r14
.sci_s:
    mov rdi, rsp
    call buf_append_byte
    cmp r14, 10
    jae .sci_e2
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
.sci_e2:
    mov rdi, rsp
    mov rsi, r14
    call buf_append_u64
    jmp .done

.nan:
    mov rdi, rsp
    lea rsi, [s_NAN_up]
    mov rdx, 3
    call buf_append
    jmp .done
.inf:
    bt rax, 63
    jnc .pinf
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
.pinf:
    mov rdi, rsp
    lea rsi, [s_INF_up]
    mov rdx, 3
    call buf_append
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, 864
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, 864
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; global _rt_strtod(rdi=ptr, rsi=len) -> xmm0=double, edx=ok (1 if valid & consumed all len bytes, 0 else)
; Exact Clinger fast-path decimal-to-binary64 parser (0 ULP error for <=15 sig digits & |exp|<=22)
global _rt_strtod
_rt_strtod:
    push rbx
    push r12
    xorpd xmm0, xmm0
    xor edx, edx
    test rsi, rsi
    jz .done
    mov r8, rdi                 ; p
    lea r9, [rdi + rsi]         ; end
    xor r10d, r10d              ; neg = 0
    mov al, [r8]
    cmp al, '-'
    jne .chk_plus
    mov r10d, 1
    inc r8
    jmp .parse_digits
.chk_plus:
    cmp al, '+'
    jne .parse_digits
    inc r8

.parse_digits:
    xor rax, rax                ; M (uint64 mantissa, kept < 2^53)
    xor r11d, r11d              ; saw_digit = 0
    xor ecx, ecx                ; exp10 = 0
    xor ebx, ebx                ; in_frac = 0
    mov r12, 900719925474099    ; (2^53 - 9) / 10
.dloop:
    cmp r8, r9
    jae .after_mant
    movzx edx, byte [r8]
    cmp dl, '.'
    jne .chk_d
    test ebx, ebx
    jnz .fail                   ; second '.' -> invalid
    mov ebx, 1
    inc r8
    jmp .dloop
.chk_d:
    cmp dl, '0'
    jb .chk_exp
    cmp dl, '9'
    ja .chk_exp
    mov r11d, 1
    sub edx, '0'
    cmp rax, r12
    ja .skip_extra
    imul rax, 10
    add rax, rdx
    test ebx, ebx
    jz .dnext
    dec rcx
    jmp .dnext
.skip_extra:
    ; Mantissa already saturated (~15-16 digits): adjust exp10 if in int part
    test ebx, ebx
    jnz .dnext
    inc rcx
.dnext:
    inc r8
    jmp .dloop

.chk_exp:
    cmp dl, 'e'
    je .do_exp
    cmp dl, 'E'
    jne .fail
.do_exp:
    test r11d, r11d
    jz .fail
    inc r8
    cmp r8, r9
    jae .fail
    mov rbx, 1                  ; exp_sign
    mov al, [r8]
    cmp al, '-'
    jne .ep_chk
    mov rbx, -1
    inc r8
    jmp .ep_num
.ep_chk:
    cmp al, '+'
    jne .ep_num
    inc r8
.ep_num:
    ; Preserve M (rax) in r12 temporarily
    mov r12, rax
    xor eax, eax                ; exp_val
    xor edx, edx                ; exp_dig_cnt
.eloop:
    cmp r8, r9
    jae .edone
    movzx edi, byte [r8]
    cmp dil, '0'
    jb .fail
    cmp dil, '9'
    ja .fail
    inc edx
    sub edi, '0'
    cmp rax, 10000
    jae .enext
    imul rax, 10
    add rax, rdi
.enext:
    inc r8
    jmp .eloop
.edone:
    test edx, edx
    jz .fail
    imul rax, rbx
    add rcx, rax                ; exp10 += signed exp_val
    mov rax, r12                ; restore M

.after_mant:
    test r11d, r11d
    jz .fail
    cmp r8, r9
    jne .fail
    cvtsi2sd xmm0, rax          ; exact because M < 2^53!
    test rax, rax
    jz .apply_sign
    lea r8, [pow10_f64]
    test rcx, rcx
    jz .apply_sign
    js .scale_neg
.scale_pos:
    cmp rcx, 22
    jbe .sp_last
    mulsd xmm0, [r8 + 22*8]
    sub rcx, 22
    cmp rcx, 400
    ja .apply_sign              ; already +Inf
    jmp .scale_pos
.sp_last:
    mulsd xmm0, [r8 + rcx*8]
    jmp .apply_sign
.scale_neg:
    neg rcx
.sn_loop:
    cmp rcx, 22
    jbe .sn_last
    divsd xmm0, [r8 + 22*8]
    sub rcx, 22
    cmp rcx, 400
    ja .apply_sign              ; already 0.0
    jmp .sn_loop
.sn_last:
    divsd xmm0, [r8 + rcx*8]

.apply_sign:
    test r10d, r10d
    jz .ok
    xorpd xmm0, [flt_signbit]
.ok:
    mov edx, 1
.done:
    pop r12
    pop rbx
    ret
.fail:
    xorpd xmm0, xmm0
    xor edx, edx
    pop r12
    pop rbx
    ret
