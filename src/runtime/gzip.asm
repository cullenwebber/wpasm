; ============================================================================
; src/runtime/gzip.asm — Pure x86-64 NASM RFC 1952 Gzip + RFC 1951 Dynamic
; Huffman (BTYPE=10) + Hash-Chain Lazy LZ77 DEFLATE Compressor
; (Zero libc, raw x86-64, 100% browser/zlib/gzip compatible)
;
; API:
;   rt_gzip_compress(const uint8_t *src, uint64_t src_len,
;                    uint8_t *dst, uint64_t dst_cap) -> compressed_len or -1
; ============================================================================
bits 64
default rel

%include "runtime.inc"

%define LZ_HASH_BITS    14
%define LZ_HASH_SIZE    (1 << LZ_HASH_BITS)
%define LZ_HASH_MASK    (LZ_HASH_SIZE - 1)
%define LZ_WIN_SIZE     32768
%define LZ_WIN_MASK     (LZ_WIN_SIZE - 1)
%define LZ_MAX_DIST     32768
%define LZ_MAX_MATCH    258
%define LZ_MAX_CHAIN    24
%define MAX_TOKENS      65500

section .rodata
; Gzip 10-byte RFC 1952 header (ID1=1F, ID2=8B, CM=8, FLG=0, MTIME=0, XFL=2, OS=3 Unix)
gzip_hdr10:     db 0x1F, 0x8B, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02, 0x03

; RFC 1951 code-length alphabet zigzag order (19 entries)
cl_order:
    db 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15

; RFC 1951 Length base table for symbols 257..285 (29 entries, uint16_t)
align 2
len_base:
    dw 3, 4, 5, 6, 7, 8, 9, 10
    dw 11, 13, 15, 17, 19, 23, 27, 31
    dw 35, 43, 51, 59, 67, 83, 99, 115
    dw 131, 163, 195, 227, 258

; RFC 1951 Length extra bits for symbols 257..285 (29 entries, uint8_t)
len_extra:
    db 0, 0, 0, 0, 0, 0, 0, 0
    db 1, 1, 1, 1, 2, 2, 2, 2
    db 3, 3, 3, 3, 4, 4, 4, 4
    db 5, 5, 5, 5, 0

; RFC 1951 Distance base table for symbols 0..29 (30 entries, uint16_t)
align 2
dist_base:
    dw 1, 2, 3, 4, 5, 7, 9, 13
    dw 17, 25, 33, 49, 65, 97, 129, 193
    dw 257, 385, 513, 769, 1025, 1537, 2049, 3073
    dw 4097, 6145, 8193, 12289, 16385, 24577

; RFC 1951 Distance extra bits for symbols 0..29 (30 entries, uint8_t)
dist_extra:
    db 0, 0, 0, 0, 1, 1, 2, 2
    db 3, 3, 4, 4, 5, 5, 6, 6
    db 7, 7, 8, 8, 9, 9, 10, 10
    db 11, 11, 12, 12, 13, 13

section .bss
alignb 16
g_crc32_init:   resq 1
g_crc32_tab:    resd 256

; Hash-chain LZ77 state
g_lz_head:      resd LZ_HASH_SIZE
g_lz_prev:      resd LZ_WIN_SIZE
g_tok_buf:      resd (MAX_TOKENS + 64)

; Dynamic Huffman tables (zero heap allocations)
g_lit_freq:     resd 286
g_dist_freq:    resd 30
g_cl_freq:      resd 19

g_lit_len:      resb 288
g_dist_len:     resb 32
g_cl_len:       resb 24

alignb 2
g_lit_code:     resw 288
g_dist_code:    resw 32
g_cl_code:      resw 24

; RLE encoding buffers for HLIT + HDIST lengths (<= 316)
g_all_lens:     resb 320
g_rle_sym:      resb 320
g_rle_ext:      resb 320

; Huffman tree builder scratch (max 286 leaves -> 571 nodes)
alignb 8
g_h_weight:     resq 576
g_h_parent:     resd 576
g_h_sym:        resw 288
g_h_depth:      resb 288
g_h_alive:      resb 576
alignb 4
g_bl_count:     resd 20
g_next_code:    resd 20

section .text

; ============================================================================
; Internal: _crc32_compute(const uint8_t *buf, uint64_t len) -> uint32_t CRC32
; ============================================================================
_crc32_compute:
    cmp qword [g_crc32_init], 0
    jne .run
    lea r8, [g_crc32_tab]
    xor ecx, ecx
.t_outer:
    mov eax, ecx
    mov edx, 8
.t_inner:
    test eax, 1
    jz .t_shr
    shr eax, 1
    xor eax, 0xEDB88320
    jmp .t_next
.t_shr:
    shr eax, 1
.t_next:
    dec edx
    jnz .t_inner
    mov [r8 + rcx*4], eax
    inc ecx
    cmp ecx, 256
    jb .t_outer
    mov qword [g_crc32_init], 1
.run:
    lea r8, [g_crc32_tab]
    mov eax, 0xFFFFFFFF
    xor ecx, ecx
.loop:
    cmp rcx, rsi
    jae .done
    movzx edx, byte [rdi + rcx]
    xor dl, al
    movzx edx, dl
    shr eax, 8
    xor eax, [r8 + rdx*4]
    inc rcx
    jmp .loop
.done:
    not eax
    ret

; ============================================================================
; Internal: _rev_bits(uint32_t val, uint32_t nbits) -> uint32_t bit-reversed
; ============================================================================
_rev_bits:
    xor eax, eax
    mov ecx, esi
    test ecx, ecx
    jz .done
.rl:
    shl eax, 1
    mov edx, edi
    and edx, 1
    or eax, edx
    shr edi, 1
    dec ecx
    jnz .rl
.done:
    ret

; ============================================================================
; Internal: _len_to_code(uint32_t mlen) -> eax = idx (0..28, sym = 257 + idx)
; ============================================================================
_len_to_code:
    lea rsi, [len_base]
    xor eax, eax
.l:
    cmp eax, 28
    jae .done
    movzx ecx, word [rsi + rax*2 + 2]
    cmp edi, ecx
    jb .done
    inc eax
    jmp .l
.done:
    ret

; ============================================================================
; Internal: _dist_to_code(uint32_t dist) -> eax = idx (0..29)
; ============================================================================
_dist_to_code:
    lea rsi, [dist_base]
    xor eax, eax
.l:
    cmp eax, 29
    jae .done
    movzx ecx, word [rsi + rax*2 + 2]
    cmp edi, ecx
    jb .done
    inc eax
    jmp .l
.done:
    ret

; ============================================================================
; Internal: _build_huff(const uint32_t *freqs, uint32_t nsyms, uint32_t max_bits,
;                       uint8_t *out_lens, uint16_t *out_codes)
; Length-limited Kraft-exact canonical Huffman code generator (RFC 1951).
; ============================================================================
_build_huff:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    ; Entry%16==8, 6 pushes(48) -> %16==8; sub 40 -> %16==0!
    ; [rsp+0]  = freqs
    ; [rsp+8]  = nsyms
    ; [rsp+16] = max_bits
    ; [rsp+24] = out_lens
    ; [rsp+32] = out_codes
    sub rsp, 40
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov [rsp + 16], rdx
    mov [rsp + 24], rcx
    mov [rsp + 32], r8

    ; Zero out_lens[0..nsyms-1] and out_codes[0..nsyms-1]
    xor eax, eax
.z_out:
    cmp rax, rsi
    jae .z_done
    mov byte [rcx + rax], 0
    mov word [r8 + rax*2], 0
    inc rax
    jmp .z_out
.z_done:

    ; Collect active symbols (freq > 0) into g_h_sym[0..n-1] & g_h_weight[0..n-1]
    xor r12d, r12d              ; n = 0
    xor ebx, ebx                ; sym = 0
    lea r9, [g_h_weight]
    lea r10, [g_h_sym]
    lea r11, [g_h_parent]
    lea r14, [g_h_alive]
.col_loop:
    cmp rbx, [rsp + 8]
    jae .col_done
    mov rdi, [rsp + 0]
    mov eax, dword [rdi + rbx*4]
    test eax, eax
    jz .col_next
    mov [r9 + r12*8], rax
    mov [r10 + r12*2], bx
    mov dword [r11 + r12*4], -1
    mov byte [r14 + r12], 1
    inc r12d
.col_next:
    inc ebx
    jmp .col_loop
.col_done:

    ; Edge cases: n == 0 or n == 1
    test r12d, r12d
    jnz .chk_one
    mov rcx, [rsp + 24]
    mov byte [rcx + 0], 1
    jmp .ret_done
.chk_one:
    cmp r12d, 1
    jne .build_tree
    movzx eax, word [r10 + 0]
    mov rcx, [rsp + 24]
    mov byte [rcx + rax], 1
    jmp .ret_done

.build_tree:
    ; n = r12d (>= 2). Build n - 1 internal nodes at indices n .. 2n - 2
    xor r13d, r13d              ; step = 0
    lea r15d, [r12d - 1]        ; n - 1
.tree_step:
    cmp r13d, r15d
    jae .calc_depths
    ; Find two smallest alive nodes in 0 .. n + step - 1
    lea ebp, [r12d + r13d]      ; limit = n + step
    mov eax, -1                 ; m1
    mov edx, -1                 ; m2
    xor ecx, ecx                ; i = 0
.min_scan:
    cmp ecx, ebp
    jae .merge_nodes
    cmp byte [r14 + rcx], 0
    je .min_next
    mov r8, [r9 + rcx*8]        ; weight[i]
    cmp eax, -1
    je .set_m1
    cmp r8, [r9 + rax*8]
    jae .chk_m2
.set_m1:
    mov edx, eax                ; m2 = m1
    mov eax, ecx                ; m1 = i
    jmp .min_next
.chk_m2:
    cmp edx, -1
    je .set_m2
    cmp r8, [r9 + rdx*8]
    jae .min_next
.set_m2:
    mov edx, ecx
.min_next:
    inc ecx
    jmp .min_scan

.merge_nodes:
    ; nid = ebp (n + step)
    mov r8, [r9 + rax*8]
    add r8, [r9 + rdx*8]
    mov [r9 + rbp*8], r8
    mov dword [r11 + rbp*4], -1
    mov [r11 + rax*4], ebp
    mov [r11 + rdx*4], ebp
    mov byte [r14 + rax], 0
    mov byte [r14 + rdx], 0
    mov byte [r14 + rbp], 1
    inc r13d
    jmp .tree_step

.calc_depths:
    ; Compute depth of each leaf 0..n-1, clamping to max_bits
    mov r15d, [rsp + 16]        ; max_bits
    xor r13d, r13d              ; need_limit = 0
    lea r14, [g_h_depth]
    xor ecx, ecx
.dep_loop:
    cmp ecx, r12d
    jae .chk_limit
    xor edx, edx                ; d = 0
    mov eax, ecx
.dep_up:
    mov eax, [r11 + rax*4]
    cmp eax, -1
    je .dep_store
    inc edx
    jmp .dep_up
.dep_store:
    cmp edx, r15d
    jbe .dep_ok
    mov edx, r15d
    mov r13d, 1
.dep_ok:
    mov [r14 + rcx], dl
    inc ecx
    jmp .dep_loop

.chk_limit:
    test r13d, r13d
    jz .assign_lens

    ; Kraft-exact length repair: K = sum(1 << (max_bits - d)) - (1 << max_bits)
    xor rbx, rbx                ; sum
    xor ecx, ecx
.k_sum:
    cmp ecx, r12d
    jae .k_sum_done
    movzx eax, byte [r14 + rcx]
    mov edx, r15d
    sub edx, eax                ; max_bits - d
    mov eax, 1
    push rcx
    mov ecx, edx
    shl eax, cl
    pop rcx
    add rbx, rax
    inc ecx
    jmp .k_sum
.k_sum_done:
    mov eax, 1
    mov ecx, r15d
    shl eax, cl
    sub rbx, rax                ; rbx = K (signed int64)

.k_fix_pos:
    test rbx, rbx
    jle .assign_lens
    ; Find best leaf with d < max_bits && (1 << (max_bits - 1 - d)) <= K
    mov ebp, -1                 ; best idx
    xor r13d, r13d              ; best_d
    xor ecx, ecx
.k_scan1:
    cmp ecx, r12d
    jae .k_scan1_done
    movzx eax, byte [r14 + rcx] ; d
    cmp eax, r15d
    jae .k_s1_next
    mov edx, r15d
    dec edx
    sub edx, eax                ; max_bits - 1 - d
    mov r8d, 1
    push rcx
    mov ecx, edx
    shl r8, cl                  ; reduction
    pop rcx
    cmp r8, rbx
    ja .k_s1_next
    cmp ebp, -1
    je .k_s1_take
    cmp eax, r13d
    ja .k_s1_take
    jb .k_s1_next
    mov r8, [r9 + rcx*8]
    cmp r8, [r9 + rbp*8]
    jae .k_s1_next
.k_s1_take:
    mov ebp, ecx
    mov r13d, eax
.k_s1_next:
    inc ecx
    jmp .k_scan1
.k_scan1_done:
    cmp ebp, -1
    jne .k_inc_ebp

    ; Overshoot fallback: pick deepest leaf with d < max_bits, increment it, then tighten K < 0 -> 0
    xor ecx, ecx
.k_over:
    cmp ecx, r12d
    jae .k_over_do
    movzx eax, byte [r14 + rcx]
    cmp eax, r15d
    jae .k_over_n
    cmp ebp, -1
    je .k_over_t
    cmp eax, r13d
    jbe .k_over_n
.k_over_t:
    mov ebp, ecx
    mov r13d, eax
.k_over_n:
    inc ecx
    jmp .k_over
.k_over_do:
    inc byte [r14 + rbp]
    movzx eax, byte [r14 + rbp]
    mov edx, r15d
    sub edx, eax
    mov r8d, 1
    mov ecx, edx
    shl r8, cl
    sub rbx, r8                 ; K is now < 0
.k_fix_neg:
    test rbx, rbx
    jge .k_fix_pos
    mov r11, rbx
    neg r11                     ; need = -K
    mov ebp, -1
    xor r13d, r13d
    xor ecx, ecx
.k_scan2:
    cmp ecx, r12d
    jae .k_scan2_done
    movzx eax, byte [r14 + rcx]
    cmp eax, 1
    jbe .k_s2_n
    mov edx, r15d
    sub edx, eax                ; max_bits - d (gain from d -> d-1)
    mov r8d, 1
    push rcx
    mov ecx, edx
    shl r8, cl
    pop rcx
    cmp r8, r11
    ja .k_s2_n
    cmp ebp, -1
    je .k_s2_t
    cmp eax, r13d
    ja .k_s2_t
    jb .k_s2_n
    mov r8, [r9 + rcx*8]
    cmp r8, [r9 + rbp*8]
    jbe .k_s2_n
.k_s2_t:
    mov ebp, ecx
    mov r13d, eax
.k_s2_n:
    inc ecx
    jmp .k_scan2
.k_scan2_done:
    dec byte [r14 + rbp]
    movzx eax, byte [r14 + rbp]
    mov edx, r15d
    sub edx, eax
    dec edx                     ; max_bits - new_d - 1 = max_bits - old_d
    mov r8d, 1
    mov ecx, edx
    shl r8, cl
    add rbx, r8
    jmp .k_fix_neg

.k_inc_ebp:
    inc byte [r14 + rbp]
    movzx eax, byte [r14 + rbp]
    mov edx, r15d
    sub edx, eax
    mov r8d, 1
    mov ecx, edx
    shl r8, cl
    sub rbx, r8
    jmp .k_fix_pos

.assign_lens:
    ; Scatter depths into out_lens[sym]
    mov rcx, [rsp + 24]
    lea r10, [g_h_sym]
    lea r14, [g_h_depth]
    xor edx, edx
.scat:
    cmp edx, r12d
    jae .gen_codes
    movzx eax, word [r10 + rdx*2]
    mov r8b, [r14 + rdx]
    mov [rcx + rax], r8b
    inc edx
    jmp .scat

.gen_codes:
    ; RFC 1951 Section 3.2.2 canonical code assignment + bit reversal
    lea r9, [g_bl_count]
    lea r10, [g_next_code]
    xor eax, eax
.z_bl:
    cmp eax, 20
    jae .cnt_bl
    mov dword [r9 + rax*4], 0
    mov dword [r10 + rax*4], 0
    inc eax
    jmp .z_bl
.cnt_bl:
    mov rcx, [rsp + 24]
    mov rdx, [rsp + 8]          ; nsyms
    xor eax, eax
.cbl_l:
    cmp rax, rdx
    jae .calc_next
    movzx r8d, byte [rcx + rax]
    inc dword [r9 + r8*4]
    inc rax
    jmp .cbl_l
.calc_next:
    mov dword [r9 + 0], 0
    xor eax, eax                ; code = 0
    mov ebx, 1                  ; bits = 1
    mov r15d, [rsp + 16]        ; max_bits
.nc_l:
    cmp ebx, r15d
    ja .assign_c
    add eax, [r9 + rbx*4 - 4]
    shl eax, 1
    mov [r10 + rbx*4], eax
    inc ebx
    jmp .nc_l
.assign_c:
    xor ebx, ebx
    mov r12, [rsp + 8]          ; nsyms
    mov r13, [rsp + 24]         ; out_lens
    mov r14, [rsp + 32]         ; out_codes
.ac_l:
    cmp rbx, r12
    jae .ret_done
    movzx esi, byte [r13 + rbx] ; len
    test esi, esi
    jz .ac_next
    mov edi, [r10 + rsi*4]
    inc dword [r10 + rsi*4]
    call _rev_bits
    mov [r14 + rbx*2], ax
.ac_next:
    inc rbx
    jmp .ac_l

.ret_done:
    add rsp, 40
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _lz_insert(const uint8_t *src, uint64_t pos)
; Inserts 3-byte hash at src[pos..pos+2] into hash chain.
; ============================================================================
_lz_insert:
    movzx eax, byte [rdi + rsi]
    movzx ecx, byte [rdi + rsi + 1]
    movzx edx, byte [rdi + rsi + 2]
    shl eax, 10
    shl ecx, 5
    xor eax, ecx
    xor eax, edx
    imul eax, 0x9E3779B1
    shr eax, (32 - LZ_HASH_BITS)
    and eax, LZ_HASH_MASK
    lea r8, [g_lz_head]
    lea r9, [g_lz_prev]
    mov edx, [r8 + rax*4]       ; old head
    mov r10, rsi
    and r10, LZ_WIN_MASK
    mov [r9 + r10*4], edx
    mov [r8 + rax*4], esi
    ret

; ============================================================================
; Internal: _lz_find_match(const uint8_t *src, uint64_t src_len, uint64_t pos)
; Inserts pos into hash chain & walks up to LZ_MAX_CHAIN candidates.
; Returns: eax = best_len (0 or 3..258), edx = best_dist (1..32768)
; ============================================================================
_lz_find_match:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; rdi=src, rsi=src_len, rdx=pos
    movzx eax, byte [rdi + rdx]
    movzx ecx, byte [rdi + rdx + 1]
    movzx r8d, byte [rdi + rdx + 2]
    shl eax, 10
    shl ecx, 5
    xor eax, ecx
    xor eax, r8d
    imul eax, 0x9E3779B1
    shr eax, (32 - LZ_HASH_BITS)
    and eax, LZ_HASH_MASK

    lea r9, [g_lz_head]
    lea r10, [g_lz_prev]
    mov r11d, [r9 + rax*4]      ; cand = head[h]
    mov rcx, rdx
    and rcx, LZ_WIN_MASK
    mov [r10 + rcx*4], r11d     ; prev[pos & mask] = cand
    mov [r9 + rax*4], edx       ; head[h] = pos

    ; max_mlen = min(258, src_len - pos)
    mov r12, rsi
    sub r12, rdx
    cmp r12, LZ_MAX_MATCH
    jbe .cap_ok
    mov r12d, LZ_MAX_MATCH
.cap_ok:
    xor r13d, r13d              ; best_len = 0
    xor r14d, r14d              ; best_dist = 0
    mov r15d, LZ_MAX_CHAIN      ; chain steps left
    lea r8, [rdi + rdx]         ; cur_ptr = src + pos

.chain_loop:
    cmp r11d, 0
    jl .done
    mov rcx, rdx
    sub rcx, r11                ; dist = pos - cand
    test rcx, rcx
    jz .done
    cmp rcx, LZ_MAX_DIST
    ja .done

    lea r9, [rdi + r11]         ; cand_ptr = src + cand
    ; Quick reject on byte at best_len (if best_len >= 3) & first 3 bytes
    cmp r13d, 3
    jb .chk3
    mov bl, [r8 + r13]
    cmp bl, [r9 + r13]
    jne .next_cand
.chk3:
    mov ax, [r8]
    cmp ax, [r9]
    jne .next_cand
    mov al, [r8 + 2]
    cmp al, [r9 + 2]
    jne .next_cand

    ; Extend match
    mov ebx, 3
.ext:
    cmp rbx, r12
    jae .ext_done
    mov al, [r8 + rbx]
    cmp al, [r9 + rbx]
    jne .ext_done
    inc rbx
    jmp .ext
.ext_done:
    cmp ebx, r13d
    jbe .next_cand
    mov r13d, ebx
    mov r14d, ecx
    cmp r13d, r12d              ; reached max possible length?
    jae .done
.next_cand:
    dec r15d
    jz .done
    mov eax, r11d
    and eax, LZ_WIN_MASK
    mov eax, [r10 + rax*4]
    cmp eax, r11d
    jge .done                   ; prevent cycle if window wrapped
    mov r11d, eax
    jmp .chain_loop

.done:
    mov eax, r13d
    mov edx, r14d
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; rt_gzip_compress(const uint8_t *src, uint64_t src_len,
;                  uint8_t *dst, uint64_t dst_cap) -> compressed_len or -1
; ============================================================================
global rt_gzip_compress
rt_gzip_compress:
    cmp rcx, 32
    jb .fail_fast
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    ; Entry%16==8, 6 pushes(48) -> %16==8; sub 88 -> %16==0!
    ; Stack:
    ;   [rsp+0]  = pos
    ;   [rsp+8]  = dst_start
    ;   [rsp+16] = crc32
    ;   [rsp+24] = tok_cnt
    ;   [rsp+32] = hlit
    ;   [rsp+40] = hdist
    ;   [rsp+48] = rle_cnt
    ;   [rsp+56] = bfinal
    ;   [rsp+64] = m1_len / scratch
    ;   [rsp+72] = m1_dist / scratch
    sub rsp, 88
    mov r12, rdi                ; src
    mov r13, rsi                ; src_len
    mov [rsp + 8], rdx          ; dst_start
    mov r14, rdx                ; dst_cur
    lea r15, [rdx + rcx - 16]   ; safe dst_limit

    ; Compute CRC-32
    mov rdi, r12
    mov rsi, r13
    call _crc32_compute
    mov [rsp + 16], rax

    ; Clear LZ77 head & prev tables to -1
    lea rdi, [g_lz_head]
    mov eax, -1
    mov ecx, LZ_HASH_SIZE
    cld
    rep stosd
    lea rdi, [g_lz_prev]
    mov eax, -1
    mov ecx, LZ_WIN_SIZE
    rep stosd

    ; Emit 10-byte RFC 1952 Gzip header
    mov rax, [gzip_hdr10]
    mov [r14], rax
    mov ax, [gzip_hdr10 + 8]
    mov [r14 + 8], ax
    add r14, 10

    xor ebx, ebx                ; bit_buf = 0
    xor ebp, ebp                ; bit_cnt = 0
    mov qword [rsp + 0], 0      ; pos = 0

; Inline bit-output macros (r14=dst_cur, r15=dst_limit, rbx=bit_buf, ebp=bit_cnt)
%macro FLUSH_BITS 0
%%fb:
    cmp ebp, 8
    jb %%fb_done
    cmp r14, r15
    jae .overflow
    mov [r14], bl
    inc r14
    shr rbx, 8
    sub ebp, 8
    jmp %%fb
%%fb_done:
%endmacro

%macro PUT_BITS_REG 2
    ; %1 = 64-bit reg holding value, %2 = 32-bit reg/imm holding bit count
    mov ecx, ebp
    shl %1, cl
    or rbx, %1
    add ebp, %2
    FLUSH_BITS
%endmacro

; ============================================================================
; Block loop: tokenize up to MAX_TOKENS per Dynamic Huffman block
; ============================================================================
.block_loop:
    ; Zero frequency tables
    lea rdi, [g_lit_freq]
    xor eax, eax
    mov ecx, 286
    cld
    rep stosd
    lea rdi, [g_dist_freq]
    mov ecx, 30
    rep stosd
    mov dword [g_lit_freq + 256*4], 1   ; EOB symbol always freq 1
    mov qword [rsp + 24], 0             ; tok_cnt = 0

.tok_loop:
    mov r8, [rsp + 0]           ; pos
    cmp r8, r13
    jae .tok_done
    cmp qword [rsp + 24], MAX_TOKENS
    jae .tok_done

    ; Need >= 3 bytes remaining for LZ77 match
    lea rax, [r8 + 3]
    cmp rax, r13
    ja .tok_lit

    mov rdi, r12
    mov rsi, r13
    mov rdx, r8
    call _lz_find_match         ; eax = m1_len, edx = m1_dist
    cmp eax, 3
    jb .tok_lit

    mov [rsp + 64], rax         ; m1_len
    mov [rsp + 72], rdx         ; m1_dist

    ; Lazy match: if m1_len < 128 && pos + 4 <= src_len, try pos + 1!
    cmp eax, 128
    jae .take_m1
    mov r8, [rsp + 0]
    lea rax, [r8 + 4]
    cmp rax, r13
    ja .take_m1
    mov rdi, r12
    mov rsi, r13
    lea rdx, [r8 + 1]
    call _lz_find_match         ; eax = m2_len, edx = m2_dist
    mov rcx, [rsp + 64]
    inc rcx                     ; require m2_len > m1_len + 1
    cmp rax, rcx
    jbe .take_m1_after_p1

    ; Take lazy match! First emit literal at pos, then emit match at pos+1!
    mov r8, [rsp + 0]
    movzx ecx, byte [r12 + r8]
    mov r9, [rsp + 24]
    lea r10, [g_tok_buf]
    mov [r10 + r9*4], ecx
    inc r9
    mov [rsp + 24], r9
    lea r10, [g_lit_freq]
    inc dword [r10 + rcx*4]
    inc qword [rsp + 0]         ; pos = pos + 1
    mov [rsp + 64], rax         ; mlen = m2_len
    mov [rsp + 72], rdx         ; dist = m2_dist
    ; Note: pos (now old pos+1) is already inserted; insert pos+1 .. pos+mlen-1
    jmp .emit_match_tok_p1_inserted

.take_m1_after_p1:
    ; pos+1 was already inserted by lazy probe; insert pos+2 .. pos+m1_len-1
    mov r8, [rsp + 0]
    mov r9, [rsp + 64]          ; mlen
    mov r10d, 2
.ins_loop2:
    cmp r10, r9
    jae .record_match
    lea rax, [r8 + r10]
    lea rcx, [rax + 3]
    cmp rcx, r13
    ja .record_match
    push r8
    push r9
    push r10
    sub rsp, 8
    mov rdi, r12
    mov rsi, rax
    call _lz_insert
    add rsp, 8
    pop r10
    pop r9
    pop r8
    inc r10
    jmp .ins_loop2

.take_m1:
.emit_match_tok_p1_inserted:
    ; Insert pos+1 .. pos+mlen-1 into hash chain
    mov r8, [rsp + 0]
    mov r9, [rsp + 64]          ; mlen
    mov r10d, 1
.ins_loop1:
    cmp r10, r9
    jae .record_match
    lea rax, [r8 + r10]
    lea rcx, [rax + 3]
    cmp rcx, r13
    ja .record_match
    push r8
    push r9
    push r10
    sub rsp, 8
    mov rdi, r12
    mov rsi, rax
    call _lz_insert
    add rsp, 8
    pop r10
    pop r9
    pop r8
    inc r10
    jmp .ins_loop1

.record_match:
    mov r8, [rsp + 64]          ; mlen (3..258)
    mov r9, [rsp + 72]          ; dist (1..32768)
    add [rsp + 0], r8           ; pos += mlen
    ; Pack token: (dist << 16) | (256 + mlen)
    mov eax, r9d
    shl eax, 16
    lea ecx, [r8d + 256]
    or eax, ecx
    mov r10, [rsp + 24]
    lea r11, [g_tok_buf]
    mov [r11 + r10*4], eax
    inc r10
    mov [rsp + 24], r10
    ; Tally lit/len & dist frequencies
    mov edi, r8d
    call _len_to_code
    lea r11, [g_lit_freq]
    inc dword [r11 + rax*4 + 257*4]
    mov edi, r9d
    call _dist_to_code
    lea r11, [g_dist_freq]
    inc dword [r11 + rax*4]
    jmp .tok_loop

.tok_lit:
    mov r8, [rsp + 0]
    movzx eax, byte [r12 + r8]
    inc qword [rsp + 0]
    mov r9, [rsp + 24]
    lea r10, [g_tok_buf]
    mov [r10 + r9*4], eax
    inc r9
    mov [rsp + 24], r9
    lea r10, [g_lit_freq]
    inc dword [r10 + rax*4]
    jmp .tok_loop

.tok_done:
    ; Determine BFINAL (1 if pos >= src_len)
    xor eax, eax
    cmp [rsp + 0], r13
    jb .not_final
    mov eax, 1
.not_final:
    mov [rsp + 56], rax

    ; Build Dynamic Huffman trees for lit/len (286, max 15) and dist (30, max 15)
    ; Preserve rbx (bit_buf) & ebp (bit_cnt) — callee-saved!
    lea rdi, [g_lit_freq]
    mov esi, 286
    mov edx, 15
    lea rcx, [g_lit_len]
    lea r8, [g_lit_code]
    call _build_huff

    lea rdi, [g_dist_freq]
    mov esi, 30
    mov edx, 15
    lea rcx, [g_dist_len]
    lea r8, [g_dist_code]
    call _build_huff

    ; Compute HLIT (257..286) and HDIST (1..30)
    mov ecx, 286
    lea r8, [g_lit_len]
.hlit_l:
    cmp ecx, 257
    jbe .hlit_ok
    cmp byte [r8 + rcx - 1], 0
    jne .hlit_ok
    dec ecx
    jmp .hlit_l
.hlit_ok:
    mov [rsp + 32], rcx         ; hlit

    mov ecx, 30
    lea r8, [g_dist_len]
.hdist_l:
    cmp ecx, 1
    jbe .hdist_ok
    cmp byte [r8 + rcx - 1], 0
    jne .hdist_ok
    dec ecx
    jmp .hdist_l
.hdist_ok:
    mov [rsp + 40], rcx         ; hdist

    ; Copy g_lit_len[0..hlit-1] + g_dist_len[0..hdist-1] into g_all_lens
    lea rdi, [g_all_lens]
    lea rsi, [g_lit_len]
    mov rcx, [rsp + 32]
    cld
    rep movsb
    lea rsi, [g_dist_len]
    mov rcx, [rsp + 40]
    rep movsb

    ; Zero g_cl_freq[19]
    lea rdi, [g_cl_freq]
    xor eax, eax
    mov ecx, 19
    rep stosd

    ; Run-length encode g_all_lens[0..total_lens-1] into g_rle_sym / g_rle_ext
    mov r8, [rsp + 32]
    add r8, [rsp + 40]          ; total_lens
    xor r9d, r9d                ; i = 0
    xor r10d, r10d              ; rle_cnt = 0
    lea r11, [g_all_lens]
.rle_loop:
    cmp r9, r8
    jae .rle_done
    movzx eax, byte [r11 + r9]  ; cur len
    test eax, eax
    jnz .rle_nz
    ; Count run of zeros (up to 138)
    mov ecx, 1
.rz_cnt:
    lea rdx, [r9 + rcx]
    cmp rdx, r8
    jae .rz_emit
    cmp ecx, 138
    jae .rz_emit
    cmp byte [r11 + rdx], 0
    jne .rz_emit
    inc ecx
    jmp .rz_cnt
.rz_emit:
    cmp ecx, 11
    jae .rz_18
    cmp ecx, 3
    jae .rz_17
    ; Emit raw 0s
    mov byte [g_rle_sym + r10], 0
    mov byte [g_rle_ext + r10], 0
    inc dword [g_cl_freq + 0]
    inc r10d
    inc r9d
    jmp .rle_loop
.rz_17:
    mov byte [g_rle_sym + r10], 17
    lea edx, [ecx - 3]
    mov [g_rle_ext + r10], dl
    inc dword [g_cl_freq + 17*4]
    inc r10d
    add r9, rcx
    jmp .rle_loop
.rz_18:
    mov byte [g_rle_sym + r10], 18
    lea edx, [ecx - 11]
    mov [g_rle_ext + r10], dl
    inc dword [g_cl_freq + 18*4]
    inc r10d
    add r9, rcx
    jmp .rle_loop

.rle_nz:
    ; Emit cur len once
    mov [g_rle_sym + r10], al
    mov byte [g_rle_ext + r10], 0
    inc dword [g_cl_freq + rax*4]
    inc r10d
    inc r9d
    ; Check for >= 3 repeats of same non-zero length (sym 16, 3..6 repeats)
.rnz_rep:
    xor ecx, ecx
.rnz_cnt:
    lea rdx, [r9 + rcx]
    cmp rdx, r8
    jae .rnz_chk
    cmp ecx, 6
    jae .rnz_chk
    cmp byte [r11 + rdx], al
    jne .rnz_chk
    inc ecx
    jmp .rnz_cnt
.rnz_chk:
    cmp ecx, 3
    jb .rle_loop
    mov byte [g_rle_sym + r10], 16
    lea edx, [ecx - 3]
    mov [g_rle_ext + r10], dl
    inc dword [g_cl_freq + 16*4]
    inc r10d
    add r9, rcx
    jmp .rnz_rep

.rle_done:
    mov [rsp + 48], r10         ; rle_cnt

    ; Build 19-symbol code-length Huffman tree (max 7 bits)
    lea rdi, [g_cl_freq]
    mov esi, 19
    mov edx, 7
    lea rcx, [g_cl_len]
    lea r8, [g_cl_code]
    call _build_huff

    ; Compute HCLEN (4..19) using cl_order
    mov r9d, 19
.hcl_l:
    cmp r9d, 4
    jbe .hcl_ok
    movzx eax, byte [cl_order + r9 - 1]
    cmp byte [g_cl_len + rax], 0
    jne .hcl_ok
    dec r9d
    jmp .hcl_l
.hcl_ok:
    ; Emit block header: BFINAL (1b) | BTYPE=10 (2b) -> (bfinal | 4) in 3 bits
    mov rax, [rsp + 56]
    or eax, 4                   ; BTYPE = 2 (bits 1..2)
    PUT_BITS_REG rax, 3

    ; HLIT - 257 (5 bits)
    mov rax, [rsp + 32]
    sub eax, 257
    PUT_BITS_REG rax, 5

    ; HDIST - 1 (5 bits)
    mov rax, [rsp + 40]
    dec eax
    PUT_BITS_REG rax, 5

    ; HCLEN - 4 (4 bits)
    lea rax, [r9 - 4]
    PUT_BITS_REG rax, 4

    ; Emit HCLEN 3-bit code-length code lengths in cl_order
    xor r8d, r8d
.emit_hcl:
    cmp r8, r9
    jae .emit_rle
    movzx eax, byte [cl_order + r8]
    movzx rax, byte [g_cl_len + rax]
    PUT_BITS_REG rax, 3
    inc r8
    jmp .emit_hcl

.emit_rle:
    ; Emit RLE-encoded lit+dist code lengths
    xor r8d, r8d
    mov r9, [rsp + 48]          ; rle_cnt
.erle_l:
    cmp r8, r9
    jae .emit_tokens
    movzx r10d, byte [g_rle_sym + r8]
    movzx rax, word [g_cl_code + r10*2]
    movzx r11d, byte [g_cl_len + r10]
    PUT_BITS_REG rax, r11d
    cmp r10d, 16
    jb .erle_n
    movzx rax, byte [g_rle_ext + r8]
    cmp r10d, 16
    je .erle_e2
    cmp r10d, 17
    je .erle_e3
    PUT_BITS_REG rax, 7
    jmp .erle_n
.erle_e2:
    PUT_BITS_REG rax, 2
    jmp .erle_n
.erle_e3:
    PUT_BITS_REG rax, 3
.erle_n:
    inc r8
    jmp .erle_l

.emit_tokens:
    xor r8d, r8d                ; idx = 0
    mov r9, [rsp + 24]          ; tok_cnt
.etok_l:
    cmp r8, r9
    jae .emit_eob
    mov eax, [g_tok_buf + r8*4]
    mov edx, eax
    shr edx, 16                 ; dist
    test edx, edx
    jnz .etok_match
    ; Literal symbol (0..255)
    movzx r10d, al
    movzx rax, word [g_lit_code + r10*2]
    movzx r11d, byte [g_lit_len + r10]
    PUT_BITS_REG rax, r11d
    inc r8
    jmp .etok_l

.etok_match:
    ; Match: mlen = (ax) - 256, dist = edx
    and eax, 0xFFFF
    sub eax, 256
    mov [rsp + 64], rax         ; mlen
    mov [rsp + 72], rdx         ; dist

    mov edi, eax
    call _len_to_code           ; eax = lidx (0..28)
    mov r10d, eax
    lea rdi, [r10 + 257]
    movzx rax, word [g_lit_code + rdi*2]
    movzx r11d, byte [g_lit_len + rdi]
    PUT_BITS_REG rax, r11d

    ; Length extra bits
    movzx r11d, byte [len_extra + r10]
    test r11d, r11d
    jz .etok_dist
    mov eax, [rsp + 64]
    movzx edx, word [len_base + r10*2]
    sub eax, edx
    PUT_BITS_REG rax, r11d

.etok_dist:
    mov edi, [rsp + 72]
    call _dist_to_code          ; eax = didx (0..29)
    mov r10d, eax
    movzx rax, word [g_dist_code + r10*2]
    movzx r11d, byte [g_dist_len + r10]
    PUT_BITS_REG rax, r11d

    ; Distance extra bits
    movzx r11d, byte [dist_extra + r10]
    test r11d, r11d
    jz .etok_next
    mov eax, [rsp + 72]
    movzx edx, word [dist_base + r10*2]
    sub eax, edx
    PUT_BITS_REG rax, r11d

.etok_next:
    inc r8
    jmp .etok_l

.emit_eob:
    ; Emit EOB symbol 256
    movzx rax, word [g_lit_code + 256*2]
    movzx r11d, byte [g_lit_len + 256]
    PUT_BITS_REG rax, r11d

    cmp qword [rsp + 56], 0     ; more blocks?
    je .block_loop

    ; Pad final partial byte to byte boundary
    test ebp, ebp
    jz .trailer
    cmp r14, r15
    jae .overflow
    mov [r14], bl
    inc r14

.trailer:
    ; Emit 8-byte RFC 1952 trailer: CRC32 (u32 LE) + ISIZE (u32 LE)
    mov eax, [rsp + 16]
    mov [r14], eax
    mov eax, r13d
    mov [r14 + 4], eax
    add r14, 8

    mov rax, r14
    sub rax, [rsp + 8]          ; total compressed bytes
    add rsp, 88
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.overflow:
    mov rax, -1
    add rsp, 88
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail_fast:
    mov rax, -1
    ret
