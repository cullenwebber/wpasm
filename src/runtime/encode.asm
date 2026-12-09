; ============================================================================
; encode.asm — Base64, URL Encode/Decode, HTML Entities, parse_url, uniqid,
;              version_compare, unpack, and RFC 1951 gzinflate
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern req_alloc
extern rt_memcpy, rt_memset, rt_strlen
extern buf_init, buf_append, buf_append_byte, buf_append_str, buf_append_cstr
extern buf_append_hex_u64, buf_to_str
extern str_new, str_from_cstr, str_empty, str_intval
extern arr_new, arr_set_cstr, arr_set_str, zval_str, zval_int
extern sys_gettimeofday

section .rodata
b64_enc_tbl: db "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
hex_up:      db "0123456789ABCDEF"

ent_amp:     db "&amp;", 0
ent_lt:      db "&lt;", 0
ent_gt:      db "&gt;", 0
ent_quot:    db "&quot;", 0
ent_apos:    db "&#039;", 0

; PHP 4.4 ISO-8859-1 HTML entity table for bytes 0xA0..0xFF (96 entries, NUL-terminated)
iso_entities:
    db "&nbsp;",0,   "&iexcl;",0,  "&cent;",0,   "&pound;",0
    db "&curren;",0, "&yen;",0,    "&brvbar;",0, "&sect;",0
    db "&uml;",0,    "&copy;",0,   "&ordf;",0,   "&laquo;",0
    db "&not;",0,    "&shy;",0,    "&reg;",0,    "&macr;",0
    db "&deg;",0,    "&plusmn;",0, "&sup2;",0,   "&sup3;",0
    db "&acute;",0,  "&micro;",0,  "&para;",0,   "&middot;",0
    db "&cedil;",0,  "&sup1;",0,   "&ordm;",0,   "&raquo;",0
    db "&frac14;",0, "&frac12;",0, "&frac34;",0, "&iquest;",0
    db "&Agrave;",0, "&Aacute;",0, "&Acirc;",0,  "&Atilde;",0
    db "&Auml;",0,   "&Aring;",0,  "&AElig;",0,  "&Ccedil;",0
    db "&Egrave;",0, "&Eacute;",0, "&Ecirc;",0,  "&Euml;",0
    db "&Igrave;",0, "&Iacute;",0, "&Icirc;",0,  "&Iuml;",0
    db "&ETH;",0,    "&Ntilde;",0, "&Ograve;",0, "&Oacute;",0
    db "&Ocirc;",0,  "&Otilde;",0, "&Ouml;",0,   "&times;",0
    db "&Oslash;",0, "&Ugrave;",0, "&Uacute;",0, "&Ucirc;",0
    db "&Uuml;",0,   "&Yacute;",0, "&THORN;",0,  "&szlig;",0
    db "&agrave;",0, "&aacute;",0, "&acirc;",0,  "&atilde;",0
    db "&auml;",0,   "&aring;",0,  "&aelig;",0,  "&ccedil;",0
    db "&egrave;",0, "&eacute;",0, "&ecirc;",0,  "&euml;",0
    db "&igrave;",0, "&iacute;",0, "&icirc;",0,  "&iuml;",0
    db "&eth;",0,    "&ntilde;",0, "&ograve;",0, "&oacute;",0
    db "&ocirc;",0,  "&otilde;",0, "&ouml;",0,   "&divide;",0
    db "&oslash;",0, "&ugrave;",0, "&uacute;",0, "&ucirc;",0
    db "&uuml;",0,   "&yacute;",0, "&thorn;",0,  "&yuml;",0

k_scheme:    db "scheme", 0
k_host:      db "host", 0
k_port:      db "port", 0
k_user:      db "user", 0
k_pass:      db "pass", 0
k_path:      db "path", 0
k_query:     db "query", 0
k_fragment:  db "fragment", 0

; RFC 1951 DEFLATE tables
align 2
defl_len_base:
    dw 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31
    dw 35,43,51,59,67,83,99,115,131,163,195,227,258
defl_len_extra:
    db 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2
    db 3,3,3,3,4,4,4,4,5,5,5,5,0
align 2
defl_dist_base:
    dw 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193
    dw 257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577
defl_dist_extra:
    db 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6
    db 7,7,8,8,9,9,10,10,11,11,12,12,13,13
defl_cl_order:
    db 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15

section .text

; ============================================================================
; Base64 Encode / Decode
; ============================================================================
global base64_encode
; base64_encode(const Str *s) -> Str*
base64_encode:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 24      ; 4 pushes + 56 + ret = 96 (16-aligned); [rsp+BUF_SIZE]=saved r8
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rdi, rsp
    lea rsi, [r13 + r13]
    add rsi, 16
    call buf_init
    test rax, rax
    js .oom

    lea r14, [b64_enc_tbl]
    xor ebx, ebx
.loop:
    mov rax, r13
    sub rax, rbx
    jz .done
    cmp rax, 3
    jb .tail
    movzx r8d, byte [r12 + rbx]
    movzx r9d, byte [r12 + rbx + 1]
    movzx r10d, byte [r12 + rbx + 2]
    shl r8d, 16
    shl r9d, 8
    or r8d, r9d
    or r8d, r10d
    mov [rsp + BUF_SIZE], r8

    mov eax, r8d
    shr eax, 18
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte

    mov r8, [rsp + BUF_SIZE]
    mov eax, r8d
    shr eax, 12
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte

    mov r8, [rsp + BUF_SIZE]
    mov eax, r8d
    shr eax, 6
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte

    mov r8, [rsp + BUF_SIZE]
    mov eax, r8d
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte

    add rbx, 3
    jmp .loop

.tail:
    cmp rax, 1
    jne .tail2
    movzx r8d, byte [r12 + rbx]
    shl r8d, 16
    mov [rsp + BUF_SIZE], r8
    mov eax, r8d
    shr eax, 18
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte
    mov r8, [rsp + BUF_SIZE]
    mov eax, r8d
    shr eax, 12
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte
    mov rdi, rsp
    mov esi, '='
    call buf_append_byte
    mov rdi, rsp
    mov esi, '='
    call buf_append_byte
    jmp .done

.tail2:
    movzx r8d, byte [r12 + rbx]
    movzx r9d, byte [r12 + rbx + 1]
    shl r8d, 16
    shl r9d, 8
    or r8d, r9d
    mov [rsp + BUF_SIZE], r8
    mov eax, r8d
    shr eax, 18
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte
    mov r8, [rsp + BUF_SIZE]
    mov eax, r8d
    shr eax, 12
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte
    mov r8, [rsp + BUF_SIZE]
    mov eax, r8d
    shr eax, 6
    and eax, 63
    movzx esi, byte [r14 + rax]
    mov rdi, rsp
    call buf_append_byte
    mov rdi, rsp
    mov esi, '='
    call buf_append_byte

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _b64_val(al) -> 0..63, or -1 if skip/invalid, -2 if '='
_b64_val:
    cmp al, '='
    je .pad
    cmp al, 'A'
    jb .chk_d
    cmp al, 'Z'
    jbe .up
    cmp al, 'a'
    jb .inv
    cmp al, 'z'
    jbe .lo
    jmp .inv
.up:
    movzx eax, al
    sub eax, 'A'
    ret
.lo:
    movzx eax, al
    sub eax, 'a' - 26
    ret
.chk_d:
    cmp al, '0'
    jb .chk_sym
    cmp al, '9'
    ja .inv
    movzx eax, al
    sub eax, '0' - 52
    ret
.chk_sym:
    cmp al, '+'
    je .p
    cmp al, '/'
    je .s
.inv:
    mov eax, -1
    ret
.p: mov eax, 62
    ret
.s: mov eax, 63
    ret
.pad:
    mov eax, -2
    ret

global base64_decode
; base64_decode(const Str *s) -> Str*
base64_decode:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rdi, rsp
    mov rsi, r13
    add rsi, 16
    call buf_init
    test rax, rax
    js .oom

    xor ebx, ebx                ; idx
    xor r14d, r14d              ; bit_acc
    xor r15d, r15d              ; bit_cnt
.loop:
    cmp rbx, r13
    jae .done
    mov al, [r12 + rbx]
    inc rbx
    test al, al
    jz .done                    ; PHP 4.4 base64_decode stops at NUL byte
    call _b64_val
    cmp eax, -2
    je .got_pad                 ; '=' ends stream (invalid if 1 dangling char)
    test eax, eax
    js .loop                    ; ignore whitespace/invalid
    shl r14d, 6
    or r14d, eax
    add r15d, 6
    cmp r15d, 8
    jb .loop
    sub r15d, 8
    mov eax, r14d
    mov ecx, r15d
    shr eax, cl
    and eax, 0xFF
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop
.got_pad:
    cmp r15d, 6                 ; 1 dangling base64 char before '=' -> FALSE (NULL)
    je .oom
.done:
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

; ============================================================================
; URL Encode / Decode (exact PHP 4.4 semantics)
; ============================================================================
; Internal: _urlencode_impl(Str *s, int space_as_plus) -> Str*
_urlencode_impl:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov r14d, esi               ; space_as_plus
    lea r15, [hex_up]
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
    cmp al, ' '
    jne .chk_safe
    test r14d, r14d
    jz .pct
    mov rdi, rsp
    mov esi, '+'
    call buf_append_byte
    jmp .loop
.chk_safe:
    cmp al, '-'
    je .raw
    cmp al, '_'
    je .raw
    cmp al, '.'
    je .raw
    cmp al, '0'
    jb .pct
    cmp al, '9'
    jbe .raw
    cmp al, 'A'
    jb .pct
    cmp al, 'Z'
    jbe .raw
    cmp al, 'a'
    jb .pct
    cmp al, 'z'
    jbe .raw
.pct:
    mov [rsp + BUF_SIZE], rax
    mov rdi, rsp
    mov esi, '%'
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    shr eax, 4
    and eax, 15
    movzx esi, byte [r15 + rax]
    mov rdi, rsp
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    and eax, 15
    movzx esi, byte [r15 + rax]
    mov rdi, rsp
    call buf_append_byte
    jmp .loop
.raw:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global urlencode
urlencode:
    mov esi, 1
    jmp _urlencode_impl

global rawurlencode
rawurlencode:
    xor esi, esi
    jmp _urlencode_impl

; Helper: _hex_nibble(al) -> 0..15 or -1
_hex_nibble:
    cmp al, '0'
    jb .inv
    cmp al, '9'
    jbe .n
    cmp al, 'A'
    jb .inv
    cmp al, 'F'
    jbe .u
    cmp al, 'a'
    jb .inv
    cmp al, 'f'
    ja .inv
    movzx eax, al
    sub eax, 'a' - 10
    ret
.u: movzx eax, al
    sub eax, 'A' - 10
    ret
.n: movzx eax, al
    sub eax, '0'
    ret
.inv:
    mov eax, -1
    ret

_urldecode_impl:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov r14d, esi               ; plus_as_space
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
    cmp al, '+'
    jne .chk_pct
    test r14d, r14d
    jz .put
    mov eax, ' '
    jmp .put
.chk_pct:
    cmp al, '%'
    jne .put
    lea rcx, [rbx + 2]
    cmp rcx, r13
    jae .put
    mov al, [r12 + rbx + 1]
    call _hex_nibble
    test eax, eax
    js .put_pct
    mov r8d, eax
    mov al, [r12 + rbx + 2]
    call _hex_nibble
    test eax, eax
    js .put_pct
    shl r8d, 4
    or eax, r8d
    add rbx, 2
    jmp .put
.put_pct:
    mov eax, '%'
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

global urldecode
urldecode:
    mov esi, 1
    jmp _urldecode_impl

global rawurldecode
rawurldecode:
    xor esi, esi
    jmp _urldecode_impl

; ============================================================================
; htmlspecialchars, htmlentities, get_html_translation_table
; ============================================================================
; Internal: _find_iso_entity(idx 0..95 in rdi) -> const char* in rax
_find_iso_entity:
    lea rax, [iso_entities]
    test rdi, rdi
    jz .done
.skip:
    cmp byte [rax], 0
    je .next
    inc rax
    jmp .skip
.next:
    inc rax
    dec rdi
    jnz .skip
.done:
    ret

_html_encode_impl:
    ; rdi = Str*, rsi = quote_style, rdx = do_iso_entities (0 or 1)
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov r14, rsi                ; quote_style
    mov r15, rdx                ; do_iso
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
    cmp al, '&'
    je .e_amp
    cmp al, '<'
    je .e_lt
    cmp al, '>'
    je .e_gt
    cmp al, '"'
    je .e_quot
    cmp al, "'"
    je .e_apos
    test r15, r15
    jz .e_raw
    cmp al, 0xA0
    jb .e_raw
    sub eax, 0xA0
    mov rdi, rax
    call _find_iso_entity
    mov rdi, rsp
    mov rsi, rax
    call buf_append_cstr
    jmp .loop
.e_amp:
    mov rdi, rsp
    lea rsi, [ent_amp]
    call buf_append_cstr
    jmp .loop
.e_lt:
    mov rdi, rsp
    lea rsi, [ent_lt]
    call buf_append_cstr
    jmp .loop
.e_gt:
    mov rdi, rsp
    lea rsi, [ent_gt]
    call buf_append_cstr
    jmp .loop
.e_quot:
    cmp r14, ENT_NOQUOTES
    je .e_raw
    mov rdi, rsp
    lea rsi, [ent_quot]
    call buf_append_cstr
    jmp .loop
.e_apos:
    cmp r14, ENT_QUOTES
    jne .e_raw
    mov rdi, rsp
    lea rsi, [ent_apos]
    call buf_append_cstr
    jmp .loop
.e_raw:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop
.done:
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

global htmlspecialchars
; htmlspecialchars(const Str *s, int64_t quote_style) -> Str*
htmlspecialchars:
    xor edx, edx
    jmp _html_encode_impl

global htmlentities
; htmlentities(const Str *s, int64_t quote_style) -> Str*
htmlentities:
    mov edx, 1
    jmp _html_encode_impl

global get_html_translation_table
; get_html_translation_table(int64_t table, int64_t quote_style) -> PhpArray*
get_html_translation_table:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24                 ; [rsp]=1-byte key temp (4 pushes + 24 = 56, +8=64, 16-aligned!)
    mov r12, rdi                ; table
    mov r13, rsi                ; quote_style
    call arr_new
    test rax, rax
    jz .done_null
    mov rbx, rax

    ; Always add &, <, >
    mov byte [rsp], '&'
    mov rdi, rsp
    mov rsi, 1
    call str_new
    mov [rsp + 8], rax
    lea rdi, [ent_amp]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str

    mov byte [rsp], '<'
    mov rdi, rsp
    mov rsi, 1
    call str_new
    mov [rsp + 8], rax
    lea rdi, [ent_lt]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str

    mov byte [rsp], '>'
    mov rdi, rsp
    mov rsi, 1
    call str_new
    mov [rsp + 8], rax
    lea rdi, [ent_gt]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str

    cmp r13, ENT_NOQUOTES
    je .chk_apos
    mov byte [rsp], '"'
    mov rdi, rsp
    mov rsi, 1
    call str_new
    mov [rsp + 8], rax
    lea rdi, [ent_quot]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str
.chk_apos:
    cmp r13, ENT_QUOTES
    jne .chk_iso
    mov byte [rsp], "'"
    mov rdi, rsp
    mov rsi, 1
    call str_new
    mov [rsp + 8], rax
    lea rdi, [ent_apos]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str

.chk_iso:
    cmp r12, HTML_ENTITIES
    jne .done
    xor r14d, r14d              ; i = 0..95
.iloop:
    cmp r14, 96
    jae .done
    lea eax, [r14d + 0xA0]
    mov [rsp], al
    mov rdi, rsp
    mov rsi, 1
    call str_new
    mov [rsp + 8], rax
    mov rdi, r14
    call _find_iso_entity
    mov rdi, rax
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rsi, [rsp + 8]
    mov rdi, rbx
    mov rdx, rax
    call arr_set_str
    inc r14
    jmp .iloop
.done:
    mov rax, rbx
.done_null:
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _pu_add_str(PhpArray *arr=rdi, const char *key=rsi, const char *ptr=rdx, int64_t len=rcx)
; Copies [ptr..ptr+len) via str_new, replaces control chars (< 0x20 || == 0x7F) with '_', inserts into arr
_pu_add_str:
    push rbx
    push r12
    push r13
    sub rsp, 16                 ; 3 pushes (24) + 16 + 8 = 48 (16-aligned!)
    mov rbx, rdi                ; arr
    mov r12, rsi                ; key cstr
    mov r13, rcx                ; len
    mov rdi, rdx
    mov rsi, rcx
    call str_new
    test rax, rax
    jz .done
    ; Sanitize control chars (< 0x20 || == 0x7F) -> '_' in newly allocated Str buffer
    mov r8, [rax + STR_PTR]
    xor ecx, ecx
.san:
    cmp rcx, r13
    jae .san_done
    movzx edx, byte [r8 + rcx]
    cmp dl, 0x20
    jb .rep
    cmp dl, 0x7F
    jne .san_next
.rep:
    mov byte [r8 + rcx], '_'
.san_next:
    inc rcx
    jmp .san
.san_done:
    mov rdi, rax
    call zval_str
    test rax, rax
    jz .done
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call arr_set_cstr
.done:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; parse_url(const Str *url) -> PhpArray* (exact PHP 4.4 component extraction)
; Keys in exact PHP 4.4 order: scheme, host, port (Z_INT), user, pass, path, query, fragment
; Returns NULL on malformed URL (e.g. missing host after scheme://)
; ============================================================================
global parse_url
parse_url:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (160B): 5 pushes (40) + 160 + 8 = 208 (16-aligned!)
    ;   [rsp + 0]   = scheme_ptr, [rsp + 8]   = scheme_len
    ;   [rsp + 16]  = host_ptr,   [rsp + 24]  = host_len
    ;   [rsp + 32]  = port_val (0 = none)
    ;   [rsp + 40]  = user_ptr,   [rsp + 48]  = user_len
    ;   [rsp + 56]  = pass_ptr,   [rsp + 64]  = pass_len
    ;   [rsp + 72]  = path_ptr,   [rsp + 80]  = path_len
    ;   [rsp + 88]  = query_ptr,  [rsp + 96]  = query_len
    ;   [rsp + 104] = frag_ptr,   [rsp + 112] = frag_len
    ;   [rsp + 120] = path_start / tmp
    ;   [rsp + 128] = orig_len
    sub rsp, 160
    ; Zero all component slots [rsp+0..128)
    xor eax, eax
    mov rcx, 16
    mov r8, rsp
.z_loop:
    mov [r8], rax
    add r8, 8
    dec rcx
    jnz .z_loop

    test rdi, rdi
    jz .emit_empty
    mov r12, [rdi + STR_PTR]
    mov rax, [rdi + STR_LEN]
    mov [rsp + 128], rax
    mov r13, r12
    add r13, rax                ; end_ptr

    ; 1. Fragment: find first '#'
    mov r14, r12
.f_hash:
    cmp r14, r13
    jae .no_frag
    cmp byte [r14], '#'
    je .got_frag
    inc r14
    jmp .f_hash
.got_frag:
    lea rax, [r14 + 1]
    mov rcx, r13
    sub rcx, rax
    jz .trim_frag
    mov [rsp + 104], rax
    mov [rsp + 112], rcx
.trim_frag:
    mov r13, r14
.no_frag:

    ; 2. Query: find first '?'
    mov r14, r12
.f_q:
    cmp r14, r13
    jae .no_query
    cmp byte [r14], '?'
    je .got_query
    inc r14
    jmp .f_q
.got_query:
    lea rax, [r14 + 1]
    mov rcx, r13
    sub rcx, rax
    jz .trim_q
    mov [rsp + 88], rax
    mov [rsp + 96], rcx
.trim_q:
    mov r13, r14
.no_query:

    ; 3. Find first ':' before '/'
    mov r14, r12
.f_col:
    cmp r14, r13
    jae .just_path
    mov al, [r14]
    cmp al, ':'
    je .chk_colon
    cmp al, '/'
    je .just_path
    inc r14
    jmp .f_col

.chk_colon:
    ; Check if followed by "//"
    lea r15, [r14 + 2]
    cmp r15, r13
    jae .chk_host_port
    cmp byte [r14 + 1], '/'
    jne .chk_host_port
    cmp byte [r14 + 2], '/'
    je .got_scheme_slashes

.chk_host_port:
    ; Colon not followed by "//": check if followed by digits up to '/' or r13 -> host:port[/path]!
    lea r15, [r14 + 1]
    cmp r15, r13
    jae .just_path
    ; Scan digits from r15 up to '/' or r13
    mov r8, r15
    xor r9d, r9d                ; port accumulator
.hp_dig:
    cmp r8, r13
    jae .hp_end_dig
    movzx eax, byte [r8]
    cmp al, '/'
    je .hp_end_dig
    cmp al, '0'
    jb .chk_scheme_noslash
    cmp al, '9'
    ja .chk_scheme_noslash
    imul r9, 10
    sub eax, '0'
    add r9, rax
    inc r8
    jmp .hp_dig
.hp_end_dig:
    cmp r8, r15
    je .chk_scheme_noslash      ; 0 digits after ':' -> not host:port
    ; It IS host:port[/path]!
    ; Must have non-empty host before ':' (e.g. ":80" -> invalid -> FALSE/NULL!)
    mov rcx, r14
    sub rcx, r12
    jle .done_null
    mov [rsp + 16], r12         ; host_ptr
    mov [rsp + 24], rcx         ; host_len
    and r9, 0xFFFF              ; PHP 4.4 unsigned short port (0 -> omitted)
    mov [rsp + 32], r9
    mov r12, r8                 ; path starts at '/' or r13
    jmp .just_path

.chk_scheme_noslash:
    ; e.g. mailto:foo@bar -> scheme=mailto, path=foo@bar (must have scheme_len > 0)
    mov rcx, r14
    sub rcx, r12
    jle .just_path
    mov [rsp + 0], r12
    mov [rsp + 8], rcx
    lea r12, [r14 + 1]
    jmp .just_path

.got_scheme_slashes:
    mov rcx, r14
    sub rcx, r12
    jle .done_null              ; "://..." with empty scheme -> invalid
    mov [rsp + 0], r12          ; scheme_ptr
    mov [rsp + 8], rcx          ; scheme_len
    lea r12, [r14 + 3]          ; past "://"

    ; Special case: file:///path -> scheme="file", path="/path" (no host!)
    cmp rcx, 4
    jne .parse_authority
    cmp r12, r13
    jae .parse_authority
    cmp byte [r12], '/'
    jne .parse_authority
    mov al, [r12 - 7]
    or al, 32
    cmp al, 'f'
    jne .parse_authority
    mov al, [r12 - 6]
    or al, 32
    cmp al, 'i'
    jne .parse_authority
    mov al, [r12 - 5]
    or al, 32
    cmp al, 'l'
    jne .parse_authority
    mov al, [r12 - 4]
    or al, 32
    cmp al, 'e'
    jne .parse_authority
    jmp .just_path              ; file:///... -> path starts at 3rd '/'

.parse_authority:
    ; Authority is [r12 .. r14) up to first '/' or r13
    mov r14, r12
.f_slash:
    cmp r14, r13
    jae .auth_end
    cmp byte [r14], '/'
    je .auth_end
    inc r14
    jmp .f_slash
.auth_end:
    mov [rsp + 120], r14        ; path_start = r14

    ; Check for user[:pass]@ inside [r12 .. r14) (use last '@' if any? PHP 4.4 uses first or last: strrchr)
    mov r15, r14
.f_at:
    cmp r15, r12
    jbe .no_user
    dec r15
    cmp byte [r15], '@'
    jne .f_at
    ; Userinfo is [r12 .. r15)
    mov r8, r12
.f_upcol:
    cmp r8, r15
    jae .user_only
    cmp byte [r8], ':'
    je .user_pass
    inc r8
    jmp .f_upcol
.user_only:
    mov rcx, r15
    sub rcx, r12
    jle .after_user
    mov [rsp + 40], r12
    mov [rsp + 48], rcx
    jmp .after_user
.user_pass:
    mov rcx, r8
    sub rcx, r12
    jle .up_pass
    mov [rsp + 40], r12
    mov [rsp + 48], rcx
.up_pass:
    lea rax, [r8 + 1]
    mov rcx, r15
    sub rcx, rax
    jle .after_user
    mov [rsp + 56], rax
    mov [rsp + 64], rcx
.after_user:
    lea r12, [r15 + 1]          ; host starts past '@'

.no_user:
    ; Split host[:port] in [r12 .. r14); handle IPv6 literal [...]
    cmp r12, r14
    jae .done_null              ; empty host after scheme:// -> FALSE (NULL)!
    cmp byte [r12], '['
    jne .scan_port_norm
    ; IPv6 literal: find matching ']'
    mov r15, r12
.f_rbr:
    cmp r15, r14
    jae .no_port                ; no ']' -> whole thing is host
    cmp byte [r15], ']'
    je .got_rbr
    inc r15
    jmp .f_rbr
.got_rbr:
    inc r15                     ; past ']'
    cmp r15, r14
    jae .no_port
    cmp byte [r15], ':'
    je .got_port_col
    jmp .no_port

.scan_port_norm:
    mov r15, r14
.f_pcol:
    cmp r15, r12
    jbe .no_port
    dec r15
    cmp byte [r15], ':'
    jne .f_pcol

.got_port_col:
    ; Parse port digits in [r15+1 .. r14)
    lea r8, [r15 + 1]
    cmp r8, r14
    jae .set_host_r15
    xor r9d, r9d
.p_dig:
    cmp r8, r14
    jae .p_ok
    movzx eax, byte [r8]
    cmp al, '0'
    jb .done_null               ; non-digit in port -> invalid URL
    cmp al, '9'
    ja .done_null
    imul r9, 10
    sub eax, '0'
    add r9, rax
    inc r8
    jmp .p_dig
.p_ok:
    and r9, 0xFFFF              ; PHP 4.4 unsigned short port (0 -> omitted)
    mov [rsp + 32], r9
.set_host_r15:
    mov r14, r15

.no_port:
    mov rcx, r14
    sub rcx, r12
    jle .done_null              ; empty host (e.g. http://:80/a) -> FALSE (NULL)!
    mov [rsp + 16], r12         ; host_ptr
    mov [rsp + 24], rcx         ; host_len
    mov r12, [rsp + 120]        ; path_start

.just_path:
    mov rcx, r13
    sub rcx, r12
    jle .build_arr
    mov [rsp + 72], r12
    mov [rsp + 80], rcx

.build_arr:
    call arr_new
    test rax, rax
    jz .done_null
    mov rbx, rax

    ; Insert components in EXACT PHP 4.4 order:
    ; 1. scheme
    mov rcx, [rsp + 8]
    test rcx, rcx
    jz .i_host
    mov rdi, rbx
    lea rsi, [k_scheme]
    mov rdx, [rsp + 0]
    call _pu_add_str
.i_host:
    ; 2. host
    mov rcx, [rsp + 24]
    test rcx, rcx
    jz .i_port
    mov rdi, rbx
    lea rsi, [k_host]
    mov rdx, [rsp + 16]
    call _pu_add_str
.i_port:
    ; 3. port (Z_INT, omitted if 0)
    mov rdi, [rsp + 32]
    test rdi, rdi
    jz .i_user
    call zval_int
    test rax, rax
    jz .i_user
    mov rdi, rbx
    lea rsi, [k_port]
    mov rdx, rax
    call arr_set_cstr
.i_user:
    ; 4. user
    mov rcx, [rsp + 48]
    test rcx, rcx
    jz .i_pass
    mov rdi, rbx
    lea rsi, [k_user]
    mov rdx, [rsp + 40]
    call _pu_add_str
.i_pass:
    ; 5. pass
    mov rcx, [rsp + 64]
    test rcx, rcx
    jz .i_path
    mov rdi, rbx
    lea rsi, [k_pass]
    mov rdx, [rsp + 56]
    call _pu_add_str
.i_path:
    ; 6. path (also emit empty path "" if URL was empty and no other component)
    mov rcx, [rsp + 80]
    test rcx, rcx
    jnz .do_i_path
    cmp qword [rsp + 128], 0
    jne .i_query
    ; Empty URL "" -> array('path' => '')
    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_path]
    mov rdx, rax
    call arr_set_cstr
    jmp .done
.do_i_path:
    mov rdi, rbx
    lea rsi, [k_path]
    mov rdx, [rsp + 72]
    call _pu_add_str
.i_query:
    ; 7. query
    mov rcx, [rsp + 96]
    test rcx, rcx
    jz .i_frag
    mov rdi, rbx
    lea rsi, [k_query]
    mov rdx, [rsp + 88]
    call _pu_add_str
.i_frag:
    ; 8. fragment
    mov rcx, [rsp + 112]
    test rcx, rcx
    jz .done
    mov rdi, rbx
    lea rsi, [k_fragment]
    mov rdx, [rsp + 104]
    call _pu_add_str
    jmp .done

.emit_empty:
    call arr_new
    mov rbx, rax
.done:
    mov rax, rbx
    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.done_null:
    xor eax, eax
    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Extra Core Built-ins: uniqid, version_compare, unpack u32 LE/BE
; ============================================================================
global rt_uniqid
; rt_uniqid(const Str *prefix) -> Str* (prefix + 8-hex sec + 5-hex usec)
rt_uniqid:
    push rbx
    sub rsp, BUF_SIZE + 32      ; [rsp+0]=buf, [rsp+32]=timeval(16)
    mov rbx, rdi
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    test rax, rax
    js .oom
    test rbx, rbx
    jz .time
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
.time:
    lea rdi, [rsp + 32]
    xor esi, esi
    call sys_gettimeofday
    ; Emit 8 hex digits of tv_sec, 5 hex digits of tv_usec
    mov rdi, rsp
    mov rsi, [rsp + 32]
    xor edx, edx
    call buf_append_hex_u64
    mov rdi, rsp
    mov rsi, [rsp + 40]
    xor edx, edx
    call buf_append_hex_u64
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 32
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, BUF_SIZE + 32
    pop rbx
    ret

global rt_version_compare
; rt_version_compare(const Str *v1, const Str *v2) -> -1, 0, or 1
rt_version_compare:
    push rbx
    push r12
    push r13
    push r14
    push r15
    xor r8d, r8d
    xor r9d, r9d
    test rdi, rdi
    jz .v1_ok
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
.v1_ok:
    xor r10d, r10d
    xor r11d, r11d
    test rsi, rsi
    jz .v2_ok
    mov r10, [rsi + STR_PTR]
    mov r11, [rsi + STR_LEN]
.v2_ok:
    xor r12d, r12d              ; i1
    xor r13d, r13d              ; i2
.loop:
    cmp r12, r9
    jb .parse1
    cmp r13, r11
    jae .eq
.parse1:
    xor r14d, r14d              ; num1
.p1:
    cmp r12, r9
    jae .parse2
    movzx eax, byte [r8 + r12]
    cmp al, '.'
    je .p1_dot
    cmp al, '-'
    je .p1_dot
    cmp al, '0'
    jb .p1_skip
    cmp al, '9'
    ja .p1_skip
    sub eax, '0'
    imul r14, 10
    add r14, rax
.p1_skip:
    inc r12
    jmp .p1
.p1_dot:
    inc r12
.parse2:
    xor r15d, r15d              ; num2
.p2:
    cmp r13, r11
    jae .cmp
    movzx eax, byte [r10 + r13]
    cmp al, '.'
    je .p2_dot
    cmp al, '-'
    je .p2_dot
    cmp al, '0'
    jb .p2_skip
    cmp al, '9'
    ja .p2_skip
    sub eax, '0'
    imul r15, 10
    add r15, rax
.p2_skip:
    inc r13
    jmp .p2
.p2_dot:
    inc r13
.cmp:
    cmp r14, r15
    jb .lt
    ja .gt
    jmp .loop
.lt:
    mov rax, -1
    jmp .done
.gt:
    mov eax, 1
    jmp .done
.eq:
    xor eax, eax
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global rt_unpack_u32_le
rt_unpack_u32_le:
    mov eax, [rdi]
    ret

global rt_unpack_u32_be
rt_unpack_u32_be:
    mov eax, [rdi]
    bswap eax
    ret

; ============================================================================
; RFC 1951 Raw DEFLATE Inflate (rt_gzinflate) — handles stored, fixed, dynamic
; ============================================================================
; Huffman table struct (in stack/arena, 640 bytes):
;   +0:   uint16_t count[16]  (32 bytes)
;   +32:  uint16_t sym[288]   (576 bytes)
%define HUF_CNT     0
%define HUF_SYM     32
%define HUF_SIZE    640

; Bitstream struct (48 bytes):
;   +0:  src ptr
;   +8:  src_len
;   +16: byte_pos
;   +24: bit_buf (uint64)
;   +32: bit_cnt (uint64)
;   +40: eof_flag (uint64)
%define BS_SRC      0
%define BS_LEN      8
%define BS_POS      16
%define BS_BUF      24
%define BS_CNT      32
%define BS_EOF      40
%define BS_SIZE     48

; _bs_read(bs in rdi, nbits in esi) -> rax
_bs_read:
    mov r8, [rdi + BS_BUF]
    mov r9, [rdi + BS_CNT]
.fill:
    cmp r9, rsi
    jae .extract
    mov rcx, [rdi + BS_POS]
    cmp rcx, [rdi + BS_LEN]
    jae .eof
    mov r10, [rdi + BS_SRC]
    movzx eax, byte [r10 + rcx]
    inc rcx
    mov [rdi + BS_POS], rcx
    mov rcx, r9
    shl rax, cl
    or r8, rax
    add r9, 8
    jmp .fill
.eof:
    mov qword [rdi + BS_EOF], 1
    xor eax, eax
    ret
.extract:
    mov rcx, rsi
    mov rax, 1
    shl rax, cl
    dec rax
    and rax, r8
    shr r8, cl
    sub r9, rsi
    mov [rdi + BS_BUF], r8
    mov [rdi + BS_CNT], r9
    ret

; _huf_build(huf in rdi, const uint8_t *lens in rsi, int nsyms in edx)
_huf_build:
    push rbx
    push r12
    sub rsp, 40                 ; offs[16] = 32 bytes + 8 align
    mov rbx, rdi
    mov r12d, edx
    ; Zero count[0..15]
    mov qword [rbx + 0], 0
    mov qword [rbx + 8], 0
    mov qword [rbx + 16], 0
    mov qword [rbx + 24], 0

    xor ecx, ecx
.cnt:
    cmp ecx, r12d
    jae .offs
    movzx eax, byte [rsi + rcx]
    cmp eax, 15
    ja .cnt_n
    inc word [rbx + rax*2]
.cnt_n:
    inc ecx
    jmp .cnt
.offs:
    mov word [rsp + 0], 0
    mov word [rsp + 2], 0
    mov ecx, 1
    xor eax, eax
.oloop:
    cmp ecx, 15
    jae .fill_sym
    add ax, word [rbx + rcx*2]
    mov word [rsp + rcx*2 + 2], ax
    inc ecx
    jmp .oloop
.fill_sym:
    xor ecx, ecx
.sloop:
    cmp ecx, r12d
    jae .done
    movzx eax, byte [rsi + rcx]
    test eax, eax
    jz .sn
    cmp eax, 15
    ja .sn
    movzx edx, word [rsp + rax*2]
    inc word [rsp + rax*2]
    mov word [rbx + HUF_SYM + rdx*2], cx
.sn:
    inc ecx
    jmp .sloop
.done:
    add rsp, 40
    pop r12
    pop rbx
    ret

; _huf_decode(bs in rdi, huf in rsi) -> eax = symbol or -1
_huf_decode:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov rbx, rdi                ; bs
    mov r12, rsi                ; huf
    xor r13d, r13d              ; code = 0
    xor r14d, r14d              ; first = 0
    xor r15d, r15d              ; index = 0
    mov ecx, 1                  ; len = 1..15
.loop:
    mov [rsp], rcx
    mov rdi, rbx
    mov esi, 1
    call _bs_read
    mov rcx, [rsp]
    cmp qword [rbx + BS_EOF], 0
    jne .err
    shl r13d, 1
    or r13d, eax
    movzx edx, word [r12 + rcx*2] ; count[len]
    mov eax, r13d
    sub eax, edx
    cmp eax, r14d
    jl .found
    add r15d, edx
    add r14d, edx
    shl r14d, 1
    inc ecx
    cmp ecx, 15
    jbe .loop
.err:
    mov eax, -1
    jmp .done
.found:
    mov eax, r13d
    sub eax, r14d
    add eax, r15d
    cmp eax, 288
    jae .err
    movzx eax, word [r12 + HUF_SYM + rax*2]
.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global rt_gzinflate
; rt_gzinflate(const Str *compressed) -> Str* or NULL on error
rt_gzinflate:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    ; Allocate working state on req arena (bs + out_buf + lit_huf + dist_huf + cl_huf + lens[320])
    mov [rsp], rdi
    mov rdi, 4096
    call req_alloc
    mov rdi, [rsp]
    test rax, rax
    jz .fail
    mov rbx, rax
    ; Layout in rbx:
    ;   +0:    BS (48B)
    ;   +48:   StrBuf out (32B)
    ;   +80:   lit_huf (640B)
    ;   +720:  dist_huf (640B)
    ;   +1360: cl_huf (640B)
    ;   +2000: lens[320] (320B)
    mov rax, [rdi + STR_PTR]
    mov [rbx + BS_SRC], rax
    mov rax, [rdi + STR_LEN]
    mov [rbx + BS_LEN], rax
    mov qword [rbx + BS_POS], 0
    mov qword [rbx + BS_BUF], 0
    mov qword [rbx + BS_CNT], 0
    mov qword [rbx + BS_EOF], 0

    lea rdi, [rbx + 48]
    mov rsi, 256
    call buf_init
    test rax, rax
    js .fail

.blk_loop:
    mov rdi, rbx
    mov esi, 1
    call _bs_read
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    mov r12, rax                ; bfinal

    mov rdi, rbx
    mov esi, 2
    call _bs_read               ; btype
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    cmp eax, 0
    je .blk_stored
    cmp eax, 1
    je .blk_fixed
    cmp eax, 2
    je .blk_dynamic
    jmp .fail

.blk_stored:
    ; Align to byte boundary: return any whole unread bytes to BS_POS and drop partial bits
    mov rax, [rbx + BS_CNT]
    shr rax, 3
    sub [rbx + BS_POS], rax
    mov qword [rbx + BS_BUF], 0
    mov qword [rbx + BS_CNT], 0
    mov rdi, rbx
    mov esi, 16
    call _bs_read
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    mov r13, rax                ; len
    mov rdi, rbx
    mov esi, 16
    call _bs_read               ; nlen
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    ; RFC 1951 §3.2.4: len must equal (~nlen & 0xFFFF)
    mov rdx, rax
    xor rdx, 0xFFFF
    cmp r13, rdx
    jne .fail
    ; Copy r13 bytes directly
    mov rcx, [rbx + BS_POS]
    lea rdx, [rcx + r13]
    cmp rdx, [rbx + BS_LEN]
    ja .fail
    lea rdi, [rbx + 48]
    mov rsi, [rbx + BS_SRC]
    add rsi, rcx
    mov rdx, r13
    call buf_append
    test rax, rax
    js .fail
    add [rbx + BS_POS], r13
    jmp .blk_next

.blk_fixed:
    lea rdi, [rbx + 2000]
    xor ecx, ecx
.fx1: mov byte [rdi + rcx], 8
    inc ecx
    cmp ecx, 144
    jb .fx1
.fx2: mov byte [rdi + rcx], 9
    inc ecx
    cmp ecx, 256
    jb .fx2
.fx3: mov byte [rdi + rcx], 7
    inc ecx
    cmp ecx, 280
    jb .fx3
.fx4: mov byte [rdi + rcx], 8
    inc ecx
    cmp ecx, 288
    jb .fx4
    lea rdi, [rbx + 80]
    lea rsi, [rbx + 2000]
    mov edx, 288
    call _huf_build

    lea rdi, [rbx + 2000]
    mov esi, 5
    mov edx, 30
    call rt_memset
    lea rdi, [rbx + 720]
    lea rsi, [rbx + 2000]
    mov edx, 30
    call _huf_build
    jmp .decode_huf

.blk_dynamic:
    mov rdi, rbx
    mov esi, 5
    call _bs_read
    add eax, 257
    mov r13d, eax               ; hlit
    mov rdi, rbx
    mov esi, 5
    call _bs_read
    inc eax
    mov r14d, eax               ; hdist
    mov rdi, rbx
    mov esi, 4
    call _bs_read
    add eax, 4
    mov r15d, eax               ; hclen
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    cmp r13d, 286
    ja .fail
    cmp r14d, 30
    ja .fail

    ; Read code-length code lengths (19 entries)
    lea rdi, [rbx + 2000]
    xor esi, esi
    mov edx, 32
    call rt_memset
    xor ecx, ecx
.cl_loop:
    cmp ecx, r15d
    jae .cl_build
    mov [rsp], rcx
    mov rdi, rbx
    mov esi, 3
    call _bs_read
    mov rcx, [rsp]
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    lea r8, [defl_cl_order]
    movzx edx, byte [r8 + rcx]
    mov [rbx + 2000 + rdx], al
    inc ecx
    jmp .cl_loop
.cl_build:
    lea rdi, [rbx + 1360]
    lea rsi, [rbx + 2000]
    mov edx, 19
    call _huf_build

    ; Decode hlit + hdist code lengths into rbx+2000
    lea r15d, [r13d + r14d]     ; total
    xor ecx, ecx                ; i = 0
.dl_loop:
    cmp ecx, r15d
    jae .dl_build
    mov [rsp], rcx
    mov rdi, rbx
    lea rsi, [rbx + 1360]
    call _huf_decode
    mov rcx, [rsp]
    test eax, eax
    js .fail
    cmp eax, 16
    jb .dl_lit
    cmp eax, 16
    je .dl_16
    cmp eax, 17
    je .dl_17
    ; 18: repeat 0 for 11..138
    mov [rsp], rcx
    mov rdi, rbx
    mov esi, 7
    call _bs_read
    mov rcx, [rsp]
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    add eax, 11
    xor edx, edx
    jmp .dl_rep
.dl_17:
    mov [rsp], rcx
    mov rdi, rbx
    mov esi, 3
    call _bs_read
    mov rcx, [rsp]
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    add eax, 3
    xor edx, edx
    jmp .dl_rep
.dl_16:
    test ecx, ecx
    jz .fail
    movzx edx, byte [rbx + 2000 + rcx - 1]
    mov [rsp], rcx
    mov [rsp + 8], rdx
    mov rdi, rbx
    mov esi, 2
    call _bs_read
    mov rdx, [rsp + 8]
    mov rcx, [rsp]
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    add eax, 3
.dl_rep:
    test eax, eax
    jz .dl_loop
    cmp ecx, r15d
    jae .dl_loop
    mov [rbx + 2000 + rcx], dl
    inc ecx
    dec eax
    jmp .dl_rep
.dl_lit:
    mov [rbx + 2000 + rcx], al
    inc ecx
    jmp .dl_loop

.dl_build:
    lea rdi, [rbx + 80]
    lea rsi, [rbx + 2000]
    mov edx, r13d
    call _huf_build
    lea rdi, [rbx + 720]
    lea rsi, [rbx + 2000 + r13]
    mov edx, r14d
    call _huf_build

.decode_huf:
.dh_loop:
    mov rdi, rbx
    lea rsi, [rbx + 80]
    call _huf_decode
    test eax, eax
    js .fail
    cmp eax, 256
    jb .dh_lit
    je .blk_next
    ; Length/distance pair (257..285)
    sub eax, 257
    cmp eax, 29
    jae .fail
    lea r8, [defl_len_base]
    movzx r13d, word [r8 + rax*2]
    lea r8, [defl_len_extra]
    movzx esi, byte [r8 + rax]
    test esi, esi
    jz .dh_dist
    mov rdi, rbx
    call _bs_read
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    add r13d, eax               ; match_len
.dh_dist:
    mov rdi, rbx
    lea rsi, [rbx + 720]
    call _huf_decode
    test eax, eax
    js .fail
    cmp eax, 30
    jae .fail
    lea r8, [defl_dist_base]
    movzx r14d, word [r8 + rax*2]
    lea r8, [defl_dist_extra]
    movzx esi, byte [r8 + rax]
    test esi, esi
    jz .dh_copy
    mov rdi, rbx
    call _bs_read
    cmp qword [rbx + BS_EOF], 0
    jne .fail
    add r14d, eax               ; dist
.dh_copy:
    ; Copy r13d bytes from out_len - r14d one byte at a time (handles overlap!)
    test r14, r14
    jz .fail
    cmp r14, [rbx + 48 + BUF_LEN]
    ja .fail
.dh_cp:
    test r13d, r13d
    jz .dh_loop
    mov rax, [rbx + 48 + BUF_LEN]
    sub rax, r14
    mov rcx, [rbx + 48 + BUF_PTR]
    movzx esi, byte [rcx + rax]
    lea rdi, [rbx + 48]
    call buf_append_byte
    test rax, rax
    js .fail
    dec r13d
    jmp .dh_cp

.dh_lit:
    lea rdi, [rbx + 48]
    mov esi, eax
    call buf_append_byte
    test rax, rax
    js .fail
    jmp .dh_loop

.blk_next:
    test r12, r12
    jz .blk_loop

    lea rdi, [rbx + 48]
    call buf_to_str
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
