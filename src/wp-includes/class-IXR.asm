; ============================================================================
; src/wp-includes/class-IXR.asm — Inutio XML-RPC Library (IXR 1.62WP PATCHED)
; Ported from reference/wp-patched/wp-includes/class-IXR.php
; Security patches included:
;   - IXR_Message::parse: 1 MiB payload cap & <!DOCTYPE / <!ENTITY rejection
;   - IXR_Server::multiCall: array check, 20-call cap, abort on 401/403 fault
;   - IXR_Value::getXml: htmlspecialchars() on struct <name>
;   - IXR_Error::getXml: (int) faultCode & htmlspecialchars() on faultString
;   - IXR_Client::query: strip \r and \n from path, server, useragent
; ============================================================================
bits 64
default rel

%define A6_IMPL_IXR
%include "a6_internal.inc"

section .rodata
; Class & type names
s_cls_ixr_err:      db "IXR_Error", 0
s_cls_ixr_date:     db "IXR_Date", 0
s_cls_ixr_b64:      db "IXR_Base64", 0
s_t_boolean:        db "boolean", 0
s_t_int:            db "int", 0
s_t_double:         db "double", 0
s_t_string:         db "string", 0
s_t_array:          db "array", 0
s_t_struct:         db "struct", 0
s_t_date:           db "date", 0
s_t_base64:         db "base64", 0

; Field keys
k_code:             db "code", 0
k_message:          db "message", 0
k_year:             db "year", 0
k_month:            db "month", 0
k_day:              db "day", 0
k_hour:             db "hour", 0
k_minute:           db "minute", 0
k_second:           db "second", 0
k_timezone:         db "timezone", 0
k_data:             db "data", 0
k_faultCode:        db "faultCode", 0
k_faultString:      db "faultString", 0
k_methodName:       db "methodName", 0
k_params:           db "params", 0
k_specUrl:          db "specUrl", 0
k_specVersion:      db "specVersion", 0
k_xmlrpc:           db "xmlrpc", 0
k_faults_interop:   db "faults_interop", 0
k_sys_multicall:    db "system.multicall", 0
k_sys_getCaps:      db "system.getCapabilities", 0
k_sys_listMethods:  db "system.listMethods", 0
k_sys_methodSig:    db "system.methodSignature", 0
k_sys_methodHelp:   db "system.methodHelp", 0
k_introspection:    db "introspection", 0
k_host:             db "host", 0
k_port:             db "port", 0
k_path:             db "path", 0
k_http_raw_post:    db "HTTP_RAW_POST_DATA", 0

; XML tags & fragments
s_tag_methodCall:   db "methodCall", 0
s_tag_methodResp:   db "methodResponse", 0
s_tag_fault:        db "fault", 0
s_tag_data:         db "data", 0
s_tag_struct:       db "struct", 0
s_tag_int:          db "int", 0
s_tag_i4:           db "i4", 0
s_tag_double:       db "double", 0
s_tag_string:       db "string", 0
s_tag_datetime:     db "dateTime.iso8601", 0
s_tag_value:        db "value", 0
s_tag_boolean:      db "boolean", 0
s_tag_base64:       db "base64", 0
s_tag_member:       db "member", 0
s_tag_name:         db "name", 0
s_tag_methodName:   db "methodName", 0

s_xml_bool_1:       db "<boolean>1</boolean>", 0
s_xml_bool_0:       db "<boolean>0</boolean>", 0
s_xml_int_o:        db "<int>", 0
s_xml_int_c:        db "</int>", 0
s_xml_dbl_o:        db "<double>", 0
s_xml_dbl_c:        db "</double>", 0
s_xml_str_o:        db "<string>", 0
s_xml_str_c:        db "</string>", 0
s_xml_arr_o:        db "<array><data>", 10, 0
s_xml_arr_v_o:      db "  <value>", 0
s_xml_arr_v_c:      db "</value>", 10, 0
s_xml_arr_c:        db "</data></array>", 0
s_xml_strct_o:      db "<struct>", 10, 0
s_xml_mem_o:        db "  <member><name>", 0
s_xml_mem_m:        db "</name><value>", 0
s_xml_mem_c:        db "</value></member>", 10, 0
s_xml_strct_c:      db "</struct>", 0
s_xml_dt_o:         db "<dateTime.iso8601>", 0
s_xml_dt_c:         db "</dateTime.iso8601>", 0
s_xml_b64_o:        db "<base64>", 0
s_xml_b64_c:        db "</base64>", 0

s_err_xml_1:        db "<methodResponse>", 10
                    db "  <fault>", 10
                    db "    <value>", 10
                    db "      <struct>", 10
                    db "        <member>", 10
                    db "          <name>faultCode</name>", 10
                    db "          <value><int>", 0
s_err_xml_2:        db "</int></value>", 10
                    db "        </member>", 10
                    db "        <member>", 10
                    db "          <name>faultString</name>", 10
                    db "          <value><string>", 0
s_err_xml_3:        db "</string></value>", 10
                    db "        </member>", 10
                    db "      </struct>", 10
                    db "    </value>", 10
                    db "  </fault>", 10
                    db "</methodResponse> ", 10, 0

s_resp_xml_1:       db "<methodResponse>", 10
                    db "  <params>", 10
                    db "    <param>", 10
                    db "      <value>", 10
                    db "        ", 0
s_resp_xml_2:       db 10, "      </value>", 10
                    db "    </param>", 10
                    db "  </params>", 10
                    db "</methodResponse>", 10, 0

s_xml_prolog:       db '<?xml version="1.0"?>', 10, 0
s_req_xml_1:        db '<?xml version="1.0"?>', 10
                    db "<methodCall>", 10
                    db "<methodName>", 0
s_req_xml_2:        db "</methodName>", 10
                    db "<params>", 10, 0
s_req_param_o:      db "<param><value>", 0
s_req_param_c:      db "</value></param>", 10, 0
s_req_xml_3:        db "</params></methodCall>", 0

; Regexes
s_pat_xxe:          db "/<!\s*(DOCTYPE|ENTITY)\b/i", 0
s_pat_xmldecl:      db "/<\?xml(.*)?\?>/", 0

; Messages & headers
s_post_only:        db "XML-RPC server accepts POST requests only.", 0
s_err_parse:        db "parse error. not well formed", 0
s_err_not_mc:       db "server error. invalid xml-rpc. not conforming to spec. Request must be a methodCall", 0
s_err_no_meth_1:    db "server error. requested method ", 0
s_err_no_meth_2:    db " does not exist.", 0
s_err_mc_inval:     db "Invalid system.multicall request", 0
s_err_mc_many:      db "Too many calls in system.multicall", 0
s_err_mc_recur:     db "Recursive calls to system.multicall are forbidden", 0
s_err_sock:         db "transport error - could not open socket", 0
s_err_http200:      db "transport error - HTTP status code was not 200", 0
s_hdr_conn_close:   db "Connection: close", 0
s_hdr_cl_pfx:       db "Content-Length: ", 0
s_hdr_ct_xml:       db "Content-Type: text/xml", 0
s_hdr_date_pfx:     db "Date: ", 0
s_fmt_r:            db "r", 0
s_fmt_Y:            db "Y", 0
s_fmt_H:            db "H", 0
s_fmt_i:            db "i", 0
s_fmt_s:            db "s", 0
s_spec_xmlrpc:      db "http://www.xmlrpc.com/spec", 0
s_spec_faults:      db "http://xmlrpc-epi.sourceforge.net/specs/rfc.fault_codes.php", 0
s_spec_mc:          db "http://www.xmlrpc.com/discuss/msgReader$1208", 0
s_spec_intro:       db "http://xmlrpc.usefulinc.com/doc/reserved.html", 0
s_default_ua:       db "The Incutio XML-RPC PHP Library", 0
s_mc_ua:            db "The Incutio XML-RPC PHP Library (multicall client)", 0
s_slash:            db "/", 0
s_cr:               db 13, 0
s_lf:               db 10, 0
s_http_post:        db "POST ", 0
s_http_10:          db " HTTP/1.0", 13, 10, "Host: ", 0
s_http_ct:          db 13, 10, "Content-Type: text/xml", 13, 10, "User-Agent: ", 0
s_http_cl:          db 13, 10, "Content-length: ", 0
s_crlf2:            db 13, 10, 13, 10, 0
s_200:              db "200", 0

align 8
c_ten:              dq 10.0
c_pos_inf:          dq 0x7FF0000000000000
c_pow10:
    dq 1.0e0,  1.0e1,  1.0e2,  1.0e3,  1.0e4,  1.0e5,  1.0e6,  1.0e7
    dq 1.0e8,  1.0e9,  1.0e10, 1.0e11, 1.0e12, 1.0e13, 1.0e14, 1.0e15
    dq 1.0e16, 1.0e17, 1.0e18, 1.0e19, 1.0e20, 1.0e21, 1.0e22

section .text

; ============================================================================
; Internal helper: _parse_double(Str *s) -> double in xmm0
; Matches PHP 4.4 (double)$s: leading whitespace, optional +/-, full 64-bit
; mantissa precision, decimal fraction, and optional e/E [+/-]exponent.
; ============================================================================
_parse_double:
    push rbx
    push r12
    pxor xmm0, xmm0
    test rdi, rdi
    jz .done
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    test r9, r9
    jz .done
    add r9, r8                  ; end ptr
    ; Skip leading whitespace
.ws:
    cmp r8, r9
    jae .done
    mov al, [r8]
    cmp al, ' '
    je .ws_n
    cmp al, 9
    jb .sign
    cmp al, 13
    ja .sign
.ws_n:
    inc r8
    jmp .ws
.sign:
    xor r10d, r10d              ; neg = 0
    cmp al, '-'
    jne .chk_plus
    mov r10d, 1
    inc r8
    jmp .mant_init
.chk_plus:
    cmp al, '+'
    jne .mant_init
    inc r8
.mant_init:
    xor eax, eax                ; uint64 mantissa M
    xor ecx, ecx                ; signed exp10
    xor r11d, r11d              ; saw_digit = 0
    xor ebx, ebx                ; in_frac = 0
    mov r12, 1844674407370955160 ; safe max M before *10+9
.mloop:
    cmp r8, r9
    jae .after_mant
    movzx edx, byte [r8]
    cmp dl, '.'
    jne .chk_d
    test ebx, ebx
    jnz .after_mant
    mov ebx, 1
    inc r8
    jmp .mloop
.chk_d:
    cmp dl, '0'
    jb .chk_exp
    cmp dl, '9'
    ja .chk_exp
    mov r11d, 1
    sub edx, '0'
    cmp rax, r12
    ja .m_skip
    imul rax, 10
    add rax, rdx
    test ebx, ebx
    jz .m_next
    dec rcx
    jmp .m_next
.m_skip:
    test ebx, ebx
    jnz .m_next
    inc rcx
.m_next:
    inc r8
    jmp .mloop
.chk_exp:
    test r11d, r11d
    jz .done
    cmp dl, 'e'
    je .do_exp
    cmp dl, 'E'
    jne .after_mant
.do_exp:
    inc r8
    cmp r8, r9
    jae .after_mant
    mov r12, rax                ; preserve M before touching rax
    mov rbx, 1                  ; exp_sign
    mov dl, [r8]
    cmp dl, '-'
    jne .ep_chk
    mov rbx, -1
    inc r8
    jmp .ep_num
.ep_chk:
    cmp dl, '+'
    jne .ep_num
    inc r8
.ep_num:
    xor eax, eax                ; exp_val
    xor edx, edx                ; exp_digs
.eloop:
    cmp r8, r9
    jae .edone
    movzx edi, byte [r8]
    cmp dil, '0'
    jb .edone
    cmp dil, '9'
    ja .edone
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
    jz .erestore
    imul rax, rbx
    add rcx, rax
.erestore:
    mov rax, r12
.after_mant:
    test r11d, r11d
    jz .done
    test rax, rax
    jz .done
    ; Exact unsigned uint64 -> IEEE 754 binary64
    jns .u64_pos
    mov rdx, rax
    shr rax, 1
    and edx, 1
    or rax, rdx
    cvtsi2sd xmm0, rax
    addsd xmm0, xmm0
    jmp .scale
.u64_pos:
    cvtsi2sd xmm0, rax
.scale:
    lea r8, [c_pow10]
    test rcx, rcx
    jz .apply_sign
    js .scale_neg
    cmp rcx, 350
    jg .ret_inf
.sp_loop:
    cmp rcx, 22
    jbe .sp_last
    mulsd xmm0, [r8 + 22*8]
    sub rcx, 22
    jmp .sp_loop
.sp_last:
    mulsd xmm0, [r8 + rcx*8]
    jmp .apply_sign
.ret_inf:
    movsd xmm0, [c_pos_inf]
    jmp .apply_sign
.scale_neg:
    neg rcx
    cmp rcx, 350
    jg .ret_zero
.sn_loop:
    cmp rcx, 22
    jbe .sn_last
    divsd xmm0, [r8 + 22*8]
    sub rcx, 22
    jmp .sn_loop
.sn_last:
    divsd xmm0, [r8 + rcx*8]
    jmp .apply_sign
.ret_zero:
    pxor xmm0, xmm0
    jmp .done
.apply_sign:
    test r10d, r10d
    jz .done
    pxor xmm1, xmm1
    subsd xmm1, xmm0
    movsd xmm0, xmm1
.done:
    pop r12
    pop rbx
    ret

; Internal helper: _strip_crlf(Str *s) -> Str*
_strip_crlf:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jnz .ok
    call str_empty
    jmp .done
.ok:
    call str_empty
    mov r12, rax
    lea rdi, [s_cr]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call str_replace
    mov rbx, rax
    lea rdi, [s_lf]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    call str_replace
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; class IXR_Error
; ============================================================================

; source: wp-includes/class-IXR.php:596
; ZVal* IXR_Error_new(int64_t code, Str *message)
global IXR_Error_new
IXR_Error_new:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; code
    mov r12, rsi                ; message Str*
    test r12, r12
    jnz .have_m
    call str_empty
    mov r12, rax
.have_m:
    call arr_new
    mov r13, rax
    mov rdi, rbx
    call zval_int
    mov rdi, r13
    lea rsi, [k_code]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r12
    call zval_str
    mov rdi, r13
    lea rsi, [k_message]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_cls_ixr_err]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call zval_obj

    pop r13
    pop r12
    pop rbx
    ret

; int64_t IXR_Error_is_error(ZVal *v)
global IXR_Error_is_error
IXR_Error_is_error:
    test rdi, rdi
    jz .no
    cmp qword [rdi + ZVAL_TYPE], Z_OBJ
    jne .no
    mov rax, [rdi + ZVAL_EXTRA]
    test rax, rax
    jz .no
    push rax
    lea rdi, [s_cls_ixr_err]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_ieq
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:600
; Str* IXR_Error_getXml(ZVal *err) [PATCHED: (int)code & htmlspecialchars(message)]
global IXR_Error_getXml
IXR_Error_getXml:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, [rdi + ZVAL_VAL]   ; PhpArray* props

    mov rdi, rsp
    mov rsi, 384
    call buf_init
    mov rdi, rsp
    lea rsi, [s_err_xml_1]
    call buf_append_cstr

    ; $code = (int) $this->code;
    mov rdi, rbx
    lea rsi, [k_code]
    call a6_arr_get_int
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64

    mov rdi, rsp
    lea rsi, [s_err_xml_2]
    call buf_append_cstr

    ; $message = htmlspecialchars($this->message);
    mov rdi, rbx
    lea rsi, [k_message]
    call a6_arr_get_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    lea rsi, [s_err_xml_3]
    call buf_append_cstr

    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; class IXR_Date
; ============================================================================

; source: wp-includes/class-IXR.php:635
; ZVal* IXR_Date_new(Str *time_str)
global IXR_Date_new
IXR_Date_new:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; time_str
    test rbx, rbx
    jnz .ok
    call str_empty
    mov rbx, rax
.ok:
    call arr_new
    mov r12, rax                ; props

    mov rdi, rbx
    call str_is_numeric
    test eax, eax
    jz .parse_iso

    ; parseTimestamp($timestamp) — source: class-IXR.php:643
    ; Preserves exact WP 1.5.2 IXR_Date::parseTimestamp behavior
    mov rdi, rbx
    mov rsi, 10
    call str_intval
    mov r13, rax                ; timestamp

    lea rdi, [s_fmt_Y]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call rt_date
    mov rdi, rax
    call zval_str
    push rax
    mov rdi, r12
    lea rsi, [k_year]
    mov rdx, rax
    call arr_set_cstr
    pop rax
    push rax
    mov rdi, r12
    lea rsi, [k_month]
    mov rdx, rax
    call arr_set_cstr
    pop rax
    mov rdi, r12
    lea rsi, [k_day]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_fmt_H]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call rt_date
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_hour]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_fmt_i]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call rt_date
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_minute]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_fmt_s]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call rt_date
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_second]
    mov rdx, rax
    call arr_set_cstr

    call str_empty
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_timezone]
    mov rdx, rax
    call arr_set_cstr
    jmp .wrap

.parse_iso:
    ; parseIso($iso) — source: class-IXR.php:651
    mov rdi, rbx
    xor esi, esi
    mov edx, 4
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_year]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    mov esi, 4
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_month]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    mov esi, 6
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_day]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    mov esi, 9
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_hour]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    mov esi, 12
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_minute]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    mov esi, 15
    mov edx, 2
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_second]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    mov esi, 17
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_timezone]
    mov rdx, rax
    call arr_set_cstr

.wrap:
    lea rdi, [s_cls_ixr_date]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call zval_obj

    pop r13
    pop r12
    pop rbx
    ret

; int64_t IXR_Date_is_date(ZVal *v)
global IXR_Date_is_date
IXR_Date_is_date:
    test rdi, rdi
    jz .no
    cmp qword [rdi + ZVAL_TYPE], Z_OBJ
    jne .no
    mov rax, [rdi + ZVAL_EXTRA]
    test rax, rax
    jz .no
    push rax
    lea rdi, [s_cls_ixr_date]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_ieq
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:660
; Str* IXR_Date_getIso(ZVal *dt)
global IXR_Date_getIso
IXR_Date_getIso:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, [rdi + ZVAL_VAL]
    mov rdi, rsp
    mov rsi, 32
    call buf_init

    mov rdi, rbx
    lea rsi, [k_year]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rbx
    lea rsi, [k_month]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rbx
    lea rsi, [k_day]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    mov esi, 'T'
    call buf_append_byte

    mov rdi, rbx
    lea rsi, [k_hour]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    mov esi, ':'
    call buf_append_byte

    mov rdi, rbx
    lea rsi, [k_minute]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    mov esi, ':'
    call buf_append_byte

    mov rdi, rbx
    lea rsi, [k_second]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rbx
    lea rsi, [k_timezone]
    call a6_arr_get_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret

; source: wp-includes/class-IXR.php:663
; Str* IXR_Date_getXml(ZVal *dt)
global IXR_Date_getXml
IXR_Date_getXml:
    push rbx
    sub rsp, BUF_SIZE
    call IXR_Date_getIso
    mov rbx, rax
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_dt_o]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_xml_dt_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret

; source: wp-includes/class-IXR.php:666
; int64_t IXR_Date_getTimestamp(ZVal *dt)
global IXR_Date_getTimestamp
IXR_Date_getTimestamp:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                 ; [rsp]=tz(0), [rsp+8]=yr
    mov rbx, [rdi + ZVAL_VAL]

    mov rdi, rbx
    lea rsi, [k_hour]
    call a6_arr_get_int
    mov r12, rax
    mov rdi, rbx
    lea rsi, [k_minute]
    call a6_arr_get_int
    mov r13, rax
    mov rdi, rbx
    lea rsi, [k_second]
    call a6_arr_get_int
    mov r14, rax
    mov rdi, rbx
    lea rsi, [k_month]
    call a6_arr_get_int
    mov r15, rax
    mov rdi, rbx
    lea rsi, [k_day]
    call a6_arr_get_int
    push rax
    mov rdi, rbx
    lea rsi, [k_year]
    call a6_arr_get_int
    mov r9, rax                 ; yr
    pop r8                      ; day
    mov rcx, r15                ; mon
    mov rdx, r14                ; S
    mov rsi, r13                ; M
    mov rdi, r12                ; H
    mov qword [rsp], 0          ; tz_offset_sec = 0 (at [rsp+8] after call!)
    call rt_mktime

    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; class IXR_Base64
; ============================================================================

; source: wp-includes/class-IXR.php:674
; ZVal* IXR_Base64_new(Str *data)
global IXR_Base64_new
IXR_Base64_new:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jnz .ok
    call str_empty
    mov rbx, rax
.ok:
    call arr_new
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    lea rsi, [k_data]
    mov rdx, rax
    call arr_set_cstr
    lea rdi, [s_cls_ixr_b64]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call zval_obj
    add rsp, 8
    pop r12
    pop rbx
    ret

; int64_t IXR_Base64_is_base64(ZVal *v)
global IXR_Base64_is_base64
IXR_Base64_is_base64:
    test rdi, rdi
    jz .no
    cmp qword [rdi + ZVAL_TYPE], Z_OBJ
    jne .no
    mov rax, [rdi + ZVAL_EXTRA]
    test rax, rax
    jz .no
    push rax
    lea rdi, [s_cls_ixr_b64]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_ieq
    movzx eax, al
    ret
.no:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:677
; Str* IXR_Base64_getXml(ZVal *b64)
global IXR_Base64_getXml
IXR_Base64_getXml:
    push rbx
    sub rsp, BUF_SIZE
    mov rdi, [rdi + ZVAL_VAL]
    lea rsi, [k_data]
    call a6_arr_get_str
    mov rdi, rax
    call base64_encode
    mov rbx, rax

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_b64_o]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_xml_b64_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; class IXR_Value
; ============================================================================

; source: wp-includes/class-IXR.php:106
; int64_t IXR_Value_isStruct(PhpArray *arr)
global IXR_Value_isStruct
IXR_Value_isStruct:
    test rdi, rdi
    jz .not_struct
    mov r8, [rdi + ARR_HEAD]
    xor r9d, r9d                ; $expected = 0
.loop:
    test r8, r8
    jz .not_struct
    cmp qword [r8 + ENTRY_KEY_IS_INT], 1
    jne .is_struct
    cmp [r8 + ENTRY_KEY_INT], r9
    jne .is_struct
    inc r9
    mov r8, [r8 + ENTRY_NEXT]
    jmp .loop
.is_struct:
    mov eax, 1
    ret
.not_struct:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:34
; Str* IXR_Value_calculateType(IXR_Value *self)
global IXR_Value_calculateType
IXR_Value_calculateType:
    push rbx
    mov rbx, rdi
    mov rax, [rbx + IXR_VAL_DATA]
    test rax, rax
    jz .ret_str
    mov rcx, [rax + ZVAL_TYPE]
    cmp rcx, Z_BOOL
    je .ret_bool
    cmp rcx, Z_INT
    je .ret_int
    cmp rcx, Z_FLOAT
    je .ret_dbl
    cmp rcx, Z_OBJ
    je .chk_obj
    cmp rcx, Z_ARRAY
    je .chk_arr
    jmp .ret_str

.chk_obj:
    push rax
    mov rdi, rax
    call IXR_Date_is_date
    pop rdi
    test eax, eax
    jnz .ret_date
    push rdi
    call IXR_Base64_is_base64
    pop rdi
    test eax, eax
    jnz .ret_b64
    ; Normal PHP object -> convert to struct
    mov rdi, [rdi + ZVAL_VAL]
    call zval_array
    mov [rbx + IXR_VAL_DATA], rax
    jmp .ret_struct

.chk_arr:
    mov rdi, [rax + ZVAL_VAL]
    call IXR_Value_isStruct
    test eax, eax
    jnz .ret_struct
    lea rdi, [s_t_array]
    call str_from_cstr
    pop rbx
    ret

.ret_bool:
    lea rdi, [s_t_boolean]
    call str_from_cstr
    pop rbx
    ret
.ret_int:
    lea rdi, [s_t_int]
    call str_from_cstr
    pop rbx
    ret
.ret_dbl:
    lea rdi, [s_t_double]
    call str_from_cstr
    pop rbx
    ret
.ret_date:
    lea rdi, [s_t_date]
    call str_from_cstr
    pop rbx
    ret
.ret_b64:
    lea rdi, [s_t_base64]
    call str_from_cstr
    pop rbx
    ret
.ret_struct:
    lea rdi, [s_t_struct]
    call str_from_cstr
    pop rbx
    ret
.ret_str:
    lea rdi, [s_t_string]
    call str_from_cstr
    pop rbx
    ret

; source: wp-includes/class-IXR.php:16
; IXR_Value* IXR_Value_new(ZVal *data, Str *type_or_null)
global IXR_Value_new
IXR_Value_new:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; data
    mov r13, rsi                ; type
    mov rdi, IXR_VAL_SIZE
    call req_calloc
    mov rbx, rax
    mov [rbx + IXR_VAL_DATA], r12
    test r13, r13
    jnz .set_type
    mov rdi, rbx
    call IXR_Value_calculateType
    mov r13, rax
.set_type:
    mov [rbx + IXR_VAL_TYPE], r13
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:67
; Str* IXR_Value_getXml(IXR_Value *self) [PATCHED: htmlspecialchars on struct <name>]
global IXR_Value_getXml
IXR_Value_getXml:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16
    mov rbx, rdi
    mov r12, [rbx + IXR_VAL_DATA]
    mov r13, [rbx + IXR_VAL_TYPE]

    ; boolean
    lea rdi, [s_t_boolean]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_int
    mov rdi, r12
    call zval_to_bool
    test eax, eax
    jz .b_false
    lea rdi, [s_xml_bool_1]
    call str_from_cstr
    jmp .done
.b_false:
    lea rdi, [s_xml_bool_0]
    call str_from_cstr
    jmp .done

.chk_int:
    lea rdi, [s_t_int]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_dbl
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_int_o]
    call buf_append_cstr
    mov rdi, r12
    call zval_to_int
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_xml_int_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    jmp .done

.chk_dbl:
    lea rdi, [s_t_double]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_str
    mov rdi, rsp
    mov rsi, 48
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_dbl_o]
    call buf_append_cstr
    mov rdi, r12
    call zval_to_str
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_xml_dbl_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    jmp .done

.chk_str:
    lea rdi, [s_t_string]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_arr
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_str_o]
    call buf_append_cstr
    test r12, r12
    jz .str_c
    mov rdi, r12
    call zval_to_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
.str_c:
    mov rdi, rsp
    lea rsi, [s_xml_str_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    jmp .done

.chk_arr:
    lea rdi, [s_t_array]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_struct

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_arr_o]
    call buf_append_cstr

    test r12, r12
    jz .arr_end
    mov r14, [r12 + ZVAL_VAL]
    test r14, r14
    jz .arr_end
    mov r15, [r14 + ARR_HEAD]
.arr_loop:
    test r15, r15
    jz .arr_end
    mov rdi, rsp
    lea rsi, [s_xml_arr_v_o]
    call buf_append_cstr
    mov rdi, [r15 + ENTRY_VAL]
    xor esi, esi
    call IXR_Value_new
    mov rdi, rax
    call IXR_Value_getXml
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_xml_arr_v_c]
    call buf_append_cstr
    mov r15, [r15 + ENTRY_NEXT]
    jmp .arr_loop
.arr_end:
    mov rdi, rsp
    lea rsi, [s_xml_arr_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    jmp .done

.chk_struct:
    lea rdi, [s_t_struct]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_date

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_xml_strct_o]
    call buf_append_cstr

    test r12, r12
    jz .strct_end
    mov r14, [r12 + ZVAL_VAL]
    test r14, r14
    jz .strct_end
    mov r15, [r14 + ARR_HEAD]
.strct_loop:
    test r15, r15
    jz .strct_end
    mov rdi, rsp
    lea rsi, [s_xml_mem_o]
    call buf_append_cstr

    ; PATCHED: htmlspecialchars($name)
    cmp qword [r15 + ENTRY_KEY_IS_INT], 1
    je .sk_int
    mov rdi, [r15 + ENTRY_KEY_STR]
    jmp .sk_esc
.sk_int:
    mov rdi, [r15 + ENTRY_KEY_INT]
    call str_from_i64
    mov rdi, rax
.sk_esc:
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    lea rsi, [s_xml_mem_m]
    call buf_append_cstr

    mov rdi, [r15 + ENTRY_VAL]
    xor esi, esi
    call IXR_Value_new
    mov rdi, rax
    call IXR_Value_getXml
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str

    mov rdi, rsp
    lea rsi, [s_xml_mem_c]
    call buf_append_cstr

    mov r15, [r15 + ENTRY_NEXT]
    jmp .strct_loop
.strct_end:
    mov rdi, rsp
    lea rsi, [s_xml_strct_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    jmp .done

.chk_date:
    lea rdi, [s_t_date]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_b64
    mov rdi, r12
    call IXR_Date_getXml
    jmp .done

.chk_b64:
    lea rdi, [s_t_base64]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .ret_empty
    mov rdi, r12
    call IXR_Base64_getXml
    jmp .done

.ret_empty:
    call str_empty
.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; class IXR_Message
; ============================================================================

; source: wp-includes/class-IXR.php:137
; IXR_Message* IXR_Message_new(Str *message)
global IXR_Message_new
IXR_Message_new:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    test r12, r12
    jnz .ok
    call str_empty
    mov r12, rax
.ok:
    mov rdi, IXR_MSG_SIZE
    call req_calloc
    mov rbx, rax
    mov [rbx + IXR_MSG_MESSAGE], r12
    call arr_new
    mov [rbx + IXR_MSG_PARAMS], rax
    call arr_new
    mov [rbx + IXR_MSG_ARRAYSTRUCTS], rax
    call arr_new
    mov [rbx + IXR_MSG_ARRAYTYPES], rax
    call arr_new
    mov [rbx + IXR_MSG_STRUCTNAMES], rax
    mov rdi, BUF_SIZE
    call req_calloc
    mov [rbx + IXR_MSG_CUR_CONTENTS], rax
    mov rdi, rax
    mov rsi, 256
    call buf_init
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:140
; int64_t IXR_Message_parse(IXR_Message *self) [PATCHED: 1MiB cap & XXE/DTD rejection]
global IXR_Message_parse
IXR_Message_parse:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, [rbx + IXR_MSG_MESSAGE]
    test r12, r12
    jz .fail

    ; 1. Cap XML payload size at 1,048,576 bytes (1 MiB)
    cmp qword [r12 + STR_LEN], 1048576
    ja .fail

    ; 2. Reject DTD/XXE declarations: preg_match('/<!\s*(DOCTYPE|ENTITY)\b/i', $this->message)
    lea rdi, [s_pat_xxe]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .fail

    ; 3. Remove XML declaration: preg_replace('/<\?xml(.*)?\?>/', '', $this->message)
    lea rdi, [s_pat_xmldecl]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .after_strip
    mov r13, rax
    call str_empty
    mov rdi, r13
    mov rsi, rax
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
    mov [rbx + IXR_MSG_MESSAGE], r12
.after_strip:

    ; 4. If trim($this->message) == '' return false;
    mov rdi, r12
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .fail
    ; Expat rejects non-whitespace before root '<' (XML_ERROR_SYNTAX -> -32700),
    ; EXCEPT when the first byte is '"' or '\'' with no matching closing quote in the buffer:
    ; with is_final=0, Expat 1.95.8 returns XML_TOK_PARTIAL (success=1, 0 callbacks -> -32600).
    mov rcx, [rax + STR_PTR]
    mov dl, [rcx]
    cmp dl, '<'
    je .lead_ok
    cmp dl, '"'
    je .chk_unclosed_q
    cmp dl, 39                  ; '\''
    jne .fail
.chk_unclosed_q:
    mov rsi, [rax + STR_LEN]
    mov rdi, 1
.scan_q:
    cmp rdi, rsi
    jae .ret_partial_ok
    cmp byte [rcx + rdi], dl
    je .fail                    ; closing quote found -> syntax error
    inc rdi
    jmp .scan_q
.ret_partial_ok:
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret
.lead_ok:

    ; 5. Create & configure XML parser (case folding OFF!)
    call xml_parser_create
    mov r13, rax
    mov [rbx + IXR_MSG_PARSER], r13
    mov rdi, r13
    xor esi, esi
    call xml_set_case_folding
    mov rdi, r13
    mov rsi, rbx
    call xml_set_user_data
    mov rdi, r13
    lea rsi, [IXR_Message_tag_open]
    lea rdx, [IXR_Message_tag_close]
    call xml_set_element_handler
    mov rdi, r13
    lea rsi, [IXR_Message_cdata]
    call xml_set_character_data_handler

    ; 6. Parse (PHP class-IXR.php:160 calls xml_parse($p, $msg) with is_final=false,
    ;    so Expat buffers any trailing incomplete '<...' tag at EOF instead of failing)
    mov rdx, [r12 + STR_PTR]
    mov rcx, [r12 + STR_LEN]
.scan_tail:
    test rcx, rcx
    jz .do_parse
    dec rcx
    mov al, [rdx + rcx]
    cmp al, '>'
    je .do_parse
    cmp al, '<'
    jne .scan_tail
    ; Found trailing unclosed '<' at offset rcx: parse prefix [0..rcx)
    mov rdi, rdx
    mov rsi, rcx
    call str_new
    mov r12, rax
.do_parse:
    mov rdi, r13
    mov rsi, r12
    xor edx, edx
    call xml_parse
    test rax, rax
    jz .fail

    ; 7. If fault, extract faultCode and faultString from params[0]
    mov r12, [rbx + IXR_MSG_TYPE]
    test r12, r12
    jz .ok
    lea rdi, [s_tag_fault]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .ok
    mov rdi, [rbx + IXR_MSG_PARAMS]
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .ok
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ok
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [k_faultCode]
    call a6_arr_get_int
    mov [rbx + IXR_MSG_FAULT_CODE], rax
    mov rdi, r12
    lea rsi, [k_faultString]
    call a6_arr_get_str
    mov [rbx + IXR_MSG_FAULT_STR], rax

.ok:
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:174
; void IXR_Message_tag_open(void *ctx, Str *tag, PhpArray *attrs)
global IXR_Message_tag_open
IXR_Message_tag_open:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; self
    mov r12, rsi                ; tag
    mov [rbx + IXR_MSG_CUR_TAG], r12

    lea rdi, [s_tag_methodCall]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .set_mtype

    lea rdi, [s_tag_methodResp]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .set_mtype

    lea rdi, [s_tag_fault]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .set_mtype

    lea rdi, [s_tag_data]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .push_array

    lea rdi, [s_tag_struct]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .push_struct
    jmp .done

.set_mtype:
    mov [rbx + IXR_MSG_TYPE], r12
    jmp .done

.push_array:
    lea rdi, [s_t_array]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, [rbx + IXR_MSG_ARRAYTYPES]
    mov rsi, rax
    call arr_push
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, [rbx + IXR_MSG_ARRAYSTRUCTS]
    mov rsi, rax
    call arr_push
    jmp .done

.push_struct:
    lea rdi, [s_t_struct]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, [rbx + IXR_MSG_ARRAYTYPES]
    mov rsi, rax
    call arr_push
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, [rbx + IXR_MSG_ARRAYSTRUCTS]
    mov rsi, rax
    call arr_push

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:193
; void IXR_Message_cdata(void *ctx, Str *cdata)
global IXR_Message_cdata
IXR_Message_cdata:
    sub rsp, 8
    mov rdi, [rdi + IXR_MSG_CUR_CONTENTS]
    call buf_append_str
    add rsp, 8
    ret

; source: wp-includes/class-IXR.php:196
; void IXR_Message_tag_close(void *ctx, Str *tag)
global IXR_Message_tag_close
IXR_Message_tag_close:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; self
    mov r12, rsi                ; tag
    xor r13d, r13d              ; valueFlag = 0
    xor r14d, r14d              ; value ZVal*

    ; int / i4
    lea rdi, [s_tag_int]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_int
    lea rdi, [s_tag_i4]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_int

    ; double
    lea rdi, [s_tag_double]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_double

    ; string
    lea rdi, [s_tag_string]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_string

    ; dateTime.iso8601
    lea rdi, [s_tag_datetime]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_datetime

    ; value
    lea rdi, [s_tag_value]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_value

    ; boolean
    lea rdi, [s_tag_boolean]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_boolean

    ; base64
    lea rdi, [s_tag_base64]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_base64

    ; data / struct
    lea rdi, [s_tag_data]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_pop_struct
    lea rdi, [s_tag_struct]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_pop_struct

    ; member
    lea rdi, [s_tag_member]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_member

    ; name
    lea rdi, [s_tag_name]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_name

    ; methodName
    lea rdi, [s_tag_methodName]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_methodName
    jmp .check_vflag

.do_int:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, rax
    call zval_int
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_double:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call _parse_double
    call zval_float
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_string:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call zval_str
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_datetime:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call IXR_Date_new
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_value:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov r15, rax
    mov rdi, r15
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .check_vflag
    mov rdi, r15
    call zval_str
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_boolean:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call zval_str
    mov rdi, rax
    call zval_to_bool
    mov rdi, rax
    call zval_bool
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_base64:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call base64_decode
    mov rdi, rax
    call zval_str
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    mov r13d, 1
    jmp .check_vflag

.do_pop_struct:
    mov rdi, [rbx + IXR_MSG_ARRAYSTRUCTS]
    call arr_pop
    mov r14, rax
    mov rdi, [rbx + IXR_MSG_ARRAYTYPES]
    call arr_pop
    mov r13d, 1
    jmp .check_vflag

.do_member:
    mov rdi, [rbx + IXR_MSG_STRUCTNAMES]
    call arr_pop
    jmp .done

.do_name:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call zval_str
    mov rdi, [rbx + IXR_MSG_STRUCTNAMES]
    mov rsi, rax
    call arr_push
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    jmp .done

.do_methodName:
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rbx + IXR_MSG_METHOD_NAME], rax
    mov rdi, [rbx + IXR_MSG_CUR_CONTENTS]
    call buf_clear
    jmp .done

.check_vflag:
    test r13d, r13d
    jz .done
    mov rdi, [rbx + IXR_MSG_ARRAYSTRUCTS]
    call arr_count
    test rax, rax
    jz .add_param

    ; Get top container from tail of _arraystructs & top type from tail of _arraystructstypes
    mov rax, [rbx + IXR_MSG_ARRAYSTRUCTS]
    mov rax, [rax + ARR_TAIL]
    mov rax, [rax + ENTRY_VAL]
    mov r15, [rax + ZVAL_VAL]   ; top PhpArray*

    mov rax, [rbx + IXR_MSG_ARRAYTYPES]
    mov rax, [rax + ARR_TAIL]
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    push rax
    lea rdi, [s_t_struct]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .add_to_arr

    ; Add to struct using tail of _currentStructName
    mov rax, [rbx + IXR_MSG_STRUCTNAMES]
    mov rax, [rax + ARR_TAIL]
    test rax, rax
    jz .add_to_arr
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, r15
    mov rsi, rax
    mov rdx, r14
    call arr_set_str
    jmp .done

.add_to_arr:
    mov rdi, r15
    mov rsi, r14
    call arr_push
    jmp .done

.add_param:
    mov rdi, [rbx + IXR_MSG_PARAMS]
    mov rsi, r14
    call arr_push

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; class IXR_Server
; ============================================================================

; source: wp-includes/class-IXR.php:388
; void IXR_Server_setCapabilities(IXR_Server *self)
global IXR_Server_setCapabilities
IXR_Server_setCapabilities:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    call arr_new
    mov r12, rax

    ; xmlrpc
    call arr_new
    mov r13, rax
    lea rdi, [s_spec_xmlrpc]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_specUrl]
    mov rdx, rax
    call arr_set_cstr
    mov edi, 1
    call zval_int
    mov rdi, r13
    lea rsi, [k_specVersion]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r13
    call zval_array
    mov rdi, r12
    lea rsi, [k_xmlrpc]
    mov rdx, rax
    call arr_set_cstr

    ; faults_interop
    call arr_new
    mov r13, rax
    lea rdi, [s_spec_faults]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_specUrl]
    mov rdx, rax
    call arr_set_cstr
    mov edi, 20010516
    call zval_int
    mov rdi, r13
    lea rsi, [k_specVersion]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r13
    call zval_array
    mov rdi, r12
    lea rsi, [k_faults_interop]
    mov rdx, rax
    call arr_set_cstr

    ; system.multicall
    call arr_new
    mov r13, rax
    lea rdi, [s_spec_mc]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_specUrl]
    mov rdx, rax
    call arr_set_cstr
    mov edi, 1
    call zval_int
    mov rdi, r13
    lea rsi, [k_specVersion]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r13
    call zval_array
    mov rdi, r12
    lea rsi, [k_sys_multicall]
    mov rdx, rax
    call arr_set_cstr

    mov [rbx + IXR_SRV_CAPABILITIES], r12
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:405
; ZVal* IXR_Server_getCapabilities(IXR_Server *self, ZVal *args)
global IXR_Server_getCapabilities
IXR_Server_getCapabilities:
    sub rsp, 8
    mov rdi, [rdi + IXR_SRV_CAPABILITIES]
    call zval_array
    add rsp, 8
    ret

; source: wp-includes/class-IXR.php:408
; void IXR_Server_setCallbacks(IXR_Server *self)
global IXR_Server_setCallbacks
IXR_Server_setCallbacks:
    push rbx
    mov rbx, rdi
    mov rax, [rbx + IXR_SRV_CALLBACKS]
    test rax, rax
    jnz .have_cb
    call arr_new
    mov [rbx + IXR_SRV_CALLBACKS], rax
.have_cb:
    lea rdi, [IXR_Server_getCapabilities]
    call zval_int
    mov rdi, [rbx + IXR_SRV_CALLBACKS]
    lea rsi, [k_sys_getCaps]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [IXR_Server_listMethods]
    call zval_int
    mov rdi, [rbx + IXR_SRV_CALLBACKS]
    lea rsi, [k_sys_listMethods]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [IXR_Server_multiCall]
    call zval_int
    mov rdi, [rbx + IXR_SRV_CALLBACKS]
    lea rsi, [k_sys_multicall]
    mov rdx, rax
    call arr_set_cstr

    pop rbx
    ret

; source: wp-includes/class-IXR.php:413
; ZVal* IXR_Server_listMethods(IXR_Server *self, ZVal *args)
global IXR_Server_listMethods
IXR_Server_listMethods:
    sub rsp, 8
    mov rdi, [rdi + IXR_SRV_CALLBACKS]
    call arr_keys
    mov rdi, rax
    xor esi, esi
    call arr_reverse
    mov rdi, rax
    call zval_array
    add rsp, 8
    ret

; source: wp-includes/class-IXR.php:385
; int64_t IXR_Server_hasMethod(IXR_Server *self, Str *method)
global IXR_Server_hasMethod
IXR_Server_hasMethod:
    test rdi, rdi
    jz .no
    test rsi, rsi
    jz .no
    mov rdi, [rdi + IXR_SRV_CALLBACKS]
    test rdi, rdi
    jz .no
    jmp arr_key_exists_str
.no:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:334
; ZVal* IXR_Server_call(IXR_Server *self, Str *methodname, PhpArray *args)
global IXR_Server_call
IXR_Server_call:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi                ; self
    mov r12, rsi                ; methodname
    mov r13, rdx                ; args PhpArray*

    mov rdi, rbx
    mov rsi, r12
    call IXR_Server_hasMethod
    test rax, rax
    jnz .found

    ; Not found: IXR_Error(-32601, 'server error. requested method ' . $methodname . ' does not exist.')
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_err_no_meth_1]
    call buf_append_cstr
    test r12, r12
    jz .nf2
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
.nf2:
    mov rdi, rsp
    lea rsi, [s_err_no_meth_2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, -32601
    mov rsi, rax
    call IXR_Error_new
    jmp .done

.found:
    mov rdi, [rbx + IXR_SRV_CALLBACKS]
    mov rsi, r12
    call arr_get_str
    mov r14, [rax + ZVAL_VAL]   ; fn ptr

    ; if (count($args) == 1) $args = $args[0];
    test r13, r13
    jnz .have_args
    call arr_new
    mov r13, rax
.have_args:
    mov rdi, r13
    call arr_count
    cmp rax, 1
    jne .pass_arr
    mov rdi, r13
    xor esi, esi
    call arr_get_int
    mov rsi, rax
    jmp .invoke
.pass_arr:
    mov rdi, r13
    call zval_array
    mov rsi, rax
.invoke:
    mov rdi, rbx
    call r14

.done:
    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:418
; ZVal* IXR_Server_multiCall(IXR_Server *self, ZVal *methodcalls)
; [PATCHED: requires array, caps at 20 calls, aborts batch on 401/403 fault]
global IXR_Server_multiCall
IXR_Server_multiCall:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; self
    mov r12, rsi                ; methodcalls ZVal*

    ; if (!is_array($methodcalls))
    test r12, r12
    jz .invalid
    cmp qword [r12 + ZVAL_TYPE], Z_ARRAY
    jne .invalid
    mov r12, [r12 + ZVAL_VAL]
    test r12, r12
    jz .invalid

    ; if (count($methodcalls) > 20)
    mov rdi, r12
    call arr_count
    cmp rax, 20
    ja .too_many

    call arr_new
    mov r13, rax                ; $return = array()
    mov r14, [r12 + ARR_HEAD]

.loop:
    test r14, r14
    jz .ret_arr
    mov rax, [r14 + ENTRY_VAL]
    test rax, rax
    jz .next
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .next
    mov r15, [rax + ZVAL_VAL]   ; $call struct

    ; $method = $call['methodName']; $params = $call['params'];
    mov rdi, r15
    lea rsi, [k_methodName]
    call a6_arr_get_str
    push rax                    ; save method Str*

    mov rdi, r15
    lea rsi, [k_params]
    call arr_get_cstr
    xor edx, edx
    test rax, rax
    jz .got_params
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .got_params
    mov rdx, [rax + ZVAL_VAL]
.got_params:
    pop rsi                     ; method Str*
    push rsi
    push rdx                    ; params PhpArray*

    ; if ($method == 'system.multicall') -> recursive forbidden
    lea rdi, [k_sys_multicall]
    call str_from_cstr
    mov rdi, [rsp + 8]
    mov rsi, rax
    call str_eq
    pop rdx                     ; params
    pop rsi                     ; method
    test eax, eax
    jz .do_call

    lea rdi, [s_err_mc_recur]
    call str_from_cstr
    mov rdi, -32600
    mov rsi, rax
    call IXR_Error_new
    jmp .handle_res

.do_call:
    mov rdi, rbx
    call IXR_Server_call

.handle_res:
    mov r15, rax                ; $result ZVal*
    mov rdi, r15
    call IXR_Error_is_error
    test eax, eax
    jz .wrap_ok

    ; Fault entry: array('faultCode' => $result->code, 'faultString' => $result->message)
    call arr_new
    push rax                    ; fault struct
    mov rdi, [r15 + ZVAL_VAL]
    lea rsi, [k_code]
    call a6_arr_get_int
    push rax                    ; save faultCode
    mov rdi, rax
    call zval_int
    mov rdi, [rsp + 8]
    lea rsi, [k_faultCode]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [r15 + ZVAL_VAL]
    lea rsi, [k_message]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp + 8]
    lea rsi, [k_faultString]
    mov rdx, rax
    call arr_set_cstr

    pop r15                     ; faultCode
    pop rdi                     ; fault struct
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push

    ; PATCHED: if ($result->code == 403 || $result->code == 401) break;
    cmp r15, 403
    je .ret_arr
    cmp r15, 401
    je .ret_arr
    jmp .next

.wrap_ok:
    call arr_new
    push rax
    mov rdi, rax
    mov rsi, r15
    call arr_push
    pop rdi
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push

.next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.ret_arr:
    mov rdi, r13
    call zval_array
    jmp .done

.invalid:
    lea rdi, [s_err_mc_inval]
    call str_from_cstr
    mov rdi, -32600
    mov rsi, rax
    call IXR_Error_new
    jmp .done

.too_many:
    lea rdi, [s_err_mc_many]
    call str_from_cstr
    mov rdi, -32600
    mov rsi, rax
    call IXR_Error_new

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:287 (init without auto-serve)
; IXR_Server* IXR_Server_init(PhpArray *callbacks)
global IXR_Server_init
IXR_Server_init:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    mov rdi, IXR_SRV_SIZE
    call req_calloc
    mov rbx, rax
    mov rdi, rbx
    call IXR_Server_setCapabilities
    test r12, r12
    jz .no_cb
    mov rdi, r12
    call arr_clone
    mov [rbx + IXR_SRV_CALLBACKS], rax
    mov [rbx + IXR_SRV_METHODS], r12
.no_cb:
    mov rdi, rbx
    call IXR_Server_setCallbacks
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:287
; IXR_Server* IXR_Server_new(PhpArray *callbacks, Str *data_or_null)
global IXR_Server_new
IXR_Server_new:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    call IXR_Server_init
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call IXR_Server_serve
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; Str* IXR_Server_process(IXR_Server *self, Str *data)
; Parses XML-RPC request, executes method, returns response XML body (without <?xml prolog)
global IXR_Server_process
IXR_Server_process:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi                ; self
    mov r12, rsi                ; data Str*

    mov rdi, r12
    call IXR_Message_new
    mov [rbx + IXR_SRV_MESSAGE], rax
    mov rdi, rax
    call IXR_Message_parse
    test rax, rax
    jnz .parsed

    ; Parse error -32700
    lea rdi, [s_err_parse]
    call str_from_cstr
    mov rdi, -32700
    mov rsi, rax
    call IXR_Error_new
    mov rdi, rax
    call IXR_Error_getXml
    jmp .done

.parsed:
    mov r12, [rbx + IXR_SRV_MESSAGE]
    mov r13, [r12 + IXR_MSG_TYPE]
    test r13, r13
    jz .not_mc
    lea rdi, [s_tag_methodCall]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_call

.not_mc:
    lea rdi, [s_err_not_mc]
    call str_from_cstr
    mov rdi, -32600
    mov rsi, rax
    call IXR_Error_new
    mov rdi, rax
    call IXR_Error_getXml
    jmp .done

.do_call:
    mov rdi, rbx
    mov rsi, [r12 + IXR_MSG_METHOD_NAME]
    mov rdx, [r12 + IXR_MSG_PARAMS]
    call IXR_Server_call
    mov r13, rax

    mov rdi, r13
    call IXR_Error_is_error
    test eax, eax
    jz .encode_ok

    mov rdi, r13
    call IXR_Error_getXml
    jmp .done

.encode_ok:
    mov rdi, r13
    xor esi, esi
    call IXR_Value_new
    mov rdi, rax
    call IXR_Value_getXml
    mov r13, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_resp_xml_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_resp_xml_2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str

.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:295
; void IXR_Server_serve(IXR_Server *self, Str *data_or_null)
global IXR_Server_serve
IXR_Server_serve:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    test r12, r12
    jnz .have_data
    mov rdi, [g_SERVER]
    lea rsi, [k_http_raw_post]
    call a6_arr_get_str
    mov r12, rax
.have_data:
    cmp qword [r12 + STR_LEN], 0
    jne .process
    lea rdi, [s_post_only]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort
.process:
    mov rdi, rbx
    mov rsi, r12
    call IXR_Server_process
    mov rdi, rbx
    mov rsi, rax
    call IXR_Server_output
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:368
; void IXR_Server_error(IXR_Server *self, ZVal *err_or_code, Str *msg_or_null)
global IXR_Server_error
IXR_Server_error:
    push rbx
    mov rbx, rdi
    test rdx, rdx
    jz .is_obj
    mov rdi, rsi
    mov rsi, rdx
    call IXR_Error_new
    mov rsi, rax
.is_obj:
    mov rdi, rsi
    call IXR_Error_getXml
    mov rdi, rbx
    mov rsi, rax
    call IXR_Server_output
    pop rbx
    ret

; source: wp-includes/class-IXR.php:375
; void IXR_Server_output(IXR_Server *self, Str *xml)
global IXR_Server_output
IXR_Server_output:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rsi

    ; $xml = '<?xml version="1.0"?>' . "\n" . $xml;
    lea rdi, [s_xml_prolog]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov r12, rax

    ; header('Connection: close');
    lea rdi, [s_hdr_conn_close]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; header('Content-Length: ' . strlen($xml));
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_hdr_cl_pfx]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [r12 + STR_LEN]
    call buf_append_u64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; header('Content-Type: text/xml');
    lea rdi, [s_hdr_ct_xml]
    call str_from_cstr
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; header('Date: ' . date('r'));
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_hdr_date_pfx]
    call buf_append_cstr
    call rt_time
    mov rbx, rax
    lea rdi, [s_fmt_r]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call rt_date
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    mov rdi, r12
    call http_echo
    xor edi, edi
    call wp_die_abort

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; class IXR_Request
; ============================================================================

; source: wp-includes/class-IXR.php:455
; IXR_Request* IXR_Request_new(Str *method, PhpArray *args)
global IXR_Request_new
IXR_Request_new:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, BUF_SIZE + 8
    mov r12, rdi                ; method
    mov r13, rsi                ; args
    mov rdi, IXR_REQ_SIZE
    call req_calloc
    mov rbx, rax
    mov [rbx + IXR_REQ_METHOD], r12
    mov [rbx + IXR_REQ_ARGS], r13

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_req_xml_1]
    call buf_append_cstr
    test r12, r12
    jz .m2
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
.m2:
    mov rdi, rsp
    lea rsi, [s_req_xml_2]
    call buf_append_cstr

    test r13, r13
    jz .end_p
    mov r14, [r13 + ARR_HEAD]
.p_loop:
    test r14, r14
    jz .end_p
    mov rdi, rsp
    lea rsi, [s_req_param_o]
    call buf_append_cstr
    mov rdi, [r14 + ENTRY_VAL]
    xor esi, esi
    call IXR_Value_new
    mov rdi, rax
    call IXR_Value_getXml
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_req_param_c]
    call buf_append_cstr
    mov r14, [r14 + ENTRY_NEXT]
    jmp .p_loop
.end_p:
    mov rdi, rsp
    lea rsi, [s_req_xml_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov [rbx + IXR_REQ_XML], rax
    mov rax, rbx

    add rsp, BUF_SIZE + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:473
global IXR_Request_getLength
IXR_Request_getLength:
    mov rax, [rdi + IXR_REQ_XML]
    mov rax, [rax + STR_LEN]
    ret

; source: wp-includes/class-IXR.php:476
global IXR_Request_getXml
IXR_Request_getXml:
    mov rax, [rdi + IXR_REQ_XML]
    ret

; ============================================================================
; class IXR_Client
; ============================================================================

; source: wp-includes/class-IXR.php:494
; IXR_Client* IXR_Client_new(Str *server, Str *path, int64_t port, int64_t timeout, Str *vendor)
global IXR_Client_new
IXR_Client_new:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; server
    mov r13, rsi                ; path
    mov r14, rdx                ; port
    mov r15, rcx                ; timeout
    push r8                     ; vendor
    mov rdi, IXR_CLI_SIZE
    call req_calloc
    mov rbx, rax
    pop qword [rbx + IXR_CLI_VENDOR]
    test r15, r15
    jnz .ok_to
    mov r15, 30
.ok_to:
    mov [rbx + IXR_CLI_TIMEOUT], r15

    test r13, r13
    jz .from_url
    cmp qword [r13 + STR_LEN], 0
    je .from_url

    mov [rbx + IXR_CLI_SERVER], r12
    mov [rbx + IXR_CLI_PATH], r13
    test r14, r14
    jnz .set_port
    mov r14, 80
.set_port:
    mov [rbx + IXR_CLI_PORT], r14
    jmp .set_ua

.from_url:
    mov rdi, r12
    call parse_url
    mov r12, rax
    mov rdi, r12
    lea rsi, [k_host]
    call a6_arr_get_str
    mov [rbx + IXR_CLI_SERVER], rax
    mov rdi, r12
    lea rsi, [k_port]
    call a6_arr_get_int
    test rax, rax
    jnz .url_port
    mov rax, 80
.url_port:
    mov [rbx + IXR_CLI_PORT], rax
    mov rdi, r12
    lea rsi, [k_path]
    call a6_arr_get_str
    cmp qword [rax + STR_LEN], 0
    jne .url_path
    lea rdi, [s_slash]
    call str_from_cstr
.url_path:
    mov [rbx + IXR_CLI_PATH], rax

.set_ua:
    lea rdi, [s_default_ua]
    call str_from_cstr
    mov [rbx + IXR_CLI_USERAGENT], rax
    mov rax, rbx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:513
; int64_t IXR_Client_query(IXR_Client *self, Str *method, PhpArray *args)
; [PATCHED: strips \r and \n from path, server, useragent]
global IXR_Client_query
IXR_Client_query:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE * 2 + 16  ; [rsp]=req_buf(32B), [rsp+32]=resp_buf(32B), [rsp+64]=gotFirst, [rsp+72]=gettingHdrs
    mov rbx, rdi                ; self

    mov rdi, rsi
    mov rsi, rdx
    call IXR_Request_new
    mov r12, rax                ; IXR_Request*

    ; Build HTTP/1.0 POST request with CRLF-stripped headers
    mov rdi, rsp
    mov rsi, 512
    call buf_init
    mov rdi, rsp
    lea rsi, [s_http_post]
    call buf_append_cstr
    mov rdi, [rbx + IXR_CLI_PATH]
    call _strip_crlf
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_http_10]
    call buf_append_cstr
    mov rdi, [rbx + IXR_CLI_SERVER]
    call _strip_crlf
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_http_ct]
    call buf_append_cstr
    mov rdi, [rbx + IXR_CLI_USERAGENT]
    call _strip_crlf
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_http_cl]
    call buf_append_cstr
    mov rdi, r12
    call IXR_Request_getLength
    mov rdi, rsp
    mov rsi, rax
    call buf_append_u64
    mov rdi, rsp
    lea rsi, [s_crlf2]
    call buf_append_cstr
    mov rdi, r12
    call IXR_Request_getXml
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r13, rax                ; full request Str*

    ; Resolve and connect
    mov rdi, [rbx + IXR_CLI_SERVER]
    call a6_resolve_ipv4
    test eax, eax
    jz .err_sock
    mov edi, eax
    mov rsi, [rbx + IXR_CLI_PORT]
    call tcp_connect_ipv4
    test rax, rax
    js .err_sock
    mov r14, rax                ; fd

    mov rdi, r14
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    call sys_write_all

    ; Read response line-by-line
    lea rdi, [rsp + 32]
    mov rsi, 512
    call buf_init
    mov qword [rsp + 64], 0     ; gotFirstLine = 0
    mov qword [rsp + 72], 1     ; gettingHeaders = 1

.rd_loop:
    mov rdi, r14
    mov rsi, 4096
    call a6_sock_read_line
    test rax, rax
    jz .rd_done
    mov r15, rax                ; line Str*

    cmp qword [rsp + 64], 0
    jne .chk_hdr
    ; First line must contain '200'
    lea rdi, [s_200]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .err_not200
    mov qword [rsp + 64], 1
.chk_hdr:
    mov rdi, r15
    xor esi, esi
    call str_trim
    mov r15, rax
    cmp qword [r15 + STR_LEN], 0
    jne .chk_body
    mov qword [rsp + 72], 0
.chk_body:
    cmp qword [rsp + 72], 0
    jne .rd_loop
    lea rdi, [rsp + 32]
    mov rsi, r15
    call buf_append_str
    lea rdi, [rsp + 32]
    mov esi, 10
    call buf_append_byte
    jmp .rd_loop

.rd_done:
    mov rdi, r14
    call sys_close

    lea rdi, [rsp + 32]
    call buf_to_str
    mov rdi, rax
    call IXR_Message_new
    mov [rbx + IXR_CLI_MESSAGE], rax
    mov rdi, rax
    call IXR_Message_parse
    test rax, rax
    jz .err_parse

    mov r12, [rbx + IXR_CLI_MESSAGE]
    mov r13, [r12 + IXR_MSG_TYPE]
    test r13, r13
    jz .ret_ok
    lea rdi, [s_tag_fault]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .ret_ok

    mov rdi, [r12 + IXR_MSG_FAULT_CODE]
    mov rsi, [r12 + IXR_MSG_FAULT_STR]
    call IXR_Error_new
    mov [rbx + IXR_CLI_ERROR], rax
    jmp .ret_fail

.ret_ok:
    mov eax, 1
    jmp .done

.err_not200:
    mov rdi, r14
    call sys_close
    lea rdi, [s_err_http200]
    call str_from_cstr
    mov rdi, -32300
    mov rsi, rax
    call IXR_Error_new
    mov [rbx + IXR_CLI_ERROR], rax
    jmp .ret_fail

.err_sock:
    lea rdi, [s_err_sock]
    call str_from_cstr
    mov rdi, -32300
    mov rsi, rax
    call IXR_Error_new
    mov [rbx + IXR_CLI_ERROR], rax
    jmp .ret_fail

.err_parse:
    lea rdi, [s_err_parse]
    call str_from_cstr
    mov rdi, -32700
    mov rsi, rax
    call IXR_Error_new
    mov [rbx + IXR_CLI_ERROR], rax

.ret_fail:
    xor eax, eax
.done:
    add rsp, BUF_SIZE * 2 + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:577
global IXR_Client_getResponse
IXR_Client_getResponse:
    mov rax, [rdi + IXR_CLI_MESSAGE]
    test rax, rax
    jz .null
    mov rdi, [rax + IXR_MSG_PARAMS]
    xor esi, esi
    jmp arr_get_int
.null:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:581
global IXR_Client_isError
IXR_Client_isError:
    mov rdi, [rdi + IXR_CLI_ERROR]
    jmp IXR_Error_is_error

; source: wp-includes/class-IXR.php:584
global IXR_Client_getErrorCode
IXR_Client_getErrorCode:
    mov rax, [rdi + IXR_CLI_ERROR]
    test rax, rax
    jz .z
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [k_code]
    jmp a6_arr_get_int
.z:
    xor eax, eax
    ret

; source: wp-includes/class-IXR.php:587
global IXR_Client_getErrorMessage
IXR_Client_getErrorMessage:
    mov rax, [rdi + IXR_CLI_ERROR]
    test rax, rax
    jz .e
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [k_message]
    jmp a6_arr_get_str
.e:
    jmp str_empty

; ============================================================================
; class IXR_IntrospectionServer & IXR_ClientMulticall
; ============================================================================

; source: wp-includes/class-IXR.php:686
global IXR_IntrospectionServer_new
IXR_IntrospectionServer_new:
    push rbx
    push r12
    sub rsp, 8
    xor edi, edi
    call IXR_Server_init
    mov rbx, rax
    call arr_new
    mov [rbx + IXR_SRV_SIGNATURES], rax
    call arr_new
    mov [rbx + IXR_SRV_HELP], rax
    ; Add introspection capability
    call arr_new
    mov r12, rax
    lea rdi, [s_spec_intro]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_specUrl]
    mov rdx, rax
    call arr_set_cstr
    mov edi, 1
    call zval_int
    mov rdi, r12
    lea rsi, [k_specVersion]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r12
    call zval_array
    mov rdi, [rbx + IXR_SRV_CAPABILITIES]
    lea rsi, [k_introspection]
    mov rdx, rax
    call arr_set_cstr
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:830
global IXR_ClientMulticall_new
IXR_ClientMulticall_new:
    push rbx
    mov rcx, 30
    xor r8d, r8d
    call IXR_Client_new
    mov rbx, rax
    lea rdi, [s_mc_ua]
    call str_from_cstr
    mov [rbx + IXR_CLI_USERAGENT], rax
    call arr_new
    mov [rbx + IXR_CLI_CALLS], rax
    mov rax, rbx
    pop rbx
    ret

; source: wp-includes/class-IXR.php:834
global IXR_ClientMulticall_addCall
IXR_ClientMulticall_addCall:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; self
    mov r12, rsi                ; methodName
    mov r13, rdx                ; args PhpArray*
    call arr_new
    push rax
    mov rdi, r12
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_methodName]
    mov rdx, rax
    call arr_set_cstr
    test r13, r13
    jnz .hp
    call arr_new
    mov r13, rax
.hp:
    mov rdi, r13
    call zval_array
    mov rdi, [rsp]
    lea rsi, [k_params]
    mov rdx, rax
    call arr_set_cstr
    pop rdi
    call zval_array
    mov rdi, [rbx + IXR_CLI_CALLS]
    mov rsi, rax
    call arr_push
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-IXR.php:843
global IXR_ClientMulticall_query
IXR_ClientMulticall_query:
    push rbx
    mov rbx, rdi
    call arr_new
    push rax
    mov rdi, [rbx + IXR_CLI_CALLS]
    call zval_array
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    lea rdi, [k_sys_multicall]
    call str_from_cstr
    pop rdx                     ; args = array($this->calls)
    mov rsi, rax
    mov rdi, rbx
    call IXR_Client_query
    pop rbx
    ret
