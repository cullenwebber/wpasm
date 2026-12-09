; ============================================================================
; src/wp-includes/class-pop3.asm — RFC 1939 POP3 Client Class
; Ported from reference/wp-patched/wp-includes/class-pop3.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_POP3
%include "a6_internal.inc"

section .rodata
s_crlf:             db 13, 10, 0
s_cr:               db 13, 0
s_lf:               db 10, 0
s_space:            db " ", 0
s_dot_crlf:         db "^\.", 13, 10, 0
s_dot_start:        db "^\.", 0
s_plus_ok:          db "^\+OK", 0
s_cmd_noop:         db "NOOP", 0
s_cmd_user:         db "USER ", 0
s_cmd_pass:         db "PASS ", 0
s_cmd_apop:         db "APOP ", 0
s_cmd_top:          db "TOP ", 0
s_cmd_list:         db "LIST", 0
s_cmd_list_sp:      db "LIST ", 0
s_cmd_retr:         db "RETR ", 0
s_cmd_stat:         db "STAT", 0
s_cmd_rset:         db "RSET", 0
s_cmd_quit:         db "QUIT", 0
s_cmd_uidl:         db "UIDL", 0
s_cmd_uidl_sp:      db "UIDL ", 0
s_cmd_dele:         db "DELE ", 0
s_count:            db "count", 0
s_array:            db "array", 0
s_deleted:          db "deleted", 0
s_zero:             db "0", 0

e_conn_nosrv:       db "POP3 connect: No server specified", 0
e_conn_dns:         db "POP3 connect: Error [0] [Success]", 0
e_conn_sock:        db "POP3 connect: Error [-1] [socket error]", 0
e_conn_err:         db "POP3 connect: Error [", 0
e_conn_rfc:         db "POP3: premature NOOP OK, NOT an RFC 1939 Compliant server", 0
e_noop_nc:          db "POP3 noop: No connection to server", 0
e_user_no:          db "POP3 user: no login ID submitted", 0
e_user_nc:          db "POP3 user: connection not established", 0
e_user_err:         db "POP3 user: Error [", 0
e_pass_no:          db "POP3 pass: No password submitted", 0
e_pass_nc:          db "POP3 pass: connection not established", 0
e_pass_fail:        db "POP3 pass: authentication failed [", 0
e_pass_rfc:         db "POP3 pass: NOOP failed. Server not RFC 1939 compliant", 0
e_apop_nc:          db "POP3 apop: No connection to server", 0
e_apop_nolog:       db "POP3 apop: No login ID submitted", 0
e_apop_nopw:        db "POP3 apop: No password submitted", 0
e_apop_noban:       db "POP3 apop: No server banner - abort", 0
e_apop_fail:        db "POP3 apop: apop authentication failed - abort", 0
e_apop_rfc:         db "POP3 apop: NOOP failed. Server not RFC 1939 compliant", 0
e_login_nc:         db "POP3 login: No connection to server", 0
e_top_nc:           db "POP3 top: No connection to server", 0
e_top_err:          db "POP3 top: Error [", 0
e_list_nc:          db "POP3 pop_list: No connection to server", 0
e_list_err:         db "POP3 pop_list: Error [", 0
e_list_prem:        db "POP3 pop_list: Premature end of list", 0
e_get_nc:           db "POP3 get: No connection to server", 0
e_get_err:          db "POP3 get: Error [", 0
e_last_nc:          db "POP3 last: No connection to server", 0
e_last_err:         db "POP3 last: Error [", 0
e_reset_nc:         db "POP3 reset: No connection to server", 0
e_reset_err:        db "POP3 reset: Error [", 0
e_cmd_nc:           db "POP3 send_cmd: No connection to server", 0
e_cmd_empty:        db "POP3 send_cmd: Empty command string", 0
e_quit_nc:          db "POP3 quit: connection does not exist", 0
e_uidl_nc:          db "POP3 uidl: No connection to server", 0
e_uidl_err:         db "POP3 uidl: Error [", 0
e_del_nc:           db "POP3 delete: No connection to server", 0
e_del_no:           db "POP3 delete: No msg number submitted", 0
e_del_fail:         db "POP3 delete: Command failed [", 0

section .text

; Helper: _pop3_set_err_reply(POP3 *self, const char *pfx_cstr, Str *reply)
_pop3_set_err_reply:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi
    mov r12, rdx
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    call buf_append_cstr        ; rsi already has pfx_cstr
    test r12, r12
    jz .cl
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
.cl:
    mov rdi, rsp
    mov esi, ']'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov [rbx + POP3_ERROR], rax
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; Helper: _pop3_write_line(int64_t fd, Str *cmd) -> 0/-1
_pop3_write_line:
    push rbx
    sub rsp, BUF_SIZE
    mov rbx, rdi
    push rsi
    mov rdi, rsp
    add rdi, 8
    mov rsi, 128
    call buf_init
    pop rsi
    mov rdi, rsp
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_crlf]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rbx
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_all
    add rsp, BUF_SIZE
    pop rbx
    ret

; ============================================================================
; source: wp-includes/class-pop3.php:50
; POP3* POP3_new(Str *server_or_null, int64_t timeout)
; ============================================================================
global POP3_new
POP3_new:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; server
    mov r13, rsi                ; timeout
    mov rdi, POP3_SIZE
    call req_calloc
    mov rbx, rax

    call str_empty
    mov [rbx + POP3_ERROR], rax
    mov [rbx + POP3_MAILSERVER], rax
    mov [rbx + POP3_BANNER], rax
    mov qword [rbx + POP3_TIMEOUT], 60
    mov qword [rbx + POP3_COUNT], -1
    mov qword [rbx + POP3_BUFFER], 512
    mov qword [rbx + POP3_FP], -1
    mov qword [rbx + POP3_RFC1939], 1

    test r12, r12
    jz .chk_to
    cmp qword [r12 + STR_LEN], 0
    je .chk_to
    mov [rbx + POP3_MAILSERVER], r12
.chk_to:
    test r13, r13
    jz .ret
    mov [rbx + POP3_TIMEOUT], r13
.ret:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:67
global POP3_update_timer
POP3_update_timer:
    mov eax, 1
    ret

; source: wp-includes/class-pop3.php:631
global POP3_is_ok
POP3_is_ok:
    push rbx
    mov rbx, rsi
    test rbx, rbx
    jz .no
    cmp qword [rbx + STR_LEN], 0
    je .no
    lea rdi, [s_plus_ok]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call ereg_match
    pop rbx
    ret
.no:
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/class-pop3.php:640
global POP3_strip_clf
POP3_strip_clf:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi
    test rbx, rbx
    jz .empty
    cmp qword [rbx + STR_LEN], 0
    je .ret_rbx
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
    jmp .done
.empty:
    call str_empty
    jmp .done
.ret_rbx:
    mov rax, rbx
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:652
global POP3_parse_banner
POP3_parse_banner:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi                ; self
    mov r12, rsi                ; server_text

    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    mov esi, '<'
    call buf_append_byte

    test r12, r12
    jz .finish
    mov r13, [r12 + STR_PTR]
    mov r14, [r12 + STR_LEN]
    xor r15d, r15d              ; pos
    mov edx, 1                  ; outside = true
.loop:
    cmp r15, r14
    jae .finish
    movzx eax, byte [r13 + r15]
    cmp al, '<'
    je .set_in
    cmp al, '>'
    je .set_out
    test edx, edx
    jnz .next
    push rdx
    mov rdi, rsp
    add rdi, 8
    mov esi, eax
    call buf_append_byte
    pop rdx
    jmp .next
.set_in:
    xor edx, edx
    jmp .next
.set_out:
    mov edx, 1
.next:
    inc r15
    jmp .loop

.finish:
    mov rdi, rsp
    mov esi, '>'
    call buf_append_byte
    mov rdi, rsp
    call buf_to_str
    mov rdi, rbx
    mov rsi, rax
    call POP3_strip_clf
    add rsp, BUF_SIZE + 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:72
; int64_t POP3_connect(POP3 *self, Str *server, int64_t port)
global POP3_connect
POP3_connect:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; self
    mov r12, rsi                ; server
    mov r13, rdx                ; port
    test r13, r13
    jnz .ok_port
    mov r13, 110
.ok_port:
    ; Override with MAILSERVER if non-empty
    mov rax, [rbx + POP3_MAILSERVER]
    test rax, rax
    jz .chk_srv
    cmp qword [rax + STR_LEN], 0
    je .chk_srv
    mov r12, rax
.chk_srv:
    test r12, r12
    jz .no_srv
    cmp qword [r12 + STR_LEN], 0
    je .no_srv

    mov rdi, r12
    call a6_resolve_ipv4
    test eax, eax
    jz .dns_fail
    mov edi, eax
    mov rsi, r13
    call tcp_connect_ipv4
    test rax, rax
    js .sock_fail
    mov r12, rax                ; fd

    mov rdi, r12
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    mov rdi, rbx
    mov rsi, rax
    call POP3_strip_clf
    mov r13, rax                ; reply

    mov rdi, rbx
    mov rsi, r13
    call POP3_is_ok
    test eax, eax
    jnz .conn_ok

    mov rdi, r12
    call sys_close
    mov qword [rbx + POP3_FP], -1
    mov rdi, rbx
    lea rsi, [e_conn_err]
    mov rdx, r13
    call _pop3_set_err_reply
    xor eax, eax
    jmp .done

.conn_ok:
    mov [rbx + POP3_FP], r12
    mov rdi, rbx
    mov rsi, r13
    call POP3_parse_banner
    mov [rbx + POP3_BANNER], rax

    mov rdi, rbx
    call POP3_noop
    mov [rbx + POP3_RFC1939], rax
    test rax, rax
    jz .ret_true
    lea rdi, [e_conn_rfc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rdi, rbx
    call POP3_quit
    xor eax, eax
    jmp .done

.ret_true:
    mov eax, 1
    jmp .done

.no_srv:
    lea rdi, [e_conn_nosrv]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov qword [rbx + POP3_FP], -1
    xor eax, eax
    jmp .done

.dns_fail:
    lea rdi, [e_conn_dns]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov qword [rbx + POP3_FP], -1
    xor eax, eax
    jmp .done

.sock_fail:
    lea rdi, [e_conn_sock]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov qword [rbx + POP3_FP], -1
    xor eax, eax

.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:462
; Str* POP3_send_cmd(POP3 *self, Str *cmd)
global POP3_send_cmd
POP3_send_cmd:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    cmp qword [rbx + POP3_FP], 0
    jl .no_conn
    test r12, r12
    jz .empty_cmd
    cmp qword [r12 + STR_LEN], 0
    je .empty_cmd

    mov rdi, [rbx + POP3_FP]
    mov rsi, r12
    call _pop3_write_line

    mov rdi, [rbx + POP3_FP]
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    mov rdi, rbx
    mov rsi, rax
    call POP3_strip_clf
    jmp .done

.no_conn:
    lea rdi, [e_cmd_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
    jmp .done
.empty_cmd:
    lea rdi, [e_cmd_empty]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    call str_empty
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:117
global POP3_noop
POP3_noop:
    push rbx
    mov rbx, rdi
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    lea rdi, [s_cmd_noop]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov rdi, rbx
    mov rsi, rax
    call POP3_is_ok
    pop rbx
    ret
.nc:
    lea rdi, [e_noop_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/class-pop3.php:129
global POP3_user
POP3_user:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    test r12, r12
    jz .no_u
    cmp qword [r12 + STR_LEN], 0
    je .no_u
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    lea rdi, [s_cmd_user]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jnz .ok
    mov rdi, rbx
    lea rsi, [e_user_err]
    mov rdx, r12
    call _pop3_set_err_reply
    xor eax, eax
    jmp .done
.ok:
    mov eax, 1
    jmp .done
.no_u:
    lea rdi, [e_user_no]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
    jmp .done
.nc:
    lea rdi, [e_user_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:148
; int64_t POP3_pass(POP3 *self, Str *pass) -> count (>=0) or -1 on error
global POP3_pass
POP3_pass:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    test r12, r12
    jz .no_p
    cmp qword [r12 + STR_LEN], 0
    je .no_p
    cmp qword [rbx + POP3_FP], 0
    jl .nc

    lea rdi, [s_cmd_pass]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jnz .authed

    mov rdi, rbx
    lea rsi, [e_pass_fail]
    mov rdx, r12
    call _pop3_set_err_reply
    mov rdi, rbx
    call POP3_quit
    mov rax, -1
    jmp .done

.authed:
    lea rdi, [s_count]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_last
    mov rdi, rax
    call zval_to_int
    mov r12, rax                ; count
    mov [rbx + POP3_COUNT], r12

    mov rdi, rbx
    call POP3_noop
    mov [rbx + POP3_RFC1939], rax
    test rax, rax
    jnz .ret_cnt

    lea rdi, [e_pass_rfc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rdi, rbx
    call POP3_quit
    mov rax, -1
    jmp .done

.ret_cnt:
    mov rax, r12
    jmp .done
.no_p:
    lea rdi, [e_pass_no]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rax, -1
    jmp .done
.nc:
    lea rdi, [e_pass_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rax, -1
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:179
global POP3_apop
POP3_apop:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi                ; login
    mov r13, rdx                ; pass
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    cmp qword [rbx + POP3_ALLOWAPOP], 0
    je .fallback
    test r12, r12
    jz .nolog
    cmp qword [r12 + STR_LEN], 0
    je .nolog
    test r13, r13
    jz .nopw
    cmp qword [r13 + STR_LEN], 0
    je .nopw
    mov rax, [rbx + POP3_BANNER]
    test rax, rax
    jz .noban
    cmp qword [rax + STR_LEN], 0
    je .noban

    ; md5(banner . pass)
    mov rdi, rax
    mov rsi, r13
    call str_concat
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    push rax
    lea rdi, [s_cmd_apop]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    push rax
    lea rdi, [s_space]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    pop rsi
    mov rdi, rax
    call str_concat
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov rdi, rbx
    mov rsi, rax
    call POP3_is_ok
    test eax, eax
    jnz .ok

    lea rdi, [e_apop_fail]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    jmp .fallback

.ok:
    lea rdi, [s_count]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_last
    mov rdi, rax
    call zval_to_int
    mov r12, rax
    mov [rbx + POP3_COUNT], r12
    mov rdi, rbx
    call POP3_noop
    mov [rbx + POP3_RFC1939], rax
    test rax, rax
    jnz .ret_c
    lea rdi, [e_apop_rfc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rdi, rbx
    call POP3_quit
    mov rax, -1
    jmp .done
.ret_c:
    mov rax, r12
    jmp .done

.noban:
    lea rdi, [e_apop_noban]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
.fallback:
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call POP3_login
    jmp .done
.nc:
    lea rdi, [e_apop_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rax, -1
    jmp .done
.nolog:
    lea rdi, [e_apop_nolog]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rax, -1
    jmp .done
.nopw:
    lea rdi, [e_apop_nopw]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rax, -1
.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:229
; int64_t POP3_login(POP3 *self, Str *login, Str *pass) -> count (0 on failure/empty)
global POP3_login
POP3_login:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rdx
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    call POP3_user
    test eax, eax
    jz .fail
    mov rdi, rbx
    mov rsi, r12
    call POP3_pass
    cmp rax, 0
    jle .fail
    jmp .done
.nc:
    lea rdi, [e_login_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
.fail:
    xor eax, eax
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:253
; PhpArray* POP3_top(POP3 *self, int64_t msgNum, int64_t numLines)
global POP3_top
POP3_top:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi
    cmp qword [rbx + POP3_FP], 0
    jl .nc

    mov r12, rsi
    mov r13, rdx
    mov rdi, rsp
    mov rsi, 64
    call buf_init
    mov rdi, rsp
    lea rsi, [s_cmd_top]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jnz .read_lines
    mov rdi, rbx
    lea rsi, [e_top_err]
    mov rdx, r12
    call _pop3_set_err_reply
    xor eax, eax
    jmp .done

.read_lines:
    call arr_new
    mov r12, rax
    lea rdi, [s_dot_crlf]
    call str_from_cstr
    mov r13, rax
.loop:
    mov rdi, [rbx + POP3_FP]
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    test rax, rax
    jz .ret_arr
    push rax
    mov rdi, r13
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call ereg_match
    pop rdi
    test eax, eax
    jnz .ret_arr
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    jmp .loop

.ret_arr:
    mov rax, r12
    jmp .done
.nc:
    lea rdi, [e_top_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:295
global POP3_pop_list
POP3_pop_list:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, rsi                ; msgNum Str* or NULL
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    mov r13, [rbx + POP3_COUNT]
    cmp r13, 0
    jl .ret_false
    je .empty_box

    test r12, r12
    jz .all_list
    cmp qword [r12 + STR_LEN], 0
    je .all_list

    lea rdi, [s_cmd_list_sp]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jz .err_list
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 2
    call arr_get_int
    jmp .done

.all_list:
    lea rdi, [s_cmd_list]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jz .err_list

    call arr_new
    mov r14, rax
    mov rdi, r13
    call zval_int
    mov rdi, r14
    xor esi, esi
    mov rdx, rax
    call arr_set_int

    mov r15, 1
.lloop:
    cmp r15, r13
    jg .ret_arr
    mov rdi, [rbx + POP3_FP]
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    mov rdi, rbx
    mov rsi, rax
    call POP3_strip_clf
    mov r12, rax
    lea rdi, [s_dot_start]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    xor ecx, ecx
    call ereg_match
    test eax, eax
    jnz .premature

    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    push rax
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    cmp rax, r15
    pop rdi
    jne .is_del
    mov esi, 1
    call arr_get_int
    mov rdx, rax
    jmp .set_e
.is_del:
    lea rdi, [s_deleted]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdx, rax
.set_e:
    mov rdi, r14
    mov rsi, r15
    call arr_set_int
    inc r15
    jmp .lloop

.ret_arr:
    mov rdi, r14
    call zval_array
    jmp .done

.empty_box:
    call arr_new
    mov r14, rax
    lea rdi, [s_zero]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    push rax
    mov rdi, r14
    mov rsi, rax
    call arr_push
    pop rsi
    mov rdi, r14
    call arr_push
    mov rdi, r14
    call zval_array
    jmp .done

.premature:
    lea rdi, [e_list_prem]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    jmp .ret_false
.err_list:
    mov rdi, rbx
    lea rsi, [e_list_err]
    mov rdx, r12
    call _pop3_set_err_reply
    jmp .ret_false
.nc:
    lea rdi, [e_list_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
.ret_false:
    xor edi, edi
    call zval_bool
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:370
; PhpArray* POP3_get(POP3 *self, int64_t msgNum)
global POP3_get
POP3_get:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov r12, rsi
    cmp qword [rbx + POP3_FP], 0
    jl .nc

    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    lea rsi, [s_cmd_retr]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jnz .read_msg
    mov rdi, rbx
    lea rsi, [e_get_err]
    mov rdx, r12
    call _pop3_set_err_reply
    xor eax, eax
    jmp .done

.read_msg:
    call arr_new
    mov r12, rax
    lea rdi, [s_dot_crlf]
    call str_from_cstr
    mov r13, rax
.loop:
    mov rdi, [rbx + POP3_FP]
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    test rax, rax
    jz .ret_arr
    push rax
    mov rdi, r13
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call ereg_match
    pop rdi
    test eax, eax
    jnz .ret_arr
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    jmp .loop

.ret_arr:
    mov rax, r12
    jmp .done
.nc:
    lea rdi, [e_get_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:407
; ZVal* POP3_last(POP3 *self, Str *type_or_null)
global POP3_last
POP3_last:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    cmp qword [rbx + POP3_FP], 0
    jl .nc

    lea rdi, [s_cmd_stat]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r13, rax
    mov rdi, rbx
    mov rsi, r13
    call POP3_is_ok
    test eax, eax
    jnz .parse
    mov rdi, rbx
    lea rsi, [e_last_err]
    mov rdx, r13
    call _pop3_set_err_reply
    mov rdi, -1
    call zval_int
    jmp .done

.parse:
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov r13, rax

    test r12, r12
    jz .ret_cnt
    lea rdi, [s_count]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .ret_cnt

    ; Return array($count, $size)
    call arr_new
    mov r12, rax
    mov rdi, r13
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
    call zval_int
    mov rdi, r12
    mov rsi, rax
    call arr_push

    mov rdi, r13
    mov esi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
    call zval_int
    mov rdi, r12
    mov rsi, rax
    call arr_push

    mov rdi, r12
    call zval_array
    jmp .done

.ret_cnt:
    mov rdi, r13
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
    call zval_int
    jmp .done

.nc:
    lea rdi, [e_last_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    mov rdi, -1
    call zval_int
.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:438
global POP3_reset
POP3_reset:
    push rbx
    mov rbx, rdi
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    lea rdi, [s_cmd_rset]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    push rax
    mov rdi, rbx
    mov rsi, rax
    call POP3_is_ok
    pop rdx
    test eax, eax
    jnz .do_q
    mov rdi, rbx
    lea rsi, [e_reset_err]
    call _pop3_set_err_reply
.do_q:
    mov rdi, rbx
    call POP3_quit
    mov eax, 1
    pop rbx
    ret
.nc:
    lea rdi, [e_reset_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/class-pop3.php:499
global POP3_quit
POP3_quit:
    push rbx
    mov rbx, rdi
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    lea rdi, [s_cmd_quit]
    call str_from_cstr
    mov rdi, [rbx + POP3_FP]
    mov rsi, rax
    call _pop3_write_line
    mov rdi, [rbx + POP3_FP]
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    mov rdi, [rbx + POP3_FP]
    call sys_close
    mov qword [rbx + POP3_FP], -1
    mov eax, 1
    pop rbx
    ret
.nc:
    lea rdi, [e_quit_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/class-pop3.php:519
global POP3_popstat
POP3_popstat:
    push rbx
    mov rbx, rdi
    lea rdi, [s_array]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_last
    test rax, rax
    jz .fail
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .fail
    mov rax, [rax + ZVAL_VAL]
    pop rbx
    ret
.fail:
    xor eax, eax
    pop rbx
    ret

; source: wp-includes/class-pop3.php:534
global POP3_uidl
POP3_uidl:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, rsi
    cmp qword [rbx + POP3_FP], 0
    jl .nc

    test r12, r12
    jz .all_uidl
    cmp qword [r12 + STR_LEN], 0
    je .all_uidl

    lea rdi, [s_cmd_uidl_sp]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jz .err_u
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 2
    call arr_get_int
    jmp .done

.all_uidl:
    call arr_new
    mov r14, rax
    mov r13, [rbx + POP3_COUNT]
    mov rdi, r13
    call zval_int
    mov rdi, r14
    xor esi, esi
    mov rdx, rax
    call arr_set_int
    cmp r13, 1
    jl .ret_arr

    lea rdi, [s_cmd_uidl]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jz .err_u

    mov r15, 1
.uloop:
    mov rdi, [rbx + POP3_FP]
    mov rsi, [rbx + POP3_BUFFER]
    call a6_sock_read_line
    test rax, rax
    jz .ret_arr
    mov r12, rax
    lea rdi, [s_dot_crlf]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    xor ecx, ecx
    call ereg_match
    test eax, eax
    jnz .ret_arr

    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    push rax
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov r13, rax
    pop rdi
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rbx
    mov rsi, rax
    call POP3_strip_clf
    cmp r13, r15
    jne .u_del
    mov rdi, rax
    call zval_str
    mov rdi, r14
    mov rsi, r13
    mov rdx, rax
    call arr_set_int
    jmp .u_next
.u_del:
    lea rdi, [s_deleted]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r14
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
.u_next:
    inc r15
    jmp .uloop

.ret_arr:
    mov rdi, r14
    call zval_array
    jmp .done
.err_u:
    mov rdi, rbx
    lea rsi, [e_uidl_err]
    mov rdx, r12
    call _pop3_set_err_reply
    jmp .ret_false
.nc:
    lea rdi, [e_uidl_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
.ret_false:
    xor edi, edi
    call zval_bool
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/class-pop3.php:604
global POP3_delete
POP3_delete:
    push rbx
    push r12
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov r12, rsi
    cmp qword [rbx + POP3_FP], 0
    jl .nc
    test r12, r12
    jz .no_num

    mov rdi, rsp
    mov rsi, 32
    call buf_init
    mov rdi, rsp
    lea rsi, [s_cmd_dele]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rbx
    mov rsi, rax
    call POP3_send_cmd
    mov r12, rax
    mov rdi, rbx
    mov rsi, r12
    call POP3_is_ok
    test eax, eax
    jnz .ok
    mov rdi, rbx
    lea rsi, [e_del_fail]
    mov rdx, r12
    call _pop3_set_err_reply
    xor eax, eax
    jmp .done
.ok:
    mov eax, 1
    jmp .done
.nc:
    lea rdi, [e_del_nc]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
    jmp .done
.no_num:
    lea rdi, [e_del_no]
    call str_from_cstr
    mov [rbx + POP3_ERROR], rax
    xor eax, eax
.done:
    add rsp, BUF_SIZE
    pop r12
    pop rbx
    ret
