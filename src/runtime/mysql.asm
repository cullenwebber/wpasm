; ============================================================================
; mysql.asm — MySQL 4.1 Client Wire Protocol (zero-libc Linux x86-64 NASM)
; Supports:
;   - Protocol v10 handshake, 4.1 native SHA-1 scramble & pre-4.1 scramble
;   - IPv4, localhost, /etc/hosts hostname resolution, and Unix domain sockets
;   - COM_QUERY, COM_INIT_DB, COM_PING, COM_QUIT
;   - Full result sets (columns, rows, SQL NULL), OK/ERR packets, >16MB packets
;   - Exact mysql_escape_string (\0, \n, \r, \\, \', \", \Z)
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern wp_errno
extern g_arena_global, g_arena_req
extern arena_alloc, arena_calloc, req_alloc, req_calloc, global_alloc, global_calloc
extern rt_memcpy, rt_memset, rt_memcmp, rt_strlen
extern sys_read, sys_write, sys_close, sys_read_exact, sys_write_all, sys_read_file_all
extern sys_writev_all
extern sys_socket, sys_connect, sys_poll
extern tcp_connect_ipv4, tcp_connect_unix
extern buf_init, buf_init_arena, buf_append, buf_append_byte, buf_append_str, buf_to_str
extern str_new, str_from_arena, str_empty
extern arr_new, arr_set_int, arr_set_str, zval_str, zval_null
extern sha1_raw

%define MY_CAP_LONG_PASSWORD    0x00000001
%define MY_CAP_LONG_FLAG        0x00000004
%define MY_CAP_CONNECT_WITH_DB  0x00000008
%define MY_CAP_PROTOCOL_41      0x00000200
%define MY_CAP_TRANSACTIONS     0x00002000
%define MY_CAP_SECURE_CONN      0x00008000

section .rodata
s_etc_hosts:    db "/etc/hosts", 0
s_etc_resolv:   db "/etc/resolv.conf", 0
s_nameserver:   db "nameserver", 0
s_localhost:    db "localhost", 0

section .text

; ============================================================================
; Length-Encoded Integer Codec
; ============================================================================
global mysql_encode_lenenc
; mysql_encode_lenenc(uint64_t val, uint8_t *out) -> bytes written (1, 3, 4, or 9)
mysql_encode_lenenc:
    cmp rdi, 251
    jae .c2
    mov [rsi], dil
    mov eax, 1
    ret
.c2:
    cmp rdi, 65536
    jae .c3
    mov byte [rsi], 0xFC
    mov word [rsi + 1], di
    mov eax, 3
    ret
.c3:
    cmp rdi, 16777216
    jae .c8
    mov byte [rsi], 0xFD
    mov word [rsi + 1], di
    mov rax, rdi
    shr rax, 16
    mov byte [rsi + 3], al
    mov eax, 4
    ret
.c8:
    mov byte [rsi], 0xFE
    mov [rsi + 1], rdi
    mov eax, 9
    ret

global mysql_decode_lenenc
; mysql_decode_lenenc(const uint8_t *ptr, uint64_t avail, uint64_t *val_out) -> bytes consumed (0 on err, -1 on 0xFB NULL)
mysql_decode_lenenc:
    test rsi, rsi
    jz .err
    movzx eax, byte [rdi]
    cmp eax, 0xFB
    jb .one
    je .is_null
    cmp eax, 0xFC
    je .two
    cmp eax, 0xFD
    je .three
    cmp eax, 0xFE
    je .eight
    jmp .err
.one:
    mov [rdx], rax
    mov eax, 1
    ret
.is_null:
    mov qword [rdx], 0
    mov rax, -1
    ret
.two:
    cmp rsi, 3
    jb .err
    movzx eax, word [rdi + 1]
    mov [rdx], rax
    mov eax, 3
    ret
.three:
    cmp rsi, 4
    jb .err
    movzx eax, word [rdi + 1]
    movzx ecx, byte [rdi + 3]
    shl ecx, 16
    or eax, ecx
    mov [rdx], rax
    mov eax, 4
    ret
.eight:
    cmp rsi, 9
    jb .err
    mov rax, [rdi + 1]
    mov [rdx], rax
    mov eax, 9
    ret
.err:
    xor eax, eax
    ret

; ============================================================================
; MySQL Password Scrambling (4.1 Native SHA-1 & Pre-4.1 Legacy)
; ============================================================================
global mysql_scramble_41
; mysql_scramble_41(const uint8_t *pass, uint64_t pass_len, const uint8_t salt20[20], uint8_t out20[20])
; Computes: SHA1(pass) XOR SHA1(salt20 || SHA1(SHA1(pass)))
mysql_scramble_41:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 88                 ; [0]=stage1[20], [24]=buf40[40], [64]=stage3[20] (4 pushes + 88 = 120, +8=128, 16-aligned!)
    mov rbx, rdx                ; salt20
    mov r12, rcx                ; out20

    ; stage1 = SHA1(pass)
    mov rdx, rsp
    call sha1_raw

    ; copy salt20 to [rsp+24..43]
    lea rdi, [rsp + 24]
    mov rsi, rbx
    mov rdx, 20
    call rt_memcpy

    ; stage2 = SHA1(stage1) directly into [rsp+44..63]
    mov rdi, rsp
    mov rsi, 20
    lea rdx, [rsp + 44]
    call sha1_raw

    ; stage3 = SHA1(salt20 || stage2) into [rsp+64..83]
    lea rdi, [rsp + 24]
    mov rsi, 40
    lea rdx, [rsp + 64]
    call sha1_raw

    ; out20 = stage1 XOR stage3
    xor ecx, ecx
.xloop:
    mov al, [rsp + rcx]
    xor al, [rsp + 64 + rcx]
    mov [r12 + rcx], al
    inc ecx
    cmp ecx, 20
    jb .xloop

    add rsp, 88
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Pre-4.1 hash_password helper: _my_old_hash(ptr=rdi, len=rsi, uint32_t res[2]=rdx)
_my_old_hash:
    mov r8d, 1345345333         ; nr
    mov r9d, 7                  ; add
    mov r10d, 0x12345671        ; nr2
    xor ecx, ecx
.loop:
    cmp rcx, rsi
    jae .done
    movzx eax, byte [rdi + rcx]
    inc rcx
    cmp al, ' '
    je .loop
    cmp al, 9
    je .loop
    mov r11d, r8d
    and r11d, 63
    add r11d, r9d
    imul r11d, eax
    mov eax, r8d
    shl eax, 8
    add r11d, eax
    xor r8d, r11d
    mov eax, r10d
    shl eax, 8
    xor eax, r8d
    add r10d, eax
    movzx eax, byte [rdi + rcx - 1]
    add r9d, eax
    jmp .loop
.done:
    and r8d, 0x7FFFFFFF
    and r10d, 0x7FFFFFFF
    mov [rdx + 0], r8d
    mov [rdx + 4], r10d
    ret

global mysql_scramble_old
; mysql_scramble_old(const uint8_t *pass, uint64_t pass_len, const uint8_t salt8[8], uint8_t out9[9])
; Produces 8-byte ASCII scramble + NUL terminator
mysql_scramble_old:
    push rbx
    push r12
    push r13
    sub rsp, 32                 ; [0]=hpw[8], [8]=hmsg[8] (3 pushes + 32 = 56, +8=64, 16-aligned!)
    mov rbx, rdx                ; salt8
    mov r12, rcx                ; out9

    mov rdx, rsp
    call _my_old_hash
    mov rdi, rbx
    mov rsi, 8
    lea rdx, [rsp + 8]
    call _my_old_hash

    ; seed1 = (hpw[0] ^ hmsg[0]) % 0x3FFFFFFF
    ; seed2 = (hpw[1] ^ hmsg[1]) % 0x3FFFFFFF
    mov eax, [rsp + 0]
    xor eax, [rsp + 8]
    xor edx, edx
    mov ecx, 0x3FFFFFFF
    div ecx
    mov r8d, edx                ; seed1
    mov eax, [rsp + 4]
    xor eax, [rsp + 12]
    xor edx, edx
    div ecx
    mov r9d, edx                ; seed2

    ; 8 bytes: r = ((seed1*3 + seed2) % 0x3FFFFFFF), b = floor(r * 31 / 0x3FFFFFFF) + 64
    xor r13d, r13d
.loop:
    cmp r13d, 8
    jae .extra
    imul rax, r8, 3
    add rax, r9
    xor edx, edx
    mov rcx, 0x3FFFFFFF
    div rcx
    mov r8, rdx                 ; seed1
    lea rax, [r8 + r9 + 33]
    xor edx, edx
    div rcx
    mov r9, rdx                 ; seed2
    imul rax, r8, 31
    xor edx, edx
    div rcx
    add eax, 64
    mov [r12 + r13], al
    inc r13d
    jmp .loop

.extra:
    imul rax, r8, 3
    add rax, r9
    xor edx, edx
    mov rcx, 0x3FFFFFFF
    div rcx
    mov r8, rdx
    imul rax, r8, 31
    xor edx, edx
    div rcx
    mov dl, al                  ; extra mask
    xor ecx, ecx
.xloop:
    xor [r12 + rcx], dl
    inc ecx
    cmp ecx, 8
    jb .xloop
    mov byte [r12 + 8], 0

    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Hostname / IPv4 Resolution (no libc: dotted quad, localhost, /etc/hosts)
; ============================================================================
; _parse_ipv4(const uint8_t *ptr, uint64_t len) -> rax = ipv4_netorder (0 on fail), rdx = 1 ok / 0 fail
_parse_ipv4:
    xor r8d, r8d                ; result (4 bytes packed)
    xor r9d, r9d                ; octet idx 0..3
    xor ecx, ecx                ; pos
.oct:
    cmp r9d, 4
    jae .fail
    xor eax, eax                ; val
    xor r10d, r10d              ; digits
.dig:
    cmp rcx, rsi
    jae .end_oct
    movzx edx, byte [rdi + rcx]
    cmp dl, '.'
    je .dot
    cmp dl, '0'
    jb .fail
    cmp dl, '9'
    ja .fail
    sub edx, '0'
    imul eax, 10
    add eax, edx
    cmp eax, 255
    ja .fail
    inc rcx
    inc r10d
    jmp .dig
.dot:
    test r10d, r10d
    jz .fail
    cmp r9d, 3
    jae .fail
    inc rcx
    push rcx
    mov ecx, r9d
    shl ecx, 3
    shl eax, cl
    or r8d, eax
    pop rcx
    inc r9d
    jmp .oct
.end_oct:
    test r10d, r10d
    jz .fail
    cmp r9d, 3
    jne .fail
    shl eax, 24
    or r8d, eax
    mov eax, r8d
    mov edx, 1
    ret
.fail:
    xor eax, eax
    xor edx, edx
    ret

; _resolve_host_ipv4(const Str *host) -> eax = ipv4_netorder, edx = 1 ok / 0 fail
_resolve_host_ipv4:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    test rbx, rbx
    jz .localhost
    cmp qword [rbx + STR_LEN], 0
    je .localhost

    ; 1. Try dotted-quad IPv4 directly
    mov rdi, [rbx + STR_PTR]
    mov rsi, [rbx + STR_LEN]
    call _parse_ipv4
    test edx, edx
    jnz .done

    ; 2. Check "localhost"
    cmp qword [rbx + STR_LEN], 9
    jne .check_hosts
    mov rdi, [rbx + STR_PTR]
    lea rsi, [s_localhost]
    mov rdx, 9
    call rt_memcmp
    test rax, rax
    jz .localhost

.check_hosts:
    ; 3. Scan /etc/hosts for matching hostname (supports Docker service names like "mysql41"!)
    lea rdi, [s_etc_hosts]
    call sys_read_file_all
    test rax, rax
    jz .try_dns
    mov r12, [rax + STR_PTR]
    mov r13, r12
    add r13, [rax + STR_LEN]    ; end

.hline:
    cmp r12, r13
    jae .try_dns
    ; Skip leading spaces/tabs
.hws:
    cmp r12, r13
    jae .try_dns
    mov al, [r12]
    cmp al, ' '
    je .hwsi
    cmp al, 9
    je .hwsi
    cmp al, 10
    je .hwsi
    cmp al, 13
    je .hwsi
    cmp al, '#'
    je .hskip_line
    jmp .hip
.hwsi:
    inc r12
    jmp .hws
.hskip_line:
    cmp r12, r13
    jae .try_dns
    cmp byte [r12], 10
    je .hnext_l
    inc r12
    jmp .hskip_line
.hnext_l:
    inc r12
    jmp .hline

.hip:
    mov r8, r12                 ; ip_start
.hip_end:
    cmp r12, r13
    jae .try_dns
    mov al, [r12]
    cmp al, ' '
    jbe .hip_got
    inc r12
    jmp .hip_end
.hip_got:
    mov r9, r12
    sub r9, r8                  ; ip_len
    ; Parse IP
    push r8
    push r9
    mov rdi, r8
    mov rsi, r9
    call _parse_ipv4
    pop r9
    pop r8
    test edx, edx
    jz .hskip_line
    sub rsp, 8
    push rax                    ; save parsed IPv4 (16-aligned!)

    ; Check whitespace-separated hostnames on this line
.hname_loop:
    cmp r12, r13
    jae .hname_nomatch
    mov al, [r12]
    cmp al, 10
    je .hname_nomatch
    cmp al, '#'
    je .hname_nomatch
    cmp al, ' '
    je .hn_sp
    cmp al, 9
    je .hn_sp
    cmp al, 13
    je .hn_sp
    mov r8, r12                 ; name_start
.hn_end:
    cmp r12, r13
    jae .hn_cmp
    mov al, [r12]
    cmp al, ' '
    jbe .hn_cmp
    cmp al, '#'
    je .hn_cmp
    inc r12
    jmp .hn_end
.hn_cmp:
    mov r9, r12
    sub r9, r8
    cmp r9, [rbx + STR_LEN]
    jne .hname_loop
    mov rdi, r8
    mov rsi, [rbx + STR_PTR]
    mov rdx, r9
    call rt_memcmp
    test rax, rax
    jnz .hname_loop
    ; MATCH!
    pop rax
    add rsp, 8
    mov edx, 1
    jmp .done
.hn_sp:
    inc r12
    jmp .hname_loop
.hname_nomatch:
    pop rax
    add rsp, 8
    jmp .hskip_line

.try_dns:
    ; 4. Fallback: RFC 1035 UDP A-record query to nameserver from /etc/resolv.conf
    mov rdi, rbx
    call _resolve_dns_udp
    test edx, edx
    jnz .done
    jmp .fail

.localhost:
    mov eax, 0x0100007F         ; 127.0.0.1 in network byte order
    mov edx, 1
    jmp .done
.fail:
    xor eax, eax
    xor edx, edx
.done:
    pop r13
    pop r12
    pop rbx
    ret

; _resolve_dns_udp(const Str *host) -> eax = ipv4_be, edx = 1 ok / 0 fail
_resolve_dns_udp:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; 5 pushes + ret = 48 (16-aligned). Sub 1088 (16-aligned):
    ; [rsp+0..511]   = tx query buf (512B)
    ; [rsp+512..1023]= rx reply buf (512B)
    ; [rsp+1024..1039]= sockaddr_in (16B)
    ; [rsp+1040..1047]= pollfd (8B)
    ; [rsp+1048]     = ns_ip (uint32)
    ; [rsp+1056]     = fd (int64)
    sub rsp, 1088
    mov rbx, rdi                ; host Str*
    mov qword [rsp + 1056], -1

    ; Validate host len (1..253)
    mov rax, [rbx + STR_LEN]
    test rax, rax
    jz .dns_fail
    cmp rax, 253
    ja .dns_fail

    ; Read /etc/resolv.conf for first "nameserver <ipv4>"
    lea rdi, [s_etc_resolv]
    call sys_read_file_all
    test rax, rax
    jz .dns_fail
    mov r12, [rax + STR_PTR]
    mov r13, r12
    add r13, [rax + STR_LEN]
    mov dword [rsp + 1048], 0

.rc_line:
    cmp r12, r13
    jae .rc_done
.rc_ws:
    cmp r12, r13
    jae .rc_done
    mov al, [r12]
    cmp al, ' '
    je .rc_wsi
    cmp al, 9
    je .rc_wsi
    cmp al, 10
    je .rc_wsi
    cmp al, 13
    je .rc_wsi
    jmp .rc_chk
.rc_wsi:
    inc r12
    jmp .rc_ws
.rc_chk:
    lea rax, [r12 + 11]
    cmp rax, r13
    ja .rc_skip
    mov rdi, r12
    lea rsi, [s_nameserver]
    mov rdx, 10
    call rt_memcmp
    test rax, rax
    jnz .rc_skip
    mov al, [r12 + 10]
    cmp al, ' '
    je .rc_got_kw
    cmp al, 9
    jne .rc_skip
.rc_got_kw:
    add r12, 10
.rc_sp2:
    cmp r12, r13
    jae .rc_done
    mov al, [r12]
    cmp al, ' '
    je .rc_sp2i
    cmp al, 9
    jne .rc_ip
.rc_sp2i:
    inc r12
    jmp .rc_sp2
.rc_ip:
    mov r14, r12
.rc_ip_end:
    cmp r12, r13
    jae .rc_ip_parse
    mov al, [r12]
    cmp al, ' '
    jbe .rc_ip_parse
    cmp al, '#'
    je .rc_ip_parse
    inc r12
    jmp .rc_ip_end
.rc_ip_parse:
    mov rdi, r14
    mov rsi, r12
    sub rsi, r14
    call _parse_ipv4
    test edx, edx
    jz .rc_skip
    mov [rsp + 1048], eax
    jmp .rc_done
.rc_skip:
    cmp r12, r13
    jae .rc_done
    cmp byte [r12], 10
    je .rc_next
    inc r12
    jmp .rc_skip
.rc_next:
    inc r12
    jmp .rc_line
.rc_done:
    cmp dword [rsp + 1048], 0
    je .dns_fail

    ; Build RFC 1035 DNS A query in [rsp+0]
    mov rdi, rsp
    xor esi, esi
    mov rdx, 512
    call rt_memset
    mov word [rsp + 0], 0x3412  ; ID = 0x1234
    mov word [rsp + 2], 0x0001  ; Flags = 0x0100 (RD=1) in BE
    mov word [rsp + 4], 0x0100  ; QDCOUNT = 1 (BE)

    ; Encode labels starting at offset 12
    lea r12, [rsp + 12]         ; dst
    mov r13, [rbx + STR_PTR]    ; src
    mov r14, r13
    add r14, [rbx + STR_LEN]    ; src_end
.lbl_loop:
    cmp r13, r14
    jae .lbl_end
    mov r15, r12                ; label length byte slot
    inc r12
    xor ecx, ecx
.lbl_ch:
    cmp r13, r14
    jae .lbl_fin
    mov al, [r13]
    inc r13
    cmp al, '.'
    je .lbl_fin
    cmp ecx, 63
    jae .dns_fail
    mov [r12], al
    inc r12
    inc ecx
    jmp .lbl_ch
.lbl_fin:
    test ecx, ecx
    jz .lbl_skip_empty
    mov [r15], cl
    jmp .lbl_loop
.lbl_skip_empty:
    mov r12, r15                ; ignore trailing dot
    jmp .lbl_loop
.lbl_end:
    mov byte [r12], 0           ; root label
    inc r12
    mov word [r12], 0x0100      ; QTYPE = A (1) BE
    mov word [r12 + 2], 0x0100  ; QCLASS = IN (1) BE
    add r12, 4
    mov r14, r12
    sub r14, rsp                ; query_len

    ; Open UDP socket: socket(AF_INET, SOCK_DGRAM=2, 0)
    mov edi, AF_INET
    mov esi, 2                  ; SOCK_DGRAM
    xor edx, edx
    call sys_socket
    test rax, rax
    js .dns_fail
    mov [rsp + 1056], rax

    ; connect(fd, sockaddr_in{AF_INET, htons(53)=0x3500, ns_ip}, 16)
    lea rdi, [rsp + 1024]
    xor esi, esi
    mov rdx, 16
    call rt_memset
    mov word [rsp + 1024], AF_INET
    mov word [rsp + 1026], 0x3500       ; port 53 BE
    mov eax, [rsp + 1048]
    mov [rsp + 1028], eax

    mov rdi, [rsp + 1056]
    lea rsi, [rsp + 1024]
    mov edx, 16
    call sys_connect
    test rax, rax
    js .dns_fail

    ; Send DNS query
    mov rdi, [rsp + 1056]
    mov rsi, rsp
    mov rdx, r14
    call sys_write
    cmp rax, r14
    jne .dns_fail

    ; Poll 2000ms for UDP response
    mov eax, [rsp + 1056]
    mov [rsp + 1040], eax
    mov word [rsp + 1044], POLLIN
    mov word [rsp + 1046], 0
    lea rdi, [rsp + 1040]
    mov esi, 1
    mov edx, 2000
    call sys_poll
    cmp rax, 1
    jne .dns_fail

    ; Read UDP response into [rsp+512]
    mov rdi, [rsp + 1056]
    lea rsi, [rsp + 512]
    mov rdx, 512
    call sys_read
    cmp rax, 12
    jl .dns_fail
    mov r13, rax                ; rx_len
    lea r12, [rsp + 512]        ; rx_base

    ; Verify ID matches 0x1234 and ANCOUNT >= 1
    cmp word [r12], 0x3412
    jne .dns_fail
    movzx r14d, word [r12 + 4]
    xchg r14b, r14b
    movzx eax, byte [r12 + 4]
    shl eax, 8
    movzx ecx, byte [r12 + 5]
    or eax, ecx
    mov r14, rax                ; qdcount
    movzx eax, byte [r12 + 6]
    shl eax, 8
    movzx ecx, byte [r12 + 7]
    or eax, ecx
    mov r15, rax                ; ancount
    test r15, r15
    jz .dns_fail

    ; Walk past header (12B) + qdcount questions
    mov rcx, 12
.skip_q:
    test r14, r14
    jz .parse_ans
    dec r14
.sq_name:
    cmp rcx, r13
    jae .dns_fail
    movzx eax, byte [r12 + rcx]
    test al, al
    jz .sq_nul
    mov edx, eax
    and edx, 0xC0
    cmp edx, 0xC0
    je .sq_ptr
    lea rcx, [rcx + rax + 1]
    jmp .sq_name
.sq_ptr:
    add rcx, 2
    jmp .sq_tail
.sq_nul:
    inc rcx
.sq_tail:
    add rcx, 4                  ; QTYPE + QCLASS
    cmp rcx, r13
    ja .dns_fail
    jmp .skip_q

.parse_ans:
    test r15, r15
    jz .dns_fail
    dec r15
    ; Skip answer NAME
.sa_name:
    cmp rcx, r13
    jae .dns_fail
    movzx eax, byte [r12 + rcx]
    test al, al
    jz .sa_nul
    mov edx, eax
    and edx, 0xC0
    cmp edx, 0xC0
    je .sa_ptr
    lea rcx, [rcx + rax + 1]
    jmp .sa_name
.sa_ptr:
    add rcx, 2
    jmp .sa_hdr
.sa_nul:
    inc rcx
.sa_hdr:
    lea rax, [rcx + 10]
    cmp rax, r13
    ja .dns_fail
    ; TYPE(2 BE), CLASS(2 BE), TTL(4), RDLENGTH(2 BE)
    movzx r8d, byte [r12 + rcx + 8]
    shl r8d, 8
    movzx edx, byte [r12 + rcx + 9]
    or r8d, edx                 ; rdlength
    lea rax, [rcx + 10]
    add rax, r8
    cmp rax, r13
    ja .dns_fail
    cmp word [r12 + rcx], 0x0100        ; TYPE == A (1)
    jne .sa_next
    cmp word [r12 + rcx + 2], 0x0100    ; CLASS == IN (1)
    jne .sa_next
    cmp r8d, 4
    jne .sa_next
    ; Found IPv4 A record!
    mov ebx, [r12 + rcx + 10]
    mov rdi, [rsp + 1056]
    call sys_close
    mov eax, ebx
    mov edx, 1
    add rsp, 1088
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.sa_next:
    lea rcx, [rcx + 10]
    add rcx, r8
    jmp .parse_ans

.dns_fail:
    mov rdi, [rsp + 1056]
    cmp rdi, 0
    jl .dns_ret0
    call sys_close
.dns_ret0:
    xor eax, eax
    xor edx, edx
    add rsp, 1088
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Buffered Packet I/O
; ============================================================================
; _my_read_bytes(MysqlConn *c, uint8_t *dst, uint64_t len) -> 0 ok, -1 err
_my_read_bytes:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
.loop:
    test r13, r13
    jz .ok
    mov rax, [rbx + MYCONN_RLEN]
    sub rax, [rbx + MYCONN_RPOS]
    jz .refill
    ; Copy min(avail, r13)
    cmp rax, r13
    jbe .cp
    mov rax, r13
.cp:
    sub rsp, 8
    push rax
    mov rdi, r12
    mov rsi, [rbx + MYCONN_RBUF]
    add rsi, [rbx + MYCONN_RPOS]
    mov rdx, rax
    call rt_memcpy
    pop rax
    add rsp, 8
    add [rbx + MYCONN_RPOS], rax
    add r12, rax
    sub r13, rax
    jmp .loop
.refill:
    mov rdi, [rbx + MYCONN_FD]
    mov rsi, [rbx + MYCONN_RBUF]
    mov rdx, [rbx + MYCONN_RCAP]
    call sys_read
    cmp rax, -4                 ; EINTR
    je .refill
    test rax, rax
    jle .fail
    mov qword [rbx + MYCONN_RPOS], 0
    mov [rbx + MYCONN_RLEN], rax
    jmp .loop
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

; _my_read_packet(MysqlConn *c, Arena *arena, uint64_t *len_out) -> uint8_t* payload (handles >16MB multi-packet)
_my_read_packet:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0]=buf, [32]=hdr(4) (5 pushes + 48 = 88, +8=96, 16-aligned!)
    mov rbx, rdi                ; conn
    mov r12, rsi                ; arena
    mov r13, rdx                ; len_out

    ; Read first 4-byte header
    mov rdi, rbx
    lea rsi, [rsp + 32]
    mov rdx, 4
    call _my_read_bytes
    test rax, rax
    js .fail

    movzx r14d, word [rsp + 32]
    movzx eax, byte [rsp + 34]
    shl eax, 16
    or r14d, eax                ; chunk len
    movzx eax, byte [rsp + 35]
    inc eax
    mov [rbx + MYCONN_SEQ], rax ; next expected seq

    cmp r14d, 0xFFFFFF
    je .multi

    ; Single packet fast path
    mov rdi, r12
    lea rsi, [r14 + 1]
    call arena_alloc
    test rax, rax
    jz .fail
    mov r15, rax
    test r14, r14
    jz .s_done
    mov rdi, rbx
    mov rsi, r15
    mov rdx, r14
    call _my_read_bytes
    test rax, rax
    js .fail
.s_done:
    mov byte [r15 + r14], 0
    mov [r13], r14
    mov rax, r15
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.multi:
    mov rdi, rsp
    mov rsi, r12
    mov rdx, 0x100000
    call buf_init_arena
    test rax, rax
    js .fail
.mloop:
    mov rdi, r12
    mov rsi, r14
    call arena_alloc
    test rax, rax
    jz .fail
    mov r15, rax
    test r14, r14
    jz .mcheck
    mov rdi, rbx
    mov rsi, r15
    mov rdx, r14
    call _my_read_bytes
    test rax, rax
    js .fail
    mov rdi, rsp
    mov rsi, r15
    mov rdx, r14
    call buf_append
.mcheck:
    cmp r14d, 0xFFFFFF
    jne .mdone
    mov rdi, rbx
    lea rsi, [rsp + 32]
    mov rdx, 4
    call _my_read_bytes
    test rax, rax
    js .fail
    movzx r14d, word [rsp + 32]
    movzx eax, byte [rsp + 34]
    shl eax, 16
    or r14d, eax
    movzx eax, byte [rsp + 35]
    inc eax
    mov [rbx + MYCONN_SEQ], rax
    jmp .mloop
.mdone:
    mov rax, [rsp + BUF_LEN]
    mov [r13], rax
    mov rax, [rsp + BUF_PTR]
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.fail:
    mov qword [r13], 0
    xor eax, eax
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; _my_write_packet(MysqlConn *c, const uint8_t *payload, uint64_t len) -> 0 ok, -1 err
; Header + payload go out in one writev(2): one syscall / one TCP segment per packet.
_my_write_packet:
    push rbx
    push r12
    push r13
    sub rsp, 48                 ; [0]=4-byte header, [8]=saved len, [16]=iov[0], [32]=iov[1]
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
.loop:
    mov r8, r13
    cmp r8, 0xFFFFFF
    jbe .len_ok
    mov r8, 0xFFFFFF
.len_ok:
    mov word [rsp + 0], r8w
    mov rax, r8
    shr rax, 16
    mov byte [rsp + 2], al
    mov rax, [rbx + MYCONN_SEQ]
    mov byte [rsp + 3], al
    inc qword [rbx + MYCONN_SEQ]

    mov [rsp + 8], r8
    mov [rsp + 16], rsp         ; iov[0].base = header
    mov qword [rsp + 24], 4
    mov [rsp + 32], r12         ; iov[1].base = payload slice
    mov [rsp + 40], r8
    mov rdi, [rbx + MYCONN_FD]
    lea rsi, [rsp + 16]
    mov edx, 2
    call sys_writev_all
    mov r8, [rsp + 8]
    test rax, rax
    js .fail

    add r12, r8
    sub r13, r8
    cmp r8, 0xFFFFFF
    je .loop

    xor eax, eax
    add rsp, 48
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    add rsp, 48
    pop r13
    pop r12
    pop rbx
    ret

; Internal: parse ERR packet into conn->errno and conn->error
; _my_parse_err(MysqlConn *c, const uint8_t *pkt, uint64_t len)
_my_parse_err:
    push rbx
    mov rbx, rdi
    mov qword [rbx + MYCONN_AFFECTED], -1
    cmp rdx, 3
    jb .empty_err
    movzx eax, word [rsi + 1]
    mov [rbx + MYCONN_ERRNO], rax
    add rsi, 3
    sub rdx, 3
    ; Skip 4.1 SQLSTATE marker '#' + 5 chars if present
    cmp rdx, 6
    jb .mk_err
    cmp byte [rsi], '#'
    jne .mk_err
    add rsi, 6
    sub rdx, 6
.mk_err:
    mov rdi, [rbx + MYCONN_ARENA]
    call str_from_arena
    mov [rbx + MYCONN_ERROR], rax
    pop rbx
    ret
.empty_err:
    mov qword [rbx + MYCONN_ERRNO], 2000
    mov qword [rbx + MYCONN_ERROR], 0
    pop rbx
    ret

; Internal: parse OK packet into conn->affected_rows, insert_id, status, warnings
; _my_parse_ok(MysqlConn *c, const uint8_t *pkt, uint64_t len)
_my_parse_ok:
    push rbx
    push r12
    push r13
    sub rsp, 16                 ; [0]=val
    mov rbx, rdi
    test rdx, rdx
    jz .done
    lea r12, [rsi + 1]          ; skip 0x00
    mov r13, rdx
    dec r13

    mov rdi, r12
    mov rsi, r13
    mov rdx, rsp
    call mysql_decode_lenenc
    test rax, rax
    jle .done
    mov rcx, [rsp]
    mov [rbx + MYCONN_AFFECTED], rcx
    add r12, rax
    sub r13, rax

    mov rdi, r12
    mov rsi, r13
    mov rdx, rsp
    call mysql_decode_lenenc
    test rax, rax
    jle .done
    mov rcx, [rsp]
    mov [rbx + MYCONN_INSERT_ID], rcx
    add r12, rax
    sub r13, rax

    cmp r13, 4
    jb .done
    movzx eax, word [r12]
    mov [rbx + MYCONN_STATUS], rax
    movzx eax, word [r12 + 2]
    mov [rbx + MYCONN_WARN], rax
.done:
    mov qword [rbx + MYCONN_ERRNO], 0
    mov qword [rbx + MYCONN_ERROR], 0
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Handshake Parser (exported for unit testing too)
; ============================================================================
global mysql_parse_handshake_buf
; mysql_parse_handshake_buf(const uint8_t *pkt, uint64_t len, uint8_t salt20_out[20], uint64_t *caps_out) -> 0 ok, -1 err
mysql_parse_handshake_buf:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; pkt
    mov r13, rsi                ; len
    mov rbx, rdx                ; salt20_out
    push rcx                    ; caps_out

    cmp r13, 16
    jb .fail
    cmp byte [r12], 10          ; protocol v10
    jne .fail

    ; Skip NUL-terminated server_version starting at offset 1
    mov rcx, 1
.sv:
    cmp rcx, r13
    jae .fail
    cmp byte [r12 + rcx], 0
    je .sv_done
    inc rcx
    jmp .sv
.sv_done:
    inc rcx                     ; past NUL
    add rcx, 4                  ; skip thread_id (4B)
    lea rax, [rcx + 9]
    cmp rax, r13
    ja .fail
    ; Copy scramble1 (8 bytes)
    mov rax, [r12 + rcx]
    mov [rbx + 0], rax
    add rcx, 9                  ; 8B scramble1 + 1B filler 0x00

    ; Zero tail 12 bytes of salt20
    mov qword [rbx + 8], 0
    mov dword [rbx + 16], 0

    xor eax, eax
    lea r8, [rcx + 2]
    cmp r8, r13
    ja .store_caps
    movzx eax, word [r12 + rcx] ; capability_flags_lo
    add rcx, 2
    ; Skip charset(1) + status(2) + reserved(13) = 16 bytes
    add rcx, 16
    lea r8, [rcx + 12]
    cmp r8, r13
    ja .store_caps
    ; Copy scramble2 (12 bytes)
    mov r9, [r12 + rcx]
    mov [rbx + 8], r9
    mov r9d, [r12 + rcx + 8]
    mov [rbx + 16], r9d

.store_caps:
    pop rcx                     ; caps_out
    test rcx, rcx
    jz .ok
    mov [rcx], rax
.ok:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    pop rcx
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; mysql_connect(const Str *host, uint64_t port, const Str *user, const Str *pass, const Str *db) -> MysqlConn* or NULL
; ============================================================================
global mysql_connect
mysql_connect:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack locals: [0]=salt20(24), [24]=caps(8), [32]=pkt_len(8), [40]=auth_buf_ptr(8),
    ;               [48]=db(8), [56]=old_auth(16), [72]=tmp_len(8)
    sub rsp, 80                 ; 5 pushes (40) + 80 = 120 (+8=128, 16-aligned!)
    mov r12, rdi                ; host
    mov r13, rsi                ; port (default 3306 if 0)
    mov r14, rdx                ; user
    mov r15, rcx                ; pass
    mov [rsp + 48], r8          ; db

    test r13, r13
    jnz .port_ok
    mov r13, 3306
.port_ok:
    ; Check if host starts with '/' -> Unix socket
    test r12, r12
    jz .do_tcp
    cmp qword [r12 + STR_LEN], 0
    je .do_tcp
    mov rax, [r12 + STR_PTR]
    cmp byte [rax], '/'
    jne .do_tcp
    mov rdi, rax
    call tcp_connect_unix
    jmp .got_fd

.do_tcp:
    mov rdi, r12
    call _resolve_host_ipv4
    test edx, edx
    jz .fail
    mov edi, eax
    mov esi, r13d
    call tcp_connect_ipv4
.got_fd:
    test rax, rax
    js .fail
    mov rbx, rax                ; fd

    ; Allocate MysqlConn + 64KiB read buffer in g_arena_global
    mov rdi, MYCONN_SIZE
    call global_calloc
    test rax, rax
    jz .fail_close_fd
    mov r12, rax                ; conn*
    mov [r12 + MYCONN_FD], rbx
    lea rax, [g_arena_global]
    mov [r12 + MYCONN_ARENA], rax
    mov rdi, 65536
    call global_alloc
    test rax, rax
    jz .fail_close
    mov [r12 + MYCONN_RBUF], rax
    mov qword [r12 + MYCONN_RCAP], 65536

    ; 1. Read Server Greeting packet (seq 0)
    mov rdi, r12
    lea rsi, [g_arena_req]
    lea rdx, [rsp + 32]
    call _my_read_packet
    test rax, rax
    jz .fail_close

    ; Parse handshake
    mov rdi, rax
    mov rsi, [rsp + 32]
    mov rdx, rsp                ; salt20
    lea rcx, [rsp + 24]         ; caps_out
    call mysql_parse_handshake_buf
    test rax, rax
    js .fail_close
    mov rax, [rsp + 24]
    mov [r12 + MYCONN_CAPS], rax

    ; 2. Dynamically allocate HandshakeResponse41 buffer in g_arena_req (overflow-safe!)
    mov rdi, 32 + 1 + 21 + 1    ; header(32) + user_nul(1) + auth(21) + db_nul(1)
    test r14, r14
    jz .sz_db
    mov rax, [r14 + STR_LEN]
    cmp rax, 0x00800000         ; 8 MiB sanity cap
    ja .fail_close
    add rdi, rax
.sz_db:
    mov r8, [rsp + 48]          ; db
    test r8, r8
    jz .sz_alloc
    mov rax, [r8 + STR_LEN]
    cmp rax, 0x00800000
    ja .fail_close
    add rdi, rax
.sz_alloc:
    call req_alloc
    test rax, rax
    jz .fail_close
    mov [rsp + 40], rax         ; auth_buf base
    mov rbx, rax                ; write cursor

    mov eax, MY_CAP_LONG_PASSWORD | MY_CAP_LONG_FLAG | MY_CAP_PROTOCOL_41 | MY_CAP_TRANSACTIONS | MY_CAP_SECURE_CONN
    mov r8, [rsp + 48]          ; db
    test r8, r8
    jz .cap_set
    cmp qword [r8 + STR_LEN], 0
    je .cap_set
    or eax, MY_CAP_CONNECT_WITH_DB
.cap_set:
    mov dword [rbx + 0], eax    ; client capabilities
    mov dword [rbx + 4], 0x01000000 ; max_packet_size = 16 MiB
    mov byte  [rbx + 8], 8      ; charset = latin1_swedish_ci
    ; 23 zero bytes at [rbx+9 .. rbx+31]
    lea rdi, [rbx + 9]
    xor esi, esi
    mov rdx, 23
    call rt_memset
    add rbx, 32

    ; Username + NUL
    test r14, r14
    jz .u_nul
    mov rdx, [r14 + STR_LEN]
    test rdx, rdx
    jz .u_nul
    mov [rsp + 72], rdx
    mov rdi, rbx
    mov rsi, [r14 + STR_PTR]
    call rt_memcpy
    add rbx, [rsp + 72]
.u_nul:
    mov byte [rbx], 0
    inc rbx

    ; Auth response: 0x00 if empty pass, else 0x14 + 20-byte SHA1 scramble
    test r15, r15
    jz .no_pass
    cmp qword [r15 + STR_LEN], 0
    je .no_pass
    mov byte [rbx], 20
    inc rbx
    mov rdi, [r15 + STR_PTR]
    mov rsi, [r15 + STR_LEN]
    mov rdx, rsp                ; salt20
    mov rcx, rbx
    call mysql_scramble_41
    add rbx, 20
    jmp .do_db
.no_pass:
    mov byte [rbx], 0
    inc rbx

.do_db:
    mov r8, [rsp + 48]
    test r8, r8
    jz .send_auth
    mov rdx, [r8 + STR_LEN]
    test rdx, rdx
    jz .send_auth
    mov [rsp + 72], rdx
    mov rdi, rbx
    mov rsi, [r8 + STR_PTR]
    call rt_memcpy
    add rbx, [rsp + 72]
    mov byte [rbx], 0
    inc rbx

.send_auth:
    mov rsi, [rsp + 40]
    mov rdx, rbx
    sub rdx, rsi
    mov rdi, r12
    call _my_write_packet
    test rax, rax
    js .fail_close

    ; 3. Read Auth result (OK=0x00, ERR=0xFF, or OldAuthSwitch=0xFE)
    mov rdi, r12
    lea rsi, [g_arena_req]
    lea rdx, [rsp + 32]
    call _my_read_packet
    test rax, rax
    jz .fail_close
    cmp qword [rsp + 32], 0
    je .fail_close

    mov cl, [rax]
    cmp cl, 0x00
    je .auth_ok
    cmp cl, 0xFE
    jne .auth_err

    ; Legacy pre-4.1 password switch requested!
    lea rdi, [rsp + 56]
    mov byte [rdi], 0
    mov rdx, 1
    test r15, r15
    jz .send_old
    cmp qword [r15 + STR_LEN], 0
    je .send_old
    mov rdi, [r15 + STR_PTR]
    mov rsi, [r15 + STR_LEN]
    mov rdx, rsp                ; first 8 bytes of salt20
    lea rcx, [rsp + 56]
    call mysql_scramble_old
    mov rdx, 9
.send_old:
    mov rdi, r12
    lea rsi, [rsp + 56]
    call _my_write_packet
    test rax, rax
    js .fail_close
    mov rdi, r12
    lea rsi, [g_arena_req]
    lea rdx, [rsp + 32]
    call _my_read_packet
    test rax, rax
    jz .fail_close
    cmp qword [rsp + 32], 0
    je .fail_close
    cmp byte [rax], 0x00
    jne .auth_err

.auth_ok:
    mov rdi, r12
    mov rsi, rax
    mov rdx, [rsp + 32]
    call _my_parse_ok
    mov rax, r12
    add rsp, 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.auth_err:
    mov rdi, r12
    mov rsi, rax
    mov rdx, [rsp + 32]
    call _my_parse_err
.fail_close:
    mov rdi, [r12 + MYCONN_FD]
    test rdi, rdi
    js .fail
    call sys_close
    jmp .fail
.fail_close_fd:
    mov rdi, rbx
    test rdi, rdi
    js .fail
    call sys_close
.fail:
    mov qword [wp_errno], WP_ERR_MYSQL
    xor eax, eax
    add rsp, 80
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; mysql_select_db, mysql_ping, mysql_close
; ============================================================================
global mysql_select_db
; mysql_select_db(MysqlConn *c, const Str *db) -> 0 ok, -1 err
mysql_select_db:
    test rdi, rdi
    jz .fail
    test rsi, rsi
    jz .fail
    push rbx
    push r12
    sub rsp, 24                 ; [0]=pkt_len
    mov rbx, rdi
    mov r12, rsi
    mov qword [rbx + MYCONN_SEQ], 0
    mov rdi, [r12 + STR_LEN]
    inc rdi
    call req_alloc
    test rax, rax
    jz .fail_pop
    mov byte [rax], MYSQL_COM_INIT_DB
    mov [rsp + 8], rax
    lea rdi, [rax + 1]
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call rt_memcpy
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, [r12 + STR_LEN]
    inc rdx
    call _my_write_packet
    test rax, rax
    js .fail_pop
    mov rdi, rbx
    lea rsi, [g_arena_req]
    mov rdx, rsp
    call _my_read_packet
    test rax, rax
    jz .fail_pop
    cmp qword [rsp], 0
    je .fail_pop
    cmp byte [rax], 0x00
    jne .err
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp]
    call _my_parse_ok
    xor eax, eax
    add rsp, 24
    pop r12
    pop rbx
    ret
.err:
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp]
    call _my_parse_err
.fail_pop:
    add rsp, 24
    pop r12
    pop rbx
.fail:
    mov rax, -1
    ret

global mysql_is_alive
; mysql_is_alive(MysqlConn *c) -> 0 if idle connection is usable, -1 if dead/dirty.
; Zero-timeout poll(2) on the idle socket: a healthy idle MySQL connection has
; nothing to read. Readable/HUP/ERR means server closed it (wait_timeout,
; restart, KILL) or unread result bytes remain. No network round trip.
mysql_is_alive:
    test rdi, rdi
    jz .dead
    mov rax, [rdi + MYCONN_FD]
    test rax, rax
    js .dead
    sub rsp, 24
    mov dword [rsp + 0], eax            ; pollfd.fd
    mov word [rsp + 4], POLLIN | POLLRDHUP
    mov word [rsp + 6], 0
    mov rdi, rsp
    mov esi, 1
    xor edx, edx
    call sys_poll
    add rsp, 24
    test rax, rax
    jnz .dead
    ret
.dead:
    mov rax, -1
    ret

global mysql_ping
mysql_ping:
    test rdi, rdi
    jz .fail
    push rbx
    sub rsp, 16
    mov rbx, rdi
    mov qword [rbx + MYCONN_SEQ], 0
    mov byte [rsp], MYSQL_COM_PING
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 1
    call _my_write_packet
    test rax, rax
    js .fail_pop
    mov rdi, rbx
    lea rsi, [g_arena_req]
    lea rdx, [rsp + 8]
    call _my_read_packet
    test rax, rax
    jz .fail_pop
    cmp qword [rsp + 8], 0
    je .fail_pop
    cmp byte [rax], 0x00
    jne .fail_pop
    xor eax, eax
    add rsp, 16
    pop rbx
    ret
.fail_pop:
    add rsp, 16
    pop rbx
.fail:
    mov rax, -1
    ret

global mysql_close
mysql_close:
    test rdi, rdi
    jz .done
    push rbx
    sub rsp, 16
    mov rbx, rdi
    cmp qword [rbx + MYCONN_FD], 0
    jl .pop_done
    mov qword [rbx + MYCONN_SEQ], 0
    mov byte [rsp], MYSQL_COM_QUIT
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 1
    call _my_write_packet
    mov rdi, [rbx + MYCONN_FD]
    call sys_close
    mov qword [rbx + MYCONN_FD], -1
.pop_done:
    add rsp, 16
    pop rbx
.done:
    ret

; ============================================================================
; Column Definition & Row Packet Parsers
; ============================================================================
; _my_skip_lenstr(ptr_ptr in rdi, avail_ptr in rsi) -> Str* or NULL (if skip_only rdx=1, returns 0)
_my_read_lenstr:
    push rbx
    push r12
    push r13
    sub rsp, 16                 ; [0]=slen
    mov rbx, rdi                ; &ptr
    mov r12, rsi                ; &avail
    mov r13, rdx                ; want_str (1 or 0)

    mov rdi, [rbx]
    mov rsi, [r12]
    mov rdx, rsp
    call mysql_decode_lenenc
    cmp rax, -1
    je .is_null
    test rax, rax
    jle .is_null
    add [rbx], rax
    sub [r12], rax
    mov rcx, [rsp]              ; slen
    cmp rcx, [r12]
    ja .is_null
    mov r8, [rbx]               ; str bytes
    add [rbx], rcx
    sub [r12], rcx
    test r13, r13
    jz .skip_ret
    mov rdi, r8
    mov rsi, rcx
    call str_new
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret
.is_null:
    cmp rax, -1
    jne .skip_ret
    inc qword [rbx]
    dec qword [r12]
.skip_ret:
    xor eax, eax
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; _my_parse_field41(const uint8_t *pkt, uint64_t len, MysqlField *fld)
_my_parse_field41:
    push rbx
    sub rsp, 16                 ; [0]=ptr, [8]=avail
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov rbx, rdx

    ; 1. catalog (skip)
    mov rdi, rsp
    lea rsi, [rsp + 8]
    xor edx, edx
    call _my_read_lenstr
    ; 2. db (skip)
    mov rdi, rsp
    lea rsi, [rsp + 8]
    xor edx, edx
    call _my_read_lenstr
    ; 3. table (keep)
    mov rdi, rsp
    lea rsi, [rsp + 8]
    mov edx, 1
    call _my_read_lenstr
    mov [rbx + MYFLD_TABLE], rax
    ; 4. org_table (skip)
    mov rdi, rsp
    lea rsi, [rsp + 8]
    xor edx, edx
    call _my_read_lenstr
    ; 5. name (keep)
    mov rdi, rsp
    lea rsi, [rsp + 8]
    mov edx, 1
    call _my_read_lenstr
    mov [rbx + MYFLD_NAME], rax
    ; 6. org_name (keep)
    mov rdi, rsp
    lea rsi, [rsp + 8]
    mov edx, 1
    call _my_read_lenstr
    mov [rbx + MYFLD_ORG_NAME], rax

    ; Fixed tail: 0x0c (1) + charset (2) + length (4) + type (1) + flags (2) + decimals (1) + filler (2) = 13B
    cmp qword [rsp + 8], 10
    jb .done
    mov r8, [rsp + 0]
    mov eax, dword [r8 + 3]     ; column length
    mov [rbx + MYFLD_LENGTH], rax
    movzx eax, byte [r8 + 7]    ; type
    mov [rbx + MYFLD_TYPE], rax
    movzx eax, word [r8 + 8]    ; flags
    mov [rbx + MYFLD_FLAGS], rax
.done:
    add rsp, 16
    pop rbx
    ret

; _my_parse_row(const uint8_t *pkt, uint64_t len, uint64_t num_fields) -> Str** array
_my_parse_row:
    push rbx
    push r12
    push r13
    sub rsp, 16                 ; [0]=ptr, [8]=avail
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov r12, rdx                ; num_fields

    mov rdi, r12
    shl rdi, 3
    call req_calloc
    test rax, rax
    jz .done
    mov rbx, rax                ; Str** row
    xor r13d, r13d
.loop:
    cmp r13, r12
    jae .done
    mov rdi, rsp
    lea rsi, [rsp + 8]
    mov edx, 1
    call _my_read_lenstr
    mov [rbx + r13*8], rax      ; Str* or NULL (for SQL NULL 0xFB)
    inc r13
    jmp .loop
.done:
    mov rax, rbx
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; mysql_query(MysqlConn *c, const Str *sql) -> MysqlResult* (>1), MYSQL_RESULT_OK (1), or NULL (0)
; ============================================================================
global mysql_query
mysql_query:
    test rdi, rdi
    jz .fail
    test rsi, rsi
    jz .fail
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Locals: [0]=pkt_len, [8]=field_cnt, [16]=rows_cap, [24]=rows_ptr
    sub rsp, 48                 ; 5 pushes (40) + 48 = 88 (+8=96, 16-aligned!)
    mov rbx, rdi                ; conn
    mov r12, rsi                ; sql

    mov qword [rbx + MYCONN_SEQ], 0
    mov qword [rbx + MYCONN_ERRNO], 0
    mov qword [rbx + MYCONN_ERROR], 0

    ; Build COM_QUERY payload
    mov rdi, [r12 + STR_LEN]
    inc rdi
    call req_alloc
    test rax, rax
    jz .fail_pop
    mov byte [rax], MYSQL_COM_QUERY
    mov [rsp + 32], rax
    lea rdi, [rax + 1]
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call rt_memcpy
    mov rsi, [rsp + 32]
    mov rdi, rbx
    mov rdx, [r12 + STR_LEN]
    inc rdx
    call _my_write_packet
    test rax, rax
    js .fail_pop

    ; Read first response packet
    mov rdi, rbx
    lea rsi, [g_arena_req]
    mov rdx, rsp                ; &pkt_len
    call _my_read_packet
    test rax, rax
    jz .fail_pop
    cmp qword [rsp], 0
    je .fail_pop

    mov cl, [rax]
    cmp cl, 0xFF
    je .is_err
    cmp cl, 0x00
    je .is_ok

    ; Result set! Decode field_count
    mov rdi, rax
    mov rsi, [rsp]
    lea rdx, [rsp + 8]
    call mysql_decode_lenenc
    test rax, rax
    jle .fail_pop

    mov r13, [rsp + 8]          ; field_count
    cmp r13, 65536
    ja .fail_pop
    ; Allocate MysqlResult + MysqlField[field_count]
    mov rdi, MYRES_SIZE
    call req_calloc
    test rax, rax
    jz .fail_pop
    mov r14, rax                ; res*
    mov [r14 + MYRES_NUM_FIELDS], r13
    lea rax, [g_arena_req]
    mov [r14 + MYRES_ARENA], rax

    imul rdi, r13, MYFLD_SIZE
    call req_calloc
    test rax, rax
    jz .fail_pop
    mov [r14 + MYRES_FIELDS], rax

    ; Read field_count column definition packets
    xor r15d, r15d
.floop:
    cmp r15, r13
    jae .read_eof1
    mov rdi, rbx
    lea rsi, [g_arena_req]
    mov rdx, rsp
    call _my_read_packet
    test rax, rax
    jz .fail_pop
    imul rdx, r15, MYFLD_SIZE
    add rdx, [r14 + MYRES_FIELDS]
    mov rdi, rax
    mov rsi, [rsp]
    call _my_parse_field41
    inc r15
    jmp .floop

.read_eof1:
    mov rdi, rbx
    lea rsi, [g_arena_req]
    mov rdx, rsp
    call _my_read_packet
    test rax, rax
    jz .fail_pop

    ; Read row packets until EOF (0xFE with len < 9) or ERR (0xFF)
    mov qword [rsp + 16], 64    ; rows_cap = 64
    mov rdi, 64 * 8
    call req_alloc
    test rax, rax
    jz .fail_pop
    mov [rsp + 24], rax         ; rows_ptr
    xor r15d, r15d              ; num_rows = 0

.rloop:
    mov rdi, rbx
    lea rsi, [g_arena_req]
    mov rdx, rsp
    call _my_read_packet
    test rax, rax
    jz .fail_pop
    cmp qword [rsp], 0
    je .fail_pop
    mov cl, [rax]
    cmp cl, 0xFF
    je .is_err
    cmp cl, 0xFE
    jne .parse_row
    cmp qword [rsp], 9
    jb .rows_done

.parse_row:
    ; Grow rows array if needed
    cmp r15, [rsp + 16]
    jb .row_cap_ok
    mov [rsp + 32], rax
    mov rcx, [rsp + 16]
    shl rcx, 1
    jc .fail_pop
    mov [rsp + 16], rcx
    mov rdi, rcx
    shl rdi, 3
    jc .fail_pop
    call req_alloc
    test rax, rax
    jz .fail_pop
    mov [rsp + 40], rax
    mov rdi, rax
    mov rsi, [rsp + 24]
    mov rdx, r15
    shl rdx, 3
    call rt_memcpy
    mov rax, [rsp + 40]
    mov [rsp + 24], rax
    mov rax, [rsp + 32]
.row_cap_ok:
    mov rdi, rax
    mov rsi, [rsp]
    mov rdx, r13
    call _my_parse_row
    test rax, rax
    jz .fail_pop
    mov rcx, [rsp + 24]
    mov [rcx + r15*8], rax
    inc r15
    jmp .rloop

.rows_done:
    mov [r14 + MYRES_NUM_ROWS], r15
    mov rax, [rsp + 24]
    mov [r14 + MYRES_ROWS], rax
    mov [rbx + MYCONN_AFFECTED], r15
    mov rax, r14
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.is_ok:
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp]
    call _my_parse_ok
    mov eax, MYSQL_RESULT_OK
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.is_err:
    mov rdi, rbx
    mov rsi, rax
    mov rdx, [rsp]
    call _my_parse_err
.fail_pop:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.fail:
    xor eax, eax
    ret

; ============================================================================
; In-Memory Result Set Parser (for offline unit tests!)
; mysql_parse_resultset_buf(const uint8_t *stream, uint64_t len) -> MysqlResult*
; Stream is sequence of raw MySQL wire packets: [3B len][1B seq][payload]...
; ============================================================================
global mysql_parse_resultset_buf
mysql_parse_resultset_buf:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                 ; [0]=cur, [8]=end, [16]=fcnt, [24]=rows_cap, [32]=rows_ptr
    mov [rsp + 0], rdi
    lea rax, [rdi + rsi]
    mov [rsp + 8], rax

    ; Helper inline: read next packet -> r8=payload, r9=len
    call ._next_pkt
    test r8, r8
    jz .fail
    mov rdi, r8
    mov rsi, r9
    lea rdx, [rsp + 16]
    call mysql_decode_lenenc
    test rax, rax
    jle .fail
    mov r13, [rsp + 16]
    cmp r13, 65536
    ja .fail

    mov rdi, MYRES_SIZE
    call req_calloc
    test rax, rax
    jz .fail
    mov r14, rax
    mov [r14 + MYRES_NUM_FIELDS], r13
    imul rdi, r13, MYFLD_SIZE
    call req_calloc
    test rax, rax
    jz .fail
    mov [r14 + MYRES_FIELDS], rax

    xor r15d, r15d
.fl:
    cmp r15, r13
    jae .eof1
    call ._next_pkt
    test r8, r8
    jz .fail
    imul rdx, r15, MYFLD_SIZE
    add rdx, [r14 + MYRES_FIELDS]
    mov rdi, r8
    mov rsi, r9
    call _my_parse_field41
    inc r15
    jmp .fl
.eof1:
    call ._next_pkt
    test r8, r8
    jz .fail

    mov qword [rsp + 24], 64
    mov rdi, 64 * 8
    call req_alloc
    test rax, rax
    jz .fail
    mov [rsp + 32], rax
    xor r15d, r15d
.rl:
    call ._next_pkt
    test r8, r8
    jz .rdone
    test r9, r9
    jz .rdone
    cmp byte [r8], 0xFE
    jne .pr
    cmp r9, 9
    jb .rdone
.pr:
    ; Grow rows array dynamically when r15 >= rows_cap (D-07 fix!)
    cmp r15, [rsp + 24]
    jb .pr_cap_ok
    push r8
    push r9
    mov rcx, [rsp + 16 + 24]
    shl rcx, 1
    jc .pr_grow_fail
    mov [rsp + 16 + 24], rcx
    mov rdi, rcx
    shl rdi, 3
    jc .pr_grow_fail
    call req_alloc
    test rax, rax
    jz .pr_grow_fail
    mov [rsp + 16 + 40], rax
    mov rdi, rax
    mov rsi, [rsp + 16 + 32]
    mov rdx, r15
    shl rdx, 3
    call rt_memcpy
    mov rax, [rsp + 16 + 40]
    mov [rsp + 16 + 32], rax
    pop r9
    pop r8
    jmp .pr_cap_ok
.pr_grow_fail:
    pop r9
    pop r8
    jmp .fail
.pr_cap_ok:
    mov rdi, r8
    mov rsi, r9
    mov rdx, r13
    call _my_parse_row
    test rax, rax
    jz .fail
    mov rcx, [rsp + 32]
    mov [rcx + r15*8], rax
    inc r15
    jmp .rl
.rdone:
    mov [r14 + MYRES_NUM_ROWS], r15
    mov rax, [rsp + 32]
    mov [r14 + MYRES_ROWS], rax
    mov rax, r14
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

._next_pkt:
    ; Reads from [rsp+8] (shifted by ret addr!)
    mov rax, [rsp + 8 + 0]
    lea rcx, [rax + 4]
    cmp rcx, [rsp + 8 + 8]
    ja ._np_eof
    movzx r9d, word [rax]
    movzx edx, byte [rax + 2]
    shl edx, 16
    or r9d, edx
    lea r8, [rax + 4]
    lea rcx, [r8 + r9]
    cmp rcx, [rsp + 8 + 8]
    ja ._np_eof
    mov [rsp + 8 + 0], rcx
    ret
._np_eof:
    xor r8d, r8d
    xor r9d, r9d
    ret

.fail:
    xor eax, eax
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Result Fetching & Metadata Accessors
; ============================================================================
global mysql_fetch_row
; mysql_fetch_row(MysqlResult *res) -> PhpArray* (0-indexed) or NULL
mysql_fetch_row:
    cmp rdi, 2
    jb .null
    mov rax, [rdi + MYRES_CUR_ROW]
    cmp rax, [rdi + MYRES_NUM_ROWS]
    jae .null
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, [rbx + MYRES_ROWS]
    mov r12, [r12 + rax*8]      ; Str** row
    inc qword [rbx + MYRES_CUR_ROW]
    mov r13, [rbx + MYRES_NUM_FIELDS]
    call arr_new
    mov rbx, rax
    xor r14d, r14d
.loop:
    cmp r14, r13
    jae .done
    mov rdi, [r12 + r14*8]
    test rdi, rdi
    jz .is_null
    call zval_str
    jmp .set
.is_null:
    call zval_null
.set:
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    inc r14
    jmp .loop
.done:
    mov rax, rbx
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global mysql_fetch_assoc
; mysql_fetch_assoc(MysqlResult *res) -> PhpArray* (column-name keyed) or NULL
mysql_fetch_assoc:
    cmp rdi, 2
    jb .null
    mov rax, [rdi + MYRES_CUR_ROW]
    cmp rax, [rdi + MYRES_NUM_ROWS]
    jae .null
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; res
    mov r12, [rbx + MYRES_ROWS]
    mov r12, [r12 + rax*8]      ; Str** row
    inc qword [rbx + MYRES_CUR_ROW]
    mov r13, [rbx + MYRES_NUM_FIELDS]
    mov r15, [rbx + MYRES_FIELDS]
    call arr_new
    mov rbx, rax
    xor r14d, r14d
.loop:
    cmp r14, r13
    jae .done
    mov rdi, [r12 + r14*8]
    test rdi, rdi
    jz .is_null
    call zval_str
    jmp .set
.is_null:
    call zval_null
.set:
    imul rcx, r14, MYFLD_SIZE
    mov rsi, [r15 + rcx + MYFLD_NAME]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str
    inc r14
    jmp .loop
.done:
    mov rax, rbx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global mysql_fetch_array
; mysql_fetch_array(MysqlResult *res) -> PhpArray* (both int & assoc keys) or NULL
mysql_fetch_array:
    cmp rdi, 2
    jb .null
    mov rax, [rdi + MYRES_CUR_ROW]
    cmp rax, [rdi + MYRES_NUM_ROWS]
    jae .null
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, [rbx + MYRES_ROWS]
    mov r12, [r12 + rax*8]
    inc qword [rbx + MYRES_CUR_ROW]
    mov r13, [rbx + MYRES_NUM_FIELDS]
    mov r15, [rbx + MYRES_FIELDS]
    call arr_new
    mov rbx, rax
    xor r14d, r14d
.loop:
    cmp r14, r13
    jae .done
    mov rdi, [r12 + r14*8]
    test rdi, rdi
    jz .is_null
    call zval_str
    jmp .set
.is_null:
    call zval_null
.set:
    sub rsp, 8
    push rax
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    pop rdx
    add rsp, 8
    imul rcx, r14, MYFLD_SIZE
    mov rsi, [r15 + rcx + MYFLD_NAME]
    mov rdi, rbx
    call arr_set_str
    inc r14
    jmp .loop
.done:
    mov rax, rbx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.null:
    xor eax, eax
    ret

global mysql_num_rows
mysql_num_rows:
    xor eax, eax
    cmp rdi, 2
    jb .done
    mov rax, [rdi + MYRES_NUM_ROWS]
.done:
    ret

global mysql_num_fields
mysql_num_fields:
    xor eax, eax
    cmp rdi, 2
    jb .done
    mov rax, [rdi + MYRES_NUM_FIELDS]
.done:
    ret

global mysql_fetch_field
; mysql_fetch_field(MysqlResult *res, uint64_t idx) -> MysqlField* or NULL
mysql_fetch_field:
    xor eax, eax
    cmp rdi, 2
    jb .done
    cmp rsi, [rdi + MYRES_NUM_FIELDS]
    jae .done
    imul rax, rsi, MYFLD_SIZE
    add rax, [rdi + MYRES_FIELDS]
.done:
    ret

global mysql_data_seek
mysql_data_seek:
    cmp rdi, 2
    jb .done
    mov [rdi + MYRES_CUR_ROW], rsi
.done:
    ret

global mysql_affected_rows
mysql_affected_rows:
    mov rax, -1
    test rdi, rdi
    jz .done
    mov rax, [rdi + MYCONN_AFFECTED]
.done:
    ret

global mysql_insert_id
mysql_insert_id:
    xor eax, eax
    test rdi, rdi
    jz .done
    mov rax, [rdi + MYCONN_INSERT_ID]
.done:
    ret

global mysql_errno
mysql_errno:
    xor eax, eax
    test rdi, rdi
    jz .done
    mov rax, [rdi + MYCONN_ERRNO]
.done:
    ret

global mysql_error
mysql_error:
    test rdi, rdi
    jz str_empty
    mov rax, [rdi + MYCONN_ERROR]
    test rax, rax
    jz str_empty
    ret

; ============================================================================
; mysql_escape_string(const Str *s) -> Str*
; Byte-identical to PHP 4.4 / MySQL 4.1 mysql_escape_string:
;   \x00 -> \0, \n -> \n, \r -> \r, \ -> \\, ' -> \', " -> \", \x1a -> \Z
; ============================================================================
global mysql_escape_string
mysql_escape_string:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; 3 pushes + 48 = 72 (+8=80, 16-aligned!)
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rdi, rsp
    lea rsi, [r13 + 32]
    call buf_init
    test rax, rax
    js .oom

    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    inc rbx
    cmp al, 0
    je .e_0
    cmp al, 10
    je .e_n
    cmp al, 13
    je .e_r
    cmp al, '\'
    je .e_bs
    cmp al, "'"
    je .e_sq
    cmp al, '"'
    je .e_dq
    cmp al, 0x1A
    je .e_Z
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop
.e_0:  mov r8d, '0'
    jmp .emit_esc
.e_n:  mov r8d, 'n'
    jmp .emit_esc
.e_r:  mov r8d, 'r'
    jmp .emit_esc
.e_bs: mov r8d, '\'
    jmp .emit_esc
.e_sq: mov r8d, "'"
    jmp .emit_esc
.e_dq: mov r8d, '"'
    jmp .emit_esc
.e_Z:  mov r8d, 'Z'
.emit_esc:
    push r8
    sub rsp, 8
    lea rdi, [rsp + 16]
    mov esi, '\'
    call buf_append_byte
    add rsp, 8
    pop rsi
    mov rdi, rsp
    call buf_append_byte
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
