; ============================================================================
; src/wp-includes/vars.asm — Port of wp-includes/vars.php, locale.php, version.php
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_VARS
%include "wp_api.inc"

global wp_vars_init
global wp_locale_init
global smiliescmp
global g_wp_smiliessearch
global g_wp_smiliesreplace

section .bss
align 8
g_wp_smiliessearch:     resq 1      ; PhpArray* of Str*
g_wp_smiliesreplace:    resq 1      ; PhpArray* of Str*

section .rodata
s_php_self:             db "PHP_SELF", 0
s_http_ua:              db "HTTP_USER_AGENT", 0
s_server_sw:            db "SERVER_SOFTWARE", 0
s_index_php:            db "index.php", 0
s_qmark:                db "?", 0
s_slash:                db "/", 0
s_pat_pagenow:          db "#([^/]+.php)#", 0
s_pat_lynx:             db "/Lynx/", 0
s_pat_gecko:            db "/Gecko/", 0
s_pat_msie:             db "/MSIE/", 0
s_pat_win:              db "/Win/", 0
s_pat_mac:              db "/Mac/", 0
s_pat_opera:            db "/Opera/", 0
s_pat_nav:              db "/Nav/", 0
s_pat_moz4:             db "/Mozilla\/4\./", 0
s_apache:               db "Apache", 0
s_iis:                  db "Microsoft-IIS", 0
s_home:                 db "home", 0
s_siteurl:              db "siteurl", 0
s_pat_strip_host:       db "|https?://[^/]+|i", 0
s_smiley_pre:           db " <img src='", 0
s_smiley_mid:           db "/wp-images/smilies/", 0
s_smiley_alt:           db "' alt='", 0
s_smiley_end:           db "' class='wp-smiley' /> ", 0

; Smilies table (exact wp-includes/vars.php:42-88 order)
sm_k01: db " :)", 0
sm_v01: db "icon_smile.gif", 0
sm_k02: db " :D", 0
sm_v02: db "icon_biggrin.gif", 0
sm_k03: db " :-D", 0
sm_k04: db ":grin:", 0
sm_k05: db " :-)", 0
sm_k06: db ":smile:", 0
sm_k07: db " :(", 0
sm_v07: db "icon_sad.gif", 0
sm_k08: db " :-(", 0
sm_k09: db ":sad:", 0
sm_k10: db " :o", 0
sm_v10: db "icon_surprised.gif", 0
sm_k11: db " :-o", 0
sm_k12: db ":eek:", 0
sm_k13: db " 8O", 0
sm_v13: db "icon_eek.gif", 0
sm_k14: db " 8-O", 0
sm_k15: db ":shock:", 0
sm_k16: db " :?", 0
sm_v16: db "icon_confused.gif", 0
sm_k17: db " :-?", 0
sm_k18: db " :???:", 0
sm_k19: db " 8)", 0
sm_v19: db "icon_cool.gif", 0
sm_k20: db " 8-)", 0
sm_k21: db ":cool:", 0
sm_k22: db ":lol:", 0
sm_v22: db "icon_lol.gif", 0
sm_k23: db " :x", 0
sm_v23: db "icon_mad.gif", 0
sm_k24: db " :-x", 0
sm_k25: db ":mad:", 0
sm_k26: db " :P", 0
sm_v26: db "icon_razz.gif", 0
sm_k27: db " :-P", 0
sm_k28: db ":razz:", 0
sm_k29: db ":oops:", 0
sm_v29: db "icon_redface.gif", 0
sm_k30: db ":cry:", 0
sm_v30: db "icon_cry.gif", 0
sm_k31: db ":evil:", 0
sm_v31: db "icon_evil.gif", 0
sm_k32: db ":twisted:", 0
sm_v32: db "icon_twisted.gif", 0
sm_k33: db ":roll:", 0
sm_v33: db "icon_rolleyes.gif", 0
sm_k34: db ":wink:", 0
sm_v34: db "icon_wink.gif", 0
sm_k35: db " ;)", 0
sm_k36: db " ;-)", 0
sm_k37: db ":!:", 0
sm_v37: db "icon_exclaim.gif", 0
sm_k38: db ":?:", 0
sm_v38: db "icon_question.gif", 0
sm_k39: db ":idea:", 0
sm_v39: db "icon_idea.gif", 0
sm_k40: db ":arrow:", 0
sm_v40: db "icon_arrow.gif", 0
sm_k41: db " :|", 0
sm_v41: db "icon_neutral.gif", 0
sm_k42: db " :-|", 0
sm_k43: db ":neutral:", 0
sm_k44: db ":mrgreen:", 0
sm_v44: db "icon_mrgreen.gif", 0

align 8
smilies_table:
    dq sm_k01, sm_v01
    dq sm_k02, sm_v02
    dq sm_k03, sm_v02
    dq sm_k04, sm_v02
    dq sm_k01, sm_v01
    dq sm_k05, sm_v01
    dq sm_k06, sm_v01
    dq sm_k07, sm_v07
    dq sm_k08, sm_v07
    dq sm_k09, sm_v07
    dq sm_k10, sm_v10
    dq sm_k11, sm_v10
    dq sm_k12, sm_v10
    dq sm_k13, sm_v13
    dq sm_k14, sm_v13
    dq sm_k15, sm_v13
    dq sm_k16, sm_v16
    dq sm_k17, sm_v16
    dq sm_k18, sm_v16
    dq sm_k19, sm_v19
    dq sm_k20, sm_v19
    dq sm_k21, sm_v19
    dq sm_k22, sm_v22
    dq sm_k23, sm_v23
    dq sm_k24, sm_v23
    dq sm_k25, sm_v23
    dq sm_k26, sm_v26
    dq sm_k27, sm_v26
    dq sm_k28, sm_v26
    dq sm_k29, sm_v29
    dq sm_k30, sm_v30
    dq sm_k31, sm_v31
    dq sm_k32, sm_v32
    dq sm_k33, sm_v33
    dq sm_k34, sm_v34
    dq sm_k35, sm_v34
    dq sm_k36, sm_v34
    dq sm_k37, sm_v37
    dq sm_k38, sm_v38
    dq sm_k39, sm_v39
    dq sm_k40, sm_v40
    dq sm_k41, sm_v41
    dq sm_k42, sm_v41
    dq sm_k43, sm_v41
    dq sm_k44, sm_v44
    dq 0, 0

; Locale strings (wp-includes/locale.php)
s_sun: db "Sunday", 0
s_mon: db "Monday", 0
s_tue: db "Tuesday", 0
s_wed: db "Wednesday", 0
s_thu: db "Thursday", 0
s_fri: db "Friday", 0
s_sat: db "Saturday", 0

s_sun_i: db "S_Sunday_initial", 0
s_mon_i: db "M_Monday_initial", 0
s_tue_i: db "T_Tuesday_initial", 0
s_wed_i: db "W_Wednesday_initial", 0
s_thu_i: db "T_Thursday_initial", 0
s_fri_i: db "F_Friday_initial", 0
s_sat_i: db "S_Saturday_initial", 0

s_sun_a: db "Sun", 0
s_mon_a: db "Mon", 0
s_tue_a: db "Tue", 0
s_wed_a: db "Wed", 0
s_thu_a: db "Thu", 0
s_fri_a: db "Fri", 0
s_sat_a: db "Sat", 0

s_m01: db "01", 0
s_m02: db "02", 0
s_m03: db "03", 0
s_m04: db "04", 0
s_m05: db "05", 0
s_m06: db "06", 0
s_m07: db "07", 0
s_m08: db "08", 0
s_m09: db "09", 0
s_m10: db "10", 0
s_m11: db "11", 0
s_m12: db "12", 0

s_jan: db "January", 0
s_feb: db "February", 0
s_mar: db "March", 0
s_apr: db "April", 0
s_may: db "May", 0
s_jun: db "June", 0
s_jul: db "July", 0
s_aug: db "August", 0
s_sep: db "September", 0
s_oct: db "October", 0
s_nov: db "November", 0
s_dec: db "December", 0

s_jan_a: db "Jan_January_abbreviation", 0
s_feb_a: db "Feb_February_abbreviation", 0
s_mar_a: db "Mar_March_abbreviation", 0
s_apr_a: db "Apr_April_abbreviation", 0
s_may_a: db "May_May_abbreviation", 0
s_jun_a: db "Jun_June_abbreviation", 0
s_jul_a: db "Jul_July_abbreviation", 0
s_aug_a: db "Aug_August_abbreviation", 0
s_sep_a: db "Sep_September_abbreviation", 0
s_oct_a: db "Oct_October_abbreviation", 0
s_nov_a: db "Nov_November_abbreviation", 0
s_dec_a: db "Dec_December_abbreviation", 0

s_pat_initial: db "/_.+_initial$/", 0
s_pat_abbrev:  db "/_.+_abbreviation$/", 0

align 8
weekday_names:
    dq s_sun, s_mon, s_tue, s_wed, s_thu, s_fri, s_sat
weekday_initials:
    dq s_sun_i, s_mon_i, s_tue_i, s_wed_i, s_thu_i, s_fri_i, s_sat_i
weekday_abbrevs:
    dq s_sun_a, s_mon_a, s_tue_a, s_wed_a, s_thu_a, s_fri_a, s_sat_a

month_keys:
    dq s_m01, s_m02, s_m03, s_m04, s_m05, s_m06, s_m07, s_m08, s_m09, s_m10, s_m11, s_m12
month_names:
    dq s_jan, s_feb, s_mar, s_apr, s_may, s_jun, s_jul, s_aug, s_sep, s_oct, s_nov, s_dec
month_abbrevs:
    dq s_jan_a, s_feb_a, s_mar_a, s_apr_a, s_may_a, s_jun_a, s_jul_a, s_aug_a, s_sep_a, s_oct_a, s_nov_a, s_dec_a

section .text

; Helper: _get_server_str(const char *key) -> Str* (empty if missing)
_get_server_str:
    push rbx
    mov rbx, rdi
    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .empty
    mov rsi, rbx
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret
.empty:
    call str_empty
    pop rbx
    ret

; Helper: _preg_match_cstr(const char *pat_cstr, Str *subj) -> 1/0
_preg_match_cstr:
    push rbx
    mov rbx, rsi
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    pop rbx
    ret

; source: wp-includes/vars.php:93
; int64_t smiliescmp(Str *a, Str *b)
smiliescmp:
    mov rax, [rdi + STR_LEN]
    mov rcx, [rsi + STR_LEN]
    cmp rax, rcx
    je .same_len
    ja .a_longer
    mov rax, 1
    ret
.a_longer:
    mov rax, -1
    ret
.same_len:
    jmp str_cmp

; source: wp-includes/vars.php:4
; void wp_vars_init(void)
wp_vars_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [rsp] = StrBuf (32B), [rsp+32] = scratch

    ; --- $pagenow ---
    lea rdi, [s_php_self]
    call _get_server_str
    mov r12, rax                ; r12 = $PHP_SELF

    call arr_new
    mov r13, rax                ; $self_matches
    lea rdi, [s_pat_pagenow]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call regex_match_pat
    test rax, rax
    jz .pagenow_check_qmark
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .pagenow_default
    mov rdi, rax
    call zval_to_str
    mov [g_pagenow], rax
    jmp .pagenow_done

.pagenow_check_qmark:
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    jz .pagenow_default
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov r13, rax
    mov rdi, r13
    call arr_count
    dec rax
    mov rdi, r13
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .pagenow_default
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r13, rax
    lea rdi, [s_qmark]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call str_explode
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .pagenow_default
    mov rdi, rax
    call zval_to_str
    mov [g_pagenow], rax
    jmp .pagenow_done

.pagenow_default:
    lea rdi, [s_index_php]
    call str_from_cstr
    mov [g_pagenow], rax

.pagenow_done:
    ; --- Browser detection (vars.php:17-34) ---
    mov qword [g_is_lynx], 0
    mov qword [g_is_gecko], 0
    mov qword [g_is_winIE], 0
    mov qword [g_is_macIE], 0
    mov qword [g_is_opera], 0
    mov qword [g_is_NS4], 0

    lea rdi, [s_http_ua]
    call _get_server_str
    mov r12, rax                ; $HTTP_USER_AGENT

    lea rdi, [s_pat_lynx]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .chk_gecko
    mov qword [g_is_lynx], 1
    jmp .ua_done

.chk_gecko:
    lea rdi, [s_pat_gecko]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .chk_winie
    mov qword [g_is_gecko], 1
    jmp .ua_done

.chk_winie:
    lea rdi, [s_pat_msie]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .chk_opera
    lea rdi, [s_pat_win]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .chk_macie
    mov qword [g_is_winIE], 1
    jmp .ua_done

.chk_macie:
    lea rdi, [s_pat_mac]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .chk_opera
    mov qword [g_is_macIE], 1
    jmp .ua_done

.chk_opera:
    lea rdi, [s_pat_opera]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .chk_ns4
    mov qword [g_is_opera], 1
    jmp .ua_done

.chk_ns4:
    lea rdi, [s_pat_nav]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jnz .set_ns4
    lea rdi, [s_pat_moz4]
    mov rsi, r12
    call _preg_match_cstr
    test rax, rax
    jz .ua_done
.set_ns4:
    mov qword [g_is_NS4], 1

.ua_done:
    mov rax, [g_is_macIE]
    or rax, [g_is_winIE]
    setnz al
    movzx eax, al
    mov [g_is_IE], rax

    ; --- Server detection (vars.php:37-38) ---
    lea rdi, [s_server_sw]
    call _get_server_str
    mov r12, rax
    lea rdi, [s_apache]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_is_apache], rax

    lea rdi, [s_iis]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_strstr
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_is_IIS], rax

    ; --- $wpsmiliestrans (vars.php:41-107) ---
    cmp qword [g_wpsmiliestrans], 0
    jne .sort_smilies
    call arr_new
    mov [g_wpsmiliestrans], rax
    mov r12, rax
    lea r13, [smilies_table]
.sm_populate:
    mov rdi, [r13]
    test rdi, rdi
    jz .sort_smilies
    call str_from_cstr
    mov r14, rax
    mov rdi, [r13 + 8]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, r14
    mov rdx, rax
    call arr_set_str
    add r13, 16
    jmp .sm_populate

.sort_smilies:
    mov rdi, [g_wpsmiliestrans]
    lea rsi, [smiliescmp]
    call arr_uksort

    call arr_new
    mov [g_wp_smiliessearch], rax
    call arr_new
    mov [g_wp_smiliesreplace], rax

    lea rdi, [s_siteurl]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_siteurl
    call str_empty
.have_siteurl:
    mov r12, rax                ; siteurl

    mov r13, [g_wpsmiliestrans]
    mov r14, [r13 + ARR_HEAD]
.sm_build:
    test r14, r14
    jz .cookie_paths
    ; key = smiley (Str*)
    mov r15, [r14 + ENTRY_KEY_STR]
    ; push smiley to g_wp_smiliessearch
    mov rdi, r15
    call zval_str
    mov rdi, [g_wp_smiliessearch]
    mov rsi, rax
    call arr_push

    ; smiley_masked = htmlspecialchars(trim(smiley), ENT_QUOTES)
    mov rdi, r15
    xor esi, esi
    call str_trim
    mov rdi, rax
    mov rsi, ENT_QUOTES
    call htmlspecialchars
    mov rbx, rax                ; smiley_masked

    ; img = entry->val as Str*
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov [rsp + 32], rax         ; img

    ; Build " <img src='" . siteurl . "/wp-images/smilies/" . img . "' alt='" . smiley_masked . "' class='wp-smiley' /> "
    lea rdi, [rsp]
    mov rsi, 128
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_smiley_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_smiley_mid]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_smiley_alt]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_smiley_end]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rdi, [g_wp_smiliesreplace]
    mov rsi, rax
    call arr_push

    mov r14, [r14 + ENTRY_NEXT]
    jmp .sm_build

.cookie_paths:
    ; COOKIEPATH = preg_replace('|https?://[^/]+|i', '', get_settings('home') . '/')
    lea rdi, [s_pat_strip_host]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov r13, rax                ; compiled regex

    call str_empty
    mov r14, rax                ; empty repl

    lea rdi, [s_home]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .have_home
    call str_empty
.have_home:
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rdi, r13
    mov rsi, r14
    mov rdx, rax
    xor ecx, ecx
    call regex_replace
    mov [g_cookiepath], rax

    ; SITECOOKIEPATH = preg_replace('|https?://[^/]+|i', '', get_settings('siteurl') . '/')
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r12                ; siteurl
    mov rsi, rax
    call str_concat
    mov rdi, r13
    mov rsi, r14
    mov rdx, rax
    xor ecx, ecx
    call regex_replace
    mov [g_sitecookiepath], rax

    ; Ensure COOKIEHASH is initialized if unset
    cmp qword [g_cookiehash], 0
    jne .done
    mov rdi, [r12 + STR_PTR]
    mov rsi, [r12 + STR_LEN]
    call md5_hex
    mov [g_cookiehash], rax

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: wp-includes/locale.php:5
; void wp_locale_init(void)
wp_locale_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16

    call arr_new
    mov [g_weekday], rax
    call arr_new
    mov [g_weekday_initial], rax
    call arr_new
    mov [g_weekday_abbrev], rax
    call arr_new
    mov [g_month], rax
    call arr_new
    mov [g_month_abbrev], rax

    ; Compile regexes for stripping _*_initial and _*_abbreviation
    lea rdi, [s_pat_initial]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp], rax              ; re_initial

    lea rdi, [s_pat_abbrev]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 8], rax          ; re_abbrev

    call str_empty
    mov r15, rax                ; empty repl

    ; Weekdays 0..6
    xor ebx, ebx
.wd_loop:
    cmp rbx, 7
    jge .months

    ; name = __(weekday_names[rbx])
    lea rax, [weekday_names]
    mov rdi, [rax + rbx*8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax                ; translated weekday name

    ; g_weekday[rbx] = name
    mov rdi, r12
    call zval_str
    mov rdi, [g_weekday]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int

    ; initial = preg_replace('/_.+_initial$/', '', __(weekday_initials[rbx]))
    lea rax, [weekday_initials]
    mov rdi, [rax + rbx*8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, [rsp]
    mov rsi, r15
    mov rdx, rax
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    call zval_str
    mov rdi, [g_weekday_initial]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str

    ; abbrev = __(weekday_abbrevs[rbx])
    lea rax, [weekday_abbrevs]
    mov rdi, [rax + rbx*8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    mov rdi, [g_weekday_abbrev]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str

    inc rbx
    jmp .wd_loop

.months:
    xor ebx, ebx
.mo_loop:
    cmp rbx, 12
    jge .done

    ; key = month_keys[rbx] ("01".."12")
    lea rax, [month_keys]
    mov rdi, [rax + rbx*8]
    call str_from_cstr
    mov r13, rax

    ; name = __(month_names[rbx])
    lea rax, [month_names]
    mov rdi, [rax + rbx*8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov r12, rax

    ; g_month[key] = name
    mov rdi, r12
    call zval_str
    mov rdi, [g_month]
    mov rsi, r13
    mov rdx, rax
    call arr_set_str

    ; abbrev = preg_replace('/_.+_abbreviation$/', '', __(month_abbrevs[rbx]))
    lea rax, [month_abbrevs]
    mov rdi, [rax + rbx*8]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, [rsp + 8]
    mov rsi, r15
    mov rdx, rax
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    call zval_str
    mov rdi, [g_month_abbrev]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str

    inc rbx
    jmp .mo_loop

.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
