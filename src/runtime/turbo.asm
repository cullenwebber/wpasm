; ============================================================================
; src/runtime/turbo.asm — Shared-Memory Lock-Free Seqlock Full-Page Cache
; Opt-in via WP_TURBO=1 (default WP_TURBO=0 leaves g_turbo_shm == NULL).
;
; Allocated via mmap(MAP_SHARED | MAP_ANONYMOUS) BEFORE fork() so all worker
; processes share the exact same 32 MiB response cache in RAM with instant
; cross-worker atomic invalidation on any SQL write (wpdb_query -> lock inc).
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern sys_mmap
extern rt_memcpy, rt_memcmp
extern wpasm_sec_is_nocache_key

; Shared memory region layout (32 MiB total)
%define SHM_TOTAL_SIZE      (32 * 1024 * 1024)
%define SHM_WRAP_LIMIT      (31 * 1024 * 1024)
%define SHM_SLOTS           1024
%define SHM_SLOT_MASK       (SHM_SLOTS - 1)
%define SHM_PROBE_MAX       8
%define SHM_MAX_KEY         1024
%define SHM_MAX_ITEM        (512 * 1024)

; Header offsets (0..4095)
%define SHM_DB_GEN          0       ; uint64_t atomic generation (starts at 1)
%define SHM_SLAB_POS        8       ; uint64_t bump offset in [SHM_DATA_OFF .. SHM_TOTAL_SIZE)
%define SHM_WRITE_LOCK      16      ; uint64_t spinlock (only for miss store / wrap)
%define SHM_HITS            24      ; uint64_t stats
%define SHM_MISSES          32      ; uint64_t stats

; Slot table starts at offset 4096 (1024 * 64 = 65536 bytes -> ends at 69632)
%define SHM_SLOTS_OFF       4096
%define SHM_DATA_OFF        131072  ; 128 KiB aligned data slab start

; Slot struct (64 bytes = 1 cache line)
%define TS_SEQ              0       ; uint64_t seqlock (even=stable, odd=writing)
%define TS_HASH             8       ; uint64_t FNV-1a non-zero key hash
%define TS_GEN              16      ; uint64_t db_gen at store time
%define TS_KEY_OFF          24      ; uint32_t offset in shm
%define TS_KEY_LEN          28      ; uint32_t
%define TS_CGI_OFF          32      ; uint32_t CGI headers offset in shm
%define TS_CGI_LEN          36      ; uint32_t
%define TS_BODY_OFF         40      ; uint32_t body offset in shm
%define TS_BODY_LEN         44      ; uint32_t
%define TS_HTTP_OFF         48      ; uint32_t complete HTTP/1.1 wire response offset in shm
%define TS_HTTP_LEN         52      ; uint32_t
%define TS_GZIP_OFF         56      ; uint32_t complete pre-gzipped HTTP/1.1 wire response offset in shm
%define TS_GZIP_LEN         60      ; uint32_t
%define TS_SIZE             64

section .rodata
; Substrings that must NEVER be cached (auth, writes, admin mutations, XML-RPC, install)
nocache_0: db "wp-login.php", 0
nocache_1: db "wp-register.php", 0
nocache_2: db "wp-comments-post.php", 0
nocache_3: db "xmlrpc.php", 0
nocache_4: db "wp-trackback.php", 0
nocache_5: db "wp-pass.php", 0
nocache_6: db "wp-mail.php", 0
nocache_7: db "install.php", 0
nocache_8: db "upgrade.php", 0
nocache_9: db "setup-config.php", 0
nocache_10: db "action=", 0
nocache_11: db "security.php", 0
nocache_12: db "author=", 0
nocache_13: db "author_name=", 0
align 8
nocache_list:
    dq nocache_0, 12
    dq nocache_1, 15
    dq nocache_2, 20
    dq nocache_3, 10
    dq nocache_4, 16
    dq nocache_5, 11
    dq nocache_6, 11
    dq nocache_7, 11
    dq nocache_8, 11
    dq nocache_9, 16
    dq nocache_10, 7
    dq nocache_11, 12
    dq nocache_12, 7
    dq nocache_13, 12
    dq 0, 0

section .bss
global g_turbo_shm
g_turbo_shm:    resq 1

section .text

; ============================================================================
; turbo_init() -> 0 ok, -1 err
; Allocates 32 MiB MAP_SHARED | MAP_ANONYMOUS region before fork().
; ============================================================================
global turbo_init
turbo_init:
    cmp qword [g_turbo_shm], 0
    jne .already
    xor edi, edi                            ; addr = NULL
    mov rsi, SHM_TOTAL_SIZE                 ; 32 MiB
    mov edx, PROT_READ | PROT_WRITE
    mov ecx, MAP_SHARED | MAP_ANONYMOUS
    mov r8, -1                              ; fd = -1
    xor r9d, r9d                            ; offset = 0
    call sys_mmap
    test rax, rax
    js .fail
    mov [g_turbo_shm], rax
    mov qword [rax + SHM_DB_GEN], 1
    mov qword [rax + SHM_SLAB_POS], SHM_DATA_OFF
    mov qword [rax + SHM_WRITE_LOCK], 0
    mov qword [rax + SHM_HITS], 0
    mov qword [rax + SHM_MISSES], 0
.already:
    xor eax, eax
    ret
.fail:
    mov rax, -1
    ret

; ============================================================================
; turbo_invalidate() — atomically bumps shared db_gen across all workers
; Safe no-op when WP_TURBO=0 (g_turbo_shm == NULL).
; ============================================================================
global turbo_invalidate
turbo_invalidate:
    mov rax, [g_turbo_shm]
    test rax, rax
    jz .done
    lock inc qword [rax + SHM_DB_GEN]
.done:
    ret

; ============================================================================
; turbo_hash(const uint8_t *ptr, uint64_t len) -> non-zero uint64_t hash
; Fast qword-stride FNV-1a
; ============================================================================
global turbo_hash
turbo_hash:
    mov rax, 0xcbf29ce484222325
    mov r8, 0x100000001b3
    mov rcx, rsi
.qloop:
    cmp rcx, 8
    jb .bloop
    xor rax, [rdi]
    imul rax, r8
    add rdi, 8
    sub rcx, 8
    jmp .qloop
.bloop:
    test rcx, rcx
    jz .done
    movzx r9d, byte [rdi]
    xor rax, r9
    imul rax, r8
    inc rdi
    dec rcx
    jmp .bloop
.done:
    or rax, 1
    ret

; ============================================================================
; turbo_is_cacheable_uri(const uint8_t *uri, uint64_t len) -> 1 cacheable, 0 no
; ============================================================================
global turbo_is_cacheable_uri
turbo_is_cacheable_uri:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi
    mov r13, rsi
    lea rbx, [nocache_list]
.next_pat:
    mov r14, [rbx + 0]
    test r14, r14
    jz .ok
    mov r8, [rbx + 8]                       ; needle_len
    cmp r8, r13
    ja .pat_adv
    mov r9, r13
    sub r9, r8                              ; max start pos
    xor ecx, ecx
    mov dl, [r14]                           ; needle[0]
.scan:
    cmp rcx, r9
    ja .pat_adv
    cmp byte [r12 + rcx], dl
    jne .s_next
    ; Compare remaining bytes
    mov r10d, 1
.cmp_loop:
    cmp r10, r8
    jae .reject
    lea rax, [rcx + r10]
    mov al, [r12 + rax]
    cmp al, [r14 + r10]
    jne .s_next
    inc r10
    jmp .cmp_loop
.s_next:
    inc rcx
    jmp .scan
.pat_adv:
    add rbx, 16
    jmp .next_pat
.ok:
    mov rdi, r12
    mov rsi, r13
    call wpasm_sec_is_nocache_key
    test eax, eax
    jnz .reject
    mov eax, 1
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.reject:
    xor eax, eax
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; turbo_lookup_http(const uint8_t *key, uint64_t klen, uint64_t want_gzip,
;                   const uint8_t **out_ptr, uint64_t *out_len)
; -> eax = 1 on lock-free hit (fills *out_ptr, *out_len), 0 on miss.
; Serves pre-gzipped HTTP/1.1 wire response when want_gzip != 0 and stored.
; ============================================================================
global turbo_lookup_http
turbo_lookup_http:
    mov rax, [g_turbo_shm]
    test rax, rax
    jz .miss_fast
    cmp rsi, SHM_MAX_KEY
    ja .miss_fast
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                             ; [0]=out_ptr, [8]=out_len, [16]=gen, [24]=hash, [32]=want_gzip
    mov rbx, rax                            ; shm base
    mov r12, rdi                            ; key
    mov r13, rsi                            ; klen
    mov [rsp + 32], rdx                     ; want_gzip
    mov [rsp + 0], rcx                      ; out_ptr
    mov [rsp + 8], r8                       ; out_len

    mov rax, [rbx + SHM_DB_GEN]
    mov [rsp + 16], rax                     ; expected gen

    mov rdi, r12
    mov rsi, r13
    call turbo_hash
    mov [rsp + 24], rax                     ; hash

    mov r14, rax
    and r14, SHM_SLOT_MASK                  ; slot idx
    xor r15d, r15d                          ; probe count
.probe:
    cmp r15d, SHM_PROBE_MAX
    jae .miss
    mov rax, r14
    shl rax, 6                              ; * 64
    lea r8, [rbx + SHM_SLOTS_OFF + rax]     ; slot*

    mov r9, [r8 + TS_SEQ]
    test r9, 1
    jnz .next                               ; writer active
    lfence

    mov rax, [rsp + 16]
    cmp [r8 + TS_GEN], rax
    jne .next
    mov rax, [rsp + 24]
    cmp [r8 + TS_HASH], rax
    jne .next
    cmp dword [r8 + TS_KEY_LEN], r13d
    jne .next
    mov ecx, dword [r8 + TS_HTTP_LEN]
    test ecx, ecx
    jz .next                                ; no HTTP wire payload stored

    ; Verify exact key bytes
    mov eax, dword [r8 + TS_KEY_OFF]
    push r8
    push r9
    lea rdi, [rbx + rax]
    mov rsi, r12
    mov rdx, r13
    call rt_memcmp
    pop r9
    pop r8
    test eax, eax
    jnz .next

    ; Choose pre-gzipped wire buffer if want_gzip != 0 and TS_GZIP_LEN > 0, else raw HTTP wire
    cmp qword [rsp + 32], 0
    je .pick_raw
    mov r11d, dword [r8 + TS_GZIP_LEN]
    test r11d, r11d
    jz .pick_raw
    mov eax, dword [r8 + TS_GZIP_OFF]
    lea r10, [rbx + rax]
    jmp .verify_seq
.pick_raw:
    mov eax, dword [r8 + TS_HTTP_OFF]
    lea r10, [rbx + rax]
    mov r11d, dword [r8 + TS_HTTP_LEN]
.verify_seq:
    lfence
    cmp [r8 + TS_SEQ], r9
    jne .next
    mov rax, [rsp + 16]
    cmp [rbx + SHM_DB_GEN], rax
    jne .miss

    mov rax, [rsp + 0]
    mov [rax], r10
    mov rax, [rsp + 8]
    mov [rax], r11
    mov eax, 1
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.next:
    inc r14
    and r14, SHM_SLOT_MASK
    inc r15d
    jmp .probe

.miss:
    xor eax, eax
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.miss_fast:
    xor eax, eax
    ret

; ============================================================================
; turbo_lookup_fcgi(const uint8_t *key, uint64_t klen, uint64_t *out_4qwords)
; out_4qwords: [0]=cgi_hdr_ptr, [8]=cgi_hdr_len, [16]=body_ptr, [24]=body_len
; -> eax = 1 on lock-free hit, 0 on miss.
; ============================================================================
global turbo_lookup_fcgi
turbo_lookup_fcgi:
    mov rax, [g_turbo_shm]
    test rax, rax
    jz .miss_fast
    cmp rsi, SHM_MAX_KEY
    ja .miss_fast
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                             ; [rsp+0]=out, [rsp+8]=gen, [rsp+16]=hash
    mov rbx, rax
    mov r12, rdi
    mov r13, rsi
    mov [rsp + 0], rdx

    mov rax, [rbx + SHM_DB_GEN]
    mov [rsp + 8], rax

    mov rdi, r12
    mov rsi, r13
    call turbo_hash
    mov [rsp + 16], rax

    mov r14, rax
    and r14, SHM_SLOT_MASK
    xor r15d, r15d
.probe:
    cmp r15d, SHM_PROBE_MAX
    jae .miss
    mov rax, r14
    shl rax, 6
    lea r8, [rbx + SHM_SLOTS_OFF + rax]

    mov r9, [r8 + TS_SEQ]
    test r9, 1
    jnz .next
    lfence

    mov rax, [rsp + 8]
    cmp [r8 + TS_GEN], rax
    jne .next
    mov rax, [rsp + 16]
    cmp [r8 + TS_HASH], rax
    jne .next
    cmp dword [r8 + TS_KEY_LEN], r13d
    jne .next
    mov ecx, dword [r8 + TS_CGI_LEN]
    test ecx, ecx
    jz .next

    mov eax, dword [r8 + TS_KEY_OFF]
    push r8
    push r9
    lea rdi, [rbx + rax]
    mov rsi, r12
    mov rdx, r13
    call rt_memcmp
    pop r9
    pop r8
    test eax, eax
    jnz .next

    mov eax, dword [r8 + TS_CGI_OFF]
    lea r10, [rbx + rax]
    mov r11d, dword [r8 + TS_CGI_LEN]
    mov ecx, dword [r8 + TS_BODY_OFF]
    lea rdi, [rbx + rcx]
    mov edx, dword [r8 + TS_BODY_LEN]
    lfence
    cmp [r8 + TS_SEQ], r9
    jne .next
    mov rax, [rsp + 8]
    cmp [rbx + SHM_DB_GEN], rax
    jne .miss

    mov rax, [rsp + 0]
    mov [rax + 0], r10
    mov [rax + 8], r11
    mov [rax + 16], rdi
    mov [rax + 24], rdx
    mov eax, 1
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.next:
    inc r14
    and r14, SHM_SLOT_MASK
    inc r15d
    jmp .probe
.miss:
    xor eax, eax
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.miss_fast:
    xor eax, eax
    ret

; ============================================================================
; turbo_store(const TurboStoreArgs *args)
; Struct TurboStoreArgs (80 bytes, passed in rdi):
;   +0  key_ptr    +8  key_len
;   +16 cgi_ptr    +24 cgi_len
;   +32 body_ptr   +40 body_len
;   +48 http_ptr   +56 http_len
;   +64 gzip_ptr   +72 gzip_len
; ============================================================================
global turbo_store
turbo_store:
    mov rax, [g_turbo_shm]
    test rax, rax
    jz .ret_fast
    mov rcx, [rdi + 8]                      ; key_len
    test rcx, rcx
    jz .ret_fast
    cmp rcx, SHM_MAX_KEY
    ja .ret_fast
    ; Total payload check
    mov rdx, rcx
    add rdx, [rdi + 24]
    add rdx, [rdi + 40]
    add rdx, [rdi + 56]
    add rdx, [rdi + 72]
    cmp rdx, SHM_MAX_ITEM
    ja .ret_fast

    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                             ; [0]=hash, [8]=total_need, [16]=gen, [24]=gzip_off
    mov rbx, rax                            ; shm base
    mov r12, rdi                            ; args*
    add rdx, 80                             ; alignment headroom
    mov [rsp + 8], rdx

    mov rdi, [r12 + 0]
    mov rsi, [r12 + 8]
    call turbo_hash
    mov [rsp + 0], rax

    ; Acquire spinlock (bounded spins so a killed worker can never deadlock)
    mov ecx, 100000
.spin:
    xor eax, eax
    mov edx, 1
    lock cmpxchg [rbx + SHM_WRITE_LOCK], rdx
    jz .locked
    pause
    dec ecx
    jnz .spin
    jmp .done_pop                           ; skip cache insert if contended

.locked:
    mov rax, [rbx + SHM_DB_GEN]
    mov [rsp + 16], rax

    ; Check slab space; if near 31 MiB wrap cleanly and bump db_gen
    mov r13, [rbx + SHM_SLAB_POS]
    add r13, 15
    and r13, ~15                            ; 16-byte aligned alloc start
    mov rax, r13
    add rax, [rsp + 8]
    cmp rax, SHM_WRAP_LIMIT
    jb .have_space
    lock inc qword [rbx + SHM_DB_GEN]
    mov rax, [rbx + SHM_DB_GEN]
    mov [rsp + 16], rax
    mov r13, SHM_DATA_OFF
.have_space:
    ; Pick slot: reuse matching hash/key, else stale gen, else first slot (hash & mask)
    mov r14, [rsp + 0]
    and r14, SHM_SLOT_MASK
    mov r15, r14                            ; fallback slot idx
    xor ecx, ecx
.find_slot:
    cmp ecx, SHM_PROBE_MAX
    jae .use_fallback
    mov rax, r14
    shl rax, 6
    lea r8, [rbx + SHM_SLOTS_OFF + rax]
    mov rax, [rsp + 16]
    cmp [r8 + TS_GEN], rax
    jne .use_r8                             ; empty or stale gen slot!
    mov rax, [rsp + 0]
    cmp [r8 + TS_HASH], rax
    je .use_r8                              ; overwrite same hash slot
    inc r14
    and r14, SHM_SLOT_MASK
    inc ecx
    jmp .find_slot
.use_fallback:
    mov rax, r15
    shl rax, 6
    lea r8, [rbx + SHM_SLOTS_OFF + rax]
.use_r8:
    mov r15, r8                             ; chosen slot*

    ; Copy key, cgi_hdr, body, http_wire into shared slab starting at r13
    ; 1. key
    mov r14, r13                            ; key_off
    lea rdi, [rbx + r13]
    mov rsi, [r12 + 0]
    mov rdx, [r12 + 8]
    call rt_memcpy
    add r13, [r12 + 8]
    add r13, 7
    and r13, ~7

    ; 2. cgi_hdr
    mov r8, r13                             ; cgi_off
    mov rdx, [r12 + 24]
    test rdx, rdx
    jz .skip_cgi
    push r8
    sub rsp, 8
    lea rdi, [rbx + r13]
    mov rsi, [r12 + 16]
    call rt_memcpy
    add rsp, 8
    pop r8
    add r13, [r12 + 24]
    add r13, 7
    and r13, ~7
.skip_cgi:
    ; 3. body
    mov r9, r13                             ; body_off
    mov rdx, [r12 + 40]
    test rdx, rdx
    jz .skip_body
    push r8
    push r9
    lea rdi, [rbx + r13]
    mov rsi, [r12 + 32]
    call rt_memcpy
    pop r9
    pop r8
    add r13, [r12 + 40]
    add r13, 7
    and r13, ~7
.skip_body:
    ; 4. http_wire
    mov r10, r13                            ; http_off
    mov rdx, [r12 + 56]
    test rdx, rdx
    jz .skip_http
    push r8
    push r9
    push r10
    sub rsp, 8
    lea rdi, [rbx + r13]
    mov rsi, [r12 + 48]
    call rt_memcpy
    add rsp, 8
    pop r10
    pop r9
    pop r8
    add r13, [r12 + 56]
    add r13, 15
    and r13, ~15
.skip_http:
    ; 5. gzip_wire
    mov [rsp + 24], r13                     ; gzip_off
    mov rdx, [r12 + 72]
    test rdx, rdx
    jz .skip_gzip
    push r8
    push r9
    push r10
    sub rsp, 8
    lea rdi, [rbx + r13]
    mov rsi, [r12 + 64]
    call rt_memcpy
    add rsp, 8
    pop r10
    pop r9
    pop r8
    add r13, [r12 + 72]
    add r13, 15
    and r13, ~15
.skip_gzip:
    mov [rbx + SHM_SLAB_POS], r13

    ; Publish slot under seqlock
    inc qword [r15 + TS_SEQ]                ; odd = writing
    sfence
    mov rax, [rsp + 0]
    mov [r15 + TS_HASH], rax
    mov rax, [rsp + 16]
    mov [r15 + TS_GEN], rax
    mov dword [r15 + TS_KEY_OFF], r14d
    mov eax, [r12 + 8]
    mov dword [r15 + TS_KEY_LEN], eax
    mov dword [r15 + TS_CGI_OFF], r8d
    mov eax, [r12 + 24]
    mov dword [r15 + TS_CGI_LEN], eax
    mov dword [r15 + TS_BODY_OFF], r9d
    mov eax, [r12 + 40]
    mov dword [r15 + TS_BODY_LEN], eax
    mov dword [r15 + TS_HTTP_OFF], r10d
    mov eax, [r12 + 56]
    mov dword [r15 + TS_HTTP_LEN], eax
    mov eax, [rsp + 24]
    mov dword [r15 + TS_GZIP_OFF], eax
    mov eax, [r12 + 72]
    mov dword [r15 + TS_GZIP_LEN], eax
    sfence
    inc qword [r15 + TS_SEQ]                ; even = published!

    mov qword [rbx + SHM_WRITE_LOCK], 0
.done_pop:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.ret_fast:
    ret
