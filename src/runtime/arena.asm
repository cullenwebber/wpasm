; ============================================================================
; arena.asm — mmap-Backed Arena Allocator (with PROT_NONE Guard Page) & Mem Ops
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern wp_errno
extern sys_mmap, sys_munmap, sys_mprotect

section .bss
global g_arena_global
global g_arena_req
global g_arena_req_gen
align 8
g_arena_global: resb ARENA_SIZE
g_arena_req:    resb ARENA_SIZE
g_arena_req_gen: resq 1

section .text

; ----------------------------------------------------------------------------
; arena_init(Arena *arena, uint64_t capacity) -> 0 on success, -1 on error
; Rounds capacity up to page size (4096), maps capacity + 4096 bytes,
; sets top 4096 bytes to PROT_NONE as an instant-trap overflow guard page.
; ----------------------------------------------------------------------------
global arena_init
arena_init:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; arena*
    ; Round capacity up to multiple of 4096 (min 4096)
    mov r12, rsi
    test r12, r12
    jnz .not_zero
    mov r12, 4096
.not_zero:
    add r12, 4095
    jc .fail
    and r12, ~4095              ; r12 = page-aligned usable capacity

    ; Map r12 + 4096 bytes
    xor edi, edi                ; addr = NULL
    mov rsi, r12
    add rsi, 4096               ; total length incl. guard page
    jc .fail
    mov rdx, PROT_READ | PROT_WRITE
    mov rcx, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1                  ; fd = -1
    xor r9d, r9d                ; offset = 0
    call sys_mmap
    cmp rax, -4095
    jae .fail
    mov r13, rax                ; base ptr

    ; Mark guard page at base + r12 as PROT_NONE
    lea rdi, [r13 + r12]
    mov rsi, 4096
    mov rdx, PROT_NONE
    call sys_mprotect
    ; Even if mprotect fails on exotic kernel, proceed if mmap succeeded

    mov [rbx + ARENA_BASE], r13
    mov [rbx + ARENA_CAP],  r12
    mov qword [rbx + ARENA_POS],  0
    mov qword [rbx + ARENA_HIGH], 0
    lea rax, [g_arena_req]
    cmp rbx, rax
    jne .init_done
    inc qword [g_arena_req_gen]
.init_done:

    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

.fail:
    mov qword [wp_errno], WP_ERR_OOM
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; arena_alloc_aligned(Arena *arena, uint64_t size, uint64_t align) -> ptr or NULL
; align must be power of 2 (if 0, defaults to 8).
; ----------------------------------------------------------------------------
global arena_alloc_aligned
arena_alloc_aligned:
    test rdi, rdi
    jz .oom
    mov rcx, rdx
    test rcx, rcx
    jnz .have_align
    mov rcx, 8
.have_align:
    dec rcx                     ; mask = align - 1
    mov rax, [rdi + ARENA_POS]
    add rax, rcx
    jc .oom
    not rcx
    and rax, rcx                ; aligned_pos

    ; Overflow check: aligned_pos + size <= capacity
    mov r8, rax
    add r8, rsi
    jc .oom
    cmp r8, [rdi + ARENA_CAP]
    ja .oom

    mov [rdi + ARENA_POS], r8
    cmp r8, [rdi + ARENA_HIGH]
    jbe .no_high
    mov [rdi + ARENA_HIGH], r8
.no_high:
    add rax, [rdi + ARENA_BASE]
    ret

.oom:
    mov qword [wp_errno], WP_ERR_OOM
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; arena_alloc(Arena *arena, uint64_t size) -> 8-byte aligned ptr or NULL
; ----------------------------------------------------------------------------
global arena_alloc
arena_alloc:
    mov rdx, 8
    jmp arena_alloc_aligned

; ----------------------------------------------------------------------------
; arena_calloc(Arena *arena, uint64_t size) -> zeroed 8-byte aligned ptr or NULL
; ----------------------------------------------------------------------------
global arena_calloc
arena_calloc:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    mov rdx, 8
    call arena_alloc_aligned
    test rax, rax
    jz .done
    mov rbx, rax
    mov rdi, rbx
    xor esi, esi
    mov rdx, r12
    call rt_memset
    mov rax, rbx
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; arena_reset(Arena *arena) -> O(1) reset
; ----------------------------------------------------------------------------
global arena_reset
arena_reset:
    mov qword [rdi + ARENA_POS], 0
    lea rax, [g_arena_req]
    cmp rdi, rax
    jne .done
    inc qword [g_arena_req_gen]
.done:
    ret

; ----------------------------------------------------------------------------
; arena_destroy(Arena *arena) -> munmap(base, cap + 4096)
; ----------------------------------------------------------------------------
global arena_destroy
arena_destroy:
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + ARENA_BASE]
    test rdi, rdi
    jz .done
    mov rsi, [rbx + ARENA_CAP]
    add rsi, 4096
    call sys_munmap
    mov qword [rbx + ARENA_BASE], 0
    mov qword [rbx + ARENA_CAP],  0
    mov qword [rbx + ARENA_POS],  0
.done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; arena_used(Arena *arena) -> uint64_t current used bytes
; ----------------------------------------------------------------------------
global arena_used
arena_used:
    mov rax, [rdi + ARENA_POS]
    ret

; ----------------------------------------------------------------------------
; Convenience wrappers for g_arena_req and g_arena_global
; ----------------------------------------------------------------------------
global req_alloc
; req_alloc(uint64_t size) -> ptr
req_alloc:
    mov rsi, rdi
    lea rdi, [g_arena_req]
    mov rdx, 8
    jmp arena_alloc_aligned

global req_calloc
; req_calloc(uint64_t size) -> zeroed ptr
req_calloc:
    mov rsi, rdi
    lea rdi, [g_arena_req]
    jmp arena_calloc

global global_alloc
; global_alloc(uint64_t size) -> ptr
global_alloc:
    mov rsi, rdi
    lea rdi, [g_arena_global]
    mov rdx, 8
    jmp arena_alloc_aligned

global global_calloc
; global_calloc(uint64_t size) -> zeroed ptr
global_calloc:
    mov rsi, rdi
    lea rdi, [g_arena_global]
    jmp arena_calloc

; ----------------------------------------------------------------------------
; Low-level Memory Primitives (zero-libc)
; ----------------------------------------------------------------------------
global rt_memcpy
; rt_memcpy(void *dst, const void *src, uint64_t n) -> dst
rt_memcpy:
    mov rax, rdi
    test rdx, rdx
    jz .done
    ; Fast 16-byte SSE2 loop for >= 16 bytes (maps 1:1 to NEON under Rosetta 2)
    cmp rdx, 16
    jb .tail8
.loop16:
    movdqu xmm0, [rsi]
    movdqu [rdi], xmm0
    add rsi, 16
    add rdi, 16
    sub rdx, 16
    cmp rdx, 16
    jae .loop16
.tail8:
    cmp rdx, 8
    jb .tail4
    mov rcx, [rsi]
    mov [rdi], rcx
    add rsi, 8
    add rdi, 8
    sub rdx, 8
.tail4:
    cmp rdx, 4
    jb .tail1
    mov ecx, [rsi]
    mov [rdi], ecx
    add rsi, 4
    add rdi, 4
    sub rdx, 4
.tail1:
    test rdx, rdx
    jz .done
.b_loop:
    mov cl, [rsi]
    mov [rdi], cl
    inc rsi
    inc rdi
    dec rdx
    jnz .b_loop
.done:
    ret

global rt_memmove
; rt_memmove(void *dst, const void *src, uint64_t n) -> dst
rt_memmove:
    mov rax, rdi
    test rdx, rdx
    jz .done
    cmp rdi, rsi
    je .done
    jb .fwd
    ; Check overlap: if dst < src + n, copy backwards
    lea r8, [rsi + rdx]
    cmp rdi, r8
    jae .fwd
    ; Backwards copy
    lea rdi, [rdi + rdx - 1]
    lea rsi, [rsi + rdx - 1]
    mov rcx, rdx
    std
    rep movsb
    cld
    ret
.fwd:
    mov rcx, rdx
    cld
    rep movsb
.done:
    ret

global rt_memset
; rt_memset(void *dst, int byte, uint64_t n) -> dst
rt_memset:
    mov rax, rdi
    test rdx, rdx
    jz .done
    movzx esi, sil
    mov rcx, 0x0101010101010101
    imul rcx, rsi               ; broadcast byte across all 8 lanes
    cmp rdx, 16
    jb .tail8
    movq xmm0, rcx
    punpcklqdq xmm0, xmm0       ; broadcast across all 16 bytes
.loop16:
    movdqu [rdi], xmm0
    add rdi, 16
    sub rdx, 16
    cmp rdx, 16
    jae .loop16
.tail8:
    cmp rdx, 8
    jb .tail4
    mov [rdi], rcx
    add rdi, 8
    sub rdx, 8
.tail4:
    cmp rdx, 4
    jb .tail1
    mov [rdi], ecx
    add rdi, 4
    sub rdx, 4
.tail1:
    test rdx, rdx
    jz .done
.b_loop:
    mov [rdi], cl
    inc rdi
    dec rdx
    jnz .b_loop
.done:
    ret

global rt_memcmp
; rt_memcmp(const void *a, const void *b, uint64_t n) -> int64_t (<0, 0, >0)
rt_memcmp:
    test rdx, rdx
    jz .eq
    cmp rdx, 16
    jb .cmp8
.loop16:
    movdqu xmm0, [rdi]
    movdqu xmm1, [rsi]
    pcmpeqb xmm0, xmm1
    pmovmskb eax, xmm0
    cmp eax, 0xFFFF
    jne .diff16
    add rdi, 16
    add rsi, 16
    sub rdx, 16
    cmp rdx, 16
    jae .loop16
.cmp8:
    cmp rdx, 8
    jb .cmp1
    mov r8, [rdi]
    mov r9, [rsi]
    cmp r8, r9
    jne .cmp1
    add rdi, 8
    add rsi, 8
    sub rdx, 8
.cmp1:
    test rdx, rdx
    jz .eq
.b_loop:
    movzx eax, byte [rdi]
    movzx ecx, byte [rsi]
    cmp eax, ecx
    jne .diff_ret
    inc rdi
    inc rsi
    dec rdx
    jnz .b_loop
.eq:
    xor eax, eax
    ret
.diff16:
    not eax
    bsf ecx, eax
    movzx eax, byte [rdi + rcx]
    movzx ecx, byte [rsi + rcx]
.diff_ret:
    sub rax, rcx
    ret

global rt_memchr
; rt_memchr(const void *s, int byte, uint64_t n) -> ptr or NULL
rt_memchr:
    test rdx, rdx
    jz .not_found
    mov eax, esi
    mov rcx, rdx
    cld
    repne scasb
    jne .not_found
    lea rax, [rdi - 1]
    ret
.not_found:
    xor eax, eax
    ret

global rt_strlen
; rt_strlen(const char *s) -> uint64_t
rt_strlen:
    xor eax, eax
    test rdi, rdi
    jz .done
    pxor xmm1, xmm1
.loop:
    ; Guard-page-safe 16-byte SSE2 check when within current 4 KiB page
    lea rcx, [rdi + rax]
    and ecx, 4095
    cmp ecx, 4080
    ja .byte
    movdqu xmm0, [rdi + rax]
    pcmpeqb xmm0, xmm1
    pmovmskb edx, xmm0
    test edx, edx
    jnz .found16
    add rax, 16
    jmp .loop
.found16:
    bsf edx, edx
    add rax, rdx
    ret
.byte:
    cmp byte [rdi + rax], 0
    je .done
    inc rax
    jmp .loop
.done:
    ret
