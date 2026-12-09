; ============================================================================
; src/wp-mail.asm — Mail-to-Post POP3 Importer [PATCHED]
; Ported from reference/wp-patched/wp-mail.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_MAIL
%include "a6_internal.inc"

section .rodata
s_gmt_offset:           db "gmt_offset", 0
s_mailserver_url:       db "mailserver_url", 0
s_mailserver_port:      db "mailserver_port", 0
s_mailserver_login:     db "mailserver_login", 0
s_mailserver_pass:      db "mailserver_pass", 0
s_subjectprefix:        db "subjectprefix", 0
s_def_email_cat:        db "default_email_category", 0
s_phone_delim:          db "::", 0
s_ooops:                db "Ooops ", 0
s_br_nl:                db " <br />", 10, 0
m_no_new_mail:          db "There doesn&#8217;t seem to be any new mail.", 0

; Regexes
s_pat_ct:               db "/Content-Type: /i", 0
s_pat_boundary:         db '/boundary="/', 0
s_pat_subj:             db "/Subject: /i", 0
s_pat_iso_q:            db "#\=\?(.+)\?Q\?(.+)\?\=#i", 0
s_pat_from:             db "/From: /", 0
s_pat_email_ereg:       db "([a-zA-Z0-9\_\-\.]+@[a-zA-z0-9\_\-\.]+)", 0
s_pat_date:             db "/Date: /i", 0

s_semi:                 db ";", 0
s_dquote:               db '"', 0
s_comma:                db ",", 0
s_space:                db " ", 0
s_colon:                db ":", 0
s_dash2:                db "--", 0
s_multipart_alt:        db "multipart/alternative", 0
s_cte_qp:               db "Content-Transfer-Encoding: quoted-printable", 0
s_date_pfx:             db "Date: ", 0
s_allow_tags:           db "<img><p><br><i><b><u><em><strong><strike><font><span><div>", 0
s_fmt_mysql:            db "Y-m-d H:i:s", 0
s_f_phone_content:      db "phone_content", 0
s_a_publish_phone:      db "publish_phone", 0
s_publish:              db "publish", 0

; Month abbreviations
m_jan: db "Jan", 0
m_feb: db "Feb", 0
m_mar: db "Mar", 0
m_apr: db "Apr", 0
m_may: db "May", 0
m_jun: db "Jun", 0
m_jul: db "Jul", 0
m_aug: db "Aug", 0
m_sep: db "Sep", 0
m_oct: db "Oct", 0
m_nov: db "Nov", 0
m_dec: db "Dec", 0
align 8
dmonths_tbl:
    dq m_jan, m_feb, m_mar, m_apr, m_may, m_jun
    dq m_jul, m_aug, m_sep, m_oct, m_nov, m_dec

; Keys & SQL
k_ID:                   db "ID", 0
k_post_content:         db "post_content", 0
k_post_title:           db "post_title", 0
k_post_date:            db "post_date", 0
k_post_date_gmt:        db "post_date_gmt", 0
k_post_author:          db "post_author", 0
k_post_category:        db "post_category", 0
k_post_status:          db "post_status", 0

s_sql_author1:          db "SELECT ID FROM ", 0
s_sql_author2:          db " WHERE user_email='", 0
s_sql_author3:          db "' ORDER BY ID DESC LIMIT 1", 0
s_sql_p2c_sel1:         db "SELECT * FROM ", 0
s_sql_p2c_sel2:         db " WHERE post_id = ", 0
s_sql_p2c_sel3:         db " AND category_id = ", 0
s_sql_p2c_ins1:         db "INSERT INTO ", 0
s_sql_p2c_ins2:         db " (post_id, category_id) VALUES (", 0
s_sql_p2c_ins3:         db ", ", 0
s_sql_p2c_ins4:         db ")", 0

; HTML output fragments
h_author1:              db "Author = ", 0
h_author2:              db " <p>", 0
h_ct1:                  db "<p><b>Content-type:</b> ", 0
h_ct2:                  db ", <b>boundary:</b> ", 0
h_ct3:                  db "</p>", 10, 0
h_raw1:                 db "<p><b>Raw content:</b><br /><pre>", 0
h_raw2:                 db "</pre></p>", 0
h_posted_a:             db 10, "<p><b>Author:</b> ", 0
h_posted_t:             db "</p>", 10, "<p><b>Posted title:</b> ", 0
h_posted_c1:            db "<br />", 10, "<b>Posted content:</b><br /><pre>", 0
h_posted_c2:            db "</pre></p>", 0
h_del_err1:             db "<p>Oops ", 0
h_del_err2:             db "</p></div>", 0
h_del_ok1:              db "<p>Mission complete, message <strong>", 0
h_del_ok2:              db "</strong> deleted.</p>", 0

section .text

; ============================================================================
; source: wp-mail.php:2
; void wp_mail_handler(void)
; ============================================================================
global wp_mail_handler
wp_mail_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack layout (160 bytes):
    ;   [0..31]  StrBuf (general)
    ;   [32..63] StrBuf (content)
    ;   [64]     pop3*
    ;   [72]     time_difference (i64)
    ;   [80]     count (i64)
    ;   [88]     i (msg index 1..count)
    ;   [96]     content_type Str*
    ;   [104]    boundary Str*
    ;   [112]    subject Str*
    ;   [120]    post_author (i64)
    ;   [128]    post_date Str*
    ;   [136]    post_date_gmt Str*
    ;   [144]    bodysignal (i64)
    ;   [152]    author_db_result (i64/ptr)
    sub rsp, 168

    cmp qword [g_wpdb + WPDB_DBH_READY], 0
    jne .booted
    call wp_settings_boot
.booted:

    lea rdi, [s_gmt_offset]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    imul rax, rax, 3600
    mov [rsp + 72], rax         ; $time_difference

    xor edi, edi
    xor esi, esi
    call POP3_new
    mov [rsp + 64], rax         ; $pop3

    ; if (!$pop3->connect(get_settings('mailserver_url'), get_settings('mailserver_port')))
    lea rdi, [s_mailserver_url]
    call a6_get_settings_cstr
    mov rbx, rax
    lea rdi, [s_mailserver_port]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, [rsp + 64]
    mov rsi, rbx
    mov rdx, rax
    call POP3_connect
    test eax, eax
    jnz .connected

    lea rdi, [s_ooops]
    call http_echo_cstr
    mov rax, [rsp + 64]
    mov rdi, [rax + POP3_ERROR]
    call http_echo
    lea rdi, [s_br_nl]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

.connected:
    lea rdi, [s_mailserver_login]
    call a6_get_settings_cstr
    mov rbx, rax
    lea rdi, [s_mailserver_pass]
    call a6_get_settings_cstr
    mov rdi, [rsp + 64]
    mov rsi, rbx
    mov rdx, rax
    call POP3_login
    mov [rsp + 80], rax         ; $count
    test rax, rax
    jnz .have_mail

    lea rdi, [m_no_new_mail]
    call a6_echo_translate_cstr
    xor edi, edi
    call wp_die_abort

.have_mail:
    mov qword [rsp + 88], 1     ; $i = 1
.msg_loop:
    mov rax, [rsp + 88]
    cmp rax, [rsp + 80]
    jg .all_done

    mov rdi, [rsp + 64]
    mov rsi, rax
    call POP3_get
    test rax, rax
    jz .msg_next
    mov r12, [rax + ARR_HEAD]   ; message lines

    lea rdi, [rsp + 32]
    mov rsi, 512
    call buf_init
    call str_empty
    mov [rsp + 96], rax         ; content_type
    mov [rsp + 104], rax        ; boundary
    mov [rsp + 112], rax        ; subject
    mov [rsp + 128], rax        ; post_date
    mov [rsp + 136], rax        ; post_date_gmt
    mov qword [rsp + 120], 1    ; default post_author = 1
    mov qword [rsp + 144], 0    ; bodysignal = 0
    mov qword [rsp + 152], 0    ; result = NULL

.line_loop:
    test r12, r12
    jz .lines_done
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_str
    mov r13, rax                ; $line

    cmp qword [r13 + STR_LEN], 3
    jae .chk_body
    mov qword [rsp + 144], 1
.chk_body:
    cmp qword [rsp + 144], 0
    je .parse_hdr
    lea rdi, [rsp + 32]
    mov rsi, r13
    call buf_append_str
    jmp .line_next

.parse_hdr:
    ; Content-Type:
    lea rdi, [s_pat_ct]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .chk_bnd
    mov rdi, r13
    xor esi, esi
    call str_trim
    mov rdi, rax
    mov esi, 14
    xor edx, edx
    xor ecx, ecx
    call str_substr
    push rax
    lea rdi, [s_semi]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .chk_bnd
    mov rdi, rax
    call zval_to_str
    mov [rsp + 96], rax

.chk_bnd:
    mov r14, [rsp + 104]
    cmp qword [r14 + STR_LEN], 0
    jne .chk_subj
    lea rdi, [s_multipart_alt]
    call str_from_cstr
    mov rdi, [rsp + 96]
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .chk_subj
    lea rdi, [s_pat_boundary]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .chk_subj
    mov rdi, r13
    xor esi, esi
    call str_trim
    push rax
    lea rdi, [s_dquote]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .chk_subj
    mov rdi, rax
    call zval_to_str
    mov [rsp + 104], rax

.chk_subj:
    lea rdi, [s_pat_subj]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .chk_from
    mov rdi, r13
    xor esi, esi
    call str_trim
    mov rdi, rax
    mov esi, 9
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r14, rax
    lea rdi, [s_pat_iso_q]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .subj_split
    mov rdi, r14
    call wp_iso_descrambler
    mov r14, rax
.subj_split:
    lea rdi, [s_phone_delim]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    xor edx, edx
    call str_explode
    mov rdi, rax
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .chk_from
    mov rdi, rax
    call zval_to_str
    mov [rsp + 112], rax

.chk_from:
    lea rdi, [s_pat_from]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .chk_date
    mov rdi, r13
    xor esi, esi
    call str_trim
    mov r14, rax
    call arr_new
    mov r15, rax                ; $regs
    lea rdi, [s_pat_email_ereg]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    mov rdx, r15
    xor ecx, ecx
    call ereg_match
    test eax, eax
    jz .author_def

    mov rdi, r15
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .author_def
    mov rdi, rax
    call zval_to_str
    mov r14, rax                ; $regs[1]

    ; PATCHED: echo "Author = " . wp_specialchars($regs[1], 1) . " <p>";
    lea rdi, [h_author1]
    call http_echo_cstr
    mov rdi, r14
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call http_echo
    lea rdi, [h_author2]
    call http_echo_cstr

    ; PATCHED: $author_email_sql = $wpdb->escape($regs[1]);
    mov rdi, r14
    call wpdb_escape
    mov r14, rax
    mov rdi, rsp
    mov rsi, 160
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_author1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_USERS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_author2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r14
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_author3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov [rsp + 152], rax
    test rax, rax
    jz .author_def
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov [rsp + 120], rax
    jmp .chk_date
.author_def:
    mov qword [rsp + 120], 1

.chk_date:
    lea rdi, [s_pat_date]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .line_next

    mov rdi, r13
    xor esi, esi
    call str_trim
    mov r14, rax
    lea rdi, [s_date_pfx]
    call str_from_cstr
    push rax
    call str_empty
    pop rdi
    mov rsi, rax
    mov rdx, r14
    call str_replace
    mov r14, rax

    lea rdi, [s_comma]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jle .dt_split
    inc rax
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r14, rax

.dt_split:
    lea rdi, [s_space]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r14
    xor edx, edx
    call str_explode
    mov r14, rax                ; $date_arr

    mov rdi, r14
    mov esi, 3
    call arr_get_int
    test rax, rax
    jz .line_next
    mov rdi, rax
    call zval_to_str
    push rax
    lea rdi, [s_colon]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov r15, rax                ; $date_time

    ; Month lookup
    mov rdi, r14
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .line_next
    mov rdi, rax
    call zval_to_str
    mov rbx, rax                ; month str
    mov rdi, rbx
    mov rsi, 10
    call str_intval
    push rax                    ; default mon
    xor ecx, ecx
.m_loop:
    cmp rcx, 12
    jae .m_done
    push rcx
    lea rdx, [dmonths_tbl]
    mov rdi, [rdx + rcx * 8]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    pop rcx
    test eax, eax
    jz .m_next
    lea rax, [rcx + 1]
    mov [rsp], rax
    jmp .m_done
.m_next:
    inc rcx
    jmp .m_loop
.m_done:
    pop rcx                     ; mon (1..12)
    push rcx

    ; H, i, s, day, yr
    mov rdi, r15
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    push rax                    ; H
    mov rdi, r15
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    push rax                    ; M
    mov rdi, r15
    mov esi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    push rax                    ; S
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    push rax                    ; day
    mov rdi, r14
    mov esi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    mov r9, rax                 ; yr
    pop r8                      ; day
    pop rdx                     ; S
    pop rsi                     ; M
    pop rdi                     ; H
    pop rcx                     ; mon
    call rt_gmmktime
    mov rbx, rax                ; ddate_U

    ; Subtract timezone offset: intval($date_arr[4]) * 36
    mov rdi, r14
    mov esi, 4
    call arr_get_int
    test rax, rax
    jz .tz_done
    mov rdi, rax
    call zval_to_int
    imul rax, rax, 36
    sub rbx, rax
.tz_done:
    lea rdi, [s_fmt_mysql]
    call str_from_cstr
    mov r14, rax
    mov rdi, r14
    mov rsi, rbx
    add rsi, [rsp + 72]
    call rt_gmdate
    mov [rsp + 128], rax        ; post_date
    mov rdi, r14
    mov rsi, rbx
    call rt_gmdate
    mov [rsp + 136], rax        ; post_date_gmt

.line_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .line_loop

.lines_done:
    ; $subject = trim(str_replace(get_settings('subjectprefix'), '', $subject));
    lea rdi, [s_subjectprefix]
    call a6_get_settings_cstr
    push rax
    call str_empty
    pop rdi
    mov rsi, rax
    mov rdx, [rsp + 112]
    call str_replace
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 112], rax

    lea rdi, [rsp + 32]
    call buf_to_str
    mov r12, rax                ; $content

    ; Multipart/alternative extraction
    lea rdi, [s_multipart_alt]
    call str_from_cstr
    mov rdi, [rsp + 96]
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .trim_content
    lea rdi, [s_dash2]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [rsp + 104]
    call str_concat
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 2
    call arr_get_int
    test rax, rax
    jz .trim_content
    mov rdi, rax
    call zval_to_str
    push rax
    lea rdi, [s_cte_qp]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .trim_content
    mov rdi, rax
    call zval_to_str
    push rax
    lea rdi, [s_allow_tags]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_strip_tags
    mov r12, rax

.trim_content:
    mov rdi, r12
    xor esi, esi
    call str_trim
    mov r12, rax
    ; Phone delim split
    lea rdi, [s_phone_delim]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call str_explode
    mov r13, rax
    mov rdi, r13
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .use_c0
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .use_c0
    mov r12, rax
    jmp .echo_raw
.use_c0:
    mov rdi, r13
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .echo_raw
    mov rdi, rax
    call zval_to_str
    mov r12, rax

.echo_raw:
    lea rdi, [h_ct1]
    call http_echo_cstr
    mov rdi, [rsp + 96]
    call http_echo
    lea rdi, [h_ct2]
    call http_echo_cstr
    mov rdi, [rsp + 104]
    call http_echo
    lea rdi, [h_ct3]
    call http_echo_cstr
    lea rdi, [h_raw1]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [h_raw2]
    call http_echo_cstr

    mov rdi, r12
    xor esi, esi
    call str_trim
    mov r12, rax                ; $content

    ; PATCHED: escape post_content, post_title, post_date, post_date_gmt, (int)post_author
    lea rdi, [s_f_phone_content]
    mov rsi, r12
    call a6_apply_filter_str
    mov rdi, rax
    call wpdb_escape
    mov r13, rax                ; $post_content

    mov rdi, r12
    call xmlrpc_getposttitle
    cmp qword [rax + STR_LEN], 0
    jne .got_title
    mov rax, [rsp + 112]
.got_title:
    mov rdi, rax
    call wpdb_escape
    mov r14, rax                ; $post_title

    ; Default email category
    call arr_new
    mov r15, rax                ; $post_categories
    lea rdi, [s_def_email_cat]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .cat_nz
    mov eax, 1
.cat_nz:
    mov rdi, rax
    call zval_int
    mov rdi, r15
    mov rsi, rax
    call arr_push

    ; Build $post_data
    call arr_new
    mov rbx, rax
    mov rdi, r13
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_content]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r14
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_title]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, [rsp + 128]
    call wpdb_escape
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, [rsp + 136]
    call wpdb_escape
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date_gmt]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, [rsp + 120]
    call zval_int
    mov rdi, rbx
    lea rsi, [k_post_author]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r15
    call zval_array
    mov rdi, rbx
    lea rsi, [k_post_category]
    mov rdx, rax
    call arr_set_cstr
    lea rdi, [s_publish]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_status]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    call wp_insert_post
    mov rbx, rax                ; $post_ID
    test rbx, rbx
    jz .msg_next

    lea rdi, [s_a_publish_phone]
    mov rsi, rbx
    call a6_do_action_1_int

    lea rdi, [h_posted_a]
    call http_echo_cstr
    mov rdi, [rsp + 120]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [h_posted_t]
    call http_echo_cstr
    mov rdi, r14
    call http_echo
    lea rdi, [h_posted_c1]
    call http_echo_cstr
    mov rdi, r12
    call http_echo
    lea rdi, [h_posted_c2]
    call http_echo_cstr

    ; Ensure post2cat rows
    mov r14, [r15 + ARR_HEAD]
.p2c_loop:
    test r14, r14
    jz .do_del
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_int
    mov r13, rax                ; cat_id

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_p2c_sel1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_p2c_sel2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_p2c_sel3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jnz .p2c_next
    cmp qword [rsp + 152], 0
    je .p2c_next

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_p2c_ins1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POST2CAT]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_p2c_ins2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_p2c_ins3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_p2c_ins4]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.p2c_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .p2c_loop

.do_del:
    mov rdi, [rsp + 64]
    mov rsi, [rsp + 88]
    call POP3_delete
    test eax, eax
    jnz .del_ok

    lea rdi, [h_del_err1]
    call http_echo_cstr
    mov rax, [rsp + 64]
    mov rdi, [rax + POP3_ERROR]
    call http_echo
    lea rdi, [h_del_err2]
    call http_echo_cstr
    mov rdi, [rsp + 64]
    call POP3_reset
    xor edi, edi
    call wp_die_abort

.del_ok:
    lea rdi, [h_del_ok1]
    call http_echo_cstr
    mov rdi, [rsp + 88]
    call str_from_i64
    mov rdi, rax
    call http_echo
    lea rdi, [h_del_ok2]
    call http_echo_cstr

.msg_next:
    inc qword [rsp + 88]
    jmp .msg_loop

.all_done:
    mov rdi, [rsp + 64]
    call POP3_quit

    add rsp, 168
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
