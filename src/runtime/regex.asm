; ============================================================================
; regex.asm — PCRE-Compatible Bytecode Compiler & Backtracking NFA VM
; Supports all 379 regex patterns in WPASM 1.5.2:
;   Delimiters: any non-alnum non-backslash, incl. paired {} () [] <>
;   Flags:      i, s, m, U, x (e handled via regex_replace_cb)
;   Features:   ^ $ \A \Z \z \b \B . \d\D\s\S\w\W [...] [^...]
;               * + ? {m} {m,} {m,n} + lazy *? +? ?? {m,n}?
;               (...) (?:...) | (?=...) (?!...) (?<=...) (?<!...)
;               (?(n)yes|no) and \1..\9 backreferences
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern wp_errno
extern g_arena_req, g_arena_global
extern arena_alloc, req_alloc, req_calloc
extern rt_memcpy, rt_memset, rt_memcmp
extern buf_init, buf_append, buf_append_byte, buf_append_str, buf_to_str
extern str_new, str_empty, str_clone
extern arr_new, arr_push, arr_set_int, arr_get_int, zval_str, zval_array, zval_bool

; Internal POSIX ERE flag (not exposed in runtime.inc)
%define REGEX_FLAG_ERE      0x20

; Prefilter start modes (stored in REGEX_START_MODE)
%define START_NONE          0
%define START_BOS           1
%define START_BOL           2
%define START_LIT           3
%define START_LIT_CI        4
%define START_BITMAP        5

; Global compiled-regex cache (open-addressed, backed by dedicated 512 KiB static BSS pool)
%define RE_CACHE_SLOTS      1024
%define RE_CACHE_MASK       (RE_CACHE_SLOTS - 1)
%define RE_CACHE_MAX        768
%define RE_CACHE_MAX_PAT    4096
%define RE_CACHE_POOL_CAP   (512 * 1024)
; Cache slot layout (32 bytes):
;   +0  hash     uint64_t (0 = empty, non-zero = occupied)
;   +8  pat_ptr  const uint8_t* (in g_arena_global)
;   +16 pat_len  uint32_t
;   +20 fk       uint32_t (flags, or 0x10000 for delimited regex_compile)
;   +24 re       Regex* (in g_arena_global)
%define RCS_HASH            0
%define RCS_PAT             8
%define RCS_LEN             16
%define RCS_FK              20
%define RCS_RE              24
%define RCS_SIZE            32

; SPLIT branch-prune table entry (built by _re_build_prune, read by _vm_exec)
;   +0  first-byte bitmap (256 bits) of the SPLIT's preferred (arg1) branch
;   +32 K: exact VM steps the slow path spends exploring that branch to failure
;   +36 nsplit: choice pushes during that exploration
;   +38 nsave: undo pushes during that exploration
;   +40 pc of the SPLIT (build-time only)
%define PRUNE_SIZE          48
%define PRUNE_MAX           255
%define PRUNE_MAX_VISITS    256
%define PRUNE_MAX_STACK     64

; Bytecode instruction layout (8 bytes each):
;   +0: uint8_t  op
;   +1: uint8_t  aux
;   +2: uint16_t arg1
;   +4: uint32_t arg2
%define OP_MATCH            0
%define OP_SUB_END          1
%define OP_LIT              2
%define OP_LIT_CI           3
%define OP_ANY              4
%define OP_CLASS            5
%define OP_ANCHOR_BOL       6
%define OP_ANCHOR_EOL       7
%define OP_ANCHOR_BOS       8
%define OP_ANCHOR_EOS       9
%define OP_ANCHOR_EOS_NL    10
%define OP_WORD_BOUND       11
%define OP_NON_WORD_BOUND   12
%define OP_SAVE_START       13
%define OP_SAVE_END         14
%define OP_JMP              15
%define OP_SPLIT            16
%define OP_BACKREF          17
%define OP_LOOKAHEAD_POS    18
%define OP_LOOKAHEAD_NEG    19
%define OP_LOOKBEHIND_POS   20
%define OP_LOOKBEHIND_NEG   21
%define OP_COND_GROUP       22
%define OP_PROGRESS         23

%define MAX_CODE_INSTS      4096
%define MAX_CLASSES         256
%define MAX_PROG_SLOTS      32
%define MAX_CHOICES         8192
%define MAX_UNDOS           16384
%define MAX_VM_STEPS        2000000

; Compiler state struct (96 bytes on stack/arena)
%define C_PAT               0       ; const uint8_t*
%define C_LEN               8       ; uint64_t
%define C_POS               16      ; uint64_t
%define C_FLAGS             24      ; uint64_t
%define C_CODE              32      ; uint64_t* (MAX_CODE_INSTS * 8)
%define C_CODE_LEN          40      ; uint64_t
%define C_CLASSES           48      ; uint8_t* (MAX_CLASSES * 32)
%define C_CLASS_CNT         56      ; uint64_t
%define C_NUM_GROUPS        64      ; uint64_t
%define C_PROG_CNT          72      ; uint64_t
%define C_ERR               80      ; uint64_t (0=ok, 1=err)
%define C_DEPTH             88      ; uint64_t recursion depth
%define C_STATE_SIZE        96

; VM Capture table: 32 groups * 2 int64_t (start, end) = 512 bytes (-1 = unset)
%define CAPS_SIZE           (REGEX_MAX_GROUPS * 16)

section .rodata
preg_quote_specials: db ".\+*?[^]$(){}=!<>|:-"
preg_quote_specials_len equ 19

%define VM_MAX_DEPTH        8
%define VM_CHOICES_PER      2048
%define VM_UNDOS_PER        4096

section .bss
alignb 16
g_comp_code:    resq MAX_CODE_INSTS
g_comp_classes: resb (MAX_CLASSES * 32)
g_vm_depth:     resq 1
g_vm_choices:   resb (VM_MAX_DEPTH * VM_CHOICES_PER * 16)
g_vm_undos:     resb (VM_MAX_DEPTH * VM_UNDOS_PER * 16)
g_ere_best_flag: resq 1
g_ere_best_caps: resb CAPS_SIZE
alignb 16
g_re_cache:         resb (RE_CACHE_SLOTS * RCS_SIZE)
g_re_cache_cnt:     resq 1
g_re_pool_arena:    resb ARENA_SIZE
alignb 16
g_re_cache_pool:    resb RE_CACHE_POOL_CAP
g_re_bfs_vis:       resb (MAX_CODE_INSTS / 8)
g_re_bfs_stk:       resw 256
g_prune_tmp:        resb (PRUNE_MAX * PRUNE_SIZE)

section .text

; ----------------------------------------------------------------------------
; Compiler Helpers
; ----------------------------------------------------------------------------
; _c_emit(comp, op, aux, arg1, arg2) -> emitted pc (or -1 on overflow)
_c_emit:
    mov rax, [rdi + C_CODE_LEN]
    cmp rax, MAX_CODE_INSTS - 4
    jae .ovf
    mov r9, [rdi + C_CODE]
    lea r10, [r9 + rax*8]
    mov [r10 + 0], sil
    mov [r10 + 1], dl
    mov [r10 + 2], cx
    mov [r10 + 4], r8d
    inc qword [rdi + C_CODE_LEN]
    ret
.ovf:
    mov qword [rdi + C_ERR], 1
    mov rax, -1
    ret

; _c_has_pc_args(op in al) -> eax: 0=none, 1=arg1 only, 2=arg1 and arg2
_c_has_pc_args:
    cmp al, OP_JMP
    je .one
    cmp al, OP_SPLIT
    je .two
    cmp al, OP_LOOKAHEAD_POS
    je .two
    cmp al, OP_LOOKAHEAD_NEG
    je .two
    cmp al, OP_LOOKBEHIND_POS
    je .two
    cmp al, OP_LOOKBEHIND_NEG
    je .two
    cmp al, OP_COND_GROUP
    je .two
    xor eax, eax
    ret
.one:
    mov eax, 1
    ret
.two:
    mov eax, 2
    ret

; _c_shift_code(comp, from_pc, delta) — shifts [from_pc..code_len) right by delta
; and increments any jump target >= from_pc by delta
_c_shift_code:
    sub rsp, 8
    mov rax, [rdi + C_CODE_LEN]
    lea r8, [rax + rdx]
    cmp r8, MAX_CODE_INSTS - 4
    jae .ovf
    mov r9, [rdi + C_CODE]
    ; Move backwards from code_len-1 down to from_pc
    mov rcx, rax
.mv:
    cmp rcx, rsi
    jbe .adjust
    dec rcx
    mov r10, [r9 + rcx*8]
    lea r11, [rcx + rdx]
    mov [r9 + r11*8], r10
    jmp .mv
.adjust:
    mov [rdi + C_CODE_LEN], r8
    ; Fix jump targets in [from_pc + delta .. new_code_len)
    lea rcx, [rsi + rdx]
.adj:
    cmp rcx, r8
    jae .ok
    lea r10, [r9 + rcx*8]
    mov al, [r10]
    call _c_has_pc_args
    test eax, eax
    jz .anext
    movzx r11d, word [r10 + 2]
    cmp r11, rsi
    jb .chk2
    add r11, rdx
    mov word [r10 + 2], r11w
.chk2:
    cmp eax, 2
    jne .anext
    mov r11d, dword [r10 + 4]
    cmp r11, rsi
    jb .anext
    add r11, rdx
    mov dword [r10 + 4], r11d
.anext:
    inc rcx
    jmp .adj
.ok:
    xor eax, eax
    add rsp, 8
    ret
.ovf:
    mov qword [rdi + C_ERR], 1
    mov rax, -1
    add rsp, 8
    ret

; _c_copy_slice(comp, src_pc, count, dst_pc) — copies count instructions and relocates targets in [src_pc..src_pc+count)
_c_copy_slice:
    ; rdi=comp, rsi=src_pc, rdx=count, rcx=dst_pc
    sub rsp, 8
    lea r8, [rcx + rdx]
    cmp r8, MAX_CODE_INSTS - 4
    jae .ovf
    mov r9, [rdi + C_CODE]
    mov r10, rcx
    sub r10, rsi                ; delta = dst_pc - src_pc
    xor r11d, r11d              ; i = 0
.loop:
    cmp r11, rdx
    jae .ok
    push rcx
    push rdx
    lea rax, [rsi + r11]
    mov rax, [r9 + rax*8]
    lea rdx, [rcx + r11]
    mov [r9 + rdx*8], rax
    lea rdx, [r9 + rdx*8]       ; ptr to dst inst
    mov al, [rdx]
    call _c_has_pc_args
    test eax, eax
    jz .next
    movzx ecx, word [rdx + 2]
    cmp rcx, rsi
    jb .c2
    add rcx, r10
    mov word [rdx + 2], cx
.c2:
    cmp eax, 2
    jne .next
    mov ecx, dword [rdx + 4]
    cmp rcx, rsi
    jb .next
    add rcx, r10
    mov dword [rdx + 4], ecx
.next:
    pop rdx
    pop rcx
    inc r11
    jmp .loop
.ok:
    xor eax, eax
    add rsp, 8
    ret
.ovf:
    mov qword [rdi + C_ERR], 1
    mov rax, -1
    add rsp, 8
    ret

; _c_alloc_class(comp) -> rax = class_idx (0..MAX_CLASSES-1) or -1, rdx = ptr to 32-byte zeroed bitmap
_c_alloc_class:
    mov rax, [rdi + C_CLASS_CNT]
    cmp rax, MAX_CLASSES
    jae .ovf
    inc qword [rdi + C_CLASS_CNT]
    mov rdx, rax
    shl rdx, 5                  ; * 32
    add rdx, [rdi + C_CLASSES]
    mov qword [rdx + 0], 0
    mov qword [rdx + 8], 0
    mov qword [rdx + 16], 0
    mov qword [rdx + 24], 0
    ret
.ovf:
    mov qword [rdi + C_ERR], 1
    mov rax, -1
    xor edx, edx
    ret

; Bitmap helpers: rdi = 32-byte bitmap ptr, esi = byte 0..255
_bm_set:
    mov ecx, esi
    and ecx, 7
    mov eax, 1
    shl eax, cl
    mov edx, esi
    shr edx, 3
    or [rdi + rdx], al
    ret

_bm_set_range:
    ; rdi=bm, esi=lo, edx=hi
    sub rsp, 8
    cmp esi, edx
    ja .done
.loop:
    push rsi
    push rdx
    call _bm_set
    pop rdx
    pop rsi
    inc esi
    cmp esi, edx
    jbe .loop
.done:
    add rsp, 8
    ret

_bm_invert:
    not qword [rdi + 0]
    not qword [rdi + 8]
    not qword [rdi + 16]
    not qword [rdi + 24]
    ret

_bm_fold_case:
    ; If 'a'..'z' or 'A'..'Z' is set, set both!
    mov ecx, 'A'
.loop:
    mov eax, ecx
    shr eax, 3
    mov dl, [rdi + rax]
    mov r8d, ecx
    and r8d, 7
    bt edx, r8d
    jc .set_both
    lea eax, [ecx + 32]
    mov r9d, eax
    shr r9d, 3
    mov dl, [rdi + r9]
    and eax, 7
    bt edx, eax
    jnc .next
.set_both:
    push rcx
    mov esi, ecx
    call _bm_set
    pop rcx
    push rcx
    lea esi, [ecx + 32]
    call _bm_set
    pop rcx
.next:
    inc ecx
    cmp ecx, 'Z'
    jbe .loop
    ret

; Add shorthand class (\d, \D, \s, \S, \w, \W) into bitmap rdi; sil = char ('d','D','s','S','w','W')
; Returns eax = 1 if handled, 0 if not a shorthand class
_bm_add_shorthand:
    push rbx
    push r12
    sub rsp, 40                 ; 32-byte temp bm + 8 align
    mov rbx, rdi
    mov r12d, esi
    ; Zero temp bm
    mov qword [rsp + 0], 0
    mov qword [rsp + 8], 0
    mov qword [rsp + 16], 0
    mov qword [rsp + 24], 0

    cmp r12b, 'd'
    je .is_d
    cmp r12b, 'D'
    je .is_D
    cmp r12b, 's'
    je .is_s
    cmp r12b, 'S'
    je .is_S
    cmp r12b, 'w'
    je .is_w
    cmp r12b, 'W'
    je .is_W
    xor eax, eax
    add rsp, 40
    pop r12
    pop rbx
    ret

.is_d:
    mov rdi, rsp
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    jmp .or_in
.is_D:
    mov rdi, rsp
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    mov rdi, rsp
    call _bm_invert
    jmp .or_in
.is_s:
    mov rdi, rsp
    mov esi, ' '
    call _bm_set
    mov rdi, rsp
    mov esi, 9                  ; \t
    call _bm_set
    mov rdi, rsp
    mov esi, 10                 ; \n
    call _bm_set
    mov rdi, rsp
    mov esi, 12                 ; \f
    call _bm_set
    mov rdi, rsp
    mov esi, 13                 ; \r
    call _bm_set
    jmp .or_in
.is_S:
    mov rdi, rsp
    mov esi, ' '
    call _bm_set
    mov rdi, rsp
    mov esi, 9
    call _bm_set
    mov rdi, rsp
    mov esi, 10
    call _bm_set
    mov rdi, rsp
    mov esi, 12
    call _bm_set
    mov rdi, rsp
    mov esi, 13
    call _bm_set
    mov rdi, rsp
    call _bm_invert
    jmp .or_in
.is_w:
    mov rdi, rsp
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    mov rdi, rsp
    mov esi, 'A'
    mov edx, 'Z'
    call _bm_set_range
    mov rdi, rsp
    mov esi, 'a'
    mov edx, 'z'
    call _bm_set_range
    mov rdi, rsp
    mov esi, '_'
    call _bm_set
    jmp .or_in
.is_W:
    mov rdi, rsp
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    mov rdi, rsp
    mov esi, 'A'
    mov edx, 'Z'
    call _bm_set_range
    mov rdi, rsp
    mov esi, 'a'
    mov edx, 'z'
    call _bm_set_range
    mov rdi, rsp
    mov esi, '_'
    call _bm_set
    mov rdi, rsp
    call _bm_invert
.or_in:
    mov rax, [rsp + 0]
    or [rbx + 0], rax
    mov rax, [rsp + 8]
    or [rbx + 8], rax
    mov rax, [rsp + 16]
    or [rbx + 16], rax
    mov rax, [rsp + 24]
    or [rbx + 24], rax
    mov eax, 1
    add rsp, 40
    pop r12
    pop rbx
    ret

; _c_skip_x(comp) — if REGEX_FLAG_X is set, skip whitespace and # comments
_c_skip_x:
    test qword [rdi + C_FLAGS], REGEX_FLAG_X
    jz .done
    mov r8, [rdi + C_PAT]
    mov r9, [rdi + C_LEN]
    mov rcx, [rdi + C_POS]
.loop:
    cmp rcx, r9
    jae .store
    mov al, [r8 + rcx]
    cmp al, ' '
    je .inc
    cmp al, 9
    je .inc
    cmp al, 10
    je .inc
    cmp al, 13
    je .inc
    cmp al, '#'
    jne .store
    ; Skip comment until \n or end
.cmt:
    inc rcx
    cmp rcx, r9
    jae .store
    cmp byte [r8 + rcx], 10
    jne .cmt
.inc:
    inc rcx
    jmp .loop
.store:
    mov [rdi + C_POS], rcx
.done:
    ret

; _c_parse_escape_char(comp) -> al = decoded byte (pos already past '\')
_c_parse_escape_char:
    mov r8, [rdi + C_PAT]
    mov r9, [rdi + C_LEN]
    mov rcx, [rdi + C_POS]
    cmp rcx, r9
    jae .eof
    movzx eax, byte [r8 + rcx]
    inc rcx
    mov [rdi + C_POS], rcx
    cmp al, 'n'
    je .ln
    cmp al, 'r'
    je .lr
    cmp al, 't'
    je .lt
    cmp al, 'f'
    je .lf
    cmp al, '0'
    je .l0
    cmp al, 'x'
    je .lx
    ret
.ln: mov eax, 10
    ret
.lr: mov eax, 13
    ret
.lt: mov eax, 9
    ret
.lf: mov eax, 12
    ret
.l0: xor eax, eax
    ret
.lx:
    ; Parse up to 2 hex digits
    xor eax, eax
    xor edx, edx
.hx:
    cmp edx, 2
    jae .hxd
    cmp rcx, r9
    jae .hxd
    movzx r10d, byte [r8 + rcx]
    cmp r10b, '0'
    jb .hxd
    cmp r10b, '9'
    jbe .hn
    cmp r10b, 'A'
    jb .hxd
    cmp r10b, 'F'
    jbe .hu
    cmp r10b, 'a'
    jb .hxd
    cmp r10b, 'f'
    ja .hxd
    sub r10b, 'a' - 10
    jmp .ha
.hu: sub r10b, 'A' - 10
    jmp .ha
.hn: sub r10b, '0'
.ha:
    shl eax, 4
    or eax, r10d
    inc rcx
    inc edx
    jmp .hx
.hxd:
    mov [rdi + C_POS], rcx
    ret
.eof:
    mov eax, '\'
    ret

; Internal: _bm_add_posix(uint8_t *bm in rdi, const uint8_t *name in rsi, uint64_t len in rdx) -> eax=1 ok, 0 unknown
; Supports optional leading '^' (negated PCRE POSIX class) and all 14 POSIX classes.
_bm_add_posix:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 40                 ; [rsp+0..31]=tmp_bm(32), [rsp+32]=neg(8) (4 pushes+40+ret=80, 16-aligned!)
    mov rbx, rdi                ; dst bitmap
    mov r12, rsi                ; name ptr
    mov r13, rdx                ; name len
    mov qword [rsp + 32], 0     ; neg = 0
    test r13, r13
    jz .unknown
    cmp byte [r12], '^'
    jne .zero_tmp
    mov qword [rsp + 32], 1
    inc r12
    dec r13
    test r13, r13
    jz .unknown
.zero_tmp:
    mov qword [rsp + 0], 0
    mov qword [rsp + 8], 0
    mov qword [rsp + 16], 0
    mov qword [rsp + 24], 0
    mov r14, rsp                ; tmp bitmap

    ; Match class name by length & exact ASCII bytes
    cmp r13, 4
    je .len4
    cmp r13, 5
    je .len5
    cmp r13, 6
    je .len6
    jmp .unknown

.len4:
    cmp dword [r12], 0x64726F77 ; "word"
    jne .unknown
    mov rdi, r14
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'A'
    mov edx, 'Z'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'a'
    mov edx, 'z'
    call _bm_set_range
    mov rdi, r14
    mov esi, '_'
    call _bm_set
    jmp .merge

.len5:
    mov eax, dword [r12]
    mov cl, byte [r12 + 4]
    ; "digit"
    cmp eax, 0x69676964
    jne .l5_alpha
    cmp cl, 't'
    jne .l5_alpha
    mov rdi, r14
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    jmp .merge
.l5_alpha:
    ; "alpha"
    cmp eax, 0x68706C61
    jne .l5_alnum
    cmp cl, 'a'
    jne .l5_alnum
    mov rdi, r14
    mov esi, 'A'
    mov edx, 'Z'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'a'
    mov edx, 'z'
    call _bm_set_range
    jmp .merge
.l5_alnum:
    ; "alnum"
    cmp eax, 0x756E6C61
    jne .l5_lower
    cmp cl, 'm'
    jne .l5_lower
    mov rdi, r14
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'A'
    mov edx, 'Z'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'a'
    mov edx, 'z'
    call _bm_set_range
    jmp .merge
.l5_lower:
    ; "lower"
    cmp eax, 0x65776F6C
    jne .l5_upper
    cmp cl, 'r'
    jne .l5_upper
    mov rdi, r14
    mov esi, 'a'
    mov edx, 'z'
    call _bm_set_range
    jmp .merge
.l5_upper:
    ; "upper"
    cmp eax, 0x65707075
    jne .l5_space
    cmp cl, 'r'
    jne .l5_space
    mov rdi, r14
    mov esi, 'A'
    mov edx, 'Z'
    call _bm_set_range
    jmp .merge
.l5_space:
    ; "space"
    cmp eax, 0x63617073
    jne .l5_blank
    cmp cl, 'e'
    jne .l5_blank
    mov rdi, r14
    mov esi, 9
    mov edx, 13
    call _bm_set_range
    mov rdi, r14
    mov esi, ' '
    call _bm_set
    jmp .merge
.l5_blank:
    ; "blank"
    cmp eax, 0x6E616C62
    jne .l5_cntrl
    cmp cl, 'k'
    jne .l5_cntrl
    mov rdi, r14
    mov esi, 9
    call _bm_set
    mov rdi, r14
    mov esi, ' '
    call _bm_set
    jmp .merge
.l5_cntrl:
    ; "cntrl"
    cmp eax, 0x72746E63
    jne .l5_graph
    cmp cl, 'l'
    jne .l5_graph
    mov rdi, r14
    xor esi, esi
    mov edx, 31
    call _bm_set_range
    mov rdi, r14
    mov esi, 127
    call _bm_set
    jmp .merge
.l5_graph:
    ; "graph"
    cmp eax, 0x70617267
    jne .l5_print
    cmp cl, 'h'
    jne .l5_print
    mov rdi, r14
    mov esi, 33
    mov edx, 126
    call _bm_set_range
    jmp .merge
.l5_print:
    ; "print"
    cmp eax, 0x6E697270
    jne .l5_punct
    cmp cl, 't'
    jne .l5_punct
    mov rdi, r14
    mov esi, 32
    mov edx, 126
    call _bm_set_range
    jmp .merge
.l5_punct:
    ; "punct"
    cmp eax, 0x636E7570
    jne .l5_ascii
    cmp cl, 't'
    jne .l5_ascii
    mov rdi, r14
    mov esi, 33
    mov edx, 47
    call _bm_set_range
    mov rdi, r14
    mov esi, 58
    mov edx, 64
    call _bm_set_range
    mov rdi, r14
    mov esi, 91
    mov edx, 96
    call _bm_set_range
    mov rdi, r14
    mov esi, 123
    mov edx, 126
    call _bm_set_range
    jmp .merge
.l5_ascii:
    ; "ascii"
    cmp eax, 0x69637361
    jne .unknown
    cmp cl, 'i'
    jne .unknown
    mov rdi, r14
    xor esi, esi
    mov edx, 127
    call _bm_set_range
    jmp .merge

.len6:
    ; "xdigit"
    cmp dword [r12], 0x67696478
    jne .unknown
    cmp word [r12 + 4], 0x7469
    jne .unknown
    mov rdi, r14
    mov esi, '0'
    mov edx, '9'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'A'
    mov edx, 'F'
    call _bm_set_range
    mov rdi, r14
    mov esi, 'a'
    mov edx, 'f'
    call _bm_set_range

.merge:
    cmp qword [rsp + 32], 0
    je .or_bits
    mov rdi, r14
    call _bm_invert
.or_bits:
    mov rax, [rsp + 0]
    or [rbx + 0], rax
    mov rax, [rsp + 8]
    or [rbx + 8], rax
    mov rax, [rsp + 16]
    or [rbx + 16], rax
    mov rax, [rsp + 24]
    or [rbx + 24], rax
    mov eax, 1
    add rsp, 40
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.unknown:
    xor eax, eax
    add rsp, 40
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _c_parse_class(comp) — pos is past '['
_c_parse_class:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; comp
    call _c_alloc_class
    test rax, rax
    js .done
    mov r12, rax                ; class_idx
    mov r13, rdx                ; bitmap ptr

    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    xor r14d, r14d              ; negate = 0
    cmp rcx, r9
    jae .err
    cmp byte [r8 + rcx], '^'
    jne .first_ch
    mov r14d, 1
    inc rcx
    mov [rbx + C_POS], rcx
.first_ch:
    mov r15d, 1                 ; is_first = 1 (allows literal ']')
.loop:
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .err
    movzx eax, byte [r8 + rcx]
    test r15d, r15d
    jnz .not_end
    cmp al, ']'
    je .close
.not_end:
    xor r15d, r15d
    inc rcx
    mov [rbx + C_POS], rcx
    ; Check POSIX character class [:name:]
    cmp al, '['
    jne .chk_bs
    cmp rcx, r9
    jae .got_ch
    cmp byte [r8 + rcx], ':'
    jne .got_ch
    ; Scan for ":]" starting at rcx + 1 (max 16 chars)
    lea r10, [rcx + 1]          ; name_start
    mov r11, r10
.posix_scan:
    lea rax, [r11 + 1]
    cmp rax, r9
    jae .posix_miss
    mov rax, r11
    sub rax, r10
    cmp rax, 16
    ja .posix_miss
    cmp byte [r8 + r11], ':'
    jne .posix_next
    cmp byte [r8 + r11 + 1], ']'
    je .posix_found
.posix_next:
    inc r11
    jmp .posix_scan
.posix_found:
    sub rsp, 8
    push r11
    mov rdi, r13
    lea rsi, [r8 + r10]
    mov rdx, r11
    sub rdx, r10
    call _bm_add_posix
    pop r11
    add rsp, 8
    test eax, eax
    jz .posix_miss
    lea rax, [r11 + 2]
    mov [rbx + C_POS], rax
    jmp .loop
.posix_miss:
    mov eax, '['
    jmp .got_ch
.chk_bs:
    cmp al, '\'
    jne .got_ch
    ; In POSIX ERE, backslash inside [...] is a literal character!
    test qword [rbx + C_FLAGS], REGEX_FLAG_ERE
    jnz .got_ch
    ; Check shorthand \d\D\s\S\w\W
    cmp rcx, r9
    jae .err
    movzx esi, byte [r8 + rcx]
    mov rdi, r13
    call _bm_add_shorthand
    test eax, eax
    jz .esc_lit
    inc qword [rbx + C_POS]
    jmp .loop
.esc_lit:
    mov rdi, rbx
    call _c_parse_escape_char
.got_ch:
    ; Check if followed by '-' and not ']'
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    lea r10, [rcx + 1]
    cmp r10, r9
    jae .single
    cmp byte [r8 + rcx], '-'
    jne .single
    cmp byte [r8 + rcx + 1], ']'
    je .single
    ; Range: lo = al, consume '-' and parse hi
    sub rsp, 8
    push rax
    inc rcx
    mov [rbx + C_POS], rcx
    movzx eax, byte [r8 + rcx]
    inc rcx
    mov [rbx + C_POS], rcx
    cmp al, '\'
    jne .have_hi
    mov rdi, rbx
    call _c_parse_escape_char
.have_hi:
    pop rsi                     ; lo
    add rsp, 8
    mov edx, eax                ; hi
    mov rdi, r13
    call _bm_set_range
    jmp .loop
.single:
    mov rdi, r13
    mov esi, eax
    call _bm_set
    jmp .loop

.close:
    inc qword [rbx + C_POS]
    test qword [rbx + C_FLAGS], REGEX_FLAG_I
    jz .chk_neg
    mov rdi, r13
    call _bm_fold_case
.chk_neg:
    test r14d, r14d
    jz .emit
    mov rdi, r13
    call _bm_invert
.emit:
    mov rdi, rbx
    mov esi, OP_CLASS
    xor edx, edx
    mov ecx, r12d
    xor r8d, r8d
    call _c_emit
    jmp .done
.err:
    mov qword [rbx + C_ERR], 1
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _c_parse_uint(comp) -> rax=val, edx=1 ok / 0 fail
_c_parse_uint:
    mov r8, [rdi + C_PAT]
    mov r9, [rdi + C_LEN]
    mov rcx, [rdi + C_POS]
    xor eax, eax
    xor edx, edx
.loop:
    cmp rcx, r9
    jae .done
    movzx r10d, byte [r8 + rcx]
    cmp r10b, '0'
    jb .done
    cmp r10b, '9'
    ja .done
    sub r10d, '0'
    imul rax, 10
    add rax, r10
    inc rcx
    mov edx, 1
    jmp .loop
.done:
    mov [rdi + C_POS], rcx
    ret

; ----------------------------------------------------------------------------
; Recursive Descent Parser:
;   _c_parse_alt(comp)   — alternation: seq ('|' seq)*
;   _c_parse_seq(comp)   — sequence of quantified atoms
;   _c_parse_atom(comp)  — single atom + optional quantifier
; ----------------------------------------------------------------------------
_c_parse_alt:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    cmp qword [rbx + C_DEPTH], 64
    jae .err_depth
    inc qword [rbx + C_DEPTH]

    ; Keep a small stack of branch end JMP patches?
    ; Even cleaner: right-associative alternation!
    ; Parse first seq at start_pc. If next char is '|', insert OP_SPLIT at start_pc,
    ; append OP_JMP at end of left seq, parse right alt, patch SPLIT arg2 and JMP arg1!
    mov r12, [rbx + C_CODE_LEN] ; start_pc
    mov rdi, rbx
    call _c_parse_seq
    cmp qword [rbx + C_ERR], 0
    jne .done

    mov rdi, rbx
    call _c_skip_x
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .done
    cmp byte [r8 + rcx], '|'
    jne .done

    ; Consume '|'
    inc qword [rbx + C_POS]
    ; Shift left seq right by 1 to insert OP_SPLIT at r12
    mov rdi, rbx
    mov rsi, r12
    mov rdx, 1
    call _c_shift_code
    test rax, rax
    js .done

    ; Emit OP_JMP at end of left seq
    mov r13, [rbx + C_CODE_LEN] ; jmp_pc
    mov rdi, rbx
    mov esi, OP_JMP
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov r14, [rbx + C_CODE_LEN] ; right_pc
    ; Patch OP_SPLIT at r12: arg1 = r12 + 1, arg2 = right_pc
    mov r9, [rbx + C_CODE]
    lea r10, [r9 + r12*8]
    mov byte [r10 + 0], OP_SPLIT
    mov byte [r10 + 1], 0
    lea eax, [r12 + 1]
    mov word [r10 + 2], ax
    mov dword [r10 + 4], r14d

    ; Recursively parse right alternation
    mov rdi, rbx
    call _c_parse_alt
    ; Patch OP_JMP at r13 -> current code_len
    mov rax, [rbx + C_CODE_LEN]
    mov r9, [rbx + C_CODE]
    mov word [r9 + r13*8 + 2], ax
    jmp .done

.err_depth:
    mov qword [rbx + C_ERR], 1
    jmp .ret
.done:
    dec qword [rbx + C_DEPTH]
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _c_parse_seq(comp)
_c_parse_seq:
    push rbx
    mov rbx, rdi
.loop:
    cmp qword [rbx + C_ERR], 0
    jne .done
    mov rdi, rbx
    call _c_skip_x
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .done
    mov al, [r8 + rcx]
    cmp al, ')'
    je .done
    cmp al, '|'
    je .done
    mov rdi, rbx
    call _c_parse_atom
    jmp .loop
.done:
    pop rbx
    ret

; Internal: compute fixed byte length of simple bytecode slice [start..end) for lookbehind
; Returns length in eax (counts OP_LIT, OP_LIT_CI, OP_ANY, OP_CLASS)
_c_calc_fixed_len:
    ; rdi = comp, rsi = start_pc, rdx = end_pc
    mov r9, [rdi + C_CODE]
    xor eax, eax
    mov rcx, rsi
.loop:
    cmp rcx, rdx
    jae .done
    mov r8b, [r9 + rcx*8]
    cmp r8b, OP_LIT
    je .inc
    cmp r8b, OP_LIT_CI
    je .inc
    cmp r8b, OP_ANY
    je .inc
    cmp r8b, OP_CLASS
    je .inc
    jmp .next
.inc:
    inc eax
.next:
    inc rcx
    jmp .loop
.done:
    ret

; _c_parse_atom(comp) — parses one atom + optional quantifier (*, +, ?, {m,n})
_c_parse_atom:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; local scratch (5 pushes + 32 = 72, +8=80, 16-aligned!)
    mov rbx, rdi
    mov r12, [rbx + C_CODE_LEN] ; atom_start

    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    movzx eax, byte [r8 + rcx]
    inc rcx
    mov [rbx + C_POS], rcx

    cmp al, '^'
    je .a_bol
    cmp al, '$'
    je .a_eol
    cmp al, '.'
    je .a_any
    cmp al, '['
    je .a_class
    cmp al, '('
    je .a_group
    cmp al, '\'
    je .a_esc
    ; Stray quantifier without atom -> treat as literal or error (PCRE treats literal for '{')
    jmp .emit_lit

.a_bol:
    xor edx, edx
    test qword [rbx + C_FLAGS], REGEX_FLAG_M
    setnz dl
    mov rdi, rbx
    mov esi, OP_ANCHOR_BOL
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done                   ; anchors aren't quantified

.a_eol:
    test qword [rbx + C_FLAGS], REGEX_FLAG_ERE
    jnz .a_eol_ere
    xor edx, edx
    test qword [rbx + C_FLAGS], REGEX_FLAG_M
    setnz dl
    mov rdi, rbx
    mov esi, OP_ANCHOR_EOL
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done
.a_eol_ere:
    mov rdi, rbx
    mov esi, OP_ANCHOR_EOS
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done

.a_any:
    xor edx, edx
    test qword [rbx + C_FLAGS], REGEX_FLAG_S
    setnz dl
    mov rdi, rbx
    mov esi, OP_ANY
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .quant

.a_class:
    mov rdi, rbx
    call _c_parse_class
    jmp .quant

.a_esc:
    test qword [rbx + C_FLAGS], REGEX_FLAG_ERE
    jnz .a_esc_ere
    cmp rcx, r9
    jae .done
    movzx eax, byte [r8 + rcx]
    ; Zero-width assertions
    cmp al, 'A'
    je .esc_bos
    cmp al, 'z'
    je .esc_eos
    cmp al, 'Z'
    je .esc_eos_nl
    cmp al, 'b'
    je .esc_wb
    cmp al, 'B'
    je .esc_nwb
    ; Backreferences \1..\9
    cmp al, '1'
    jb .esc_chk_cls
    cmp al, '9'
    ja .esc_chk_cls
    inc qword [rbx + C_POS]
    sub eax, '0'
    mov edx, eax                ; group num
    xor ecx, ecx
    test qword [rbx + C_FLAGS], REGEX_FLAG_I
    setnz cl
    mov rdi, rbx
    mov esi, OP_BACKREF
    xor r8d, r8d
    call _c_emit
    jmp .quant

.esc_bos:
    inc qword [rbx + C_POS]
    mov rdi, rbx
    mov esi, OP_ANCHOR_BOS
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done
.esc_eos:
    inc qword [rbx + C_POS]
    mov rdi, rbx
    mov esi, OP_ANCHOR_EOS
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done
.esc_eos_nl:
    inc qword [rbx + C_POS]
    mov rdi, rbx
    mov esi, OP_ANCHOR_EOS_NL
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done
.esc_wb:
    inc qword [rbx + C_POS]
    mov rdi, rbx
    mov esi, OP_WORD_BOUND
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done
.esc_nwb:
    inc qword [rbx + C_POS]
    mov rdi, rbx
    mov esi, OP_NON_WORD_BOUND
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .done

.esc_chk_cls:
    ; Shorthand classes \d \D \s \S \w \W
    cmp al, 'd'
    je .esc_sh
    cmp al, 'D'
    je .esc_sh
    cmp al, 's'
    je .esc_sh
    cmp al, 'S'
    je .esc_sh
    cmp al, 'w'
    je .esc_sh
    cmp al, 'W'
    je .esc_sh
    ; Otherwise escaped literal
    mov rdi, rbx
    call _c_parse_escape_char
    jmp .emit_lit

.esc_sh:
    sub rsp, 8
    push rax
    inc qword [rbx + C_POS]
    mov rdi, rbx
    call _c_alloc_class
    pop rsi
    add rsp, 8
    test rax, rax
    js .done
    sub rsp, 8
    push rax
    mov rdi, rdx
    call _bm_add_shorthand
    pop rcx                     ; class_idx
    add rsp, 8
    mov rdi, rbx
    mov esi, OP_CLASS
    xor edx, edx
    xor r8d, r8d
    call _c_emit
    jmp .quant

.a_esc_ere:
    cmp rcx, r9
    jae .g_err
    movzx eax, byte [r8 + rcx]
    inc qword [rbx + C_POS]
    jmp .emit_lit

.emit_lit:
    ; Emit OP_LIT or OP_LIT_CI
    test qword [rbx + C_FLAGS], REGEX_FLAG_I
    jz .lit_cs
    cmp al, 'A'
    jb .lit_cs
    cmp al, 'Z'
    jbe .lit_ci_up
    cmp al, 'a'
    jb .lit_cs
    cmp al, 'z'
    ja .lit_cs
    jmp .lit_ci_lo
.lit_ci_up:
    add al, 32
.lit_ci_lo:
    mov rdi, rbx
    mov esi, OP_LIT_CI
    mov edx, eax
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .quant
.lit_cs:
    mov rdi, rbx
    mov esi, OP_LIT
    mov edx, eax
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .quant

; --- Groups: (...), (?:...), (?=...), (?!...), (?<=...), (?<!...), (?(n)yes|no) ---
.a_group:
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .g_err
    cmp byte [r8 + rcx], '?'
    je .g_special

    ; Capturing group (...)
    mov r13, [rbx + C_NUM_GROUPS]
    inc r13
    cmp r13, REGEX_MAX_GROUPS
    jb .g_num_ok
    ; Cap group tracking at 31 (treat overflow as non-capturing)
    mov rdi, rbx
    call _c_parse_alt
    jmp .g_close
.g_num_ok:
    mov [rbx + C_NUM_GROUPS], r13
    mov rdi, rbx
    mov esi, OP_SAVE_START
    mov edx, r13d
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    mov rdi, rbx
    call _c_parse_alt
    mov rdi, rbx
    mov esi, OP_SAVE_END
    mov edx, r13d
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    jmp .g_close

.g_special:
    inc rcx
    mov [rbx + C_POS], rcx
    cmp rcx, r9
    jae .g_err
    mov al, [r8 + rcx]
    cmp al, ':'
    je .g_noncap
    cmp al, '='
    je .g_la_pos
    cmp al, '!'
    je .g_la_neg
    cmp al, '<'
    je .g_lb
    cmp al, '('
    je .g_cond
    jmp .g_err

.g_noncap:
    inc qword [rbx + C_POS]
    mov rdi, rbx
    call _c_parse_alt
    jmp .g_close

.g_la_pos:
    mov r13d, OP_LOOKAHEAD_POS
    inc qword [rbx + C_POS]
    jmp .g_lookaround
.g_la_neg:
    mov r13d, OP_LOOKAHEAD_NEG
    inc qword [rbx + C_POS]
    jmp .g_lookaround
.g_lb:
    inc rcx
    cmp rcx, r9
    jae .g_err
    mov al, [r8 + rcx]
    inc rcx
    mov [rbx + C_POS], rcx
    cmp al, '='
    je .g_lb_pos
    cmp al, '!'
    je .g_lb_neg
    jmp .g_err
.g_lb_pos:
    mov r13d, OP_LOOKBEHIND_POS
    jmp .g_lookaround
.g_lb_neg:
    mov r13d, OP_LOOKBEHIND_NEG

.g_lookaround:
    ; Emit placeholder lookaround opcode at r14
    mov r14, [rbx + C_CODE_LEN]
    mov rdi, rbx
    mov esi, r13d
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov r15, [rbx + C_CODE_LEN] ; inner_start
    mov rdi, rbx
    call _c_parse_alt
    mov rax, [rbx + C_CODE_LEN] ; inner_end

    ; If lookbehind, compute fixed byte length
    xor edx, edx
    cmp r13d, OP_LOOKBEHIND_POS
    je .calc_lb
    cmp r13d, OP_LOOKBEHIND_NEG
    jne .emit_sub_end
.calc_lb:
    sub rsp, 8
    push rax
    mov rdi, rbx
    mov rsi, r15
    mov rdx, rax
    call _c_calc_fixed_len
    mov edx, eax
    pop rax
    add rsp, 8
    cmp edx, 255
    ja .g_err
.emit_sub_end:
    sub rsp, 8
    push rdx
    mov rdi, rbx
    mov esi, OP_SUB_END
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit
    pop rdx
    add rsp, 8

    mov rax, [rbx + C_CODE_LEN] ; after_pc
    mov r9, [rbx + C_CODE]
    lea r10, [r9 + r14*8]
    mov byte [r10 + 1], dl      ; fixed len (for lookbehind)
    mov word [r10 + 2], r15w    ; arg1 = inner_start
    mov dword [r10 + 4], eax    ; arg2 = after_pc
    jmp .g_close

.g_cond:
    ; (?(n)yes|no) — pos is at '(' after '?'
    inc qword [rbx + C_POS]
    mov rdi, rbx
    call _c_parse_uint
    test edx, edx
    jz .g_err
    test rax, rax
    jz .g_err
    cmp rax, REGEX_MAX_GROUPS
    jae .g_err
    mov r13, rax                ; condition group number
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .g_err
    cmp byte [r8 + rcx], ')'
    jne .g_err
    inc qword [rbx + C_POS]

    ; Emit OP_COND_GROUP at r14
    mov r14, [rbx + C_CODE_LEN]
    mov rdi, rbx
    mov esi, OP_COND_GROUP
    mov edx, r13d
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov r15, [rbx + C_CODE_LEN] ; yes_pc
    mov rdi, rbx
    call _c_parse_seq

    ; Emit OP_JMP after yes_branch
    mov rax, [rbx + C_CODE_LEN]
    mov [rsp + 0], rax          ; jmp_pc
    mov rdi, rbx
    mov esi, OP_JMP
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov rax, [rbx + C_CODE_LEN]
    mov [rsp + 8], rax          ; no_pc
    ; Check for optional '|' no_branch
    mov rdi, rbx
    call _c_skip_x
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .cond_patch
    cmp byte [r8 + rcx], '|'
    jne .cond_patch
    inc qword [rbx + C_POS]
    mov rdi, rbx
    call _c_parse_seq
.cond_patch:
    mov rax, [rbx + C_CODE_LEN] ; end_pc
    mov r9, [rbx + C_CODE]
    ; Patch OP_COND_GROUP at r14: arg1=yes_pc, arg2=no_pc
    mov word [r9 + r14*8 + 2], r15w
    mov ecx, [rsp + 8]
    mov dword [r9 + r14*8 + 4], ecx
    ; Patch OP_JMP at [rsp+0] -> end_pc
    mov rcx, [rsp + 0]
    mov word [r9 + rcx*8 + 2], ax
    jmp .g_close

.g_close:
    mov rdi, rbx
    call _c_skip_x
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .g_err
    cmp byte [r8 + rcx], ')'
    jne .g_err
    inc qword [rbx + C_POS]
    jmp .quant

.g_err:
    mov qword [rbx + C_ERR], 1
    jmp .done

; --- Quantifier parsing: *, +, ?, {m}, {m,}, {m,n} + optional lazy '?' ---
.quant:
    cmp qword [rbx + C_ERR], 0
    jne .done
    mov rdi, rbx
    call _c_skip_x
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .done
    mov al, [r8 + rcx]
    cmp al, '*'
    je .q_star
    cmp al, '+'
    je .q_plus
    cmp al, '?'
    je .q_qmark
    cmp al, '{'
    je .q_brace
    jmp .done

; Helper macro-like logic: read optional '?' and apply REGEX_FLAG_U -> r14d = greedy (1 or 0)
.read_greedy:
    ; Expects pos already past quantifier token; returns greedy in r14d
    sub rsp, 8
    mov r14d, 1
    mov rdi, rbx
    call _c_skip_x
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .rg_u
    cmp byte [r8 + rcx], '?'
    jne .rg_u
    inc qword [rbx + C_POS]
    xor r14d, 1
.rg_u:
    test qword [rbx + C_FLAGS], REGEX_FLAG_U
    jz .rg_ret
    xor r14d, 1
.rg_ret:
    add rsp, 8
    ret

.q_qmark:
    inc qword [rbx + C_POS]
    call .read_greedy
    ; Shift [r12..code_len) right by 1, insert OP_SPLIT at r12
    mov rdi, rbx
    mov rsi, r12
    mov rdx, 1
    call _c_shift_code
    test rax, rax
    js .done
    mov rax, [rbx + C_CODE_LEN] ; after
    mov r9, [rbx + C_CODE]
    lea r10, [r9 + r12*8]
    mov byte [r10 + 0], OP_SPLIT
    mov byte [r10 + 1], 0
    lea ecx, [r12 + 1]
    test r14d, r14d
    jz .qq_lazy
    mov word [r10 + 2], cx
    mov dword [r10 + 4], eax
    jmp .done
.qq_lazy:
    mov word [r10 + 2], ax
    mov dword [r10 + 4], ecx
    jmp .done

.q_star:
    inc qword [rbx + C_POS]
    call .read_greedy
    ; Shift [r12..code_len) right by 2: [r12]=OP_SPLIT, [r12+1]=OP_PROGRESS
    mov rdi, rbx
    mov rsi, r12
    mov rdx, 2
    call _c_shift_code
    test rax, rax
    js .done
    ; Append OP_JMP back to r12
    mov rdi, rbx
    mov esi, OP_JMP
    xor edx, edx
    mov ecx, r12d
    xor r8d, r8d
    call _c_emit
    mov rax, [rbx + C_CODE_LEN] ; after
    ; Assign progress slot
    mov r15, [rbx + C_PROG_CNT]
    and r15, (MAX_PROG_SLOTS - 1)
    inc qword [rbx + C_PROG_CNT]
    mov r9, [rbx + C_CODE]
    ; Write OP_PROGRESS at r12+1
    lea r10, [r9 + r12*8 + 8]
    mov byte [r10 + 0], OP_PROGRESS
    mov byte [r10 + 1], r15b
    mov word [r10 + 2], 0
    mov dword [r10 + 4], 0
    ; Write OP_SPLIT at r12
    lea r10, [r9 + r12*8]
    mov byte [r10 + 0], OP_SPLIT
    mov byte [r10 + 1], 0
    lea ecx, [r12 + 1]
    test r14d, r14d
    jz .qs_lazy
    mov word [r10 + 2], cx
    mov dword [r10 + 4], eax
    jmp .done
.qs_lazy:
    mov word [r10 + 2], ax
    mov dword [r10 + 4], ecx
    jmp .done

.q_plus:
    inc qword [rbx + C_POS]
    call .read_greedy
    ; Shift [r12..code_len) right by 1 for OP_PROGRESS
    mov rdi, rbx
    mov rsi, r12
    mov rdx, 1
    call _c_shift_code
    test rax, rax
    js .done
    mov r15, [rbx + C_PROG_CNT]
    and r15, (MAX_PROG_SLOTS - 1)
    inc qword [rbx + C_PROG_CNT]
    mov r9, [rbx + C_CODE]
    lea r10, [r9 + r12*8]
    mov byte [r10 + 0], OP_PROGRESS
    mov byte [r10 + 1], r15b
    mov word [r10 + 2], 0
    mov dword [r10 + 4], 0
    ; Emit OP_SPLIT at end
    mov rax, [rbx + C_CODE_LEN]
    inc rax                     ; after = split_pc + 1
    mov rdi, rbx
    mov esi, OP_SPLIT
    xor edx, edx
    test r14d, r14d
    jz .qp_lazy
    mov ecx, r12d
    mov r8d, eax
    call _c_emit
    jmp .done
.qp_lazy:
    mov ecx, eax
    mov r8d, r12d
    call _c_emit
    jmp .done

.q_brace:
    ; Parse {m}, {m,}, or {m,n}. If malformed, treat '{' as non-quantifier (restore pos)
    mov [rsp + 0], rcx          ; save pos of '{'
    inc qword [rbx + C_POS]
    mov rdi, rbx
    call _c_parse_uint
    test edx, edx
    jz .qb_restore
    mov [rsp + 8], rax          ; min = m
    mov [rsp + 16], rax         ; max = m (default {m})
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .qb_restore
    mov al, [r8 + rcx]
    cmp al, '}'
    je .qb_close
    cmp al, ','
    jne .qb_restore
    inc rcx
    mov [rbx + C_POS], rcx
    cmp rcx, r9
    jae .qb_restore
    cmp byte [r8 + rcx], '}'
    jne .qb_max
    mov qword [rsp + 16], -1    ; unbounded {m,}
    jmp .qb_close
.qb_max:
    mov rdi, rbx
    call _c_parse_uint
    test edx, edx
    jz .qb_restore
    mov [rsp + 16], rax         ; max = n
    mov r8, [rbx + C_PAT]
    mov r9, [rbx + C_LEN]
    mov rcx, [rbx + C_POS]
    cmp rcx, r9
    jae .qb_restore
    cmp byte [r8 + rcx], '}'
    jne .qb_restore
.qb_close:
    inc qword [rbx + C_POS]
    call .read_greedy           ; r14d = greedy

    ; Save original atom [r12 .. atom_end) in temporary arena buffer
    mov r13, [rbx + C_CODE_LEN]
    sub r13, r12                ; atom_len (in insts)
    test r13, r13
    jz .done

    ; Allocate copy of atom on req arena (atom_len * 8)
    mov rdi, r13
    shl rdi, 3
    call req_alloc
    test rax, rax
    jz .done
    mov [rsp + 24], rax         ; saved_atom_ptr
    mov rdi, rax
    mov rsi, [rbx + C_CODE]
    lea rsi, [rsi + r12*8]
    mov rdx, r13
    shl rdx, 3
    call rt_memcpy

    ; Reset code_len back to r12 (we'll re-emit required + optional copies cleanly!)
    mov [rbx + C_CODE_LEN], r12

    ; Helper inline: copy saved_atom to current code_len and relocate jumps from base r12
    ; Emit 'min' required copies
    mov r15, [rsp + 8]          ; min
.qb_req:
    test r15, r15
    jz .qb_opt
    call ._append_saved_atom
    cmp qword [rbx + C_ERR], 0
    jne .done
    dec r15
    jmp .qb_req

.qb_opt:
    mov rax, [rsp + 16]         ; max (-1 = unbounded)
    cmp rax, -1
    je .qb_unbounded
    sub rax, [rsp + 8]          ; opt_count = max - min
    jle .done

    ; Bounded optional copies: compute end_of_all = code_len + opt_count * (1 + atom_len)
    mov r15, rax                ; remaining opt copies
    lea rcx, [r13 + 1]
    imul rcx, r15
    add rcx, [rbx + C_CODE_LEN] ; rcx = end_of_all_pc
    mov [rsp + 16], rcx         ; reuse [rsp+16] (max no longer needed) so rsp stays unchanged!
.qb_opt_loop:
    test r15, r15
    jz .done
    mov rcx, [rsp + 16]         ; end_of_all_pc
    mov rax, [rbx + C_CODE_LEN]
    inc rax                     ; body_pc = split_pc + 1
    mov rdi, rbx
    mov esi, OP_SPLIT
    xor edx, edx
    test r14d, r14d
    jz .qbo_lazy
    mov r8d, ecx
    mov ecx, eax
    call _c_emit
    jmp .qbo_body
.qbo_lazy:
    mov r8d, eax
    call _c_emit
.qbo_body:
    call ._append_saved_atom
    cmp qword [rbx + C_ERR], 0
    jne .done
    dec r15
    jmp .qb_opt_loop

.qb_unbounded:
    ; Emit star-wrapped copy of saved_atom!
    mov r15, [rbx + C_CODE_LEN] ; split_pc
    mov rdi, rbx
    mov esi, OP_SPLIT
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov rax, [rbx + C_PROG_CNT]
    and rax, (MAX_PROG_SLOTS - 1)
    inc qword [rbx + C_PROG_CNT]
    mov rdi, rbx
    mov esi, OP_PROGRESS
    mov edx, eax
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    call ._append_saved_atom
    mov rdi, rbx
    mov esi, OP_JMP
    xor edx, edx
    mov ecx, r15d
    xor r8d, r8d
    call _c_emit

    mov rax, [rbx + C_CODE_LEN] ; after
    mov r9, [rbx + C_CODE]
    lea r10, [r9 + r15*8]
    lea ecx, [r15 + 1]
    test r14d, r14d
    jz .qbu_lazy
    mov word [r10 + 2], cx
    mov dword [r10 + 4], eax
    jmp .done
.qbu_lazy:
    mov word [r10 + 2], ax
    mov dword [r10 + 4], ecx
    jmp .done

.qb_restore:
    mov rcx, [rsp + 0]
    mov [rbx + C_POS], rcx
    jmp .done

; Local helper to append saved_atom ([rsp+24+8] when called) of length r13, relocating from base r12
._append_saved_atom:
    ; Note: caller may have 0 or 1 extra push; pass saved_ptr via r11? Better: read from rbp?
    ; Wait: let's keep saved_ptr at fixed offset relative to caller? No! Let's just NOT push rcx across the call!
    ; Look: in .qb_opt_loop we pushed rcx, in .qb_req and .qb_unbounded we didn't!
    ; Fix: store end_of_all in [rsp+16] (we don't need max anymore!) instead of pushing rcx!
    mov rax, [rbx + C_CODE_LEN]
    lea r8, [rax + r13]
    cmp r8, MAX_CODE_INSTS - 4
    jae ._asa_ovf
    mov r9, [rbx + C_CODE]
    mov r10, rax
    sub r10, r12                ; delta = dst_pc - orig_base(r12)
    mov rsi, [rsp + 24 + 8]     ; +8 for return address!
    xor r11d, r11d
._asa_loop:
    cmp r11, r13
    jae ._asa_ok
    mov rdx, [rsi + r11*8]
    lea rcx, [rax + r11]
    mov [r9 + rcx*8], rdx
    lea rdx, [r9 + rcx*8]
    push rax
    mov al, [rdx]
    call _c_has_pc_args
    test eax, eax
    jz ._asa_n
    movzx ecx, word [rdx + 2]
    cmp rcx, r12
    jb ._asa_c2
    add rcx, r10
    mov word [rdx + 2], cx
._asa_c2:
    cmp eax, 2
    jne ._asa_n
    mov ecx, dword [rdx + 4]
    cmp rcx, r12
    jb ._asa_n
    add rcx, r10
    mov dword [rdx + 4], ecx
._asa_n:
    pop rax
    inc r11
    jmp ._asa_loop
._asa_ok:
    mov [rbx + C_CODE_LEN], r8
    ret
._asa_ovf:
    mov qword [rbx + C_ERR], 1
    ret

.done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Wait: we noticed in .qb_opt_loop we pushed rcx before calling ._append_saved_atom!
; Let's fix .qb_opt_loop immediately after writing so rsp+24 is ALWAYS exact!

; ============================================================================
; Compile-Time Prefilter Analysis & Global Compiled-Regex Cache
; ============================================================================

; ============================================================================
; _re_build_prune(Regex *re, Arena *arena)
; For each OP_SPLIT whose preferred branch (arg1) can only reach consuming
; instructions through zero-width SAVE/JMP/SPLIT/EOS steps, record the set of
; bytes that could start that branch plus the exact cost (steps, choice and
; undo pushes) the VM spends exploring it to failure. At runtime, _vm_exec
; skips a branch whose first byte is absent from the set, charging the same
; step count: the end state is identical to the slow path (incl. step limit).
; Marks such SPLITs with aux = entry index + 1.
; ============================================================================
_re_build_prune:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 280                ; [0..255] DFS stack (64 dwords), [256] visits, [264] sp
    mov qword [rdi + REGEX_PRUNE_TAB], 0
    mov rbx, rdi
    mov rbp, rsi
    mov r12, [rbx + REGEX_CODE]
    mov r13, [rbx + REGEX_CODE_LEN]
    xor r14d, r14d              ; scan pc
    xor r15d, r15d              ; entry count
.scan:
    cmp r14, r13
    jae .scan_done
    cmp r15, PRUNE_MAX
    jae .scan_done
    cmp byte [r12 + r14*8], OP_SPLIT
    jne .scan_next

    ; e = g_prune_tmp + r15 * PRUNE_SIZE, zeroed
    imul r10, r15, PRUNE_SIZE
    lea rax, [g_prune_tmp]
    add r10, rax
    xor eax, eax
    mov [r10 + 0], rax
    mov [r10 + 8], rax
    mov [r10 + 16], rax
    mov [r10 + 24], rax
    mov [r10 + 32], rax
    mov [r10 + 40], rax
    mov [r10 + 40], r14d        ; pc of SPLIT

    movzx ecx, word [r12 + r14*8 + 2]   ; cur = arg1
    xor r8d, r8d                ; K
    xor r9d, r9d                ; nsplit
    xor r11d, r11d              ; nsave
    mov qword [rsp + 256], 0    ; visits
    mov qword [rsp + 264], 0    ; sp
.dfs:
    inc qword [rsp + 256]
    cmp qword [rsp + 256], PRUNE_MAX_VISITS
    ja .scan_next
    cmp rcx, r13
    jae .scan_next
    lea rdx, [r12 + rcx*8]
    movzx eax, byte [rdx]
    inc r8
    cmp eax, OP_SAVE_START
    je .d_ss
    cmp eax, OP_SAVE_END
    je .d_se
    cmp eax, OP_JMP
    je .d_jmp
    cmp eax, OP_SPLIT
    je .d_split
    cmp eax, OP_LIT
    je .d_lit
    cmp eax, OP_LIT_CI
    je .d_litci
    cmp eax, OP_CLASS
    je .d_class
    cmp eax, OP_ANY
    je .d_any
    cmp eax, OP_ANCHOR_EOS
    je .d_leaf
    cmp eax, OP_ANCHOR_EOS_NL
    je .d_eosnl
    jmp .scan_next              ; anything else: not prunable
.d_ss:
    add r11, 2
    inc rcx
    jmp .dfs
.d_se:
    inc r11
    inc rcx
    jmp .dfs
.d_jmp:
    movzx ecx, word [rdx + 2]
    jmp .dfs
.d_split:
    inc r9
    mov rax, [rsp + 264]
    cmp rax, PRUNE_MAX_STACK
    jae .scan_next
    mov esi, [rdx + 4]
    mov [rsp + rax*4], esi
    inc qword [rsp + 264]
    movzx ecx, word [rdx + 2]
    jmp .dfs
.d_lit:
    movzx eax, byte [rdx + 1]
    bts [r10], rax
    jmp .d_leaf
.d_litci:
    movzx eax, byte [rdx + 1]
    bts [r10], rax
    xor eax, 0x20
    bts [r10], rax
    jmp .d_leaf
.d_class:
    movzx eax, word [rdx + 2]
    shl rax, 5
    add rax, [rbx + REGEX_CLASSES]
    mov rsi, [rax + 0]
    or [r10 + 0], rsi
    mov rsi, [rax + 8]
    or [r10 + 8], rsi
    mov rsi, [rax + 16]
    or [r10 + 16], rsi
    mov rsi, [rax + 24]
    or [r10 + 24], rsi
    jmp .d_leaf
.d_any:
    mov rax, -1
    mov [r10 + 0], rax
    mov [r10 + 8], rax
    mov [r10 + 16], rax
    mov [r10 + 24], rax
    jmp .d_leaf
.d_eosnl:
    mov eax, 10
    bts [r10], rax
.d_leaf:
    mov rax, [rsp + 264]
    test rax, rax
    jz .dfs_done
    dec rax
    mov [rsp + 264], rax
    mov ecx, [rsp + rax*4]
    jmp .dfs
.dfs_done:
    ; Useless if every byte can start the branch
    mov rax, [r10 + 0]
    and rax, [r10 + 8]
    and rax, [r10 + 16]
    and rax, [r10 + 24]
    cmp rax, -1
    je .scan_next
    cmp r9, 0xFFFF
    ja .scan_next
    cmp r11, 0xFFFF
    ja .scan_next
    mov [r10 + 32], r8d
    mov [r10 + 36], r9w
    mov [r10 + 38], r11w
    inc r15
.scan_next:
    inc r14
    jmp .scan

.scan_done:
    test r15, r15
    jz .ret
    mov rdi, rbp
    imul rsi, r15, PRUNE_SIZE
    call arena_alloc
    test rax, rax
    jz .ret                     ; no table: SPLITs keep aux 0 (slow path)
    mov [rbx + REGEX_PRUNE_TAB], rax
    mov rdi, rax
    lea rsi, [g_prune_tmp]
    imul rdx, r15, PRUNE_SIZE
    call rt_memcpy
    ; Mark each SPLIT: aux = index + 1
    xor ecx, ecx
    lea r10, [g_prune_tmp]
.mark:
    cmp rcx, r15
    jae .ret
    mov eax, [r10 + 40]
    lea edx, [ecx + 1]
    mov [r12 + rax*8 + 1], dl
    add r10, PRUNE_SIZE
    inc rcx
    jmp .mark
.ret:
    add rsp, 280
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; _re_analyze(Regex *re) — populates START_MODE, PFX_BYTES, START_BITMAP, REQ_BYTE
_re_analyze:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; Regex*
    mov r12, [rbx + REGEX_CODE] ; code base
    mov r13, [rbx + REGEX_CODE_LEN]

    ; Zero prefilter metadata (bytes 56..103 = 48 bytes)
    mov qword [rbx + 56], 0
    mov qword [rbx + 64], 0
    mov qword [rbx + 72], 0
    mov qword [rbx + 80], 0
    mov qword [rbx + 88], 0
    mov qword [rbx + 96], 0

    ; --- 1. Inspect leading deterministic prefix starting from pc = 0 ---
    xor ecx, ecx                ; pc = 0
.skip_lead_save:
    cmp rcx, r13
    jae .do_req
    movzx eax, byte [r12 + rcx*8 + 0]
    cmp al, OP_SAVE_START
    je .sl_next
    cmp al, OP_SAVE_END
    je .sl_next
    jmp .check_first
.sl_next:
    inc rcx
    jmp .skip_lead_save

.check_first:
    ; Check BOS / BOL anchors first
    cmp al, OP_ANCHOR_BOS
    je .set_bos
    cmp al, OP_ANCHOR_BOL
    jne .check_lit
    cmp byte [r12 + rcx*8 + 1], 0
    je .set_bos                 ; non-multiline ^ is BOS
    mov byte [rbx + REGEX_START_MODE], START_BOL
    jmp .do_req
.set_bos:
    mov byte [rbx + REGEX_START_MODE], START_BOS
    jmp .done                   ; BOS only tests pos=0, no req_byte scan needed

.check_lit:
    cmp al, OP_LIT
    je .collect_pfx
    cmp al, OP_LIT_CI
    je .collect_pfx
    jmp .compute_bitmap

.collect_pfx:
    ; First consuming op is OP_LIT or OP_LIT_CI!
    mov dl, [r12 + rcx*8 + 1]
    mov [rbx + REGEX_START_BYTE], dl
    cmp al, OP_LIT
    jne .pfx_ci_start
    mov byte [rbx + REGEX_START_MODE], START_LIT
    jmp .pfx_go
.pfx_ci_start:
    mov byte [rbx + REGEX_START_MODE], START_LIT_CI
.pfx_go:
    xor r14d, r14d              ; pfx_len = 0
    xor r15d, r15d              ; pfx_ci_mask = 0
.pfx_loop:
    cmp rcx, r13
    jae .pfx_done
    cmp r14d, 8
    jae .pfx_done
    movzx eax, byte [r12 + rcx*8 + 0]
    cmp al, OP_SAVE_START
    je .pfx_skip
    cmp al, OP_SAVE_END
    je .pfx_skip
    cmp al, OP_LIT
    je .pfx_add_lit
    cmp al, OP_LIT_CI
    je .pfx_add_ci
    jmp .pfx_done
.pfx_add_lit:
    mov dl, [r12 + rcx*8 + 1]
    mov [rbx + REGEX_PFX_BYTES + r14], dl
    inc r14d
    inc rcx
    jmp .pfx_loop
.pfx_add_ci:
    mov dl, [r12 + rcx*8 + 1]
    mov [rbx + REGEX_PFX_BYTES + r14], dl
    bts r15d, r14d
    inc r14d
    inc rcx
    jmp .pfx_loop
.pfx_skip:
    inc rcx
    jmp .pfx_loop
.pfx_done:
    mov [rbx + REGEX_PFX_LEN], r14b
    mov [rbx + REGEX_PFX_CI], r15b
    jmp .do_req

    ; --- 2. Sound BFS to compute 256-bit START_BITMAP ---
.compute_bitmap:
    ; Zero visited bitset for [0..code_len) (bytes = (code_len + 7) >> 3)
    lea rdi, [g_re_bfs_vis]
    xor esi, esi
    mov rdx, r13
    add rdx, 7
    shr rdx, 3
    call rt_memset

    lea r14, [g_re_bfs_stk]
    lea r15, [g_re_bfs_vis]
    mov word [r14], 0           ; push pc = 0
    mov ecx, 1                  ; sp = 1
    xor edx, edx                ; steps = 0

.bfs_pop:
    test ecx, ecx
    jz .bfs_finish
    inc edx
    cmp edx, 512
    ja .do_req                  ; too complex -> leave START_NONE
    dec ecx
    movzx eax, word [r14 + rcx*2]
    cmp rax, r13
    jae .do_req
    ; Check visited bit
    bt qword [r15], rax
    jc .bfs_pop
    bts qword [r15], rax

    lea r10, [r12 + rax*8]
    movzx r11d, byte [r10 + 0]

    cmp r11b, OP_LIT
    je .bfs_lit
    cmp r11b, OP_LIT_CI
    je .bfs_lit_ci
    cmp r11b, OP_CLASS
    je .bfs_class
    cmp r11b, OP_ANY
    je .bfs_any
    cmp r11b, OP_JMP
    je .bfs_jmp
    cmp r11b, OP_SPLIT
    je .bfs_split
    cmp r11b, OP_SAVE_START
    je .bfs_next
    cmp r11b, OP_SAVE_END
    je .bfs_next
    cmp r11b, OP_PROGRESS
    je .bfs_next
    cmp r11b, OP_ANCHOR_BOL
    je .bfs_next
    cmp r11b, OP_ANCHOR_BOS
    je .bfs_next
    cmp r11b, OP_WORD_BOUND
    je .bfs_next
    cmp r11b, OP_NON_WORD_BOUND
    je .bfs_next
    cmp r11b, OP_LOOKAHEAD_POS
    je .bfs_la
    cmp r11b, OP_LOOKAHEAD_NEG
    je .bfs_la
    cmp r11b, OP_LOOKBEHIND_POS
    je .bfs_la
    cmp r11b, OP_LOOKBEHIND_NEG
    je .bfs_la
    ; Anything else (MATCH, SUB_END, EOL, EOS, EOS_NL, BACKREF, COND_GROUP) -> could match empty/end -> abort!
    jmp .do_req

.bfs_lit:
    movzx r8d, byte [r10 + 1]
    bts qword [rbx + REGEX_START_BITMAP], r8
    jmp .bfs_pop

.bfs_lit_ci:
    movzx r8d, byte [r10 + 1]
    bts qword [rbx + REGEX_START_BITMAP], r8
    xor r8d, 0x20
    bts qword [rbx + REGEX_START_BITMAP], r8
    jmp .bfs_pop

.bfs_class:
    movzx r8d, word [r10 + 2]
    shl r8, 5
    add r8, [rbx + REGEX_CLASSES]
    mov r9, [r8 + 0]
    or [rbx + REGEX_START_BITMAP + 0], r9
    mov r9, [r8 + 8]
    or [rbx + REGEX_START_BITMAP + 8], r9
    mov r9, [r8 + 16]
    or [rbx + REGEX_START_BITMAP + 16], r9
    mov r9, [r8 + 24]
    or [rbx + REGEX_START_BITMAP + 24], r9
    jmp .bfs_pop

.bfs_any:
    cmp byte [r10 + 1], 0
    jne .do_req                 ; /s dot matches all 256 bytes -> leave START_NONE
    mov r9, -1
    mov r8, ~0x400              ; all bits except bit 10 ('\n')
    or [rbx + REGEX_START_BITMAP + 0], r8
    or [rbx + REGEX_START_BITMAP + 8], r9
    or [rbx + REGEX_START_BITMAP + 16], r9
    or [rbx + REGEX_START_BITMAP + 24], r9
    jmp .bfs_pop

.bfs_jmp:
    movzx r8d, word [r10 + 2]
    cmp ecx, 255
    jae .do_req
    mov word [r14 + rcx*2], r8w
    inc ecx
    jmp .bfs_pop

.bfs_la:
    mov r8d, dword [r10 + 4]    ; after_pc
    cmp ecx, 255
    jae .do_req
    mov word [r14 + rcx*2], r8w
    inc ecx
    jmp .bfs_pop

.bfs_next:
    lea r8d, [eax + 1]
    cmp ecx, 255
    jae .do_req
    mov word [r14 + rcx*2], r8w
    inc ecx
    jmp .bfs_pop

.bfs_split:
    cmp ecx, 254
    jae .do_req
    movzx r8d, word [r10 + 2]
    mov word [r14 + rcx*2], r8w
    inc ecx
    mov r8d, dword [r10 + 4]
    mov word [r14 + rcx*2], r8w
    inc ecx
    jmp .bfs_pop

.bfs_finish:
    ; Check bitmap is neither all-1s (useless) nor all-0s
    mov rax, [rbx + REGEX_START_BITMAP + 0]
    and rax, [rbx + REGEX_START_BITMAP + 8]
    and rax, [rbx + REGEX_START_BITMAP + 16]
    and rax, [rbx + REGEX_START_BITMAP + 24]
    cmp rax, -1
    je .do_req                  ; all 256 bits set -> leave START_NONE
    mov byte [rbx + REGEX_START_MODE], START_BITMAP

    ; --- 3. Mandatory Spine Walk for REQ_BYTE ---
    ; Walks guaranteed-executed instructions from pc=0 to find a required literal byte,
    ; preferring rare punctuation/newline over space/letters.
.do_req:
    xor ecx, ecx                ; pc = 0
    xor edx, edx                ; steps = 0
    xor r14d, r14d              ; best_score (0=none, 1=ci/space, 2=alnum, 3=rare/punct/nl)
    xor r15d, r15d              ; best_byte (low 8) | (kind << 8)
.req_loop:
    cmp rcx, r13
    jae .req_store
    inc edx
    cmp edx, 128
    ja .req_store
    lea r10, [r12 + rcx*8]
    movzx eax, byte [r10 + 0]

    cmp al, OP_MATCH
    je .req_store
    cmp al, OP_SUB_END
    je .req_store
    cmp al, OP_LIT
    je .req_lit
    cmp al, OP_LIT_CI
    je .req_lit_ci
    cmp al, OP_JMP
    je .req_jmp
    cmp al, OP_SPLIT
    je .req_split
    cmp al, OP_LOOKAHEAD_POS
    je .req_la
    cmp al, OP_LOOKAHEAD_NEG
    je .req_la
    cmp al, OP_LOOKBEHIND_POS
    je .req_la
    cmp al, OP_LOOKBEHIND_NEG
    je .req_la
    cmp al, OP_COND_GROUP
    je .req_store
    ; Any other single-step op (ANY, CLASS, SAVE_*, PROGRESS, ANCHOR_*, WORD_BOUND, BACKREF):
    inc rcx
    jmp .req_loop

.req_lit:
    movzx r8d, byte [r10 + 1]
    ; Score: space (' ') -> 1; ASCII letter/digit -> 2; punctuation/control/newline -> 3
    mov r9d, 3
    cmp r8b, ' '
    jne .rl_chk_an
    mov r9d, 1
    jmp .rl_cmp
.rl_chk_an:
    cmp r8b, '0'
    jb .rl_cmp
    cmp r8b, '9'
    jbe .rl_an
    cmp r8b, 'A'
    jb .rl_cmp
    cmp r8b, 'Z'
    jbe .rl_an
    cmp r8b, 'a'
    jb .rl_cmp
    cmp r8b, 'z'
    ja .rl_cmp
.rl_an:
    mov r9d, 2
.rl_cmp:
    cmp r9d, r14d
    jbe .rl_next
    mov r14d, r9d
    mov r15d, r8d
    or r15d, (1 << 8)           ; kind = 1 (exact)
.rl_next:
    inc rcx
    jmp .req_loop

.req_lit_ci:
    movzx r8d, byte [r10 + 1]
    cmp r14d, 1
    jae .rlci_next
    mov r14d, 1
    mov r15d, r8d
    or r15d, (2 << 8)           ; kind = 2 (ci letter)
.rlci_next:
    inc rcx
    jmp .req_loop

.req_jmp:
    movzx r8d, word [r10 + 2]
    cmp r8, rcx
    jbe .req_store              ; backward jump -> stop
    mov rcx, r8
    jmp .req_loop

.req_la:
    mov r8d, dword [r10 + 4]    ; after_pc
    cmp r8, rcx
    jbe .req_store
    mov rcx, r8
    jmp .req_loop

.req_split:
    ; Sound forward join analysis for OP_SPLIT(t1=arg1, t2=arg2):
    movzx r8d, word [r10 + 2]   ; t1
    mov r9d, dword [r10 + 4]    ; t2
    ; Compute min(t1, t2) in rax, max(t1, t2) in r11
    mov rax, r8
    mov r11, r9
    cmp rax, r11
    jbe .rs_ord
    xchg rax, r11
.rs_ord:
    ; Case A: '+' loop back-edge (min < pc && max > pc) -> max is guaranteed exit!
    cmp rax, rcx
    jae .rs_chk_star
    cmp r11, rcx
    jbe .req_store
    mov rcx, r11
    jmp .req_loop

.rs_chk_star:
    ; Case B: '*' loop (max > pc+1 && code[max-1] == OP_JMP(pc)) -> max is guaranteed exit!
    lea rax, [rcx + 1]
    cmp r11, rax
    jbe .req_store
    cmp r11, r13
    ja .req_store
    lea rax, [r11 - 1]
    cmp byte [r12 + rax*8 + 0], OP_JMP
    jne .req_store
    movzx eax, word [r12 + rax*8 + 2]
    cmp rax, rcx
    jne .rs_chk_alt
    mov rcx, r11
    jmp .req_loop

.rs_chk_alt:
    ; Case C: alternation (t1 == pc+1 && t2 > pc+1 && code[t2-1] == OP_JMP(after) && after >= t2 && after < code_len)
    lea rax, [rcx + 1]
    cmp r8, rax
    jne .req_store
    cmp r9, rax
    jbe .req_store
    cmp r9, r13
    jae .req_store
    lea rax, [r9 - 1]
    cmp byte [r12 + rax*8 + 0], OP_JMP
    jne .req_store
    movzx eax, word [r12 + rax*8 + 2]
    cmp rax, r9
    jb .req_store
    cmp rax, r13
    jae .req_store
    mov rcx, rax
    jmp .req_loop

.req_store:
    test r14d, r14d
    jz .done
    ; If START_MODE is LIT/LIT_CI and best req_byte is the exact same byte as START_BYTE,
    ; skip redundant REQ_BYTE scan because the LIT loop already scans for START_BYTE directly!
    mov al, [rbx + REGEX_START_MODE]
    cmp al, START_LIT
    je .rs_dedup_lit
    cmp al, START_LIT_CI
    je .rs_dedup_ci
    jmp .rs_write
.rs_dedup_lit:
    mov eax, r15d
    shr eax, 8
    cmp al, 1
    jne .rs_write
    cmp r15b, [rbx + REGEX_START_BYTE]
    je .done
    jmp .rs_write
.rs_dedup_ci:
    mov eax, r15d
    shr eax, 8
    cmp al, 2
    jne .rs_write
    cmp r15b, [rbx + REGEX_START_BYTE]
    je .done
.rs_write:
    mov [rbx + REGEX_REQ_BYTE], r15b
    mov eax, r15d
    shr eax, 8
    mov [rbx + REGEX_REQ_KIND], al

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _re_cache_hash(const uint8_t *ptr, uint64_t len, uint32_t fk) -> non-zero uint64_t hash
; Internal only (slot index + prefilter before the exact memcmp), so any
; deterministic mix works: 8 bytes per multiply, byte tail, length folded in.
_re_cache_hash:
    mov rax, 0xcbf29ce484222325
    mov r8, 0x100000001b3
    xor rax, rdx
    imul rax, r8
    mov rcx, rsi
.hq:
    cmp rcx, 8
    jb .ht
    xor rax, [rdi]
    imul rax, r8
    rol rax, 29
    add rdi, 8
    sub rcx, 8
    jmp .hq
.ht:
    test rcx, rcx
    jz .hdone
    movzx r9d, byte [rdi]
    xor rax, r9
    imul rax, r8
    inc rdi
    dec rcx
    jmp .ht
.hdone:
    xor rax, rsi
    imul rax, r8
    or rax, 1                   ; never 0
    ret

; _re_cache_arena_ok() -> eax = 1 (lazy-initializes dedicated static BSS Arena struct)
_re_cache_arena_ok:
    cmp qword [g_re_pool_arena + ARENA_BASE], 0
    jne .ok
    lea rax, [g_re_cache_pool]
    mov [g_re_pool_arena + ARENA_BASE], rax
    mov qword [g_re_pool_arena + ARENA_CAP], RE_CACHE_POOL_CAP
    mov qword [g_re_pool_arena + ARENA_POS], 0
    mov qword [g_re_pool_arena + ARENA_HIGH], 0
.ok:
    mov eax, 1
    ret

; _re_cache_lookup(const uint8_t *ptr, uint64_t len, uint32_t fk)
; -> rax = Regex* on hit (0 on miss), rdx = empty slot ptr if insertable (else 0), rcx = hash
_re_cache_lookup:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; ptr
    mov r13, rsi                ; len
    mov r14d, edx               ; fk

    cmp r13, RE_CACHE_MAX_PAT
    ja .no_slot
    call _re_cache_arena_ok
    test eax, eax
    jz .no_slot

    mov rdi, r12
    mov rsi, r13
    mov edx, r14d
    call _re_cache_hash
    mov r15, rax                ; hash

    mov rbx, r15
    and rbx, RE_CACHE_MASK      ; slot index
    lea r8, [g_re_cache]
    xor r9d, r9d                ; probes = 0
.probe:
    cmp r9d, RE_CACHE_SLOTS
    jae .no_slot_h
    mov rax, rbx
    shl rax, 5                  ; * 32
    lea r10, [r8 + rax]         ; slot ptr
    mov r11, [r10 + RCS_HASH]
    test r11, r11
    jz .empty_slot
    cmp r11, r15
    jne .next_slot
    cmp dword [r10 + RCS_LEN], r13d
    jne .next_slot
    cmp dword [r10 + RCS_FK], r14d
    jne .next_slot
    ; Verify exact pattern bytes
    push r8
    push r9
    push r10
    sub rsp, 8
    mov rdi, [r10 + RCS_PAT]
    mov rsi, r12
    mov rdx, r13
    call rt_memcmp
    add rsp, 8
    pop r10
    pop r9
    pop r8
    test eax, eax
    jnz .next_slot
    ; HIT!
    mov rax, [r10 + RCS_RE]
    xor edx, edx
    mov rcx, r15
    jmp .ret
.next_slot:
    inc rbx
    and rbx, RE_CACHE_MASK
    inc r9d
    jmp .probe
.empty_slot:
    xor eax, eax
    mov rdx, r10
    cmp qword [g_re_cache_cnt], RE_CACHE_MAX
    jb .ret_miss
    xor edx, edx                ; cache full -> don't insert
.ret_miss:
    mov rcx, r15
    jmp .ret
.no_slot_h:
    xor eax, eax
    xor edx, edx
    mov rcx, r15
    jmp .ret
.no_slot:
    xor eax, eax
    xor edx, edx
    xor ecx, ecx
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _re_cache_store(void *slot, uint64_t hash, const uint8_t *pat, uint64_t len, uint32_t fk, Regex *re)
_re_cache_store:
    test rdi, rdi
    jz .done
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; slot
    mov r12, rsi                ; hash
    mov r13, rdx                ; pat
    mov r14, rcx                ; len
    mov r15d, r8d               ; fk
    push r9                     ; re
    sub rsp, 8                  ; keep 16-byte stack alignment (5+1=6 pushes -> %16==8, +8 -> %16==0!)

    lea rdi, [g_re_pool_arena]
    mov rsi, r14
    test rsi, rsi
    jnz .alloc_pat
    mov esi, 1
.alloc_pat:
    call arena_alloc
    add rsp, 8
    pop r9
    test rax, rax
    jz .pop_done
    mov [rbx + RCS_PAT], rax
    test r14, r14
    jz .fill_slot
    push r9
    sub rsp, 8
    mov rdi, rax
    mov rsi, r13
    mov rdx, r14
    call rt_memcpy
    add rsp, 8
    pop r9
.fill_slot:
    mov dword [rbx + RCS_LEN], r14d
    mov dword [rbx + RCS_FK], r15d
    mov [rbx + RCS_RE], r9
    mov [rbx + RCS_HASH], r12
    inc qword [g_re_cache_cnt]
.pop_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.done:
    ret

; ============================================================================
; Public Compile APIs: regex_compile_raw & regex_compile
; ============================================================================

; Internal: _regex_compile_raw_arena(const uint8_t *pat, uint64_t len, uint64_t flags, Arena *arena) -> Regex* or NULL
_regex_compile_raw_arena:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, C_STATE_SIZE       ; 5 pushes (40) + 96 = 136 (+8=144, 16-aligned!)
    mov rbx, rsp
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx                ; target Arena*

    mov rdi, rbx
    xor esi, esi
    mov rdx, C_STATE_SIZE
    call rt_memset

    mov [rbx + C_PAT], r12
    mov [rbx + C_LEN], r13
    mov [rbx + C_FLAGS], r14

    lea rax, [g_comp_code]
    mov [rbx + C_CODE], rax

    lea rax, [g_comp_classes]
    mov [rbx + C_CLASSES], rax

    ; Emit SAVE_START 0, parse_alt, SAVE_END 0, OP_MATCH
    mov rdi, rbx
    mov esi, OP_SAVE_START
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov rdi, rbx
    call _c_parse_alt

    cmp qword [rbx + C_ERR], 0
    jne .fail
    ; Check all pattern consumed
    mov rdi, rbx
    call _c_skip_x
    mov rax, [rbx + C_POS]
    cmp rax, [rbx + C_LEN]
    jne .fail

    mov rdi, rbx
    mov esi, OP_SAVE_END
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    mov rdi, rbx
    mov esi, OP_MATCH
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call _c_emit

    cmp qword [rbx + C_ERR], 0
    jne .fail

    ; Pack final Regex struct with exact shrink-to-fit arena copies of code & classes
    mov rdi, r15
    mov rsi, REGEX_SIZE
    call arena_alloc
    test rax, rax
    jz .fail
    mov r12, rax                ; Regex*

    mov rdi, r15
    mov rsi, [rbx + C_CODE_LEN]
    shl rsi, 3
    call arena_alloc
    test rax, rax
    jz .fail
    mov [r12 + REGEX_CODE], rax
    mov rdi, rax
    mov rsi, [rbx + C_CODE]
    mov rdx, [rbx + C_CODE_LEN]
    shl rdx, 3
    call rt_memcpy

    mov rcx, [rbx + C_CLASS_CNT]
    mov qword [r12 + REGEX_CLASSES], 0
    test rcx, rcx
    jz .no_cls_cp
    mov rdi, r15
    mov rsi, rcx
    shl rsi, 5
    call arena_alloc
    test rax, rax
    jz .fail
    mov [r12 + REGEX_CLASSES], rax
    mov rdi, rax
    mov rsi, [rbx + C_CLASSES]
    mov rdx, [rbx + C_CLASS_CNT]
    shl rdx, 5
    call rt_memcpy
.no_cls_cp:
    mov rcx, [rbx + C_CODE_LEN]
    mov [r12 + REGEX_CODE_LEN], rcx
    mov rcx, [rbx + C_CLASS_CNT]
    mov [r12 + REGEX_CLASS_CNT], rcx
    mov rcx, [rbx + C_NUM_GROUPS]
    mov [r12 + REGEX_NUM_GROUPS], rcx
    mov rcx, [rbx + C_FLAGS]
    mov [r12 + REGEX_FLAGS], rcx
    mov rcx, [rbx + C_PROG_CNT]
    cmp rcx, MAX_PROG_SLOTS
    jbe .prog_ok
    mov ecx, MAX_PROG_SLOTS
.prog_ok:
    mov [r12 + REGEX_PROG_CNT], rcx

    ; Compute static prefilter hints (START_MODE, PFX_BYTES, START_BITMAP, REQ_BYTE)
    mov rdi, r12
    call _re_analyze

    ; Build SPLIT branch-prune table (marks prunable SPLITs via aux)
    mov rdi, r12
    mov rsi, r15
    call _re_build_prune

    mov rax, r12
    add rsp, C_STATE_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov qword [wp_errno], WP_ERR_REGEX
    xor eax, eax
    add rsp, C_STATE_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global regex_compile_raw
; regex_compile_raw(const uint8_t *pat, uint64_t len, uint64_t flags) -> Regex* or NULL
regex_compile_raw:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; pat
    mov r13, rsi                ; len
    mov r14, rdx                ; flags

    ; Fast cache lookup (fk = flags)
    call _re_cache_lookup
    test rax, rax
    jnz .hit
    mov rbx, rdx                ; slot (or 0)
    mov r15, rcx                ; hash

    mov rdi, r12
    mov rsi, r13
    mov rdx, r14
    lea rcx, [g_arena_req]
    test rbx, rbx
    jz .do_comp
    lea rcx, [g_re_pool_arena]
.do_comp:
    call _regex_compile_raw_arena
    test rax, rax
    jnz .compiled_ok
    ; If dedicated cache pool filled up, retry cleanly in g_arena_req
    test rbx, rbx
    jz .hit
    xor ebx, ebx
    mov rdi, r12
    mov rsi, r13
    mov rdx, r14
    lea rcx, [g_arena_req]
    call _regex_compile_raw_arena
    test rax, rax
    jz .hit
.compiled_ok:
    test rbx, rbx
    jz .hit
    push rax
    sub rsp, 8
    mov rdi, rbx                ; slot
    mov rsi, r15                ; hash
    mov rdx, r12                ; pat
    mov rcx, r13                ; len
    mov r8d, r14d               ; fk = flags
    mov r9, rax                 ; Regex*
    call _re_cache_store
    add rsp, 8
    pop rax
.hit:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global regex_compile
; regex_compile(const Str *pattern_with_delims) -> Regex* or NULL
regex_compile:
    test rdi, rdi
    jz .fail
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [rsp+0]=orig_ptr, [rsp+8]=orig_len, [rsp+16]=slot, [rsp+24]=hash
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    mov [rsp + 0], r8
    mov [rsp + 8], r9

    ; Fast cache lookup on raw delimited pattern string (fk = 0x10000)
    mov rdi, r8
    mov rsi, r9
    mov edx, 0x10000
    call _re_cache_lookup
    test rax, rax
    jnz .cache_hit
    mov [rsp + 16], rdx         ; slot (or 0)
    mov [rsp + 24], rcx         ; hash

    mov r8, [rsp + 0]
    mov r9, [rsp + 8]
    xor ecx, ecx
    ; Skip leading whitespace
.ws:
    cmp rcx, r9
    jae .fail_pop
    mov al, [r8 + rcx]
    cmp al, ' '
    je .wsi
    cmp al, 9
    je .wsi
    cmp al, 10
    je .wsi
    cmp al, 13
    je .wsi
    jmp .delim
.wsi:
    inc rcx
    jmp .ws
.delim:
    ; Validate delimiter (not alphanumeric, not backslash)
    cmp al, '\'
    je .fail_pop
    cmp al, '0'
    jb .delim_ok
    cmp al, '9'
    jbe .fail_pop
    cmp al, 'A'
    jb .delim_ok
    cmp al, 'Z'
    jbe .fail_pop
    cmp al, 'a'
    jb .delim_ok
    cmp al, 'z'
    jbe .fail_pop
.delim_ok:
    mov r10b, al                ; open delim
    mov r11b, al                ; close delim
    xor edx, edx                ; is_paired = 0
    cmp al, '('
    jne .d1
    mov r11b, ')'
    mov edx, 1
    jmp .scan
.d1:
    cmp al, '['
    jne .d2
    mov r11b, ']'
    mov edx, 1
    jmp .scan
.d2:
    cmp al, '{'
    jne .d3
    mov r11b, '}'
    mov edx, 1
    jmp .scan
.d3:
    cmp al, '<'
    jne .scan
    mov r11b, '>'
    mov edx, 1

.scan:
    inc rcx
    mov rbx, rcx                ; body_start
    mov r12d, 1                 ; pair depth
.sloop:
    cmp rcx, r9
    jae .fail_pop               ; missing closing delimiter!
    mov al, [r8 + rcx]
    cmp al, '\'
    jne .chk_pair
    add rcx, 2
    jmp .sloop
.chk_pair:
    test edx, edx
    jz .chk_close
    cmp al, r10b
    jne .chk_close
    inc r12d
    inc rcx
    jmp .sloop
.chk_close:
    cmp al, r11b
    jne .snext
    dec r12d
    jz .found_close
.snext:
    inc rcx
    jmp .sloop

.found_close:
    mov r12, rcx                ; body_end
    inc rcx                     ; flags start
    xor r13d, r13d              ; flags = 0
.floop:
    cmp rcx, r9
    jae .compile
    mov al, [r8 + rcx]
    inc rcx
    cmp al, 'i'
    je .fi
    cmp al, 's'
    je .fs
    cmp al, 'm'
    je .fm
    cmp al, 'U'
    je .fU
    cmp al, 'x'
    je .fx
    cmp al, 'e'
    je .floop                   ; accepted, handled by regex_replace_cb
    cmp al, ' '
    je .floop
    cmp al, 10
    je .floop
    cmp al, 13
    je .floop
    jmp .floop
.fi: or r13, REGEX_FLAG_I
    jmp .floop
.fs: or r13, REGEX_FLAG_S
    jmp .floop
.fm: or r13, REGEX_FLAG_M
    jmp .floop
.fU: or r13, REGEX_FLAG_U
    jmp .floop
.fx: or r13, REGEX_FLAG_X
    jmp .floop

.compile:
    ; Unescape escaped closing delimiter (e.g. \/ inside /.../) into a temp buffer
    mov rdi, r12
    sub rdi, rbx
    push r8
    push r11
    push r12
    sub rsp, 8
    inc rdi
    call req_alloc
    add rsp, 8
    pop r12
    pop r11
    pop r8
    test rax, rax
    jz .fail_pop
    mov rdi, rax                ; dst
    xor rdx, rdx                ; dst_len
    mov rcx, rbx
.unesc:
    cmp rcx, r12
    jae .do_comp
    mov al, [r8 + rcx]
    cmp al, '\'
    jne .uput
    lea rsi, [rcx + 1]
    cmp rsi, r12
    jae .uput
    mov sil, [r8 + rcx + 1]
    cmp sil, r11b
    jne .uput_both
    cmp r11b, '|'
    je .uput_both
    cmp r11b, '{'
    je .uput_both
    cmp r11b, '}'
    je .uput_both
    cmp r11b, '('
    je .uput_both
    cmp r11b, ')'
    je .uput_both
    cmp r11b, '['
    je .uput_both
    cmp r11b, ']'
    je .uput_both
    mov [rdi + rdx], sil
    inc rdx
    add rcx, 2
    jmp .unesc
.uput_both:
    mov [rdi + rdx], al
    inc rdx
    mov [rdi + rdx], sil
    inc rdx
    add rcx, 2
    jmp .unesc
.uput:
    mov [rdi + rdx], al
    inc rdx
    inc rcx
    jmp .unesc

.do_comp:
    ; Save unescaped ptr/len in r14/r15 in case pool fills and we retry in g_arena_req
    mov r14, rdi                ; unescaped ptr
    mov r15, rdx                ; unescaped len
    mov rsi, rdx                ; unescaped len
    mov rdx, r13                ; flags
    lea rcx, [g_arena_req]
    cmp qword [rsp + 16], 0
    je .call_comp
    lea rcx, [g_re_pool_arena]
.call_comp:
    call _regex_compile_raw_arena
    test rax, rax
    jnz .comp_ok
    cmp qword [rsp + 16], 0
    je .cache_hit
    mov qword [rsp + 16], 0
    mov rdi, r14
    mov rsi, r15
    mov rdx, r13
    lea rcx, [g_arena_req]
    call _regex_compile_raw_arena
    test rax, rax
    jz .cache_hit
.comp_ok:
    mov r14, rax                ; Regex*
    mov rdi, [rsp + 16]         ; slot
    test rdi, rdi
    jz .ret_r14
    mov rsi, [rsp + 24]         ; hash
    mov rdx, [rsp + 0]          ; orig_ptr
    mov rcx, [rsp + 8]          ; orig_len
    mov r8d, 0x10000            ; fk
    mov r9, r14                 ; Regex*
    call _re_cache_store
.ret_r14:
    mov rax, r14
.cache_hit:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.fail_pop:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.fail:
    mov qword [wp_errno], WP_ERR_REGEX
    xor eax, eax
    ret

; ============================================================================
; Backtracking NFA Virtual Machine
; ============================================================================
; Helper: _is_word_char(al) -> eax = 1 if [A-Za-z0-9_], else 0
_is_word_char:
    cmp al, '0'
    jb .no
    cmp al, '9'
    jbe .yes
    cmp al, 'A'
    jb .no
    cmp al, 'Z'
    jbe .yes
    cmp al, '_'
    je .yes
    cmp al, 'a'
    jb .no
    cmp al, 'z'
    jbe .yes
.no:
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

; Internal VM execution:
; _vm_exec(Regex *re, uint64_t start_pc, const uint8_t *subj, uint64_t slen,
;          uint64_t start_pos, int64_t *caps) -> 1 if matched, 0 if failed
; Uses arena-allocated choice & undo stacks (each choice=16B, each undo=16B)
_vm_exec:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    sub rsp, 320                ; local vars + prog_pos[32] (256B) + 64B state (6 pushes + 320 = 368, +8=376? Wait: 6*8=48, +8=56, +312=368! Use sub rsp, 312!)
    ; Let's verify: entry rsp%16==8. 6 pushes -> rsp%16==8. sub rsp, 312 -> 312%16==8 -> rsp%16==0! Exact!
    add rsp, 8                  ; net sub = 312
    ; Stack layout:
    ; [rsp + 0]   = Regex* re
    ; [rsp + 8]   = subj ptr
    ; [rsp + 16]  = slen
    ; [rsp + 24]  = caps ptr (int64_t[64]: start0, end0, start1, end1, ...)
    ; [rsp + 32]  = choice_stack ptr
    ; [rsp + 40]  = undo_stack ptr
    ; [rsp + 48]  = steps remaining
    ; [rsp + 56]  = prog_pos[32] (256 bytes: offsets 56..311)
    mov [rsp + 0], rdi
    mov [rsp + 8], rdx
    mov [rsp + 16], rcx
    mov [rsp + 24], r9
    mov r12, rsi                ; pc = start_pc
    mov r13, r8                 ; pos = start_pos

    ; Initialize ONLY prog_pos[0..prog_cnt-1] = -1 (skip completely when prog_cnt == 0!)
    mov rcx, [rdi + REGEX_PROG_CNT]
    test rcx, rcx
    jz .prog_done
    lea rdi, [rsp + 56]
    mov rax, -1
    cld
    rep stosq
.prog_done:

    ; Use depth-indexed static BSS choice & undo stacks (zero arena allocation per match!)
    mov rax, [g_vm_depth]
    cmp rax, VM_MAX_DEPTH
    jae .vm_fail_nod
    inc qword [g_vm_depth]
    imul rcx, rax, (VM_CHOICES_PER * 16)
    lea rdx, [g_vm_choices]
    add rdx, rcx
    mov [rsp + 32], rdx

    imul rcx, rax, (VM_UNDOS_PER * 16)
    lea rdx, [g_vm_undos]
    add rdx, rcx
    mov [rsp + 40], rdx

    mov qword [rsp + 48], MAX_VM_STEPS
    xor r14d, r14d              ; choice_top = 0
    xor r15d, r15d              ; undo_top = 0
    mov rax, [rsp + 0]
    test qword [rax + REGEX_FLAGS], REGEX_FLAG_ERE
    jz .not_ere_init
    mov qword [g_ere_best_flag], 0
.not_ere_init:
    mov rbx, [rax + REGEX_CODE] ; rbx = code base
    mov rbp, [rsp + 8]          ; rbp = subj base

.step:
    dec qword [rsp + 48]
    jz .vm_fail
    lea r8, [rbx + r12*8]       ; inst*
    movzx eax, byte [r8 + 0]    ; op
    cmp eax, 24
    jae .backtrack
    lea r9, [.jt]
    movsxd rax, dword [r9 + rax*4]
    add rax, r9
    jmp rax

.op_lit:
    cmp r13, [rsp + 16]
    jae .backtrack
    mov dl, [r8 + 1]
    cmp [rbp + r13], dl
    jne .backtrack
    inc r13
    inc r12
    jmp .step

.op_lit_ci:
    cmp r13, [rsp + 16]
    jae .backtrack
    mov dl, [rbp + r13]
    or dl, 0x20                 ; exact for ASCII letters (aux is always 'a'..'z')
    cmp dl, [r8 + 1]
    jne .backtrack
    inc r13
    inc r12
    jmp .step

.op_any:
    cmp r13, [rsp + 16]
    jae .backtrack
    cmp byte [r8 + 1], 0
    jne .any_ok
    cmp byte [rbp + r13], 10
    je .backtrack
.any_ok:
    inc r13
    inc r12
    jmp .step

.op_class:
    cmp r13, [rsp + 16]
    jae .backtrack
    movzx ecx, word [r8 + 2]
    shl rcx, 5
    mov r9, [rsp + 0]
    add rcx, [r9 + REGEX_CLASSES]
    movzx eax, byte [rbp + r13]
    mov edx, eax
    shr edx, 3
    and eax, 7
    movzx r10d, byte [rcx + rdx]
    bt r10d, eax
    jnc .backtrack
    inc r13
    inc r12
    jmp .step

.op_bol:
    test r13, r13
    jz .adv_pc
    cmp byte [r8 + 1], 0
    je .backtrack
    cmp byte [rbp + r13 - 1], 10
    jne .backtrack
    jmp .adv_pc

.op_eol:
    mov r9, [rsp + 16]
    cmp r13, r9
    je .adv_pc
    cmp byte [r8 + 1], 0
    jne .eol_m
    ; Non-multiline $: also matches right before final '\n'
    lea r10, [r13 + 1]
    cmp r10, r9
    jne .backtrack
    cmp byte [rbp + r13], 10
    jne .backtrack
    jmp .adv_pc
.eol_m:
    cmp byte [rbp + r13], 10
    jne .backtrack
    jmp .adv_pc

.op_bos:
    test r13, r13
    jnz .backtrack
    jmp .adv_pc

.op_eos:
    cmp r13, [rsp + 16]
    jne .backtrack
    jmp .adv_pc

.op_eos_nl:
    mov r9, [rsp + 16]
    cmp r13, r9
    je .adv_pc
    lea r10, [r13 + 1]
    cmp r10, r9
    jne .backtrack
    cmp byte [rbp + r13], 10
    jne .backtrack
    jmp .adv_pc

.op_wb:
    xor r9d, r9d                ; left_is_w
    test r13, r13
    jz .wb_r
    mov al, [rbp + r13 - 1]
    call _is_word_char
    mov r9d, eax
.wb_r:
    xor r10d, r10d              ; right_is_w
    cmp r13, [rsp + 16]
    jae .wb_cmp
    mov al, [rbp + r13]
    call _is_word_char
    mov r10d, eax
.wb_cmp:
    cmp r9d, r10d
    je .backtrack
    jmp .adv_pc

.op_nwb:
    xor r9d, r9d
    test r13, r13
    jz .nwb_r
    mov al, [rbp + r13 - 1]
    call _is_word_char
    mov r9d, eax
.nwb_r:
    xor r10d, r10d
    cmp r13, [rsp + 16]
    jae .nwb_cmp
    mov al, [rbp + r13]
    call _is_word_char
    mov r10d, eax
.nwb_cmp:
    cmp r9d, r10d
    jne .backtrack
    jmp .adv_pc

.op_save_start:
    movzx ecx, byte [r8 + 1]    ; grp
    cmp ecx, REGEX_MAX_GROUPS
    jae .adv_pc
    shl ecx, 1                  ; slot = grp * 2 (0..63)
    mov r9, [rsp + 24]          ; caps
    cmp r15, 4096
    jae .ss_set1
    mov r10, [rsp + 40]         ; undo_stack
    mov r11, r15
    shl r11, 4
    mov qword [r10 + r11 + 0], rcx
    mov rax, [r9 + rcx*8]
    mov [r10 + r11 + 8], rax
    inc r15
.ss_set1:
    mov [r9 + rcx*8], r13
    ; Reset end slot (slot + 1) to -1 so in-progress group is never seen as start > end
    inc ecx
    cmp r15, 4096
    jae .ss_set2
    mov r10, [rsp + 40]
    mov r11, r15
    shl r11, 4
    mov qword [r10 + r11 + 0], rcx
    mov rax, [r9 + rcx*8]
    mov [r10 + r11 + 8], rax
    inc r15
.ss_set2:
    mov qword [r9 + rcx*8], -1
    jmp .adv_pc
.op_save_end:
    movzx ecx, byte [r8 + 1]
    cmp ecx, REGEX_MAX_GROUPS
    jae .adv_pc
    shl ecx, 1
    inc ecx                     ; slot = grp * 2 + 1
.do_save_cap:
    mov r9, [rsp + 24]          ; caps
    ; Push undo entry (slot in 0..63) if space
    cmp r15, 4096
    jae .sc_set
    mov r10, [rsp + 40]         ; undo_stack
    mov r11, r15
    shl r11, 4
    mov qword [r10 + r11 + 0], rcx
    mov rax, [r9 + rcx*8]
    mov [r10 + r11 + 8], rax
    inc r15
.sc_set:
    mov [r9 + rcx*8], r13
    jmp .adv_pc

.op_progress:
    movzx ecx, byte [r8 + 1]    ; slot 0..31
    lea r9, [rsp + 56]
    cmp [r9 + rcx*8], r13
    je .backtrack               ; zero-width loop detected -> break!
    ; Push undo entry (slot + 64 -> identifies prog_pos)
    cmp r15, 4096
    jae .pr_set
    mov r10, [rsp + 40]
    mov r11, r15
    shl r11, 4
    lea rax, [rcx + 64]
    mov [r10 + r11 + 0], rax
    mov rax, [r9 + rcx*8]
    mov [r10 + r11 + 8], rax
    inc r15
.pr_set:
    mov [r9 + rcx*8], r13
    jmp .adv_pc

.op_jmp:
    movzx r12d, word [r8 + 2]
    jmp .step

.op_split:
    movzx eax, byte [r8 + 1]
    test eax, eax
    jnz .sp_prune
.sp_push:
    ; Push choice (pc = arg2, pos = r13, undo_top = r15)
    cmp r14, 2048
    jae .sp_go1
    mov r10, [rsp + 32]
    mov r11, r14
    shl r11, 4
    mov eax, dword [r8 + 4]     ; arg2
    mov dword [r10 + r11 + 0], eax
    mov dword [r10 + r11 + 4], r13d
    mov qword [r10 + r11 + 8], r15
    inc r14
.sp_go1:
    movzx r12d, word [r8 + 2]   ; arg1
    jmp .step

.sp_prune:
    ; Preferred branch provably fails at this byte? Then skip straight to arg2,
    ; charging exactly the steps the slow path would spend. Only when no
    ; choice/undo push in that exploration could hit a stack cap.
    cmp r13, [rsp + 16]
    jae .sp_push
    mov r9, [rsp + 0]
    mov r9, [r9 + REGEX_PRUNE_TAB]
    dec eax
    imul eax, eax, PRUNE_SIZE
    add r9, rax
    movzx ecx, byte [rbp + r13]
    mov edx, ecx
    shr edx, 3
    and ecx, 7
    movzx r10d, byte [r9 + rdx]
    bt r10d, ecx
    jc .sp_push
    movzx eax, word [r9 + 36]   ; nsplit
    add rax, r14
    cmp rax, 2046
    ja .sp_push
    movzx eax, word [r9 + 38]   ; nsave
    add rax, r15
    cmp rax, 4095
    ja .sp_push
    mov eax, [r9 + 32]          ; K
    cmp [rsp + 48], rax
    jbe .sp_push
    sub [rsp + 48], rax
    mov r12d, dword [r8 + 4]    ; resume at arg2
    jmp .step

.op_backref:
    movzx ecx, byte [r8 + 1]    ; group 1..31
    cmp ecx, REGEX_MAX_GROUPS
    jae .backtrack
    mov r9, [rsp + 24]
    shl ecx, 1
    mov r10, [r9 + rcx*8]       ; start
    mov r11, [r9 + rcx*8 + 8]   ; end
    test r10, r10
    js .backtrack
    test r11, r11
    js .backtrack
    cmp r11, r10
    jb .backtrack
    sub r11, r10                ; glen
    mov rax, r13
    add rax, r11
    jc .backtrack
    cmp rax, [rsp + 16]
    ja .backtrack
    movzx edx, word [r8 + 2]    ; ci flag
    xor ecx, ecx
.br_loop:
    cmp rcx, r11
    jae .br_ok
    lea rax, [r10 + rcx]
    mov al, [rbp + rax]
    lea rsi, [r13 + rcx]
    mov sil, [rbp + rsi]
    test edx, edx
    jz .br_cmp
    cmp al, 'A'
    jb .b1
    cmp al, 'Z'
    ja .b1
    add al, 32
.b1:
    cmp sil, 'A'
    jb .br_cmp
    cmp sil, 'Z'
    ja .br_cmp
    add sil, 32
.br_cmp:
    cmp al, sil
    jne .backtrack
    inc rcx
    jmp .br_loop
.br_ok:
    add r13, r11
    jmp .adv_pc

.op_cond:
    movzx ecx, byte [r8 + 1]    ; grp
    cmp ecx, REGEX_MAX_GROUPS
    jae .cond_no
    mov r9, [rsp + 24]
    shl ecx, 1
    cmp qword [r9 + rcx*8], 0
    jl .cond_no
    cmp qword [r9 + rcx*8 + 8], 0
    jl .cond_no
    movzx r12d, word [r8 + 2]   ; yes_pc
    jmp .step
.cond_no:
    mov r12d, dword [r8 + 4]    ; no_pc
    jmp .step

.op_la_pos:
    movzx esi, word [r8 + 2]
    mov rdi, r13
    call .la_quick
    cmp eax, 2
    je .la_pos_full
    test eax, eax
    jz .backtrack
    mov r12d, dword [r8 + 4]
    jmp .step
.la_pos_full:
    mov rdi, [rsp + 0]
    movzx esi, word [r8 + 2]    ; inner_start
    mov rdx, rbp
    mov rcx, [rsp + 16]
    mov r8, r13
    mov r9, [rsp + 24]
    push r12
    sub rsp, 8
    call _vm_exec
    add rsp, 8
    pop r12
    test eax, eax
    jz .backtrack
    lea r8, [rbx + r12*8]
    mov r12d, dword [r8 + 4]    ; after_pc
    jmp .step

.op_la_neg:
    movzx esi, word [r8 + 2]
    mov rdi, r13
    call .la_quick
    cmp eax, 2
    je .la_neg_full
    test eax, eax
    jnz .backtrack
    mov r12d, dword [r8 + 4]
    jmp .step
.la_neg_full:
    mov rdi, [rsp + 0]
    movzx esi, word [r8 + 2]
    mov rdx, rbp
    mov rcx, [rsp + 16]
    mov r8, r13
    mov r9, [rsp + 24]
    push r12
    sub rsp, 8
    call _vm_exec
    add rsp, 8
    pop r12
    test eax, eax
    jnz .backtrack
    lea r8, [rbx + r12*8]
    mov r12d, dword [r8 + 4]
    jmp .step

.op_lb_pos:
    movzx eax, byte [r8 + 1]    ; fixed len
    cmp r13, rax
    jb .backtrack
    movzx esi, word [r8 + 2]
    mov rdi, r13
    sub rdi, rax
    call .la_quick
    cmp eax, 2
    je .lb_pos_full
    test eax, eax
    jz .backtrack
    mov r12d, dword [r8 + 4]
    jmp .step
.lb_pos_full:
    movzx eax, byte [r8 + 1]
    mov rdi, [rsp + 0]
    movzx esi, word [r8 + 2]
    mov rdx, rbp
    mov rcx, [rsp + 16]
    mov r8, r13
    sub r8, rax                 ; pos - fixed_len
    mov r9, [rsp + 24]
    push r12
    sub rsp, 8
    call _vm_exec
    add rsp, 8
    pop r12
    test eax, eax
    jz .backtrack
    lea r8, [rbx + r12*8]
    mov r12d, dword [r8 + 4]
    jmp .step

.op_lb_neg:
    movzx eax, byte [r8 + 1]    ; fixed len
    cmp r13, rax
    jb .lbn_pass                ; not enough chars behind -> negative lookbehind succeeds!
    movzx esi, word [r8 + 2]
    mov rdi, r13
    sub rdi, rax
    call .la_quick
    cmp eax, 2
    je .lb_neg_full
    test eax, eax
    jnz .backtrack
    jmp .lbn_pass
.lb_neg_full:
    movzx eax, byte [r8 + 1]
    mov rdi, [rsp + 0]
    movzx esi, word [r8 + 2]
    mov rdx, rbp
    mov rcx, [rsp + 16]
    mov r8, r13
    sub r8, rax
    mov r9, [rsp + 24]
    push r12
    sub rsp, 8
    call _vm_exec
    add rsp, 8
    pop r12
    test eax, eax
    jnz .backtrack
    lea r8, [rbx + r12*8]
.lbn_pass:
    mov r12d, dword [r8 + 4]
    jmp .step

.adv_pc:
    inc r12
    jmp .step

; Local: exact quick evaluation of a lookaround body without recursing.
; in:  esi = inner start pc, rdi = start pos.  Clobbers rax, rcx, rdx, rsi, rdi, r9, r10, r11.
; out: eax = 1 body reaches SUB_END through LIT/LIT_CI/CLASS only (inner VM returns 1),
;      eax = 0 one of those fails before any choice point (inner VM returns 0),
;      eax = 2 undecided (other op first, ERE mode, or at depth cap): do the full call.
; The recursive call has its own step budget and no SAVE ops run here, so the
; outer VM state is the same either way.
.la_quick:
    mov r9, [rsp + 8]           ; Regex* (caller frame: +8 for return address)
    mov r11, [rsp + 8 + 16]     ; slen
    test qword [r9 + REGEX_FLAGS], REGEX_FLAG_ERE
    jnz .lq_unk
    cmp qword [g_vm_depth], VM_MAX_DEPTH
    jae .lq_unk
.lq_loop:
    lea r10, [rbx + rsi*8]
    movzx eax, byte [r10]
    cmp eax, OP_SUB_END
    je .lq_yes
    cmp eax, OP_LIT
    je .lq_lit
    cmp eax, OP_LIT_CI
    je .lq_litci
    cmp eax, OP_CLASS
    je .lq_class
.lq_unk:
    mov eax, 2
    ret
.lq_lit:
    cmp rdi, r11
    jae .lq_no
    mov al, [r10 + 1]
    cmp [rbp + rdi], al
    jne .lq_no
    inc rdi
    inc esi
    jmp .lq_loop
.lq_litci:
    cmp rdi, r11
    jae .lq_no
    mov al, [rbp + rdi]
    or al, 0x20
    cmp al, [r10 + 1]
    jne .lq_no
    inc rdi
    inc esi
    jmp .lq_loop
.lq_class:
    cmp rdi, r11
    jae .lq_no
    movzx ecx, word [r10 + 2]
    shl rcx, 5
    add rcx, [r9 + REGEX_CLASSES]
    movzx eax, byte [rbp + rdi]
    mov edx, eax
    shr edx, 3
    and eax, 7
    movzx edx, byte [rcx + rdx]
    bt edx, eax
    jnc .lq_no
    inc rdi
    inc esi
    jmp .lq_loop
.lq_yes:
    mov eax, 1
    ret
.lq_no:
    xor eax, eax
    ret

.backtrack:
    test r14, r14
    jz .vm_fail
    dec r14
    mov r10, [rsp + 32]         ; choice_stack
    mov r11, r14
    shl r11, 4
    mov r12d, dword [r10 + r11 + 0] ; saved pc
    mov r13d, dword [r10 + r11 + 4] ; saved pos
    mov rcx, [r10 + r11 + 8]        ; saved undo_top

    ; Rollback undo_stack down to rcx
    mov r8, [rsp + 40]          ; undo_stack
    mov r9, [rsp + 24]          ; caps
    lea rdx, [rsp + 56]         ; prog_pos
.undo_loop:
    cmp r15, rcx
    jbe .step
    dec r15
    mov r11, r15
    shl r11, 4
    mov rax, [r8 + r11 + 0]     ; slot
    mov rsi, [r8 + r11 + 8]     ; old_val
    cmp rax, 64
    jae .undo_prog
    mov [r9 + rax*8], rsi
    jmp .undo_loop
.undo_prog:
    sub rax, 64
    mov [rdx + rax*8], rsi
    jmp .undo_loop

.vm_ok:
    mov rax, [rsp + 0]
    test qword [rax + REGEX_FLAGS], REGEX_FLAG_ERE
    jz .vm_ok_ret
    ; POSIX ERE leftmost-longest: compare caps against g_ere_best_caps and keep backtracking!
    mov r9, [rsp + 24]          ; cur caps
    lea r10, [g_ere_best_caps]
    mov rcx, [rax + REGEX_NUM_GROUPS]
    cmp qword [g_ere_best_flag], 0
    je .ere_copy_best
    ; Compare group g = 0..num_groups by length (longest wins!)
    xor edx, edx
.ere_cmp_g:
    cmp rdx, rcx
    ja .backtrack               ; all equal -> keep earlier best
    mov rax, rdx
    shl rax, 1
    ; new_len in rsi (-1 if unset)
    mov r8, [r9 + rax*8]
    mov r11, [r9 + rax*8 + 8]
    mov rsi, -1
    test r8, r8
    js .ere_have_nl
    test r11, r11
    js .ere_have_nl
    cmp r11, r8
    jb .ere_have_nl
    mov rsi, r11
    sub rsi, r8
.ere_have_nl:
    ; best_len in rdi (-1 if unset)
    mov r8, [r10 + rax*8]
    mov r11, [r10 + rax*8 + 8]
    mov rdi, -1
    test r8, r8
    js .ere_have_bl
    test r11, r11
    js .ere_have_bl
    cmp r11, r8
    jb .ere_have_bl
    mov rdi, r11
    sub rdi, r8
.ere_have_bl:
    cmp rsi, rdi
    jg .ere_copy_best
    jl .backtrack
    inc rdx
    jmp .ere_cmp_g
.ere_copy_best:
    mov qword [g_ere_best_flag], 1
    lea rdx, [rcx + 1]
    shl rdx, 1                  ; qwords = (num_groups + 1) * 2
    xor eax, eax
.ere_cp:
    cmp rax, rdx
    jae .backtrack
    mov r8, [r9 + rax*8]
    mov [r10 + rax*8], r8
    inc rax
    jmp .ere_cp

.vm_ok_ret:
    dec qword [g_vm_depth]
    mov eax, 1
    add rsp, 312
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.vm_fail:
    mov rax, [rsp + 0]
    test qword [rax + REGEX_FLAGS], REGEX_FLAG_ERE
    jz .vm_fail_real
    cmp qword [g_ere_best_flag], 0
    je .vm_fail_real
    ; Restore winning POSIX ERE captures into caps and return 1!
    mov r9, [rsp + 24]
    lea r10, [g_ere_best_caps]
    mov rdx, [rax + REGEX_NUM_GROUPS]
    inc rdx
    shl rdx, 1
    xor ecx, ecx
.ere_rest:
    cmp rcx, rdx
    jae .vm_ok_ret
    mov r8, [r10 + rcx*8]
    mov [r9 + rcx*8], r8
    inc rcx
    jmp .ere_rest
.vm_fail_real:
    dec qword [g_vm_depth]
.vm_fail_nod:
    xor eax, eax
    add rsp, 312
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

align 4
.jt:
    dd (.vm_ok - .jt)           ; 0  OP_MATCH
    dd (.vm_ok - .jt)           ; 1  OP_SUB_END
    dd (.op_lit - .jt)          ; 2  OP_LIT
    dd (.op_lit_ci - .jt)       ; 3  OP_LIT_CI
    dd (.op_any - .jt)          ; 4  OP_ANY
    dd (.op_class - .jt)        ; 5  OP_CLASS
    dd (.op_bol - .jt)          ; 6  OP_ANCHOR_BOL
    dd (.op_eol - .jt)          ; 7  OP_ANCHOR_EOL
    dd (.op_bos - .jt)          ; 8  OP_ANCHOR_BOS
    dd (.op_eos - .jt)          ; 9  OP_ANCHOR_EOS
    dd (.op_eos_nl - .jt)       ; 10 OP_ANCHOR_EOS_NL
    dd (.op_wb - .jt)           ; 11 OP_WORD_BOUND
    dd (.op_nwb - .jt)          ; 12 OP_NON_WORD_BOUND
    dd (.op_save_start - .jt)   ; 13 OP_SAVE_START
    dd (.op_save_end - .jt)     ; 14 OP_SAVE_END
    dd (.op_jmp - .jt)          ; 15 OP_JMP
    dd (.op_split - .jt)        ; 16 OP_SPLIT
    dd (.op_backref - .jt)      ; 17 OP_BACKREF
    dd (.op_la_pos - .jt)       ; 18 OP_LOOKAHEAD_POS
    dd (.op_la_neg - .jt)       ; 19 OP_LOOKAHEAD_NEG
    dd (.op_lb_pos - .jt)       ; 20 OP_LOOKBEHIND_POS
    dd (.op_lb_neg - .jt)       ; 21 OP_LOOKBEHIND_NEG
    dd (.op_cond - .jt)         ; 22 OP_COND_GROUP
    dd (.op_progress - .jt)     ; 23 OP_PROGRESS

; Internal: search for first match starting at or after offset (prefiltered!)
; _regex_search(Regex *re, const uint8_t *subj, uint64_t slen, uint64_t start_off, int64_t *caps) -> 1 or 0
%ifdef RE_PROF
; ---------------------------------------------------------------------------
; RE_PROF profiling build only: per-Regex call/cycle/byte accounting around
; _regex_search. Dumped by re_prof_dump(). Not assembled in production.
; ---------------------------------------------------------------------------
%define RE_PROF_SLOTS 4096
section .bss
alignb 16
g_re_prof:      resb (RE_PROF_SLOTS * 32)   ; {re, calls, cycles, bytes}
section .text
extern buf_init, buf_append, buf_append_u64, buf_append_byte, sys_write_file_all
_regex_search:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 40
    mov rbx, rdi
    mov [rsp + 0], rsi
    mov [rsp + 8], rdx
    mov [rsp + 16], rcx
    mov [rsp + 24], r8
    rdtsc
    shl rdx, 32
    or rax, rdx
    mov r12, rax
    mov rdi, rbx
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov rcx, [rsp + 16]
    mov r8, [rsp + 24]
    call _regex_search_impl
    mov r13, rax
    rdtsc
    shl rdx, 32
    or rax, rdx
    sub rax, r12
    mov rcx, rbx
    shr rcx, 4
    and ecx, RE_PROF_SLOTS - 1
.probe:
    mov rdx, rcx
    shl rdx, 5
    lea r8, [g_re_prof]
    add r8, rdx
    mov r9, [r8]
    test r9, r9
    jz .claim
    cmp r9, rbx
    je .hit
    inc ecx
    and ecx, RE_PROF_SLOTS - 1
    jmp .probe
.claim:
    mov [r8], rbx
.hit:
    inc qword [r8 + 8]
    add [r8 + 16], rax
    mov rdx, [rsp + 8]
    sub rdx, [rsp + 16]
    add [r8 + 24], rdx
    mov rax, r13
    add rsp, 40
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; re_prof_dump(const char *path) — writes "calls\tcycles\tbytes\tpatlen\tpattern\n" rows
global re_prof_dump
re_prof_dump:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                 ; [0..31]=StrBuf, [32]=path
    mov [rsp + 32], rdi
    mov rdi, rsp
    mov rsi, 65536
    call buf_init
    test rax, rax
    js .done
    xor r12d, r12d              ; slot idx
.slot:
    cmp r12, RE_PROF_SLOTS
    jae .write
    mov r13, r12
    shl r13, 5
    lea rax, [g_re_prof]
    add r13, rax
    mov rbx, [r13]
    test rbx, rbx
    jz .next
    mov rdi, rsp
    mov rsi, [r13 + 8]
    call buf_append_u64
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [r13 + 16]
    call buf_append_u64
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [r13 + 24]
    call buf_append_u64
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    ; find pattern text in compile cache
    xor r14d, r14d
    xor r15d, r15d
.cs:
    cmp r14, RE_CACHE_SLOTS
    jae .nopat
    mov rax, r14
    shl rax, 5
    lea rcx, [g_re_cache]
    add rax, rcx
    cmp [rax + RCS_RE], rbx
    jne .csn
    mov r15, rax
    jmp .havepat
.csn:
    inc r14
    jmp .cs
.nopat:
    mov rdi, rsp
    xor esi, esi
    call buf_append_u64
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    jmp .eol
.havepat:
    mov rdi, rsp
    mov esi, [r15 + RCS_LEN]
    call buf_append_u64
    mov rdi, rsp
    mov esi, 9
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [r15 + RCS_PAT]
    mov edx, [r15 + RCS_LEN]
    call buf_append
.eol:
    mov rdi, rsp
    mov esi, 10
    call buf_append_byte
.next:
    inc r12
    jmp .slot
.write:
    mov rdi, [rsp + 32]
    mov rsi, [rsp + BUF_PTR]
    mov rdx, [rsp + BUF_LEN]
    call sys_write_file_all
.done:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

_regex_search_impl:
%else
_regex_search:
%endif
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; re
    mov r12, rsi                ; subj
    mov r13, rdx                ; slen
    mov r14, rcx                ; pos
    mov r15, r8                 ; caps

    cmp r14, r13
    ja .no_match

    ; --- Step 1: Mandatory required-byte pre-scan ---
    movzx eax, byte [rbx + REGEX_REQ_KIND]
    test eax, eax
    jz .dispatch_mode
    movzx edx, byte [rbx + REGEX_REQ_BYTE]
    mov rcx, r14
    cmp al, 1
    jne .req_ci_scan
.req_ex_loop:
    cmp rcx, r13
    jae .no_match
    cmp byte [r12 + rcx], dl
    je .dispatch_mode
    inc rcx
    jmp .req_ex_loop
.req_ci_scan:
    cmp rcx, r13
    jae .no_match
    mov al, [r12 + rcx]
    or al, 0x20
    cmp al, dl
    je .dispatch_mode
    inc rcx
    jmp .req_ci_scan

    ; --- Step 2: Dispatch on compile-time START_MODE ---
.dispatch_mode:
    movzx eax, byte [rbx + REGEX_START_MODE]
    cmp al, START_LIT
    je .mode_lit
    cmp al, START_BITMAP
    je .mode_bitmap
    cmp al, START_LIT_CI
    je .mode_lit_ci
    cmp al, START_BOS
    je .mode_bos
    cmp al, START_BOL
    je .mode_bol
    jmp .mode_none

.mode_bos:
    test r14, r14
    jnz .no_match
    call .try_one
    test eax, eax
    jnz .matched
    jmp .no_match

.mode_bol:
    ; Only try pos == 0 or pos right after '\n' (subj[pos-1] == 10)
    test r14, r14
    jz .bol_try
.bol_scan:
    cmp r14, r13
    ja .no_match
    cmp byte [r12 + r14 - 1], 10
    je .bol_try
    inc r14
    jmp .bol_scan
.bol_try:
    call .try_one
    test eax, eax
    jnz .matched
    inc r14
    jmp .bol_scan

.mode_lit:
    ; Scan directly for START_BYTE, then verify multi-byte PFX_BYTES inline before _vm_exec!
    movzx edx, byte [rbx + REGEX_START_BYTE]
    movzx r9d, byte [rbx + REGEX_PFX_LEN]
    movzx r10d, byte [rbx + REGEX_PFX_CI]
.lit_scan:
    lea rax, [r14 + r9]
    cmp rax, r13
    ja .no_match
    cmp byte [r12 + r14], dl
    jne .lit_adv
    cmp r9d, 1
    jbe .lit_try
    ; Verify prefix bytes [1..pfx_len-1]
    lea r11, [r12 + r14]
    mov ecx, 1
    test r10d, r10d
    jnz .lit_pfx_ci
.lit_pfx_ex:
    cmp ecx, r9d
    jae .lit_try
    mov al, [r11 + rcx]
    cmp al, [rbx + REGEX_PFX_BYTES + rcx]
    jne .lit_adv
    inc ecx
    jmp .lit_pfx_ex
.lit_pfx_ci:
    cmp ecx, r9d
    jae .lit_try
    mov al, [r11 + rcx]
    bt r10d, ecx
    jnc .lpc_cmp
    or al, 0x20
.lpc_cmp:
    cmp al, [rbx + REGEX_PFX_BYTES + rcx]
    jne .lit_adv
    inc ecx
    jmp .lit_pfx_ci
.lit_try:
    call .try_one
    test eax, eax
    jnz .matched
    movzx edx, byte [rbx + REGEX_START_BYTE]
    movzx r9d, byte [rbx + REGEX_PFX_LEN]
    movzx r10d, byte [rbx + REGEX_PFX_CI]
.lit_adv:
    inc r14
    jmp .lit_scan

.mode_lit_ci:
    movzx edx, byte [rbx + REGEX_START_BYTE]
    movzx r9d, byte [rbx + REGEX_PFX_LEN]
    movzx r10d, byte [rbx + REGEX_PFX_CI]
.lci_scan:
    lea rax, [r14 + r9]
    cmp rax, r13
    ja .no_match
    mov al, [r12 + r14]
    or al, 0x20
    cmp al, dl
    jne .lci_adv
    cmp r9d, 1
    jbe .lci_try
    lea r11, [r12 + r14]
    mov ecx, 1
.lci_pfx:
    cmp ecx, r9d
    jae .lci_try
    mov al, [r11 + rcx]
    bt r10d, ecx
    jnc .lcip_cmp
    or al, 0x20
.lcip_cmp:
    cmp al, [rbx + REGEX_PFX_BYTES + rcx]
    jne .lci_adv
    inc ecx
    jmp .lci_pfx
.lci_try:
    call .try_one
    test eax, eax
    jnz .matched
    movzx edx, byte [rbx + REGEX_START_BYTE]
    movzx r9d, byte [rbx + REGEX_PFX_LEN]
    movzx r10d, byte [rbx + REGEX_PFX_CI]
.lci_adv:
    inc r14
    jmp .lci_scan

.mode_bitmap:
    ; Every match must start with a byte present in REGEX_START_BITMAP (never at pos == slen)
.bm_scan:
    cmp r14, r13
    jae .no_match
    movzx eax, byte [r12 + r14]
    bt qword [rbx + REGEX_START_BITMAP], rax
    jnc .bm_adv
    call .try_one
    test eax, eax
    jnz .matched
.bm_adv:
    inc r14
    jmp .bm_scan

.mode_none:
    cmp r14, r13
    ja .no_match
    call .try_one
    test eax, eax
    jnz .matched
    inc r14
    jmp .mode_none

; Local helper: clear ONLY (num_groups + 1) * 2 qwords of caps and run _vm_exec at pos r14
.try_one:
    mov rdi, r15
    mov rax, -1
    mov rcx, [rbx + REGEX_NUM_GROUPS]
    inc rcx
    shl rcx, 1
    cld
    rep stosq

    mov rdi, rbx
    xor esi, esi                ; start_pc = 0
    mov rdx, r12
    mov rcx, r13
    mov r8, r14
    mov r9, r15
    jmp _vm_exec                ; tail-call! (stack alignment: caller entry%16==0, call pushed 8 -> %16==8, exact!)

.matched:
    mov eax, 1
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.no_match:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal: populate PhpArray *matches from caps
; _fill_matches(PhpArray *arr, Regex *re, const uint8_t *subj, int64_t *caps)
_fill_matches:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; arr
    mov r12, [rsi + REGEX_NUM_GROUPS]
    mov r13, rdx                ; subj
    mov r14, rcx                ; caps

    ; Trim trailing unmatched groups (PHP preg_match only includes up to highest matched group, min 0)
.trim:
    test r12, r12
    jz .fill
    mov rax, r12
    shl rax, 1
    cmp qword [r14 + rax*8], 0
    jl .trim_dec
    cmp qword [r14 + rax*8 + 8], 0
    jge .fill
.trim_dec:
    dec r12
    jmp .trim

.fill:
    xor r15d, r15d              ; g = 0
.loop:
    cmp r15, r12
    ja .done
    mov rax, r15
    shl rax, 1
    mov rdi, [r14 + rax*8]      ; start
    mov rsi, [r14 + rax*8 + 8]  ; end
    test rdi, rdi
    js .empty_grp
    test rsi, rsi
    js .empty_grp
    cmp rsi, rdi
    jb .empty_grp
    sub rsi, rdi
    add rdi, r13
    call str_new
    jmp .put
.empty_grp:
    call str_empty
.put:
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    inc r15
    jmp .loop
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Public Match / Replace / Split / Quote / Ereg APIs
; ============================================================================
global regex_match
; regex_match(Regex *re, const Str *subject, PhpArray *matches_out) -> 1 or 0
regex_match:
    test rdi, rdi
    jz .zero
    test rsi, rsi
    jz .zero
    push rbx
    push r12
    push r13
    sub rsp, CAPS_SIZE          ; 3 pushes (24) + 512 = 536 (+8=544, 16-aligned!)
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx

    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    xor ecx, ecx
    mov r8, rsp
    call _regex_search
    test eax, eax
    jz .ret
    test r13, r13
    jz .ret
    mov rdi, r13
    mov rsi, rbx
    mov rdx, [r12 + STR_PTR]
    mov rcx, rsp
    call _fill_matches
    mov eax, 1
.ret:
    add rsp, CAPS_SIZE
    pop r13
    pop r12
    pop rbx
    ret
.zero:
    xor eax, eax
    ret

global regex_match_pat
; regex_match_pat(const Str *pat, const Str *subject, PhpArray *matches_out) -> 1 or 0
regex_match_pat:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi
    mov r12, rdx
    call regex_compile
    test rax, rax
    jz .zero
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    call regex_match
    add rsp, 8
    pop r12
    pop rbx
    ret
.zero:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

global regex_match_all
; regex_match_all(Regex *re, const Str *subject, PhpArray *matches_out, int64_t order_flag) -> count
; order_flag: PREG_PATTERN_ORDER (1, default) or PREG_SET_ORDER (2)
regex_match_all:
    test rdi, rdi
    jz .zero
    test rsi, rsi
    jz .zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, CAPS_SIZE + 32     ; 5 pushes (40) + 544 = 584 (+8=592, 16-aligned!)
    mov rbx, rdi                ; re
    mov r12, rsi                ; subject
    mov r13, rdx                ; matches_out
    mov [rsp + CAPS_SIZE + 0], rcx ; order_flag
    xor r14d, r14d              ; offset = 0
    xor r15d, r15d              ; match_count = 0

    ; If PREG_PATTERN_ORDER and matches_out != NULL, pre-create sub-arrays 0..num_groups
    test r13, r13
    jz .loop
    cmp qword [rsp + CAPS_SIZE + 0], PREG_SET_ORDER
    je .loop
    xor ecx, ecx
.init_grps:
    cmp rcx, [rbx + REGEX_NUM_GROUPS]
    ja .loop
    mov [rsp + CAPS_SIZE + 8], rcx
    call arr_new
    mov rdi, rax
    call zval_array
    mov rcx, [rsp + CAPS_SIZE + 8]
    mov rdi, r13
    mov rsi, rcx
    mov rdx, rax
    call arr_set_int
    mov rcx, [rsp + CAPS_SIZE + 8]
    inc rcx
    jmp .init_grps

.loop:
    cmp r14, [r12 + STR_LEN]
    ja .done
    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    mov rcx, r14
    mov r8, rsp
    call _regex_search
    test eax, eax
    jz .done

    inc r15
    test r13, r13
    jz .advance

    cmp qword [rsp + CAPS_SIZE + 0], PREG_SET_ORDER
    je .rec_set
    ; PREG_PATTERN_ORDER: append group g's string to matches_out[g]
    xor ecx, ecx
.rec_pat:
    cmp rcx, [rbx + REGEX_NUM_GROUPS]
    ja .advance
    mov [rsp + CAPS_SIZE + 8], rcx
    mov rdi, r13
    mov rsi, rcx
    call arr_get_int            ; ZVal* (Z_ARRAY)
    test rax, rax
    jz .rp_next
    mov r8, [rax + ZVAL_VAL]    ; sub PhpArray*
    mov [rsp + CAPS_SIZE + 16], r8
    mov rcx, [rsp + CAPS_SIZE + 8]
    mov rax, rcx
    shl rax, 1
    mov rdi, [rsp + rax*8]      ; start
    mov rsi, [rsp + rax*8 + 8]  ; end
    test rdi, rdi
    js .rp_empty
    test rsi, rsi
    js .rp_empty
    cmp rsi, rdi
    jb .rp_empty
    sub rsi, rdi
    add rdi, [r12 + STR_PTR]
    call str_new
    jmp .rp_push
.rp_empty:
    call str_empty
.rp_push:
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + CAPS_SIZE + 16] ; sub PhpArray*
    mov rsi, rax
    call arr_push
.rp_next:
    mov rcx, [rsp + CAPS_SIZE + 8]
    inc rcx
    jmp .rec_pat

.rec_set:
    call arr_new
    test rax, rax
    jz .advance
    mov [rsp + CAPS_SIZE + 16], rax
    mov rdi, rax
    mov rsi, rbx
    mov rdx, [r12 + STR_PTR]
    mov rcx, rsp                ; caps
    call _fill_matches
    mov rdi, [rsp + CAPS_SIZE + 16]
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push

.advance:
    mov rax, [rsp + 8]          ; cap0 end
    cmp rax, [rsp + 0]          ; empty match?
    ja .adv_set
    inc rax                     ; advance by 1 on empty match
.adv_set:
    mov r14, rax
    jmp .loop

.done:
    mov rax, r15
    add rsp, CAPS_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.zero:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; regex_replace(Regex *re, const Str *repl, const Str *subject, int64_t limit) -> Str*
; limit <= 0 means unlimited. Supports $0..$9, \0..\9, ${1}..${9}, \\ -> \
; ----------------------------------------------------------------------------
global regex_replace
regex_replace:
    test rdx, rdx
    jz str_empty
    test rdi, rdi
    jz .clone_s
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, CAPS_SIZE + BUF_SIZE + 32 ; 5 pushes + 576 = 616 (+8=624, 16-aligned)
    mov rbx, rdi                ; re
    mov r12, rsi                ; repl
    mov r13, rdx                ; subject
    mov [rsp + CAPS_SIZE + BUF_SIZE + 0], rcx ; limit
    mov qword [rsp + CAPS_SIZE + BUF_SIZE + 8], 0 ; count

    ; Fast no-match path: search once BEFORE allocating output buffer!
    mov rdi, rbx
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    xor ecx, ecx
    mov r8, rsp
    call _regex_search
    test eax, eax
    jnz .init_buf
    ; Zero matches -> return subject directly (zero allocation, zero memcpy!)
    mov rax, r13
    add rsp, CAPS_SIZE + BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.init_buf:
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, [r13 + STR_LEN]
    add rsi, 32
    call buf_init
    test rax, rax
    js .oom

    xor r14d, r14d              ; copy_from = 0
    xor r15d, r15d              ; search_pos = 0
    jmp .got_match
.loop:
    mov rax, [rsp + CAPS_SIZE + BUF_SIZE + 0]
    test rax, rax
    jle .do_s
    cmp [rsp + CAPS_SIZE + BUF_SIZE + 8], rax
    jae .tail
.do_s:
    cmp r15, [r13 + STR_LEN]
    ja .tail
    mov rdi, rbx
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    mov rcx, r15
    mov r8, rsp
    call _regex_search
    test eax, eax
    jz .tail

.got_match:
    inc qword [rsp + CAPS_SIZE + BUF_SIZE + 8]
    ; Append [copy_from .. cap0_start)
    mov rdx, [rsp + 0]
    sub rdx, r14
    jle .expand
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, [r13 + STR_PTR]
    add rsi, r14
    call buf_append

.expand:
    ; Expand replacement string with $n / \n / ${n}
    test r12, r12
    jz .after_rep
    mov r8, [r12 + STR_PTR]
    mov r9, [r12 + STR_LEN]
    xor ecx, ecx
.rloop:
    cmp rcx, r9
    jae .after_rep
    movzx eax, byte [r8 + rcx]
    cmp al, '\'
    je .r_bs
    cmp al, '$'
    je .r_dlr
.r_lit:
    push rcx
    push r8
    push r9
    sub rsp, 8
    lea rdi, [rsp + 32 + CAPS_SIZE]
    mov esi, eax
    call buf_append_byte
    add rsp, 8
    pop r9
    pop r8
    pop rcx
    inc rcx
    jmp .rloop

.r_bs:
    lea r10, [rcx + 1]
    cmp r10, r9
    jae .r_lit
    movzx edx, byte [r8 + r10]
    cmp dl, '\'
    je .r_bs_esc
    cmp dl, '$'
    je .r_bs_esc
    cmp dl, '0'
    jb .r_lit
    cmp dl, '9'
    ja .r_lit
    sub edx, '0'
    add rcx, 2
    jmp .r_emit_grp
.r_bs_esc:
    mov eax, edx
    add rcx, 1                  ; .r_lit will inc rcx once more -> +2 total
    jmp .r_lit

.r_dlr:
    lea r10, [rcx + 1]
    cmp r10, r9
    jae .r_lit
    movzx edx, byte [r8 + r10]
    cmp dl, '{'
    je .r_brace
    cmp dl, '0'
    jb .r_lit
    cmp dl, '9'
    ja .r_lit
    sub edx, '0'
    add rcx, 2
    jmp .r_emit_grp
.r_brace:
    lea r10, [rcx + 3]
    cmp r10, r9
    jae .r_lit
    movzx edx, byte [r8 + rcx + 2]
    cmp dl, '0'
    jb .r_lit
    cmp dl, '9'
    ja .r_lit
    cmp byte [r8 + rcx + 3], '}'
    jne .r_lit
    sub edx, '0'
    add rcx, 4
.r_emit_grp:
    cmp rdx, [rbx + REGEX_NUM_GROUPS]
    ja .rloop
    cmp rdx, REGEX_MAX_GROUPS
    jae .rloop
    shl rdx, 1
    mov r10, [rsp + rdx*8]      ; g_start
    mov r11, [rsp + rdx*8 + 8]  ; g_end
    test r10, r10
    js .rloop
    test r11, r11
    js .rloop
    cmp r11, r10
    jbe .rloop
    sub r11, r10
    push rcx
    push r8
    push r9
    sub rsp, 8
    lea rdi, [rsp + 32 + CAPS_SIZE]
    mov rsi, [r13 + STR_PTR]
    add rsi, r10
    mov rdx, r11
    call buf_append
    add rsp, 8
    pop r9
    pop r8
    pop rcx
    jmp .rloop

.after_rep:
    mov r14, [rsp + 8]          ; copy_from = cap0_end
    mov r15, r14
    cmp r14, [rsp + 0]          ; empty match?
    ja .loop
    ; Copy 1 char and advance search_pos if not at end
    cmp r15, [r13 + STR_LEN]
    jae .finish
    lea rdi, [rsp + CAPS_SIZE]
    mov rax, [r13 + STR_PTR]
    movzx esi, byte [rax + r15]
    call buf_append_byte
    inc r14
    inc r15
    jmp .loop

.tail:
    mov rdx, [r13 + STR_LEN]
    sub rdx, r14
    jle .finish
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, [r13 + STR_PTR]
    add rsi, r14
    call buf_append
.finish:
    lea rdi, [rsp + CAPS_SIZE]
    call buf_to_str
    add rsp, CAPS_SIZE + BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, CAPS_SIZE + BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.clone_s:
    mov rdi, rdx
    jmp str_clone

; ----------------------------------------------------------------------------
; regex_replace_cb(Regex *re, Str *(*cb)(PhpArray *m, void *ctx), void *ctx,
;                  const Str *subject, int64_t limit) -> Str*
; ----------------------------------------------------------------------------
global regex_replace_cb
regex_replace_cb:
    test rcx, rcx
    jz str_empty
    test rdi, rdi
    jz .clone_s
    test rsi, rsi
    jz .clone_s
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, CAPS_SIZE + BUF_SIZE + 48 ; 5 pushes + 592 = 632 (+8=640, 16-aligned!)
    mov rbx, rdi                ; re
    mov [rsp + CAPS_SIZE + BUF_SIZE + 0], rsi  ; cb
    mov [rsp + CAPS_SIZE + BUF_SIZE + 8], rdx  ; ctx
    mov r13, rcx                               ; subject
    mov [rsp + CAPS_SIZE + BUF_SIZE + 16], r8  ; limit
    mov qword [rsp + CAPS_SIZE + BUF_SIZE + 24], 0 ; count

    ; Fast no-match path: search once BEFORE allocating output buffer!
    mov rdi, rbx
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    xor ecx, ecx
    mov r8, rsp
    call _regex_search
    test eax, eax
    jnz .init_buf
    mov rax, r13
    add rsp, CAPS_SIZE + BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.init_buf:
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, [r13 + STR_LEN]
    add rsi, 32
    call buf_init
    test rax, rax
    js .oom

    xor r14d, r14d              ; copy_from
    xor r15d, r15d              ; search_pos
    jmp .got_match
.loop:
    mov rax, [rsp + CAPS_SIZE + BUF_SIZE + 16]
    test rax, rax
    jle .do_s
    cmp [rsp + CAPS_SIZE + BUF_SIZE + 24], rax
    jae .tail
.do_s:
    cmp r15, [r13 + STR_LEN]
    ja .tail
    mov rdi, rbx
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    mov rcx, r15
    mov r8, rsp
    call _regex_search
    test eax, eax
    jz .tail

.got_match:
    inc qword [rsp + CAPS_SIZE + BUF_SIZE + 24]
    mov rdx, [rsp + 0]
    sub rdx, r14
    jle .call_cb
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, [r13 + STR_PTR]
    add rsi, r14
    call buf_append
.call_cb:
    call arr_new
    mov r12, rax
    mov rdi, r12
    mov rsi, rbx
    mov rdx, [r13 + STR_PTR]
    mov rcx, rsp
    call _fill_matches

    mov rdi, r12
    mov rsi, [rsp + CAPS_SIZE + BUF_SIZE + 8]
    mov rax, [rsp + CAPS_SIZE + BUF_SIZE + 0]
    call rax
    test rax, rax
    jz .after_cb
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, rax
    call buf_append_str
.after_cb:
    mov r14, [rsp + 8]
    mov r15, r14
    cmp r14, [rsp + 0]
    ja .loop
    cmp r15, [r13 + STR_LEN]
    jae .finish
    lea rdi, [rsp + CAPS_SIZE]
    mov rax, [r13 + STR_PTR]
    movzx esi, byte [rax + r15]
    call buf_append_byte
    inc r14
    inc r15
    jmp .loop

.tail:
    mov rdx, [r13 + STR_LEN]
    sub rdx, r14
    jle .finish
    lea rdi, [rsp + CAPS_SIZE]
    mov rsi, [r13 + STR_PTR]
    add rsi, r14
    call buf_append
.finish:
    lea rdi, [rsp + CAPS_SIZE]
    call buf_to_str
    add rsp, CAPS_SIZE + BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, CAPS_SIZE + BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.clone_s:
    mov rdi, rcx
    jmp str_clone

; ----------------------------------------------------------------------------
; regex_split(Regex *re, const Str *subject, int64_t limit, int64_t flags) -> PhpArray*
; limit <= 0 means unlimited. flags: PREG_SPLIT_NO_EMPTY (1) | PREG_SPLIT_DELIM_CAPTURE (2)
; ----------------------------------------------------------------------------
global regex_split
regex_split:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, CAPS_SIZE + 32     ; 5 pushes + 544 = 584 (+8=592, 16-aligned!)
    mov rbx, rdi                ; re
    mov r12, rsi                ; subject
    mov [rsp + CAPS_SIZE + 0], rdx ; limit
    mov [rsp + CAPS_SIZE + 8], rcx ; flags
    call arr_new
    mov r13, rax                ; result PhpArray*
    test r13, r13
    jz .done
    test r12, r12
    jz .done
    test rbx, rbx
    jz .push_rest_all

    xor r14d, r14d              ; piece_start = 0
    xor r15d, r15d              ; search_pos = 0
    mov qword [rsp + CAPS_SIZE + 16], 1 ; pieces_so_far
.loop:
    mov rax, [rsp + CAPS_SIZE + 0]
    test rax, rax
    jle .do_s
    cmp [rsp + CAPS_SIZE + 16], rax
    jae .push_tail_limit
.do_s:
    cmp r15, [r12 + STR_LEN]
    ja .push_tail
    mov rdi, rbx
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    mov rcx, r15
    mov r8, rsp
    call _regex_search
    test eax, eax
    jz .push_tail

    ; Piece = [piece_start .. cap0_start)
    mov rsi, [rsp + 0]
    sub rsi, r14
    test qword [rsp + CAPS_SIZE + 8], PREG_SPLIT_NO_EMPTY
    jz .emit_piece
    test rsi, rsi
    jle .chk_delim
.emit_piece:
    mov rdi, [r12 + STR_PTR]
    add rdi, r14
    call str_new
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
    inc qword [rsp + CAPS_SIZE + 16]

.chk_delim:
    ; If PREG_SPLIT_DELIM_CAPTURE, emit captured groups 1..num_groups
    test qword [rsp + CAPS_SIZE + 8], PREG_SPLIT_DELIM_CAPTURE
    jz .adv
    mov rcx, 1
.dloop:
    cmp rcx, [rbx + REGEX_NUM_GROUPS]
    ja .adv
    mov rax, rcx
    shl rax, 1
    mov rdi, [rsp + rax*8]
    mov rsi, [rsp + rax*8 + 8]
    test rdi, rdi
    js .dnext
    test rsi, rsi
    js .dnext
    cmp rsi, rdi
    jb .dnext
    sub rsi, rdi
    test qword [rsp + CAPS_SIZE + 8], PREG_SPLIT_NO_EMPTY
    jz .demit
    test rsi, rsi
    jle .dnext
.demit:
    mov [rsp + CAPS_SIZE + 24], rcx
    add rdi, [r12 + STR_PTR]
    call str_new
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
    mov rcx, [rsp + CAPS_SIZE + 24]
.dnext:
    inc rcx
    jmp .dloop

.adv:
    mov r14, [rsp + 8]          ; piece_start = cap0_end
    mov r15, r14
    cmp r14, [rsp + 0]
    ja .loop
    inc r15                     ; avoid infinite loop on empty match
    jmp .loop

.push_tail:
    mov rsi, [r12 + STR_LEN]
    sub rsi, r14
    test qword [rsp + CAPS_SIZE + 8], PREG_SPLIT_NO_EMPTY
    jz .emit_tail
    cmp r15, [r12 + STR_LEN]
    jae .done
    test rsi, rsi
    jle .done
    jmp .emit_tail
.push_tail_limit:
    mov rsi, [r12 + STR_LEN]
    sub rsi, r14
    test qword [rsp + CAPS_SIZE + 8], PREG_SPLIT_NO_EMPTY
    jz .emit_tail
    test rsi, rsi
    jle .done
.emit_tail:
    mov rdi, [r12 + STR_PTR]
    add rdi, r14
    call str_new
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
    jmp .done

.push_rest_all:
    mov rdi, r12
    call str_clone
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
.done:
    mov rax, r13
    add rsp, CAPS_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; regex_quote(const Str *s, uint8_t delim) -> Str* (PHP preg_quote)
; ----------------------------------------------------------------------------
global regex_quote
regex_quote:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov r14d, esi               ; optional delimiter char (0 = none)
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
    test r14b, r14b
    jz .chk_sp
    cmp al, r14b
    je .esc
.chk_sp:
    lea r8, [preg_quote_specials]
    xor ecx, ecx
.sp_l:
    cmp ecx, preg_quote_specials_len
    jae .put
    cmp al, [r8 + rcx]
    je .esc
    inc ecx
    jmp .sp_l
.esc:
    push rax
    sub rsp, 8
    lea rdi, [rsp + 16]
    mov esi, '\'
    call buf_append_byte
    add rsp, 8
    pop rax
.put:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    inc rbx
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
; POSIX ERE wrappers: ereg_match / ereg_split (covers ereg, eregi, split)
; ----------------------------------------------------------------------------
global ereg_match
; ereg_match(const Str *pat, const Str *subject, PhpArray *regs_out, int64_t ci) -> 1 / 0
; Exact PHP 4.4 POSIX ERE semantics:
;   - NUL-terminated C strings for both pat and subject
;   - REG_EXTENDED ('.' matches '\n', '$' matches exact EOS, '\x' is literal x, POSIX leftmost-longest)
;   - Unmatched OR empty capture groups populate regs_out[g] = FALSE (Z_BOOL 0), all 0..num_groups
ereg_match:
    test rdi, rdi
    jz .zero
    test rsi, rsi
    jz .zero
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, CAPS_SIZE + 16     ; 5 pushes(40) + 528 + ret(8) = 576 (16-aligned!)
    mov rbx, rsi                ; subject Str*
    mov r12, rdx                ; regs_out
    mov r13, REGEX_FLAG_S | REGEX_FLAG_ERE
    test rcx, rcx
    jz .pat_len
    or r13, REGEX_FLAG_I
.pat_len:
    ; Truncate pattern at first NUL byte (POSIX regcomp C-string semantics)
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    xor ecx, ecx
.ploop:
    cmp rcx, r9
    jae .comp
    cmp byte [r8 + rcx], 0
    je .comp
    inc rcx
    jmp .ploop
.comp:
    mov rdi, r8
    mov rsi, rcx
    mov rdx, r13
    call regex_compile_raw
    test rax, rax
    jz .zero_pop
    mov r14, rax                ; compiled Regex*

    ; Truncate subject at first NUL byte (POSIX regexec C-string semantics)
    mov r8, [rbx + STR_PTR]
    mov r9, [rbx + STR_LEN]
    xor ecx, ecx
.sloop:
    cmp rcx, r9
    jae .do_search
    cmp byte [r8 + rcx], 0
    je .do_search
    inc rcx
    jmp .sloop
.do_search:
    mov rdi, r14
    mov rsi, r8
    mov rdx, rcx
    xor ecx, ecx
    mov r8, rsp
    call _regex_search
    test eax, eax
    jz .zero_pop

    test r12, r12
    jz .ret_one
    ; Fill regs_out[0 .. num_groups]: empty/unset -> FALSE, non-empty -> Str
    xor r15d, r15d
    mov r13, [rbx + STR_PTR]
.fill_loop:
    cmp r15, [r14 + REGEX_NUM_GROUPS]
    ja .ret_one
    mov rax, r15
    shl rax, 1
    mov rdi, [rsp + rax*8]      ; start
    mov rsi, [rsp + rax*8 + 8]  ; end
    test rdi, rdi
    js .fill_false
    test rsi, rsi
    js .fill_false
    cmp rsi, rdi
    jbe .fill_false
    sub rsi, rdi
    add rdi, r13
    call str_new
    mov rdi, rax
    call zval_str
    jmp .fill_set
.fill_false:
    xor edi, edi
    call zval_bool
.fill_set:
    mov rdi, r12
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    inc r15
    jmp .fill_loop

.ret_one:
    mov eax, 1
    add rsp, CAPS_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.zero_pop:
    xor eax, eax
    add rsp, CAPS_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.zero:
    xor eax, eax
    ret

global ereg_split
; ereg_split(const Str *pat, const Str *subject, int64_t limit) -> PhpArray*
ereg_split:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi                ; subject
    mov r12, rdx                ; limit
    xor eax, eax
    test rdi, rdi
    jz .call_split
    mov rsi, [rdi + STR_LEN]
    mov rdi, [rdi + STR_PTR]
    xor edx, edx
    call regex_compile_raw
.call_split:
    mov rdi, rax
    mov rsi, rbx
    mov rdx, r12
    xor ecx, ecx
    call regex_split
    add rsp, 8
    pop r12
    pop rbx
    ret
