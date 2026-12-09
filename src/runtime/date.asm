; ============================================================================
; date.asm — Exact PHP 4.4 date(), gmdate(), mktime(), gmmktime(), time(),
;            microtime(), strtotime() with WP gmt_offset support
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern sys_time, sys_gettimeofday
extern buf_init, buf_append, buf_append_byte, buf_append_cstr, buf_append_i64, buf_append_u64, buf_to_str
extern str_new, str_empty

section .rodata
month_names:
    dq m01, m02, m03, m04, m05, m06, m07, m08, m09, m10, m11, m12
m01: db "January", 0
m02: db "February", 0
m03: db "March", 0
m04: db "April", 0
m05: db "May", 0
m06: db "June", 0
m07: db "July", 0
m08: db "August", 0
m09: db "September", 0
m10: db "October", 0
m11: db "November", 0
m12: db "December", 0

month_short:
    db "JanFebMarAprMayJunJulAugSepOctNovDec"

day_names:
    dq d0, d1, d2, d3, d4, d5, d6
d0: db "Sunday", 0
d1: db "Monday", 0
d2: db "Tuesday", 0
d3: db "Wednesday", 0
d4: db "Thursday", 0
d5: db "Friday", 0
d6: db "Saturday", 0

day_short:
    db "SunMonTueWedThuFriSat"

days_in_month:
    db 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31

month_yday_off:
    dw 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334

suf_st: db "st", 0
suf_nd: db "nd", 0
suf_rd: db "rd", 0
suf_th: db "th", 0
s_am:   db "am", 0
s_pm:   db "pm", 0
s_AM:   db "AM", 0
s_PM:   db "PM", 0
s_GMT:  db "GMT", 0
s_UTC:  db "UTC", 0

section .text

; ============================================================================
; Civil Calendar Math (Howard Hinnant exact proleptic Gregorian algorithms)
; ============================================================================
; _is_leap(year in rdi) -> eax = 1 if leap year, 0 else
_is_leap:
    mov rax, rdi
    test rax, 3
    jnz .no
    ; Divisible by 4; check 100
    cqo
    mov rcx, 100
    idiv rcx
    test rdx, rdx
    jnz .yes
    ; Divisible by 100; check 400 (rax = year / 100)
    test rax, 3
    jnz .no
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; _days_from_civil(year=rdi, month=rsi (1..12), day=rdx (1..31)) -> rax = days since 1970-01-01
_days_from_civil:
    push rbx
    push r12
    mov r8, rdi                 ; y
    mov r9, rsi                 ; m
    mov r10, rdx                ; d
    cmp r9, 2
    jg .no_dec
    dec r8                      ; y -= (m <= 2)
.no_dec:
    ; era = floor_div(y, 400)
    mov rax, r8
    test rax, rax
    jns .era_pos
    sub rax, 399
.era_pos:
    cqo
    mov rcx, 400
    idiv rcx                    ; rax = era
    mov r11, rax
    imul rcx, r11, 400
    mov rbx, r8
    sub rbx, rcx                ; yoe = y - era * 400 (0..399)

    ; doy = (153*(m + (m > 2 ? -3 : 9)) + 2)/5 + d - 1
    mov rax, r9
    cmp rax, 2
    jg .m_gt2
    add rax, 9
    jmp .m_ok
.m_gt2:
    sub rax, 3
.m_ok:
    imul rax, 153
    add rax, 2
    xor edx, edx
    mov rcx, 5
    div rcx
    add rax, r10
    dec rax                     ; doy (0..365)
    mov r12, rax

    ; doe = yoe*365 + yoe/4 - yoe/100 + doy
    imul rax, rbx, 365
    mov rcx, rbx
    shr rcx, 2
    add rax, rcx
    push rax
    mov rax, rbx
    xor edx, edx
    mov rcx, 100
    div rcx
    pop rcx
    sub rcx, rax
    add rcx, r12                ; doe (0..146096)

    ; return era * 146097 + doe - 719468
    imul rax, r11, 146097
    add rax, rcx
    sub rax, 719468
    pop r12
    pop rbx
    ret

; _civil_from_days(z=rdi days since 1970-01-01, out_ymd=rsi: [0]=year, [8]=month, [16]=day)
_civil_from_days:
    push rbx
    push r12
    push r13
    mov r13, rsi                ; out ptr
    lea r8, [rdi + 719468]      ; z += 719468

    ; era = floor_div(z, 146097)
    mov rax, r8
    test rax, rax
    jns .ep
    sub rax, 146096
.ep:
    cqo
    mov rcx, 146097
    idiv rcx
    mov r9, rax                 ; era
    imul rcx, r9, 146097
    mov r10, r8
    sub r10, rcx                ; doe (0..146096)

    ; yoe = (doe - doe/1460 + doe/36524 - doe/146096) / 365
    mov r11, r10
    mov rax, r10
    xor edx, edx
    mov rcx, 1460
    div rcx
    sub r11, rax

    mov rax, r10
    xor edx, edx
    mov rcx, 36524
    div rcx
    add r11, rax

    cmp r10, 146096
    jne .not_last
    dec r11
.not_last:
    mov rax, r11
    xor edx, edx
    mov rcx, 365
    div rcx
    mov rbx, rax                ; yoe (0..399)

    ; y = yoe + era * 400
    imul rax, r9, 400
    add rax, rbx
    mov r12, rax                ; y

    ; doy = doe - (365*yoe + yoe/4 - yoe/100)
    imul rax, rbx, 365
    mov rcx, rbx
    shr rcx, 2
    add rax, rcx
    push rax
    mov rax, rbx
    xor edx, edx
    mov rcx, 100
    div rcx
    pop rcx
    sub rcx, rax
    mov r11, r10
    sub r11, rcx                ; doy (0..365)

    ; mp = (5*doy + 2) / 153
    imul rax, r11, 5
    add rax, 2
    xor edx, edx
    mov rcx, 153
    div rcx
    mov r8, rax                 ; mp (0..11)

    ; d = doy - (153*mp + 2)/5 + 1
    imul rax, r8, 153
    add rax, 2
    xor edx, edx
    mov rcx, 5
    div rcx
    mov rdx, r11
    sub rdx, rax
    inc rdx                     ; day (1..31)

    ; m = mp + (mp < 10 ? 3 : -9)
    mov rax, r8
    cmp rax, 10
    jl .m_add3
    sub rax, 9
    jmp .m_set
.m_add3:
    add rax, 3
.m_set:
    cmp rax, 2
    jg .y_ok
    inc r12
.y_ok:
    mov [r13 + 0], r12          ; year
    mov [r13 + 8], rax          ; month (1..12)
    mov [r13 + 16], rdx         ; day (1..31)
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _append_2d(StrBuf *buf, int64_t val) — appends 2 zero-padded decimal digits
_append_2d:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov rax, rsi
    xor edx, edx
    mov rcx, 10
    div rcx                     ; rax = tens, rdx = ones
    mov r12, rdx
    lea esi, [eax + '0']
    mov rdi, rbx
    call buf_append_byte
    lea esi, [r12d + '0']
    mov rdi, rbx
    call buf_append_byte
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: _append_4d(StrBuf *buf, int64_t val) — appends 4 zero-padded digits
_append_4d:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov rax, rsi
    xor edx, edx
    mov rcx, 100
    div rcx
    mov r12, rdx
    mov rdi, rbx
    mov rsi, rax
    call _append_2d
    mov rdi, rbx
    mov rsi, r12
    call _append_2d
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; rt_time() & rt_microtime()
; ============================================================================
global rt_time
rt_time:
    jmp sys_time

global rt_microtime
; rt_microtime() -> Str* ("0.uuuuuu00 ssssssssss")
rt_microtime:
    push rbx
    sub rsp, BUF_SIZE + 32      ; [rsp+0]=buf, [rsp+32]=timeval(16)
    mov rdi, rsp
    mov rsi, 32
    call buf_init
    test rax, rax
    js .oom
    lea rdi, [rsp + 32]
    xor esi, esi
    call sys_gettimeofday

    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '.'
    call buf_append_byte

    ; Format tv_usec as 6 zero-padded digits + "00"
    mov rax, [rsp + 40]
    mov rbx, 100000
.uloop:
    xor edx, edx
    div rbx
    mov [rsp + 48], rdx
    lea esi, [eax + '0']
    mov rdi, rsp
    call buf_append_byte
    mov rax, rbx
    xor edx, edx
    mov rcx, 10
    div rcx
    mov rbx, rax
    mov rax, [rsp + 48]
    test rbx, rbx
    jnz .uloop

    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 32]         ; tv_sec
    call buf_append_i64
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

; ============================================================================
; rt_date(const Str *fmt, int64_t ts, int64_t tz_offset_sec) -> Str*
; rt_gmdate(const Str *fmt, int64_t ts) -> Str*
; ============================================================================
global rt_gmdate
rt_gmdate:
    xor edx, edx
    mov ecx, 1
    jmp _rt_date_impl

global rt_date
rt_date:
    xor ecx, ecx
_rt_date_impl:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack layout (160 bytes):
    ;   [rsp + 0]   = StrBuf (32B)
    ;   [rsp + 32]  = year
    ;   [rsp + 40]  = month (1..12)
    ;   [rsp + 48]  = day (1..31)
    ;   [rsp + 56]  = hour (0..23)
    ;   [rsp + 64]  = min (0..59)
    ;   [rsp + 72]  = sec (0..59)
    ;   [rsp + 80]  = wday (0=Sun..6=Sat)
    ;   [rsp + 88]  = yday (0..365)
    ;   [rsp + 96]  = is_leap (0/1)
    ;   [rsp + 104] = orig_ts (for 'U')
    ;   [rsp + 112] = tz_offset_sec
    ;   [rsp + 120] = days_since_epoch
    ;   [rsp + 128] = tmp
    ;   [rsp + 136] = is_gmt (1=gmdate, 0=date)
    sub rsp, 160                ; 5 pushes (40) + 160 = 200 (+8=208, 16-aligned!)
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov [rsp + 104], rsi        ; orig_ts
    mov [rsp + 112], rdx        ; tz_offset_sec
    mov [rsp + 136], rcx        ; is_gmt

    mov rdi, rsp
    lea rsi, [r13 + 64]
    call buf_init
    test rax, rax
    js .oom

    ; adj_ts = ts + tz_offset_sec; split into days & sec_of_day (floor div by 86400)
    mov rax, [rsp + 104]
    add rax, [rsp + 112]
    mov rcx, 86400
    cqo
    idiv rcx
    test rdx, rdx
    jns .rem_ok
    add rdx, 86400
    dec rax
.rem_ok:
    mov [rsp + 120], rax        ; days
    ; Split rdx (0..86399) into hour, min, sec
    mov rax, rdx
    xor edx, edx
    mov rcx, 3600
    div rcx
    mov [rsp + 56], rax         ; hour
    mov rax, rdx
    xor edx, edx
    mov rcx, 60
    div rcx
    mov [rsp + 64], rax         ; min
    mov [rsp + 72], rdx         ; sec

    ; wday = (days + 4) mod 7 (1970-01-01 was Thursday = 4)
    mov rax, [rsp + 120]
    add rax, 4
    cqo
    mov rcx, 7
    idiv rcx
    test rdx, rdx
    jns .wd_ok
    add rdx, 7
.wd_ok:
    mov [rsp + 80], rdx         ; wday

    ; Civil year/month/day
    mov rdi, [rsp + 120]
    lea rsi, [rsp + 32]
    call _civil_from_days

    mov rdi, [rsp + 32]
    call _is_leap
    mov [rsp + 96], rax         ; is_leap

    ; yday = month_yday_off[month-1] + (day - 1) + (is_leap && month > 2)
    mov rcx, [rsp + 40]
    dec rcx
    lea r8, [month_yday_off]
    movzx eax, word [r8 + rcx*2]
    add rax, [rsp + 48]
    dec rax
    cmp qword [rsp + 40], 2
    jle .yd_ok
    add rax, [rsp + 96]
.yd_ok:
    mov [rsp + 88], rax         ; yday

    ; Walk format string
    xor r14d, r14d
.loop:
    cmp r14, r13
    jae .done
    movzx eax, byte [r12 + r14]
    inc r14
    cmp al, '\'
    je .esc

    cmp al, 'Y'
    je .f_Y
    cmp al, 'y'
    je .f_y
    cmp al, 'm'
    je .f_m
    cmp al, 'n'
    je .f_n
    cmp al, 'd'
    je .f_d
    cmp al, 'j'
    je .f_j
    cmp al, 'F'
    je .f_F
    cmp al, 'M'
    je .f_M
    cmp al, 'l'
    je .f_l
    cmp al, 'D'
    je .f_D
    cmp al, 'w'
    je .f_w
    cmp al, 'z'
    je .f_z
    cmp al, 't'
    je .f_t
    cmp al, 'L'
    je .f_L
    cmp al, 'H'
    je .f_H
    cmp al, 'G'
    je .f_G
    cmp al, 'h'
    je .f_h
    cmp al, 'g'
    je .f_g
    cmp al, 'i'
    je .f_i
    cmp al, 's'
    je .f_s
    cmp al, 'a'
    je .f_a
    cmp al, 'A'
    je .f_A
    cmp al, 'U'
    je .f_U
    cmp al, 'O'
    je .f_O
    cmp al, 'T'
    je .f_T
    cmp al, 'r'
    je .f_r
    cmp al, 'I'
    je .f_I
    cmp al, 'S'
    je .f_S
    cmp al, 'W'
    je .f_W
    cmp al, 'B'
    je .f_B
    cmp al, 'Z'
    je .f_Z

.lit:
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    jmp .loop

.esc:
    cmp r14, r13
    jae .done
    movzx eax, byte [r12 + r14]
    inc r14
    jmp .lit

.f_Y:
    mov rdi, rsp
    mov rsi, [rsp + 32]
    cmp rsi, 0
    jl .fY_i64
    cmp rsi, 9999
    jg .fY_i64
    call _append_4d
    jmp .loop
.fY_i64:
    call buf_append_i64
    jmp .loop
.f_y:
    ; PHP 4.4: sprintf("%02d", (year - 1900) % 100)
    mov rax, [rsp + 32]
    sub rax, 1900
    cqo
    mov rcx, 100
    idiv rcx                    ; rdx = (year - 1900) % 100 (-99..99)
    mov rdi, rsp
    mov rsi, rdx
    test rsi, rsi
    js .fy_neg
    call _append_2d
    jmp .loop
.fy_neg:
    call buf_append_i64
    jmp .loop
.f_m:
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call _append_2d
    jmp .loop
.f_n:
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_u64
    jmp .loop
.f_d:
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call _append_2d
    jmp .loop
.f_j:
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_u64
    jmp .loop
.f_F:
    mov rcx, [rsp + 40]
    dec rcx
    lea r8, [month_names]
    mov rsi, [r8 + rcx*8]
    mov rdi, rsp
    call buf_append_cstr
    jmp .loop
.f_M:
    mov rcx, [rsp + 40]
    dec rcx
    imul rcx, 3
    lea rsi, [month_short]
    add rsi, rcx
    mov rdi, rsp
    mov rdx, 3
    call buf_append
    jmp .loop
.f_l:
    mov rcx, [rsp + 80]
    lea r8, [day_names]
    mov rsi, [r8 + rcx*8]
    mov rdi, rsp
    call buf_append_cstr
    jmp .loop
.f_D:
    mov rcx, [rsp + 80]
    imul rcx, 3
    lea rsi, [day_short]
    add rsi, rcx
    mov rdi, rsp
    mov rdx, 3
    call buf_append
    jmp .loop
.f_w:
    mov rdi, rsp
    mov rsi, [rsp + 80]
    call buf_append_u64
    jmp .loop
.f_z:
    mov rdi, rsp
    mov rsi, [rsp + 88]
    call buf_append_u64
    jmp .loop
.f_t:
    mov rcx, [rsp + 40]
    dec rcx
    lea r8, [days_in_month]
    movzx esi, byte [r8 + rcx]
    cmp rcx, 1
    jne .ft_emit
    add rsi, [rsp + 96]
.ft_emit:
    mov rdi, rsp
    call buf_append_u64
    jmp .loop
.f_L:
    mov rdi, rsp
    mov rsi, [rsp + 96]
    call buf_append_u64
    jmp .loop
.f_H:
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call _append_2d
    jmp .loop
.f_G:
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call buf_append_u64
    jmp .loop
.f_h:
    mov rax, [rsp + 56]
    xor edx, edx
    mov rcx, 12
    div rcx
    test rdx, rdx
    jnz .fh_ok
    mov rdx, 12
.fh_ok:
    mov rdi, rsp
    mov rsi, rdx
    call _append_2d
    jmp .loop
.f_g:
    mov rax, [rsp + 56]
    xor edx, edx
    mov rcx, 12
    div rcx
    test rdx, rdx
    jnz .fg_ok
    mov rdx, 12
.fg_ok:
    mov rdi, rsp
    mov rsi, rdx
    call buf_append_u64
    jmp .loop
.f_i:
    mov rdi, rsp
    mov rsi, [rsp + 64]
    call _append_2d
    jmp .loop
.f_s:
    mov rdi, rsp
    mov rsi, [rsp + 72]
    call _append_2d
    jmp .loop
.f_a:
    lea rsi, [s_am]
    cmp qword [rsp + 56], 12
    jb .fa_go
    lea rsi, [s_pm]
.fa_go:
    mov rdi, rsp
    call buf_append_cstr
    jmp .loop
.f_A:
    lea rsi, [s_AM]
    cmp qword [rsp + 56], 12
    jb .fA_go
    lea rsi, [s_PM]
.fA_go:
    mov rdi, rsp
    call buf_append_cstr
    jmp .loop
.f_U:
    mov rdi, rsp
    mov rsi, [rsp + 104]
    call buf_append_i64
    jmp .loop
.f_O:
    call ._emit_tz_O
    jmp .loop
._emit_tz_O:
    ; buf is at [rsp+8] on entry -> sub rsp, 24 aligns stack & moves buf to [rsp+32]
    sub rsp, 24
    mov rax, [rsp + 32 + 112]   ; tz_offset_sec
    mov esi, '+'
    test rax, rax
    jns .o_sign
    mov esi, '-'
    neg rax
.o_sign:
    mov [rsp], rax
    lea rdi, [rsp + 32]
    call buf_append_byte
    mov rax, [rsp]
    xor edx, edx
    mov rcx, 3600
    div rcx                     ; rax = hours, rdx = rem_sec
    mov [rsp], rdx
    lea rdi, [rsp + 32]
    mov rsi, rax
    call _append_2d
    mov rax, [rsp]
    xor edx, edx
    mov rcx, 60
    div rcx                     ; rax = mins
    lea rdi, [rsp + 32]
    mov rsi, rax
    call _append_2d
    add rsp, 24
    ret

.f_T:
    mov rdi, rsp
    lea rsi, [s_UTC]
    cmp qword [rsp + 136], 0
    je .ft_go
    lea rsi, [s_GMT]
.ft_go:
    call buf_append_cstr
    jmp .loop
.f_Z:
    mov rdi, rsp
    mov rsi, [rsp + 112]
    call buf_append_i64
    jmp .loop
.f_I:
    mov rdi, rsp
    mov esi, '0'
    call buf_append_byte
    jmp .loop
.f_S:
    mov rax, [rsp + 48]         ; day 1..31
    cmp rax, 11
    je .s_th
    cmp rax, 12
    je .s_th
    cmp rax, 13
    je .s_th
    xor edx, edx
    mov rcx, 10
    div rcx
    cmp rdx, 1
    je .s_st
    cmp rdx, 2
    je .s_nd
    cmp rdx, 3
    je .s_rd
.s_th: lea rsi, [suf_th]
    jmp .s_go
.s_st: lea rsi, [suf_st]
    jmp .s_go
.s_nd: lea rsi, [suf_nd]
    jmp .s_go
.s_rd: lea rsi, [suf_rd]
.s_go:
    mov rdi, rsp
    call buf_append_cstr
    jmp .loop

.f_W:
    ; Exact ISO-8601 week number (1..53), matching PHP 4.4
    ; dow = wday == 0 ? 7 : wday  (1=Mon..7=Sun)
    mov rcx, [rsp + 80]
    test rcx, rcx
    jnz .fw_dow_ok
    mov ecx, 7
.fw_dow_ok:
    ; w = (yday + 11 - dow) / 7
    mov rax, [rsp + 88]
    add rax, 11
    sub rax, rcx
    xor edx, edx
    mov rcx, 7
    div rcx                     ; rax = w (0..53)
    test rax, rax
    jz .fw_prev_yr
    cmp rax, 53
    jb .w_ok
    ; w == 53: verify if current year actually has 53 ISO weeks
    mov rax, 364
    add rax, [rsp + 96]
    sub rax, [rsp + 88]
    add rax, [rsp + 120]        ; dec31_days of current year
    add rax, 4
    cqo
    mov rcx, 7
    idiv rcx
    test rdx, rdx
    jns .fw_c_ok
    add rdx, 7
.fw_c_ok:
    cmp rdx, 4                  ; Dec 31 is Thu
    je .fw_is53
    cmp qword [rsp + 96], 1     ; or leap year and Dec 31 is Fri
    jne .fw_is01
    cmp rdx, 5
    je .fw_is53
.fw_is01:
    mov eax, 1
    jmp .w_ok
.fw_is53:
    mov eax, 53
    jmp .w_ok
.fw_prev_yr:
    ; w == 0: belongs to last ISO week (52 or 53) of year - 1
    mov rdi, [rsp + 32]
    dec rdi
    call _is_leap
    mov r8, rax                 ; prev_leap (0/1)
    mov rax, [rsp + 120]
    sub rax, [rsp + 88]
    dec rax                     ; dec31_days of year - 1
    add rax, 4
    cqo
    mov rcx, 7
    idiv rcx
    test rdx, rdx
    jns .fw_p_ok
    add rdx, 7
.fw_p_ok:
    cmp rdx, 4
    je .fw_is53
    cmp r8, 1
    jne .fw_is52
    cmp rdx, 5
    je .fw_is53
.fw_is52:
    mov eax, 52
.w_ok:
    mov rdi, rsp
    mov rsi, rax
    call _append_2d
    jmp .loop

.f_B:
    ; Swatch internet time: exact PHP 4.4 C truncated division formula:
    ; beats = (((orig_ts % 86400) + 3600) * 10) / 864; while (beats < 0) beats += 1000; beats %= 1000
    mov rax, [rsp + 104]
    cqo
    mov rcx, 86400
    idiv rcx                    ; rdx = orig_ts % 86400 (signed)
    lea rax, [rdx + 3600]
    imul rax, 10
    cqo
    mov rcx, 864
    idiv rcx                    ; rax = beats (signed)
.b_neg:
    test rax, rax
    jns .b_mod
    add rax, 1000
    jmp .b_neg
.b_mod:
    xor edx, edx
    mov rcx, 1000
    div rcx                     ; rdx = beats % 1000 (0..999)
    mov rax, rdx
    ; Emit 3 digits
    xor edx, edx
    mov rcx, 100
    div rcx
    mov [rsp + 128], rdx
    lea esi, [eax + '0']
    mov rdi, rsp
    call buf_append_byte
    mov rsi, [rsp + 128]
    mov rdi, rsp
    call _append_2d
    jmp .loop

.f_r:
    ; RFC 2822: "D, d M Y H:i:s O"
    mov rcx, [rsp + 80]
    imul rcx, 3
    lea rsi, [day_short]
    add rsi, rcx
    mov rdi, rsp
    mov rdx, 3
    call buf_append
    mov rdi, rsp
    mov esi, ','
    call buf_append_byte
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call _append_2d
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rcx, [rsp + 40]
    dec rcx
    imul rcx, 3
    lea rsi, [month_short]
    add rsi, rcx
    mov rdi, rsp
    mov rdx, 3
    call buf_append
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 32]
    cmp rsi, 0
    jl .fr_yi64
    cmp rsi, 9999
    jg .fr_yi64
    call _append_4d
    jmp .fr_ydone
.fr_yi64:
    call buf_append_i64
.fr_ydone:
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 56]
    call _append_2d
    mov rdi, rsp
    mov esi, ':'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 64]
    call _append_2d
    mov rdi, rsp
    mov esi, ':'
    call buf_append_byte
    mov rdi, rsp
    mov rsi, [rsp + 72]
    call _append_2d
    mov rdi, rsp
    mov esi, ' '
    call buf_append_byte
    call ._emit_tz_O
    jmp .loop

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oom:
    xor eax, eax
    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; rt_gmmktime(hour=rdi, min=rsi, sec=rdx, month=rcx, day=r8, year=r9) -> int64_t
; rt_mktime(hour, min, sec, month, day, year, [rsp+8]=tz_offset_sec) -> int64_t
; ============================================================================
global rt_gmmktime
rt_gmmktime:
    ; PHP 4.4: month==0 && day==0 && year==0 -> -1
    mov rax, rcx
    or rax, r8
    or rax, r9
    jnz .not_zero_date
    mov rax, -1
    ret
.not_zero_date:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; hour
    mov r13, rsi                ; min
    mov r14, rdx                ; sec
    mov rbx, rcx                ; month
    mov r15, r8                 ; day
    mov rax, r9                 ; year

    ; PHP 4.4 2-digit year handling: 0..69 -> +2000, 70..100 -> +1900
    cmp rax, 0
    jl .y_norm
    cmp rax, 69
    jle .y_2000
    cmp rax, 100
    jg .y_norm
    add rax, 1900
    jmp .y_norm
.y_2000:
    add rax, 2000
.y_norm:
    ; Normalize month into 1..12 (adjusting year!)
    dec rbx                     ; 0-based month
    push rax
    mov rax, rbx
    cqo
    mov rcx, 12
    idiv rcx
    test rdx, rdx
    jns .m_rem
    add rdx, 12
    dec rax
.m_rem:
    pop r9                      ; year
    add r9, rax                 ; adjusted year
    lea rsi, [rdx + 1]          ; month 1..12

    ; Days for (year, month, 1) + (day - 1) -> handles day <= 0 or day > 31 automatically!
    mov rdi, r9
    mov rdx, 1
    call _days_from_civil
    add rax, r15
    dec rax                     ; total days

    imul rax, 86400
    imul r12, 3600
    imul r13, 60
    add rax, r12
    add rax, r13
    add rax, r14

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global rt_mktime
rt_mktime:
    ; 7th arg tz_offset_sec is at [rsp + 8]
    push qword [rsp + 8]        ; save tz_offset (rsp shifts by 8)
    call rt_gmmktime
    pop rcx
    sub rax, rcx
    ret

; ============================================================================
; rt_strtotime(const Str *s, int64_t now) -> int64_t epoch (or -1 on error)
; ============================================================================
; Helper: _parse_n_digits(ptr in rdi, end in rsi, max_n in edx) -> rax=val, rcx=count, rdi=new_ptr
_parse_digits:
    xor eax, eax
    xor ecx, ecx
.loop:
    cmp ecx, edx
    jae .done
    cmp rdi, rsi
    jae .done
    movzx r8d, byte [rdi]
    cmp r8b, '0'
    jb .done
    cmp r8b, '9'
    ja .done
    sub r8d, '0'
    imul rax, 10
    add rax, r8
    inc rdi
    inc ecx
    jmp .loop
.done:
    ret

; Helper: _match_month_3(ptr in rdi, end in rsi) -> eax = 1..12 or 0
_match_month_3:
    lea rax, [rdi + 3]
    cmp rax, rsi
    ja .nf
    lea r8, [month_short]
    xor ecx, ecx                ; m = 0..11
.loop:
    cmp ecx, 12
    jae .nf
    imul edx, ecx, 3
    lea r11, [r8 + rdx]
    xor r9d, r9d
.ch:
    mov al, [rdi + r9]
    mov r10b, [r11 + r9]
    cmp al, 'A'
    jb .c1
    cmp al, 'Z'
    ja .c1
    add al, 32
.c1:
    cmp r10b, 'A'
    jb .c2
    cmp r10b, 'Z'
    ja .c2
    add r10b, 32
.c2:
    cmp al, r10b
    jne .next
    inc r9
    cmp r9, 3
    jb .ch
    lea eax, [ecx + 1]
    ret
.next:
    inc ecx
    jmp .loop
.nf:
    xor eax, eax
    ret

; Helper: _st_ieq_word(ptr=rdi, end=rsi, cstr=rdx) -> rax = ptr after word (if matched & word boundary), else 0
_st_ieq_word:
    mov r8, rdi
.loop:
    movzx eax, byte [rdx]
    test al, al
    jz .chk_bnd
    cmp r8, rsi
    jae .no
    movzx ecx, byte [r8]
    cmp cl, 'A'
    jb .c1
    cmp cl, 'Z'
    ja .c1
    add cl, 32
.c1:
    cmp cl, al
    jne .no
    inc r8
    inc rdx
    jmp .loop
.chk_bnd:
    cmp r8, rsi
    jae .yes
    movzx ecx, byte [r8]
    cmp cl, 'A'
    jb .yes
    cmp cl, 'Z'
    jbe .no
    cmp cl, 'a'
    jb .yes
    cmp cl, 'z'
    jbe .no
.yes:
    mov rax, r8
    ret
.no:
    xor eax, eax
    ret

; Helper: _st_match_wday(ptr=rdi, end=rsi) -> eax = 0..6 (Sun..Sat) or -1, rdx = ptr after word
_st_match_wday:
    lea r9, [day_names]
    xor r10d, r10d
.full:
    cmp r10d, 7
    jae .try_short
    mov rdx, [r9 + r10*8]
    mov r8, rdi
.fl:
    movzx eax, byte [rdx]
    test al, al
    jz .f_bnd
    cmp r8, rsi
    jae .f_next
    movzx ecx, byte [r8]
    cmp cl, 'A'
    jb .fc1
    cmp cl, 'Z'
    ja .fc1
    add cl, 32
.fc1:
    cmp al, 'A'
    jb .fc2
    cmp al, 'Z'
    ja .fc2
    add al, 32
.fc2:
    cmp cl, al
    jne .f_next
    inc r8
    inc rdx
    jmp .fl
.f_bnd:
    cmp r8, rsi
    jae .found
    movzx ecx, byte [r8]
    cmp cl, 'A'
    jb .found
    cmp cl, 'Z'
    jbe .f_next
    cmp cl, 'a'
    jb .found
    cmp cl, 'z'
    jbe .f_next
.found:
    mov eax, r10d
    mov rdx, r8
    ret
.f_next:
    inc r10d
    jmp .full
.try_short:
    lea rax, [rdi + 3]
    cmp rax, rsi
    ja .nf
    lea r9, [day_short]
    xor r10d, r10d
.sl:
    cmp r10d, 7
    jae .nf
    imul r11d, r10d, 3
    lea rdx, [r9 + r11]
    xor ecx, ecx
.sc:
    mov al, [rdi + rcx]
    cmp al, 'A'
    jb .sc1
    cmp al, 'Z'
    ja .sc1
    add al, 32
.sc1:
    mov r8b, [rdx + rcx]
    cmp r8b, 'A'
    jb .sc2
    cmp r8b, 'Z'
    ja .sc2
    add r8b, 32
.sc2:
    cmp al, r8b
    jne .sn
    inc ecx
    cmp ecx, 3
    jb .sc
    lea r8, [rdi + 3]
    cmp r8, rsi
    jae .found
    movzx ecx, byte [r8]
    cmp cl, 'A'
    jb .found
    cmp cl, 'Z'
    jbe .sn
    cmp cl, 'a'
    jb .found
    cmp cl, 'z'
    jbe .sn
    jmp .found
.sn:
    inc r10d
    jmp .sl
.nf:
    mov eax, -1
    ret

; Helper: _st_match_unit(ptr=rdi, end=rsi) -> eax = unit code (1=sec,2=min,3=hr,4=day,5=wk,6=mon,7=yr, 0=none), rdx=new_ptr
_st_match_unit:
    sub rsp, 8
    lea rdx, [st_u_seconds]
    call _st_ieq_word
    test rax, rax
    jnz .u1
    lea rdx, [st_u_second]
    call _st_ieq_word
    test rax, rax
    jnz .u1
    lea rdx, [st_u_secs]
    call _st_ieq_word
    test rax, rax
    jnz .u1
    lea rdx, [st_u_sec]
    call _st_ieq_word
    test rax, rax
    jnz .u1
    lea rdx, [st_u_minutes]
    call _st_ieq_word
    test rax, rax
    jnz .u2
    lea rdx, [st_u_minute]
    call _st_ieq_word
    test rax, rax
    jnz .u2
    lea rdx, [st_u_mins]
    call _st_ieq_word
    test rax, rax
    jnz .u2
    lea rdx, [st_u_min]
    call _st_ieq_word
    test rax, rax
    jnz .u2
    lea rdx, [st_u_hours]
    call _st_ieq_word
    test rax, rax
    jnz .u3
    lea rdx, [st_u_hour]
    call _st_ieq_word
    test rax, rax
    jnz .u3
    lea rdx, [st_u_days]
    call _st_ieq_word
    test rax, rax
    jnz .u4
    lea rdx, [st_u_day]
    call _st_ieq_word
    test rax, rax
    jnz .u4
    lea rdx, [st_u_weeks]
    call _st_ieq_word
    test rax, rax
    jnz .u5
    lea rdx, [st_u_week]
    call _st_ieq_word
    test rax, rax
    jnz .u5
    lea rdx, [st_u_months]
    call _st_ieq_word
    test rax, rax
    jnz .u6
    lea rdx, [st_u_month]
    call _st_ieq_word
    test rax, rax
    jnz .u6
    lea rdx, [st_u_years]
    call _st_ieq_word
    test rax, rax
    jnz .u7
    lea rdx, [st_u_year]
    call _st_ieq_word
    test rax, rax
    jnz .u7
    xor eax, eax
    add rsp, 8
    ret
.u1: mov rdx, rax
    mov eax, 1
    add rsp, 8
    ret
.u2: mov rdx, rax
    mov eax, 2
    add rsp, 8
    ret
.u3: mov rdx, rax
    mov eax, 3
    add rsp, 8
    ret
.u4: mov rdx, rax
    mov eax, 4
    add rsp, 8
    ret
.u5: mov rdx, rax
    mov eax, 5
    add rsp, 8
    ret
.u6: mov rdx, rax
    mov eax, 6
    add rsp, 8
    ret
.u7: mov rdx, rax
    mov eax, 7
    add rsp, 8
    ret

section .rodata
st_kw_now:       db "now", 0
st_kw_today:     db "today", 0
st_kw_yesterday: db "yesterday", 0
st_kw_tomorrow:  db "tomorrow", 0
st_kw_last:      db "last", 0
st_kw_next:      db "next", 0
st_kw_ago:       db "ago", 0
st_kw_gmt:       db "gmt", 0
st_kw_utc:       db "utc", 0
st_u_seconds:    db "seconds", 0
st_u_second:     db "second", 0
st_u_secs:       db "secs", 0
st_u_sec:        db "sec", 0
st_u_minutes:    db "minutes", 0
st_u_minute:     db "minute", 0
st_u_mins:       db "mins", 0
st_u_min:        db "min", 0
st_u_hours:      db "hours", 0
st_u_hour:       db "hour", 0
st_u_days:       db "days", 0
st_u_day:        db "day", 0
st_u_weeks:      db "weeks", 0
st_u_week:       db "week", 0
st_u_months:     db "months", 0
st_u_month:      db "month", 0
st_u_years:      db "years", 0
st_u_year:       db "year", 0

section .text

global rt_strtotime
rt_strtotime:
    test rdi, rdi
    jz .fail
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack (96B): 5 pushes (40) + 96 + 8 = 144 (16-aligned!)
    ;   [rsp + 0]  = year
    ;   [rsp + 8]  = month
    ;   [rsp + 16] = day
    ;   [rsp + 24] = hour
    ;   [rsp + 32] = min
    ;   [rsp + 40] = sec
    ;   [rsp + 48] = tz_sec
    ;   [rsp + 56] = now
    ;   [rsp + 64] = now_days (floor_div(now, 86400))
    ;   [rsp + 72] = now_sec_of_day (0..86399)
    ;   [rsp + 80] = saved r12 / sign
    ;   [rsp + 88] = rel_count
    sub rsp, 96
    mov [rsp + 56], rsi
    mov r12, [rdi + STR_PTR]
    mov r13, r12
    add r13, [rdi + STR_LEN]

    ; Compute now_days & now_sec_of_day (floor div by 86400)
    mov rax, rsi
    cqo
    mov rcx, 86400
    idiv rcx
    test rdx, rdx
    jns .now_ok
    add rdx, 86400
    dec rax
.now_ok:
    mov [rsp + 64], rax         ; now_days
    mov [rsp + 72], rdx         ; now_sec_of_day

    ; Trim leading whitespace
.ws_lead:
    cmp r12, r13
    jae .empty_str
    mov al, [r12]
    cmp al, ' '
    je .ws_li
    cmp al, 9
    je .ws_li
    cmp al, 10
    je .ws_li
    cmp al, 13
    je .ws_li
    jmp .ws_trail
.ws_li:
    inc r12
    jmp .ws_lead

    ; Trim trailing whitespace
.ws_trail:
    cmp r13, r12
    jbe .empty_str
    mov al, [r13 - 1]
    cmp al, ' '
    je .ws_ti
    cmp al, 9
    je .ws_ti
    cmp al, 10
    je .ws_ti
    cmp al, 13
    je .ws_ti
    jmp .chk_kw
.ws_ti:
    dec r13
    jmp .ws_trail

.empty_str:
    ; PHP 4.4: strtotime("", $now) returns midnight UTC of $now
    mov rax, [rsp + 64]
    imul rax, 86400
    jmp .ok_pop

.chk_kw:
    ; Exact keywords: now, today, yesterday, tomorrow
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_now]
    call _st_ieq_word
    cmp rax, r13
    je .ret_now
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_today]
    call _st_ieq_word
    cmp rax, r13
    je .ret_now
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_yesterday]
    call _st_ieq_word
    cmp rax, r13
    je .ret_yest
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_tomorrow]
    call _st_ieq_word
    cmp rax, r13
    je .ret_tom
    jmp .chk_last_next
.ret_now:
    mov rax, [rsp + 56]
    jmp .ok_pop
.ret_yest:
    mov rax, [rsp + 56]
    sub rax, 86400
    jmp .ok_pop
.ret_tom:
    mov rax, [rsp + 56]
    add rax, 86400
    jmp .ok_pop

.chk_last_next:
    ; Check "last <X>" or "next <X>"
    mov r14, -1
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_last]
    call _st_ieq_word
    test rax, rax
    jnz .ln_matched
    mov r14, 1
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_next]
    call _st_ieq_word
    test rax, rax
    jz .chk_rel
.ln_matched:
    mov rdi, rax
.ln_ws:
    cmp rdi, r13
    jae .chk_rel
    cmp byte [rdi], ' '
    je .ln_wsi
    cmp byte [rdi], 9
    je .ln_wsi
    jmp .ln_target
.ln_wsi:
    inc rdi
    jmp .ln_ws
.ln_target:
    ; Try weekday ("next Sunday", "next Monday", ...)
    mov rsi, r13
    call _st_match_wday
    test eax, eax
    js .ln_unit
    cmp rdx, r13
    jne .chk_rel
    ; Target weekday in eax (0=Sun..6=Sat)
    mov r15d, eax
    mov rax, [rsp + 64]         ; now_days
    add rax, 4
    cqo
    mov rcx, 7
    idiv rcx
    test rdx, rdx
    jns .ln_wdok
    add rdx, 7
.ln_wdok:                       ; rdx = now_wday (0..6)
    test r14, r14
    js .ln_last_wd
    ; "next <wday>": delta = (target - now_wday + 7) % 7 (0 if same day, matching PHP 4.4)
    mov rax, r15
    sub rax, rdx
    jns .ln_nd_ok
    add rax, 7
.ln_nd_ok:
    add rax, [rsp + 64]
    imul rax, 86400
    jmp .ok_pop
.ln_last_wd:
    mov rax, rdx
    sub rax, r15
    jg .ln_ld_ok
    add rax, 7
.ln_ld_ok:
    mov rcx, [rsp + 64]
    sub rcx, rax
    imul rax, rcx, 86400
    jmp .ok_pop

.ln_unit:
    mov rsi, r13
    call _st_match_unit
    test eax, eax
    jz .chk_rel
    cmp rdx, r13
    jne .chk_rel
    ; eax = unit 1..7, r14 = +1 or -1
    cmp eax, 6
    je .ln_cal_mon
    cmp eax, 7
    je .ln_cal_yr
    ; Fixed-second units
    cmp eax, 1
    je .ln_s1
    cmp eax, 2
    je .ln_s2
    cmp eax, 3
    je .ln_s3
    cmp eax, 4
    je .ln_s4
    imul r14, 7 * 86400
    jmp .ln_sadd
.ln_s4: imul r14, 86400
    jmp .ln_sadd
.ln_s3: imul r14, 3600
    jmp .ln_sadd
.ln_s2: imul r14, 60
.ln_s1:
.ln_sadd:
    mov rax, [rsp + 56]
    add rax, r14
    jmp .ok_pop
.ln_cal_mon:
    mov r15, r14                ; mon_delta
    xor ebx, ebx                ; yr_delta
    xor r14d, r14d              ; sec_delta
    jmp .apply_cal_rel
.ln_cal_yr:
    xor r15d, r15d              ; mon_delta
    mov rbx, r14                ; yr_delta
    xor r14d, r14d              ; sec_delta
    jmp .apply_cal_rel

.chk_rel:
    ; Try multi-clause relative expression: ([+-]? N unit [ago])+ covering r12..r13
    mov [rsp + 80], r12         ; save original r12
    xor r14d, r14d              ; sec_delta
    xor r15d, r15d              ; mon_delta
    xor ebx, ebx                ; yr_delta
    mov qword [rsp + 88], 0     ; clause_count
    mov rdi, r12
.rel_loop:
    cmp rdi, r13
    jae .rel_done
    ; Skip spaces
.rel_ws1:
    cmp rdi, r13
    jae .rel_done
    cmp byte [rdi], ' '
    je .rel_ws1i
    cmp byte [rdi], 9
    je .rel_ws1i
    jmp .rel_sign
.rel_ws1i:
    inc rdi
    jmp .rel_ws1
.rel_sign:
    mov r9, 1                   ; clause sign
    mov al, [rdi]
    cmp al, '+'
    je .rel_sg_inc
    cmp al, '-'
    jne .rel_num
    mov r9, -1
.rel_sg_inc:
    inc rdi
.rel_ws2:
    cmp rdi, r13
    jae .rel_abort
    cmp byte [rdi], ' '
    je .rel_ws2i
    cmp byte [rdi], 9
    je .rel_ws2i
    jmp .rel_num
.rel_ws2i:
    inc rdi
    jmp .rel_ws2
.rel_num:
    mov rsi, r13
    mov edx, 10
    call _parse_digits
    test ecx, ecx
    jz .rel_abort
    imul r9, rax                ; r9 = signed N
.rel_ws3:
    cmp rdi, r13
    jae .rel_abort
    cmp byte [rdi], ' '
    je .rel_ws3i
    cmp byte [rdi], 9
    je .rel_ws3i
    jmp .rel_unit
.rel_ws3i:
    inc rdi
    jmp .rel_ws3
.rel_unit:
    ; Preserve r9 across _st_match_unit (keep rsp 16-byte aligned!)
    mov rsi, r13
    sub rsp, 16
    mov [rsp], r9
    call _st_match_unit
    mov r9, [rsp]
    add rsp, 16
    test eax, eax
    jz .rel_abort
    mov rdi, rdx
    mov r10d, eax               ; unit 1..7
    ; Optional whitespace + "ago"
    mov r11, rdi
.rel_ws4:
    cmp r11, r13
    jae .rel_apply
    cmp byte [r11], ' '
    je .rel_ws4i
    cmp byte [r11], 9
    je .rel_ws4i
    jmp .rel_chk_ago
.rel_ws4i:
    inc r11
    jmp .rel_ws4
.rel_chk_ago:
    sub rsp, 32
    mov [rsp], rdi
    mov [rsp + 8], r9
    mov [rsp + 16], r10
    mov rdi, r11
    mov rsi, r13
    lea rdx, [st_kw_ago]
    call _st_ieq_word
    mov r10, [rsp + 16]
    mov r9, [rsp + 8]
    mov rdi, [rsp]
    add rsp, 32
    test rax, rax
    jz .rel_apply
    neg r9
    mov rdi, rax
.rel_apply:
    inc qword [rsp + 88]
    cmp r10d, 1
    je .ra_sec
    cmp r10d, 2
    je .ra_min
    cmp r10d, 3
    je .ra_hr
    cmp r10d, 4
    je .ra_day
    cmp r10d, 5
    je .ra_wk
    cmp r10d, 6
    je .ra_mon
    add rbx, r9                 ; years
    jmp .rel_loop
.ra_mon:
    add r15, r9                 ; months
    jmp .rel_loop
.ra_wk:
    imul r9, 7 * 86400
    add r14, r9
    jmp .rel_loop
.ra_day:
    imul r9, 86400
    add r14, r9
    jmp .rel_loop
.ra_hr:
    imul r9, 3600
    add r14, r9
    jmp .rel_loop
.ra_min:
    imul r9, 60
    add r14, r9
    jmp .rel_loop
.ra_sec:
    add r14, r9
    jmp .rel_loop

.rel_done:
    cmp qword [rsp + 88], 0
    je .rel_abort
    mov rax, r15
    or rax, rbx
    jnz .apply_cal_rel
    mov rax, [rsp + 56]
    add rax, r14
    jmp .ok_pop

.apply_cal_rel:
    ; Decompose now_days into [rsp+0..16] (Y, M, D), now_sec_of_day into [rsp+24..40] (H, Min, S)
    mov rdi, [rsp + 64]
    lea rsi, [rsp + 0]
    call _civil_from_days
    mov rax, [rsp + 72]
    xor edx, edx
    mov rcx, 3600
    div rcx
    mov [rsp + 24], rax         ; H
    mov rax, rdx
    xor edx, edx
    mov rcx, 60
    div rcx
    mov [rsp + 32], rax         ; M
    mov [rsp + 40], rdx         ; S
    add [rsp + 0], rbx          ; year += yr_delta
    add [rsp + 8], r15          ; month += mon_delta
    mov rdi, [rsp + 24]
    mov rsi, [rsp + 32]
    mov rdx, [rsp + 40]
    mov rcx, [rsp + 8]
    mov r8,  [rsp + 16]
    mov r9,  [rsp + 0]
    call rt_gmmktime
    add rax, r14
    jmp .ok_pop

.rel_abort:
    mov r12, [rsp + 80]

.chk_time_only:
    ; Try time-only: HH:MM(:SS)? [tz]
    mov qword [rsp + 48], 0     ; tz_sec = 0
    mov rdi, r12
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .chk_slash
    cmp rdi, r13
    jae .chk_slash
    cmp byte [rdi], ':'
    jne .chk_slash
    mov [rsp + 24], rax         ; H
    inc rdi
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .chk_slash
    mov [rsp + 32], rax         ; M
    ; Default sec = now_sec_of_day % 60 if :SS omitted
    mov rax, [rsp + 72]
    xor edx, edx
    mov rcx, 60
    div rcx
    mov [rsp + 40], rdx         ; default sec = now_sec
    cmp rdi, r13
    jae .to_have_time
    cmp byte [rdi], ':'
    jne .to_have_time
    inc rdi
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .chk_slash
    mov [rsp + 40], rax         ; S
.to_have_time:
    mov r12, rdi
    ; Decompose now_days into [rsp+0..16] (Y, M, D)
    mov rdi, [rsp + 64]
    lea rsi, [rsp + 0]
    call _civil_from_days
    jmp .parse_tz

.chk_slash:
    ; Try US slash date: M/D/Y [time] [tz]
    mov qword [rsp + 24], 0
    mov qword [rsp + 32], 0
    mov qword [rsp + 40], 0
    mov qword [rsp + 48], 0
    mov rdi, r12
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .chk_iso
    cmp rdi, r13
    jae .chk_iso
    cmp byte [rdi], '/'
    jne .chk_iso
    mov [rsp + 8], rax          ; month
    inc rdi
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .chk_iso
    cmp rdi, r13
    jae .chk_iso
    cmp byte [rdi], '/'
    jne .chk_iso
    mov [rsp + 16], rax         ; day
    inc rdi
    mov rsi, r13
    mov edx, 4
    call _parse_digits
    test ecx, ecx
    jz .chk_iso
    mov [rsp + 0], rax          ; year
    mov r12, rdi
    jmp .parse_opt_time

.chk_iso:
    ; Try ISO 8601 date: YYYY-MM-DD([ ]HH:MM(:SS)?)?([±HH:?MM|GMT|UTC])?
    mov qword [rsp + 24], 0     ; H=0
    mov qword [rsp + 32], 0     ; M=0
    mov qword [rsp + 40], 0     ; S=0
    mov qword [rsp + 48], 0     ; tz_sec=0

    mov rdi, r12
    mov rsi, r13
    mov edx, 4
    call _parse_digits
    cmp ecx, 4
    jne .try_rfc
    cmp rdi, r13
    jae .try_rfc
    cmp byte [rdi], '-'
    jne .try_rfc
    mov [rsp + 0], rax          ; year
    inc rdi
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .try_rfc
    cmp rdi, r13
    jae .try_rfc
    cmp byte [rdi], '-'
    jne .try_rfc
    mov [rsp + 8], rax          ; month
    inc rdi
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .try_rfc
    mov [rsp + 16], rax         ; day
    mov r12, rdi
    jmp .parse_opt_time

.try_rfc:
    ; RFC 2822: optional "Day, " then "DD Mon YYYY [HH:MM[:SS]] [±HHMM|GMT|UTC]"
    mov rdi, r12
    mov rcx, rdi
.sk_wd:
    cmp rcx, r13
    jae .rfc_day
    mov al, [rcx]
    cmp al, ','
    je .found_comma
    cmp al, '0'
    jb .sw_n
    cmp al, '9'
    jbe .rfc_day
.sw_n:
    inc rcx
    jmp .sk_wd
.found_comma:
    lea rdi, [rcx + 1]
.rfc_ws1:
    cmp rdi, r13
    jae .fail_pop
    cmp byte [rdi], ' '
    jne .rfc_day
    inc rdi
    jmp .rfc_ws1
.rfc_day:
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .fail_pop
    mov [rsp + 16], rax         ; day
.rfc_ws2:
    cmp rdi, r13
    jae .fail_pop
    cmp byte [rdi], ' '
    je .rw2i
    cmp byte [rdi], '-'
    je .rw2i
    jmp .rfc_mon
.rw2i:
    inc rdi
    jmp .rfc_ws2
.rfc_mon:
    mov rsi, r13
    call _match_month_3
    test eax, eax
    jz .fail_pop
    mov [rsp + 8], rax          ; month
    add rdi, 3
.sk_ml:
    cmp rdi, r13
    jae .fail_pop
    mov al, [rdi]
    cmp al, 'A'
    jb .rfc_ws3
    cmp al, 'z'
    ja .rfc_ws3
    inc rdi
    jmp .sk_ml
.rfc_ws3:
    cmp rdi, r13
    jae .fail_pop
    cmp byte [rdi], ' '
    je .rw3i
    cmp byte [rdi], '-'
    je .rw3i
    jmp .rfc_yr
.rw3i:
    inc rdi
    jmp .rfc_ws3
.rfc_yr:
    mov rsi, r13
    mov edx, 4
    call _parse_digits
    test ecx, ecx
    jz .fail_pop
    mov [rsp + 0], rax          ; year
    mov r12, rdi

.parse_opt_time:
    ; PHP 4.4 getdate.y requires whitespace before time (rejects 'T' separator!)
    cmp r12, r13
    jae .compute_ts
    mov al, [r12]
    cmp al, ' '
    je .t_skip
    cmp al, 9
    je .t_skip
    jmp .fail_pop               ; trailing non-whitespace (e.g. 'T...Z') -> error!
.t_skip:
    inc r12
.t_ws:
    cmp r12, r13
    jae .compute_ts
    cmp byte [r12], ' '
    je .t_wsi
    cmp byte [r12], 9
    je .t_wsi
    jmp .t_try
.t_wsi:
    inc r12
    jmp .t_ws
.t_try:
    mov rdi, r12
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .parse_tz
    cmp rdi, r13
    jae .parse_tz
    cmp byte [rdi], ':'
    jne .parse_tz
    mov [rsp + 24], rax         ; hour
    inc rdi
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .fail_pop
    mov [rsp + 32], rax         ; min
    mov r12, rdi
    cmp r12, r13
    jae .t_no_sec
    cmp byte [r12], ':'
    jne .t_no_sec
    inc r12
    mov rdi, r12
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    test ecx, ecx
    jz .fail_pop
    mov [rsp + 40], rax         ; sec
    mov r12, rdi
    jmp .parse_tz
.t_no_sec:
    ; PHP 4.4 getdate.y inherits seconds from $now when :SS is omitted in HH:MM!
    mov rax, [rsp + 72]
    xor edx, edx
    mov rcx, 60
    div rcx
    mov [rsp + 40], rdx

.parse_tz:
.tz_ws:
    cmp r12, r13
    jae .compute_ts
    cmp byte [r12], ' '
    je .tz_wsi
    cmp byte [r12], 9
    je .tz_wsi
    jmp .tz_chk
.tz_wsi:
    inc r12
    jmp .tz_ws
.tz_chk:
    mov al, [r12]
    cmp al, '+'
    je .tz_off
    cmp al, '-'
    je .tz_off
    ; Check "GMT" or "UTC"
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_gmt]
    call _st_ieq_word
    cmp rax, r13
    je .compute_ts
    mov rdi, r12
    mov rsi, r13
    lea rdx, [st_kw_utc]
    call _st_ieq_word
    cmp rax, r13
    je .compute_ts
    jmp .fail_pop               ; unrecognized trailing text -> -1
.tz_off:
    mov r14d, 1
    cmp al, '-'
    jne .tz_p
    mov r14, -1
.tz_p:
    inc r12
    mov rdi, r12
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    cmp ecx, 2
    jne .fail_pop
    mov r15, rax                ; tz_h
    xor eax, eax
    cmp rdi, r13
    jae .tz_calc
    cmp byte [rdi], ':'
    jne .tz_m
    inc rdi
.tz_m:
    mov rsi, r13
    mov edx, 2
    call _parse_digits
    cmp ecx, 2
    jne .fail_pop
.tz_calc:
    cmp rdi, r13
    jne .fail_pop
    imul r15, 3600
    imul rax, 60
    add r15, rax
    imul r15, r14
    mov [rsp + 48], r15

.compute_ts:
    mov rdi, [rsp + 24]         ; H
    mov rsi, [rsp + 32]         ; M
    mov rdx, [rsp + 40]         ; S
    mov rcx, [rsp + 8]          ; month
    mov r8,  [rsp + 16]         ; day
    mov r9,  [rsp + 0]          ; year
    call rt_gmmktime
    sub rax, [rsp + 48]         ; subtract tz offset to get UTC epoch!

.ok_pop:
    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail_pop:
    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.fail:
    mov rax, -1
    ret
