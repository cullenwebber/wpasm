; ============================================================================
; crypto.asm — RFC 1321 MD5 & FIPS 180-4 SHA-1 (zero-libc x86-64 NASM)
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern rt_memcpy, rt_memset
extern str_new

section .rodata
align 4
md5_k:
    dd 0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee
    dd 0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501
    dd 0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be
    dd 0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821
    dd 0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa
    dd 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8
    dd 0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed
    dd 0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a
    dd 0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c
    dd 0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70
    dd 0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05
    dd 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665
    dd 0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039
    dd 0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1
    dd 0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1
    dd 0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391

md5_s:
    db  7, 12, 17, 22,  7, 12, 17, 22,  7, 12, 17, 22,  7, 12, 17, 22
    db  5,  9, 14, 20,  5,  9, 14, 20,  5,  9, 14, 20,  5,  9, 14, 20
    db  4, 11, 16, 23,  4, 11, 16, 23,  4, 11, 16, 23,  4, 11, 16, 23
    db  6, 10, 15, 21,  6, 10, 15, 21,  6, 10, 15, 21,  6, 10, 15, 21

hex_chars: db "0123456789abcdef"

section .text

; ============================================================================
; MD5 (RFC 1321)
; ============================================================================
; Internal: _md5_block(uint32_t state[4] in rdi, const uint8_t block[64] in rsi)
_md5_block:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp

    mov r8d,  [rdi + 0]         ; A
    mov r9d,  [rdi + 4]         ; B
    mov r10d, [rdi + 8]         ; C
    mov r11d, [rdi + 12]        ; D

    lea r14, [md5_k]
    lea r15, [md5_s]
    xor ecx, ecx                ; i = 0..63
.round:
    cmp ecx, 16
    jb .r0
    cmp ecx, 32
    jb .r1
    cmp ecx, 48
    jb .r2
    ; Round 3 (48..63): I = C ^ (B | ~D), g = (7*i) & 15
    mov eax, r11d
    not eax
    or eax, r9d
    xor eax, r10d
    imul edx, ecx, 7
    and edx, 15
    jmp .mix
.r0:
    ; Round 0 (0..15): F = (B & C) | (~B & D), g = i
    mov eax, r9d
    and eax, r10d
    mov ebx, r9d
    not ebx
    and ebx, r11d
    or eax, ebx
    mov edx, ecx
    jmp .mix
.r1:
    ; Round 1 (16..31): G = (D & B) | (~D & C), g = (5*i + 1) & 15
    mov eax, r11d
    and eax, r9d
    mov ebx, r11d
    not ebx
    and ebx, r10d
    or eax, ebx
    imul edx, ecx, 5
    inc edx
    and edx, 15
    jmp .mix
.r2:
    ; Round 2 (32..47): H = B ^ C ^ D, g = (3*i + 5) & 15
    mov eax, r9d
    xor eax, r10d
    xor eax, r11d
    imul edx, ecx, 3
    add edx, 5
    and edx, 15

.mix:
    add eax, r8d                ; F + A
    add eax, [r14 + rcx*4]      ; + K[i]
    add eax, [rsi + rdx*4]      ; + M[g]
    mov r12d, ecx               ; save i
    movzx ecx, byte [r15 + r12] ; shift count
    rol eax, cl
    add eax, r9d                ; + B
    ; Rotate (A,B,C,D) -> (D, new_B, B, C)
    mov r8d, r11d               ; A = D
    mov r11d, r10d              ; D = C
    mov r10d, r9d               ; C = B
    mov r9d, eax                ; B = new_B
    mov ecx, r12d
    inc ecx
    cmp ecx, 64
    jb .round

    add [rdi + 0],  r8d
    add [rdi + 4],  r9d
    add [rdi + 8],  r10d
    add [rdi + 12], r11d

    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global md5_raw
; md5_raw(const uint8_t *data, uint64_t len, uint8_t out16[16])
md5_raw:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 160                ; [rsp+0]=state[16], [rsp+16]=pad[128] (5 pushes + 160 = 200, +8=208, 16-aligned)
    mov r12, rdi                ; data
    mov r13, rsi                ; len
    mov r14, rdx                ; out16

    mov dword [rsp + 0],  0x67452301
    mov dword [rsp + 4],  0xefcdab89
    mov dword [rsp + 8],  0x98badcfe
    mov dword [rsp + 12], 0x10325476

    ; Process full 64-byte blocks
    mov rbx, r13
    and rbx, ~63                ; full_bytes
    xor r15d, r15d
.full:
    cmp r15, rbx
    jae .pad
    mov rdi, rsp
    lea rsi, [r12 + r15]
    call _md5_block
    add r15, 64
    jmp .full

.pad:
    ; Zero 128-byte pad buffer
    lea rdi, [rsp + 16]
    xor esi, esi
    mov rdx, 128
    call rt_memset

    ; Copy remaining rem = len - full_bytes (< 64)
    mov rdx, r13
    sub rdx, rbx
    test rdx, rdx
    jz .put80
    lea rdi, [rsp + 16]
    lea rsi, [r12 + rbx]
    mov [rsp + 144], rdx
    call rt_memcpy
    mov rdx, [rsp + 144]
.put80:
    mov byte [rsp + 16 + rdx], 0x80
    ; Determine if 1 or 2 blocks needed (rem < 56 -> 1 block, else 2 blocks)
    mov rax, r13
    shl rax, 3                  ; bit length
    cmp rdx, 56
    jae .two_blocks
    mov [rsp + 16 + 56], rax
    mov rdi, rsp
    lea rsi, [rsp + 16]
    call _md5_block
    jmp .copy_out
.two_blocks:
    mov [rsp + 16 + 120], rax
    mov rdi, rsp
    lea rsi, [rsp + 16]
    call _md5_block
    mov rdi, rsp
    lea rsi, [rsp + 16 + 64]
    call _md5_block

.copy_out:
    mov rax, [rsp + 0]
    mov [r14 + 0], rax
    mov rax, [rsp + 8]
    mov [r14 + 8], rax

    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global md5_hex
; md5_hex(const uint8_t *data, uint64_t len) -> Str* (32 lowercase hex chars)
md5_hex:
    sub rsp, 56                 ; [rsp+0]=raw[16], [rsp+16]=hex[32] (56+8=64, 16-aligned!)
    mov rdx, rsp
    call md5_raw
    lea r8, [hex_chars]
    xor ecx, ecx
.loop:
    movzx eax, byte [rsp + rcx]
    mov edx, eax
    shr edx, 4
    and eax, 15
    mov dl, [r8 + rdx]
    mov al, [r8 + rax]
    mov [rsp + 16 + rcx*2], dl
    mov [rsp + 16 + rcx*2 + 1], al
    inc ecx
    cmp ecx, 16
    jb .loop
    lea rdi, [rsp + 16]
    mov rsi, 32
    call str_new
    add rsp, 56
    ret

; ============================================================================
; SHA-1 (FIPS 180-4)
; ============================================================================
; Internal: _sha1_block(uint32_t state[5] in rdi, const uint8_t block[64] in rsi)
_sha1_block:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    sub rsp, 328                ; W[80] = 320 bytes + 8 align (6 pushes + 328 = 376 + 8 = 384, 16-aligned!)

    ; Load W[0..15] big-endian -> host uint32
    xor ecx, ecx
.load_w:
    mov eax, [rsi + rcx*4]
    bswap eax
    mov [rsp + rcx*4], eax
    inc ecx
    cmp ecx, 16
    jb .load_w

    ; Expand W[16..79]
.exp_w:
    mov eax, [rsp + rcx*4 - 12] ; W[t-3]
    xor eax, [rsp + rcx*4 - 32] ; W[t-8]
    xor eax, [rsp + rcx*4 - 56] ; W[t-14]
    xor eax, [rsp + rcx*4 - 64] ; W[t-16]
    rol eax, 1
    mov [rsp + rcx*4], eax
    inc ecx
    cmp ecx, 80
    jb .exp_w

    mov r8d,  [rdi + 0]         ; a
    mov r9d,  [rdi + 4]         ; b
    mov r10d, [rdi + 8]         ; c
    mov r11d, [rdi + 12]        ; d
    mov r12d, [rdi + 16]        ; e

    xor ecx, ecx
.round:
    cmp ecx, 20
    jb .s0
    cmp ecx, 40
    jb .s1
    cmp ecx, 60
    jb .s2
    ; 60..79: f = b ^ c ^ d, k = 0xCA62C1D6
    mov eax, r9d
    xor eax, r10d
    xor eax, r11d
    mov edx, 0xCA62C1D6
    jmp .smix
.s0:
    ; 0..19: f = (b & c) | (~b & d), k = 0x5A827999
    mov eax, r9d
    and eax, r10d
    mov ebx, r9d
    not ebx
    and ebx, r11d
    or eax, ebx
    mov edx, 0x5A827999
    jmp .smix
.s1:
    ; 20..39: f = b ^ c ^ d, k = 0x6ED9EBA1
    mov eax, r9d
    xor eax, r10d
    xor eax, r11d
    mov edx, 0x6ED9EBA1
    jmp .smix
.s2:
    ; 40..59: f = (b & c) | (b & d) | (c & d), k = 0x8F1BBCDC
    mov eax, r9d
    and eax, r10d
    mov ebx, r9d
    and ebx, r11d
    or eax, ebx
    mov ebx, r10d
    and ebx, r11d
    or eax, ebx
    mov edx, 0x8F1BBCDC

.smix:
    mov ebx, r8d
    rol ebx, 5
    add eax, ebx                ; rol5(a) + f
    add eax, r12d               ; + e
    add eax, edx                ; + k
    add eax, [rsp + rcx*4]      ; + W[t]

    mov r12d, r11d              ; e = d
    mov r11d, r10d              ; d = c
    mov r10d, r9d
    rol r10d, 30                ; c = rol30(b)
    mov r9d, r8d                ; b = a
    mov r8d, eax                ; a = temp

    inc ecx
    cmp ecx, 80
    jb .round

    add [rdi + 0],  r8d
    add [rdi + 4],  r9d
    add [rdi + 8],  r10d
    add [rdi + 12], r11d
    add [rdi + 16], r12d

    add rsp, 328
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global sha1_raw
; sha1_raw(const uint8_t *data, uint64_t len, uint8_t out20[20])
sha1_raw:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 160                ; [rsp+0]=state[20], [rsp+24]=pad[128]
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx

    mov dword [rsp + 0],  0x67452301
    mov dword [rsp + 4],  0xEFCDAB89
    mov dword [rsp + 8],  0x98BADCFE
    mov dword [rsp + 12], 0x10325476
    mov dword [rsp + 16], 0xC3D2E1F0

    mov rbx, r13
    and rbx, ~63
    xor r15d, r15d
.full:
    cmp r15, rbx
    jae .pad
    mov rdi, rsp
    lea rsi, [r12 + r15]
    call _sha1_block
    add r15, 64
    jmp .full

.pad:
    lea rdi, [rsp + 24]
    xor esi, esi
    mov rdx, 128
    call rt_memset

    mov rdx, r13
    sub rdx, rbx
    test rdx, rdx
    jz .put80
    lea rdi, [rsp + 24]
    lea rsi, [r12 + rbx]
    mov [rsp + 152], rdx
    call rt_memcpy
    mov rdx, [rsp + 152]
.put80:
    mov byte [rsp + 24 + rdx], 0x80
    mov rax, r13
    shl rax, 3                  ; bit length
    bswap rax                   ; SHA-1 length is big-endian!
    cmp rdx, 56
    jae .two
    mov [rsp + 24 + 56], rax
    mov rdi, rsp
    lea rsi, [rsp + 24]
    call _sha1_block
    jmp .out
.two:
    mov [rsp + 24 + 120], rax
    mov rdi, rsp
    lea rsi, [rsp + 24]
    call _sha1_block
    mov rdi, rsp
    lea rsi, [rsp + 24 + 64]
    call _sha1_block

.out:
    xor ecx, ecx
.store:
    mov eax, [rsp + rcx*4]
    bswap eax
    mov [r14 + rcx*4], eax
    inc ecx
    cmp ecx, 5
    jb .store

    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global sha1_hex
; sha1_hex(const uint8_t *data, uint64_t len) -> Str* (40 lowercase hex chars)
sha1_hex:
    sub rsp, 72                 ; [rsp+0]=raw[20], [rsp+24]=hex[40]
    mov rdx, rsp
    call sha1_raw
    lea r8, [hex_chars]
    xor ecx, ecx
.loop:
    movzx eax, byte [rsp + rcx]
    mov edx, eax
    shr edx, 4
    and eax, 15
    mov dl, [r8 + rdx]
    mov al, [r8 + rax]
    mov [rsp + 24 + rcx*2], dl
    mov [rsp + 24 + rcx*2 + 1], al
    inc ecx
    cmp ecx, 20
    jb .loop
    lea rdi, [rsp + 24]
    mov rsi, 40
    call str_new
    add rsp, 72
    ret
