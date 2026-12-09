; ============================================================================
; xml.asm — Streaming XML Parser (Expat-compatible API for xmlrpc/OPML/RSS)
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern req_calloc
extern buf_init, buf_append, buf_append_byte, buf_to_str
extern str_new, str_empty, str_toupper, str_eq
extern arr_new, arr_set_str, arr_key_exists_str, zval_str

%define MAX_XML_DEPTH   500
%define XML_FRAME_SIZE  (64 + MAX_XML_DEPTH * 8) ; 4064 bytes (16-aligned, < 1 page)

section .text

global xml_parser_create
xml_parser_create:
    sub rsp, 8
    mov rdi, XML_SIZE
    call req_calloc
    add rsp, 8
    test rax, rax
    jz .done
    mov qword [rax + XML_LINE], 1
    mov qword [rax + XML_COL], 1
    mov qword [rax + XML_CASE_FOLD], 1  ; PHP 4.4 default: uppercase names
.done:
    ret

global xml_set_element_handler
; xml_set_element_handler(XmlParser *p, start_cb, end_cb)
xml_set_element_handler:
    mov [rdi + XML_START_CB], rsi
    mov [rdi + XML_END_CB], rdx
    ret

global xml_set_character_data_handler
; xml_set_character_data_handler(XmlParser *p, cdata_cb)
xml_set_character_data_handler:
    mov [rdi + XML_CDATA_CB], rsi
    ret

global xml_set_user_data
xml_set_user_data:
    mov [rdi + XML_USER_DATA], rsi
    ret

global xml_set_case_folding
xml_set_case_folding:
    mov [rdi + XML_CASE_FOLD], rsi
    ret

global xml_get_error_code
xml_get_error_code:
    mov rax, [rdi + XML_ERROR_CODE]
    ret

global xml_get_current_line_number
xml_get_current_line_number:
    mov rax, [rdi + XML_LINE]
    ret

global xml_get_current_column_number
xml_get_current_column_number:
    mov rax, [rdi + XML_COL]
    ret

; Helpers: XML 1.0 NameStartChar / NameChar / Whitespace checks
; Input: byte in al. Output: eax = 1 or 0 (clobbers only eax)
_xml_is_ws:
    cmp al, ' '
    je .y
    cmp al, 9
    je .y
    cmp al, 10
    je .y
    cmp al, 13
    je .y
    xor eax, eax
    ret
.y:
    mov eax, 1
    ret

_xml_is_name_start:
    cmp al, 0x80
    jae .y
    cmp al, 'A'
    jb .chk_u
    cmp al, 'Z'
    jbe .y
    cmp al, 'a'
    jb .chk_u
    cmp al, 'z'
    jbe .y
.chk_u:
    cmp al, '_'
    je .y
    cmp al, ':'
    je .y
    xor eax, eax
    ret
.y:
    mov eax, 1
    ret

_xml_is_name_char:
    cmp al, 0x80
    jae .y
    cmp al, '0'
    jb .chk_sym
    cmp al, '9'
    jbe .y
    cmp al, 'A'
    jb .chk_sym
    cmp al, 'Z'
    jbe .y
    cmp al, 'a'
    jb .chk_sym
    cmp al, 'z'
    jbe .y
.chk_sym:
    cmp al, '_'
    je .y
    cmp al, ':'
    je .y
    cmp al, '-'
    je .y
    cmp al, '.'
    je .y
    xor eax, eax
    ret
.y:
    mov eax, 1
    ret

; Internal: strictly decode XML 1.0 entities (&lt; &gt; &amp; &quot; &apos; &#NNN; &#xHHH;)
; _xml_decode_entities(const uint8_t *ptr, uint64_t len) -> Str* or NULL on well-formedness error
_xml_decode_entities:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16
    mov r12, rdi
    mov r13, rsi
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
    cmp al, '&'
    jne .lit
    ; Scan for ';' within 32 bytes; reject EOF, '&', '<', or whitespace/control before ';'
    lea r8, [rbx + 1]
    mov r9, r8
.fsemi:
    cmp r9, r13
    jae .oom
    mov rcx, r9
    sub rcx, r8
    cmp rcx, 32
    ja .oom
    mov dl, [r12 + r9]
    cmp dl, ';'
    je .got_ent
    cmp dl, '&'
    je .oom
    cmp dl, '<'
    je .oom
    cmp dl, ' '
    jbe .oom
    inc r9
    jmp .fsemi

.got_ent:
    ; Entity body is [r12+r8 .. r12+r9)
    mov rcx, r9
    sub rcx, r8
    test rcx, rcx
    jz .oom
    cmp byte [r12 + r8], '#'
    je .chk_num
    cmp rcx, 2
    je .chk_2
    cmp rcx, 3
    je .chk_3
    cmp rcx, 4
    je .chk_4
    jmp .oom                    ; unknown named entity

.chk_2:
    cmp word [r12 + r8], 0x746C ; "lt"
    je .e_lt
    cmp word [r12 + r8], 0x7467 ; "gt"
    je .e_gt
    jmp .oom
.e_lt: mov eax, '<'
    lea rbx, [r9 + 1]
    jmp .put
.e_gt: mov eax, '>'
    lea rbx, [r9 + 1]
    jmp .put

.chk_3:
    cmp word [r12 + r8], 0x6D61 ; "am"
    jne .oom
    cmp byte [r12 + r8 + 2], 'p'
    jne .oom
    mov eax, '&'
    lea rbx, [r9 + 1]
    jmp .put

.chk_4:
    cmp dword [r12 + r8], 0x746F7571 ; "quot"
    je .e_quot
    cmp dword [r12 + r8], 0x736F7061 ; "apos"
    je .e_apos
    jmp .oom
.e_quot: mov eax, '"'
    lea rbx, [r9 + 1]
    jmp .put
.e_apos: mov eax, "'"
    lea rbx, [r9 + 1]
    jmp .put

.chk_num:
    inc r8
    cmp r8, r9
    jae .oom                    ; empty &#;
    xor eax, eax
    mov dl, [r12 + r8]
    cmp dl, 'x'                 ; XML 1.0 requires lowercase 'x' (Expat rejects 'X')
    je .hex
.dec:
    cmp r8, r9
    jae .chk_cp
    movzx edx, byte [r12 + r8]
    cmp dl, '0'
    jb .oom
    cmp dl, '9'
    ja .oom
    sub edx, '0'
    imul rax, rax, 10
    add rax, rdx
    cmp rax, 0x10FFFF
    ja .oom
    inc r8
    jmp .dec
.hex:
    inc r8
    cmp r8, r9
    jae .oom                    ; empty &#x;
.hloop:
    cmp r8, r9
    jae .chk_cp
    movzx edx, byte [r12 + r8]
    cmp dl, '0'
    jb .oom
    cmp dl, '9'
    jbe .hn
    cmp dl, 'A'
    jb .oom
    cmp dl, 'F'
    jbe .hu
    cmp dl, 'a'
    jb .oom
    cmp dl, 'f'
    ja .oom
    sub edx, 'a' - 10
    jmp .ha
.hu: sub edx, 'A' - 10
    jmp .ha
.hn: sub edx, '0'
.ha:
    shl rax, 4
    or rax, rdx
    cmp rax, 0x10FFFF
    ja .oom
    inc r8
    jmp .hloop

.chk_cp:
    ; Validate XML 1.0 Char: #x9 | #xA | #xD | [#x20-#xD7FF] | [#xE000-#xFFFD] | [#x10000-#x10FFFF]
    cmp rax, 0x09
    je .emit_cp
    cmp rax, 0x0A
    je .emit_cp
    cmp rax, 0x0D
    je .emit_cp
    cmp rax, 0x20
    jb .oom
    cmp rax, 0xD800
    jb .emit_cp
    cmp rax, 0xDFFF
    jbe .oom
    cmp rax, 0xFFFE
    je .oom
    cmp rax, 0xFFFF
    je .oom
    cmp rax, 0x10FFFF
    ja .oom

.emit_cp:
    lea rbx, [r9 + 1]
    ; UTF-8 encode codepoint eax (ASCII fast path < 0x80)
    cmp eax, 0x80
    jb .put
    cmp eax, 0x800
    jb .utf8_2
    cmp eax, 0x10000
    jb .utf8_3
    ; 4-byte UTF-8 (0x10000..0x10FFFF)
    mov [rsp + BUF_SIZE], rax
    shr eax, 18
    or eax, 0xF0
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    shr eax, 12
    and eax, 0x3F
    or eax, 0x80
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    shr eax, 6
    and eax, 0x3F
    or eax, 0x80
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    and eax, 0x3F
    or eax, 0x80
    jmp .put
.utf8_3:
    ; 3-byte UTF-8
    mov [rsp + BUF_SIZE], rax
    shr eax, 12
    or eax, 0xE0
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    shr eax, 6
    and eax, 0x3F
    or eax, 0x80
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    and eax, 0x3F
    or eax, 0x80
    jmp .put
.utf8_2:
    mov [rsp + BUF_SIZE], rax
    shr eax, 6
    or eax, 0xC0
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    mov rax, [rsp + BUF_SIZE]
    and eax, 0x3F
    or eax, 0x80
    jmp .put

.lit:
    movzx eax, byte [r12 + rbx]
    inc rbx
.put:
    mov rdi, rsp
    mov esi, eax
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

; Helper: _xml_adv_pos(parser in rdi, byte in al) — updates line/col
_xml_adv_pos:
    cmp al, 10
    je .nl
    inc qword [rdi + XML_COL]
    ret
.nl:
    inc qword [rdi + XML_LINE]
    mov qword [rdi + XML_COL], 1
    ret

; ============================================================================
; xml_parse(XmlParser *p, const Str *data, int64_t is_final) -> 1 ok, 0 err
; ============================================================================
global xml_parse
xml_parse:
    test rdi, rdi
    jz .err_ret
    test rsi, rsi
    jz .ok_ret
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Frame: [0]=tag_name, [8]=attrs, [16]=self_close, [24]=attr_name,
    ;        [32]=is_final, [40]=depth, [48]=root_closed, [56]=pad,
    ;        [64..64+500*8-1]=tag_stack
    sub rsp, XML_FRAME_SIZE
    mov rbx, rdi                ; parser
    mov r12, [rsi + STR_PTR]    ; base
    mov r13, [rsi + STR_LEN]    ; len
    mov [rsp + 32], rdx         ; is_final
    mov qword [rsp + 40], 0     ; depth = 0
    mov qword [rsp + 48], 0     ; root_closed = 0

    ; XML 1.0 Char pre-scan: reject disallowed control bytes (0x00..0x08, 0x0B, 0x0C, 0x0E..0x1F)
    xor ecx, ecx
.ctrl_scan:
    cmp rcx, r13
    jae .ctrl_ok
    movzx eax, byte [r12 + rcx]
    cmp al, 0x20
    jae .ctrl_next
    cmp al, 0x09
    je .ctrl_next
    cmp al, 0x0A
    je .ctrl_next
    cmp al, 0x0D
    je .ctrl_next
    jmp .parse_err
.ctrl_next:
    inc rcx
    jmp .ctrl_scan
.ctrl_ok:

    xor r14d, r14d              ; pos = 0

.loop:
    cmp r14, r13
    jae .ok_done

    ; Check for '<'
    cmp byte [r12 + r14], '<'
    je .on_lt

    ; Character data until next '<' or EOF
    mov r15, r14
.cd_scan:
    cmp r14, r13
    jae .cd_emit
    mov al, [r12 + r14]
    cmp al, '<'
    je .cd_emit
    mov rdi, rbx
    call _xml_adv_pos
    inc r14
    jmp .cd_scan
.cd_emit:
    ; Outside root element (depth == 0): only XML whitespace is allowed!
    cmp qword [rsp + 40], 0
    jne .cd_in_elem
    mov rcx, r15
.cd_ws_chk:
    cmp rcx, r14
    jae .loop
    mov al, [r12 + rcx]
    call _xml_is_ws
    test eax, eax
    jz .parse_err
    inc rcx
    jmp .cd_ws_chk
.cd_in_elem:
    ; Always validate/decode entities (even if XML_CDATA_CB == 0)
    lea rdi, [r12 + r15]
    mov rsi, r14
    sub rsi, r15
    call _xml_decode_entities
    test rax, rax
    jz .parse_err
    cmp qword [rbx + XML_CDATA_CB], 0
    je .loop
    mov rdi, [rbx + XML_USER_DATA]
    mov rsi, rax
    mov rax, [rbx + XML_CDATA_CB]
    call rax
    jmp .loop

.on_lt:
    inc r14
    inc qword [rbx + XML_COL]
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]

    ; Processing instruction <? ... ?>
    cmp al, '?'
    je .skip_pi
    ; Comment <!-- ... --> or CDATA <![CDATA[ ... ]]> or <!DOCTYPE ...>
    cmp al, '!'
    je .on_bang
    ; End tag </name>
    cmp al, '/'
    je .on_end_tag
    ; Start tag <name ...>
    jmp .on_start_tag

.skip_pi:
    inc r14
.pi_l:
    lea rax, [r14 + 1]
    cmp rax, r13
    jae .parse_err
    mov al, [r12 + r14]
    mov rdi, rbx
    call _xml_adv_pos
    cmp al, '?'
    jne .pi_n
    cmp byte [r12 + r14 + 1], '>'
    je .pi_end
.pi_n:
    inc r14
    jmp .pi_l
.pi_end:
    add r14, 2
    jmp .loop

.on_bang:
    inc r14
    ; Check <!--
    lea rax, [r14 + 2]
    cmp rax, r13
    ja .skip_decl
    cmp word [r12 + r14], 0x2D2D ; "--"
    jne .chk_cdata
    add r14, 2
.cmt_l:
    lea rax, [r14 + 2]
    cmp rax, r13
    jae .parse_err
    mov al, [r12 + r14]
    mov rdi, rbx
    call _xml_adv_pos
    cmp byte [r12 + r14], '-'
    jne .cmt_n
    cmp byte [r12 + r14 + 1], '-'
    jne .cmt_n
    cmp byte [r12 + r14 + 2], '>'
    je .cmt_end
    jmp .parse_err              ; XML 1.0 forbids "--" inside comments
.cmt_n:
    inc r14
    jmp .cmt_l
.cmt_end:
    add r14, 3
    jmp .loop

.chk_cdata:
    ; Check [CDATA[
    lea rax, [r14 + 7]
    cmp rax, r13
    ja .skip_decl
    cmp dword [r12 + r14], 0x4144435B ; "[CDA"
    jne .skip_decl
    cmp word [r12 + r14 + 4], 0x4154  ; "TA"
    jne .skip_decl
    cmp byte [r12 + r14 + 6], '['
    jne .skip_decl
    ; CDATA is only valid inside an open element
    cmp qword [rsp + 40], 0
    je .parse_err
    add r14, 7
    mov r15, r14                ; cdata_start
.cdata_l:
    lea rax, [r14 + 2]
    cmp rax, r13
    jae .parse_err
    cmp byte [r12 + r14], ']'
    jne .cd_n
    cmp byte [r12 + r14 + 1], ']'
    jne .cd_n
    cmp byte [r12 + r14 + 2], '>'
    je .cdata_end
.cd_n:
    mov al, [r12 + r14]
    mov rdi, rbx
    call _xml_adv_pos
    inc r14
    jmp .cdata_l
.cdata_end:
    cmp qword [rbx + XML_CDATA_CB], 0
    je .cdata_adv
    lea rdi, [r12 + r15]
    mov rsi, r14
    sub rsi, r15
    call str_new                ; CDATA is NOT entity-decoded!
    mov rdi, [rbx + XML_USER_DATA]
    mov rsi, rax
    mov rax, [rbx + XML_CDATA_CB]
    call rax
.cdata_adv:
    add r14, 3
    jmp .loop

.skip_decl:
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]
    mov rdi, rbx
    call _xml_adv_pos
    inc r14
    cmp al, '>'
    jne .skip_decl
    jmp .loop

.on_end_tag:
    inc r14
    cmp r14, r13
    jae .parse_err
    mov r15, r14
    mov al, [r12 + r14]
    call _xml_is_name_start
    test eax, eax
    jz .parse_err
    inc r14
.et_name:
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]
    cmp al, '>'
    je .et_got
    call _xml_is_ws
    test eax, eax
    jnz .et_got
    mov al, [r12 + r14]
    call _xml_is_name_char
    test eax, eax
    jz .parse_err
    inc r14
    jmp .et_name
.et_got:
    lea rdi, [r12 + r15]
    mov rsi, r14
    sub rsi, r15
    call str_new
    test rax, rax
    jz .parse_err
    cmp qword [rbx + XML_CASE_FOLD], 0
    je .et_sk
    mov rdi, rax
    call str_toupper
.et_sk:
    mov [rsp + 0], rax
.et_close:
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]
    cmp al, '>'
    je .et_closed
    call _xml_is_ws
    test eax, eax
    jz .parse_err               ; non-whitespace before '>' in end tag
    mov al, [r12 + r14]
    mov rdi, rbx
    call _xml_adv_pos
    inc r14
    jmp .et_close
.et_closed:
    inc r14                     ; past '>'
    ; Pop & verify matching start tag
    mov rcx, [rsp + 40]
    test rcx, rcx
    jz .parse_err               ; unmatched closing tag
    dec rcx
    mov [rsp + 40], rcx
    mov rdi, [rsp + 64 + rcx*8]
    mov rsi, [rsp + 0]
    call str_eq
    test eax, eax
    jz .parse_err               ; mismatched tag
    cmp qword [rsp + 40], 0
    jne .et_fire
    mov qword [rsp + 48], 1     ; root element closed
.et_fire:
    cmp qword [rbx + XML_END_CB], 0
    je .loop
    mov rdi, [rbx + XML_USER_DATA]
    mov rsi, [rsp + 0]
    mov rax, [rbx + XML_END_CB]
    call rax
    jmp .loop

.on_start_tag:
    ; Reject multiple root elements
    cmp qword [rsp + 48], 0
    jne .parse_err
    mov r15, r14
    mov al, [r12 + r14]
    call _xml_is_name_start
    test eax, eax
    jz .parse_err
    inc r14
.st_name:
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]
    cmp al, '>'
    je .st_name_d
    cmp al, '/'
    je .st_name_d
    call _xml_is_ws
    test eax, eax
    jnz .st_name_d
    mov al, [r12 + r14]
    call _xml_is_name_char
    test eax, eax
    jz .parse_err
    inc r14
    jmp .st_name
.st_name_d:
    lea rdi, [r12 + r15]
    mov rsi, r14
    sub rsi, r15
    call str_new
    test rax, rax
    jz .parse_err
    cmp qword [rbx + XML_CASE_FOLD], 0
    je .st_save
    mov rdi, rax
    call str_toupper
.st_save:
    mov [rsp + 0], rax
    call arr_new
    test rax, rax
    jz .parse_err
    mov [rsp + 8], rax          ; attrs PhpArray*
    mov qword [rsp + 16], 0     ; self_close = 0

    ; Parse attributes until '>' or '/>'
.attr_loop:
    ; Skip whitespace
.aws:
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]
    call _xml_is_ws
    test eax, eax
    jz .achk
    mov al, [r12 + r14]
    mov rdi, rbx
    call _xml_adv_pos
    inc r14
    jmp .aws
.achk:
    mov al, [r12 + r14]
    cmp al, '>'
    je .st_end
    cmp al, '/'
    jne .attr_name
    mov qword [rsp + 16], 1
    inc r14
    cmp r14, r13
    jae .parse_err
    cmp byte [r12 + r14], '>'
    jne .parse_err
    jmp .st_end

.attr_name:
    mov r15, r14
    mov al, [r12 + r14]
    call _xml_is_name_start
    test eax, eax
    jz .parse_err
    inc r14
.an_l:
    cmp r14, r13
    jae .parse_err
    mov al, [r12 + r14]
    cmp al, '='
    je .an_d
    call _xml_is_ws
    test eax, eax
    jnz .an_d
    mov al, [r12 + r14]
    call _xml_is_name_char
    test eax, eax
    jz .parse_err               ; rejects '>' or '/' without '=' (e.g. <a foo/>)
    inc r14
    jmp .an_l
.an_d:
    lea rdi, [r12 + r15]
    mov rsi, r14
    sub rsi, r15
    call str_new
    test rax, rax
    jz .parse_err
    cmp qword [rbx + XML_CASE_FOLD], 0
    je .an_eq
    mov rdi, rax
    call str_toupper
.an_eq:
    mov [rsp + 24], rax         ; attr name Str*
    ; Skip whitespace and require '='
.aeq_s:
    cmp r14, r13
    jae .an_err
    mov al, [r12 + r14]
    cmp al, '='
    je .aeq_got
    call _xml_is_ws
    test eax, eax
    jz .an_err                  ; XML 1.0 requires '=' after attribute name
    inc r14
    jmp .aeq_s
.aeq_got:
    inc r14
.av_ws:
    cmp r14, r13
    jae .an_err
    mov al, [r12 + r14]
    call _xml_is_ws
    test eax, eax
    jz .av_q
    inc r14
    jmp .av_ws
.av_q:
    mov r8b, [r12 + r14]        ; quote char ('"' or "'")
    cmp r8b, '"'
    je .av_start
    cmp r8b, "'"
    jne .an_err
.av_start:
    inc r14
    mov r15, r14
.av_l:
    cmp r14, r13
    jae .an_err
    mov al, [r12 + r14]
    cmp al, r8b
    je .av_end
    cmp al, '<'                 ; XML 1.0 forbids literal '<' inside attribute values
    je .an_err
    inc r14
    jmp .av_l
.av_end:
    lea rdi, [r12 + r15]
    mov rsi, r14
    sub rsi, r15
    call _xml_decode_entities
    test rax, rax
    jz .an_err
    mov r15, rax                ; decoded attr value Str*
    ; Reject duplicate attribute names
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 24]
    call arr_key_exists_str
    test eax, eax
    jnz .an_err
    mov rdi, r15
    call zval_str
    mov rsi, [rsp + 24]         ; attr name Str*
    mov rdi, [rsp + 8]          ; attrs PhpArray*
    mov rdx, rax
    call arr_set_str
    inc r14                     ; past closing quote
    ; Next byte must be '>', '/', or XML whitespace
    cmp r14, r13
    jae .an_err
    mov al, [r12 + r14]
    cmp al, '>'
    je .attr_loop
    cmp al, '/'
    je .attr_loop
    call _xml_is_ws
    test eax, eax
    jz .an_err
    jmp .attr_loop

.an_err:
    jmp .parse_err

.st_end:
    inc r14                     ; past '>'
    cmp qword [rsp + 16], 0
    jne .st_sc_track
    ; Push start tag onto stack
    mov rcx, [rsp + 40]
    cmp rcx, MAX_XML_DEPTH
    jae .parse_err
    mov rax, [rsp + 0]
    mov [rsp + 64 + rcx*8], rax
    inc qword [rsp + 40]
    jmp .st_fire
.st_sc_track:
    cmp qword [rsp + 40], 0
    jne .st_fire
    mov qword [rsp + 48], 1     ; self-closing root element closed
.st_fire:
    cmp qword [rbx + XML_START_CB], 0
    je .chk_sc
    mov rdi, [rbx + XML_USER_DATA]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov rax, [rbx + XML_START_CB]
    call rax
.chk_sc:
    cmp qword [rsp + 16], 0
    je .loop
    cmp qword [rbx + XML_END_CB], 0
    je .loop
    mov rdi, [rbx + XML_USER_DATA]
    mov rsi, [rsp + 0]
    mov rax, [rbx + XML_END_CB]
    call rax
    jmp .loop

.parse_err:
    mov qword [rbx + XML_ERROR_CODE], 4
    xor eax, eax
    add rsp, XML_FRAME_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.ok_done:
    ; If is_final != 0, require all tags closed and a root element seen
    cmp qword [rsp + 32], 0
    je .ok_ret_pop
    cmp qword [rsp + 40], 0
    jne .parse_err
    cmp qword [rsp + 48], 0
    je .parse_err
.ok_ret_pop:
    mov eax, 1
    add rsp, XML_FRAME_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ok_ret:
    mov eax, 1
    ret
.err_ret:
    xor eax, eax
    ret
