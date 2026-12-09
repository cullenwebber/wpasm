; ============================================================================
; src/wp-admin/index.asm — WPASM 1.5.2 Dashboard (wp-admin/index.php)
; Ported from reference/wp-patched/wp-admin/index.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_INDEX
%include "admin_internal.inc"

section .rodata
DEFSTR s_ix_mysql,          "mysql"
DEFSTR s_ix_timestamp,      "timestamp"
DEFSTR s_ix_home,           "home"
DEFSTR s_ix_GMT,            " GMT"
DEFSTR s_ix_tr_dash,        "Dashboard"
DEFSTR s_ix_tr_latact,      "Latest Activity"
DEFSTR s_ix_tr_posts,       "Posts"
DEFSTR s_ix_tr_morep,       "More posts..."
DEFSTR s_ix_tr_postnum,     "Post #%s"
DEFSTR s_ix_tr_sched,       "Scheduled Entries:"
DEFSTR s_ix_tr_s_in_s,      "%1$s in %2$s"
DEFSTR s_ix_tr_editp,       "Edit this post"
DEFSTR s_ix_tr_comms,       "Comments"
DEFSTR s_ix_tr_morec,       "More comments..."
DEFSTR s_ix_tr_son,         "%1$s on %2$s"
DEFSTR s_ix_tr_Edit,        "Edit"
DEFSTR s_ix_tr_cmod,        "There are comments in moderation (%s)"
DEFSTR s_ix_tr_bstats,      "Blog Stats"
DEFSTR s_ix_tr_statsfmt,    'There are currently %1$s <a href="%2$s" title="Posts">posts</a> and %3$s <a href="%4$s" title="Comments">comments</a>, contained within %5$s <a href="%6$s" title="categories">categories</a>.'
DEFSTR s_ix_tr_inclinks,    "Incoming Links"
DEFSTR s_ix_tr_More,        "More"
DEFSTR s_ix_tr_devintro,    "Below is the latest news from the official WPASM development blog, click on a title to read the full entry."
DEFSTR s_ix_tr_ago,         "ago"
DEFSTR s_ix_tr_othernews,   "Other WPASM News"
DEFSTR s_ix_tr_more_lo,     "more"
DEFSTR s_ix_tr_drafts,      "Your Drafts:"
DEFSTR s_ix_tr_editdr,      "Edit this draft"
DEFSTR s_ix_tr_1min,        "1 min"
DEFSTR s_ix_tr_nmins,       "%s mins"
DEFSTR s_ix_tr_1hr,         "1 hour"
DEFSTR s_ix_tr_nhrs,        "%s hours"
DEFSTR s_ix_tr_1day,        "1 day"
DEFSTR s_ix_tr_ndays,       "%s days"

DEFSTR s_ix_edit_php,       "edit.php"
DEFSTR s_ix_editc_php,      "edit-comments.php"
DEFSTR s_ix_cats_php,       "categories.php"
DEFSTR s_ix_ed_bef,         " <small>("
DEFSTR s_ix_ed_aft,         ")</small>"
DEFSTR s_ix_comma_sp,       ", "
DEFSTR s_ix_dot_empty,      "."
DEFSTR s_ix_comma_sep,      ","
DEFSTR s_ix_zero,           "0"

; Keys
DEFSTR s_ix_k_ID,           "ID"
DEFSTR s_ix_k_post_title,   "post_title"
DEFSTR s_ix_k_post_dgmt,    "post_date_gmt"
DEFSTR s_ix_k_c_ID,         "comment_ID"
DEFSTR s_ix_k_c_post_ID,    "comment_post_ID"
DEFSTR s_ix_k_items,        "items"
DEFSTR s_ix_k_link,         "link"
DEFSTR s_ix_k_title,        "title"
DEFSTR s_ix_k_pubdate,      "pubdate"
DEFSTR s_ix_k_desc,         "description"

; RSS URLs
DEFSTR s_ix_url_tech1,      "http://feeds.technorati.com/cosmos/rss/?url="
DEFSTR s_ix_url_tech2,      "&partner=wordpress"
DEFSTR s_ix_url_dev,        "http://wordpress.org/development/feed/"
DEFSTR s_ix_url_planet,     "http://planet.wordpress.org/feed/"

; SQL fragments
DEFSTR s_ix_sql_rec1,       "SELECT ID, post_title FROM "
DEFSTR s_ix_sql_rec2,       " WHERE post_status = 'publish' AND post_date_gmt < '"
DEFSTR s_ix_sql_rec3,       "' ORDER BY post_date DESC LIMIT 5"
DEFSTR s_ix_sql_sch1,       "SELECT ID, post_title, post_date_gmt FROM "
DEFSTR s_ix_sql_sch2,       " WHERE post_status = 'publish' AND post_date_gmt > '"
DEFSTR s_ix_sql_sch3,       "'"
DEFSTR s_ix_sql_com1,       "SELECT comment_author, comment_author_url, comment_ID, comment_post_ID FROM "
DEFSTR s_ix_sql_com2,       " WHERE comment_approved = '1' ORDER BY comment_date_gmt DESC LIMIT 5"
DEFSTR s_ix_sql_cmod1,      "SELECT COUNT(*) FROM "
DEFSTR s_ix_sql_cmod2,      " WHERE comment_approved = '0'"
DEFSTR s_ix_sql_np1,        "SELECT COUNT(*) FROM "
DEFSTR s_ix_sql_np2,        " WHERE post_status = 'publish'"
DEFSTR s_ix_sql_nc2,        " WHERE comment_approved = '1'"
DEFSTR s_ix_sql_dr1,        "SELECT ID, post_title FROM "
DEFSTR s_ix_sql_dr2,        " WHERE post_status = 'draft' AND post_author = "

; HTML fragments (exact WP 1.5.2 wp-admin/index.php)
DEFSTR s_ix_h_open,         10, '<div class="wrap">', 10, '<div id="zeitgeist">', 10, "<h2>"
DEFSTR s_ix_h_h2c,          "</h2>", 10
DEFSTR s_ix_h_pdiv1,        "<div>", 10, "<h3>"
DEFSTR s_ix_h_pdiv2,        ' <a href="edit.php" title="'
DEFSTR s_ix_h_pdiv3,        '">&raquo;</a></h3>', 10, "<ul>", 10
DEFSTR s_ix_h_li_ep1,       "<li><a href='post.php?action=edit&amp;post="
DEFSTR s_ix_h_li_ep2,       "'>"
DEFSTR s_ix_h_li_ep3,       "</a></li>"
DEFSTR s_ix_h_ul_div_c,     "</ul>", 10, "</div>", 10
DEFSTR s_ix_h_ul_c,         "</ul>", 10
DEFSTR s_ix_h_nl,           10
DEFSTR s_ix_h_sdiv1,        "<div>", 10, "<h3>"
DEFSTR s_ix_h_sdiv2,        "</h3>", 10, "<ul>", 10
DEFSTR s_ix_h_li_o,         "<li>"
DEFSTR s_ix_h_li_c,         "</li>"
DEFSTR s_ix_h_slink1,       "<a href='post.php?action=edit&amp;post="
DEFSTR s_ix_h_slink2,       "' title='"
DEFSTR s_ix_h_slink3,       "'>"
DEFSTR s_ix_h_slink4,       "</a>"
DEFSTR s_ix_h_cdiv2,        ' <a href="edit-comments.php" title="'
DEFSTR s_ix_h_ca1,          '<a href="'
DEFSTR s_ix_h_ca2,          "#comment-"
DEFSTR s_ix_h_ca3,          '">'
DEFSTR s_ix_h_cmod1,        '<p><strong><a href="moderation.php">'
DEFSTR s_ix_h_cmod2,        " &raquo;</a></strong></p>", 10
DEFSTR s_ix_h_div_c,        "</div>", 10, 10
DEFSTR s_ix_h_st1,          "<div>", 10, "<h3>"
DEFSTR s_ix_h_st2,          "</h3>", 10, "<p>"
DEFSTR s_ix_h_st3,          "</p>", 10, "</div>", 10, 10
DEFSTR s_ix_h_inc1,         '<div id="incominglinks">', 10, "<h3>"
DEFSTR s_ix_h_inc2,         ' <cite><a href="http://www.technorati.com/cosmos/search.html?url='
DEFSTR s_ix_h_inc3,         '&amp;partner=wordpress">'
DEFSTR s_ix_h_inc4,         " &raquo;</a></cite></h3>", 10, "<ul>", 10
DEFSTR s_ix_h_inc_li1,      9, '<li><a href="'
DEFSTR s_ix_h_inc_li2,      '">'
DEFSTR s_ix_h_inc_li3,      "</a></li>", 10
DEFSTR s_ix_h_inc_c,        "</ul>", 10, "</div>", 10
DEFSTR s_ix_h_mid1,         "</div>", 10, 10, "<h2>"
DEFSTR s_ix_h_mid2,         "</h2>", 10, "<p>"
DEFSTR s_ix_h_mid3,         "</p>", 10
DEFSTR s_ix_h_devh3,        "<h3>WPASM Development Blog</h3>", 10
DEFSTR s_ix_h_dev1,         "<h4><a href='"
DEFSTR s_ix_h_dev2,         "'>"
DEFSTR s_ix_h_dev3,         "</a> &#8212; "
DEFSTR s_ix_h_dev4,         " "
DEFSTR s_ix_h_dev5,         "</h4>", 10, "<p>"
DEFSTR s_ix_h_dev6,         "</p>", 10
DEFSTR s_ix_h_pl1,          '<div id="planetnews">', 10, "<h3>"
DEFSTR s_ix_h_pl2,          ' <a href="http://planet.wordpress.org/">'
DEFSTR s_ix_h_pl3,          " &raquo;</a></h3>", 10, "<ul>", 10
DEFSTR s_ix_h_pl_li1,       "<li><a href='"
DEFSTR s_ix_h_pl_li2,       "'>"
DEFSTR s_ix_h_pl_li3,       "</a></li>", 10
DEFSTR s_ix_h_clr,          '<div style="clear: both">&nbsp;', 10, '<br clear="all" />', 10, "</div>", 10, "</div>", 10
DEFSTR s_ix_h_dr1,          '<div class="wrap">', 10, 10, "    <p><strong>"
DEFSTR s_ix_h_dr2,          "</strong> ", 10, "    "
DEFSTR s_ix_h_dr3,          " ", 10, "    .</p> ", 10, "</div>", 10

section .text

; Internal helper: human_time_diff(from_ts, to_ts) -> Str*
; source: wp-includes/functions-formatting.php:682
_ix_human_time_diff:
    push rbx
    mov rbx, rdi                ; from
    test rsi, rsi
    jnz .have_to
    call rt_time
    mov rsi, rax
.have_to:
    sub rsi, rbx
    jns .abs_ok
    neg rsi
.abs_ok:
    ; rsi = diff
    cmp rsi, 3600
    jg .chk_hours
    ; mins = round(diff / 60) = (diff + 30) / 60
    lea rax, [rsi + 30]
    xor edx, edx
    mov rcx, 60
    div rcx
    cmp rax, 1
    jg .n_mins
    lea rdi, [s_ix_tr_1min]
    xor esi, esi
    call __
    pop rbx
    ret
.n_mins:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ix_tr_nmins]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    pop rbx
    ret

.chk_hours:
    cmp rsi, 86400
    jg .do_days
    lea rax, [rsi + 1800]
    xor edx, edx
    mov rcx, 3600
    div rcx
    cmp rax, 1
    jg .n_hrs
    lea rdi, [s_ix_tr_1hr]
    xor esi, esi
    call __
    pop rbx
    ret
.n_hrs:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ix_tr_nhrs]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    pop rbx
    ret

.do_days:
    lea rax, [rsi + 43200]
    xor edx, edx
    mov rcx, 86400
    div rcx
    cmp rax, 1
    jg .n_days
    lea rdi, [s_ix_tr_1day]
    xor esi, esi
    call __
    pop rbx
    ret
.n_days:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ix_tr_ndays]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    pop rbx
    ret

; Internal helper: format integer count with number_format if > 0
; rdi = Str* count_str -> Str*
_ix_fmt_count:
    push rbx
    test rdi, rdi
    jz .ret_zero
    mov rbx, rdi
    mov rsi, 10
    call str_intval
    cmp rax, 0
    jle .ret_orig
    cvtsi2sd xmm0, rax
    xor edi, edi
    lea rsi, [s_ix_dot_empty]
    lea rdx, [s_ix_comma_sep]
    call rt_number_format
    pop rbx
    ret
.ret_orig:
    mov rax, rbx
    pop rbx
    ret
.ret_zero:
    lea rax, [s_ix_zero]
    pop rbx
    ret

; ============================================================================
; source: wp-admin/index.php:1
; void wp_admin_index_handler(void)
; ============================================================================
global wp_admin_index_handler
wp_admin_index_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64

    call wp_admin_boot
    lea rdi, [s_ix_tr_dash]
    xor esi, esi
    call __
    mov [g_title], rax
    call wp_admin_header

    ; $today = current_time('mysql', 1);
    lea rdi, [s_ix_mysql]
    mov rsi, 1
    call current_time
    mov [rsp + 0], rax          ; today

    ECHO_LIT s_ix_h_open
    ECHO_E s_ix_tr_latact
    ECHO_LIT s_ix_h_h2c

    ; --- Recent Posts ---
    mov rdi, 192
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_rec1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ix_sql_rec2
    BUF_STR r12, [rsp + 0]
    BUF_LIT r12, s_ix_sql_rec3
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .sec_sched
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .sec_sched

    ECHO_LIT s_ix_h_pdiv1
    ECHO_E s_ix_tr_posts
    ECHO_LIT s_ix_h_pdiv2
    ECHO_E s_ix_tr_morep
    ECHO_LIT s_ix_h_pdiv3

    mov rdi, rbx
    call arr_iter_reset
.rp_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .rp_done
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov [g_post], r12
    mov rdi, r12
    lea rsi, [s_ix_k_post_title_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .rp_emit
    mov rdi, r12
    lea rsi, [s_ix_k_ID_bytes]
    call adm_arr_str
    push rax
    lea rdi, [s_ix_tr_postnum]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [s_ix_k_post_title]
    mov rdx, rax
    call arr_set_str
.rp_emit:
    ECHO_LIT s_ix_h_li_ep1
    mov rdi, r12
    lea rsi, [s_ix_k_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_li_ep2
    xor edi, edi
    xor esi, esi
    mov rdx, 1
    call the_title
    ECHO_LIT s_ix_h_li_ep3
    jmp .rp_loop
.rp_done:
    ECHO_LIT s_ix_h_ul_div_c

.sec_sched:
    ECHO_LIT s_ix_h_nl
    ; --- Scheduled Entries ---
    mov rdi, 192
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_sch1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ix_sql_sch2
    BUF_STR r12, [rsp + 0]
    BUF_LIT r12, s_ix_sql_sch3
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .sec_comms
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .sec_comms

    ECHO_LIT s_ix_h_sdiv1
    ECHO_E s_ix_tr_sched
    ECHO_LIT s_ix_h_sdiv2
    mov rdi, rbx
    call arr_iter_reset
.sc_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .sc_done
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_ix_k_ID_bytes]
    call adm_arr_str
    mov r13, rax                ; ID Str*
    mov rdi, r12
    lea rsi, [s_ix_k_post_title_bytes]
    call adm_arr_str
    mov r14, rax
    cmp qword [r14 + STR_LEN], 0
    jne .sc_have_t
    lea rdi, [s_ix_tr_postnum]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    call adm_sprintf1
    mov r14, rax
.sc_have_t:
    ; Build link HTML
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_ix_h_slink1
    BUF_STR r15, r13
    BUF_LIT r15, s_ix_h_slink2
    lea rdi, [s_ix_tr_editp]
    xor esi, esi
    call __
    BUF_STR r15, rax
    BUF_LIT r15, s_ix_h_slink3
    BUF_STR r15, r14
    BUF_LIT r15, s_ix_h_slink4
    mov rdi, r15
    call buf_to_str
    mov r14, rax                ; arg1: link HTML

    ; arg2: human_time_diff(current_time('timestamp', 1), strtotime(post_date_gmt . ' GMT'))
    lea rdi, [s_ix_timestamp]
    mov rsi, 1
    call current_time
    mov rdi, rax
    mov rsi, 10
    call str_intval
    push rax
    mov rdi, r12
    lea rsi, [s_ix_k_post_dgmt_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_ix_GMT]
    call str_concat
    mov rdi, rax
    xor esi, esi
    call rt_strtotime
    mov rsi, rax
    pop rdi
    call _ix_human_time_diff
    mov r15, rax

    ECHO_LIT s_ix_h_li_o
    lea rdi, [s_ix_tr_s_in_s]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r14
    mov rdx, r15
    call adm_echo_sprintf2
    ECHO_LIT s_ix_h_li_c
    jmp .sc_loop
.sc_done:
    ECHO_LIT s_ix_h_ul_div_c

.sec_comms:
    ECHO_LIT s_ix_h_nl
    ; --- Recent Comments ---
    mov rdi, 192
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_com1
    BUF_STR r12, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r12, s_ix_sql_com2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .sec_stats
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .sec_stats

    ECHO_LIT s_ix_h_pdiv1
    ECHO_E s_ix_tr_comms
    ECHO_LIT s_ix_h_cdiv2
    ECHO_E s_ix_tr_morec
    ECHO_LIT s_ix_h_pdiv3

    mov rdi, rbx
    call arr_iter_reset
.cm_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .cm_mod
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov [g_comment], r12

    call get_comment_author_link
    mov r13, rax                ; arg1

    mov rdi, r12
    lea rsi, [s_ix_k_c_post_ID_bytes]
    call adm_arr_int
    mov r14, rax                ; comment_post_ID
    mov rdi, r14
    call get_permalink
    mov r15, rax

    mov rdi, 192
    call adm_new_buf
    push rax
    BUF_LIT rax, s_ix_h_ca1
    mov rax, [rsp]
    BUF_STR rax, r15
    mov rax, [rsp]
    BUF_LIT rax, s_ix_h_ca2
    mov rdi, r12
    lea rsi, [s_ix_k_c_ID_bytes]
    call adm_arr_str
    mov rdi, [rsp]
    BUF_STR rdi, rax
    mov rax, [rsp]
    BUF_LIT rax, s_ix_h_ca3
    mov rdi, r14
    call get_the_title
    mov rdi, [rsp]
    BUF_STR rdi, rax
    mov rax, [rsp]
    BUF_LIT rax, s_ix_h_slink4
    pop rdi
    call buf_to_str
    mov r14, rax                ; arg2

    ECHO_LIT s_ix_h_li_o
    lea rdi, [s_ix_tr_son]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    mov rdx, r14
    call adm_echo_sprintf2

    lea rdi, [s_ix_tr_Edit]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_ix_ed_bef]
    lea rdx, [s_ix_ed_aft]
    call edit_comment_link
    ECHO_LIT s_ix_h_li_c
    jmp .cm_loop

.cm_mod:
    ECHO_LIT s_ix_h_ul_c
    ; Awaiting moderation count
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_cmod1
    BUF_STR r12, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r12, s_ix_sql_cmod2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .cm_close_div
    mov r12, rax
    mov rdi, r12
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .cm_close_div
    mov rdi, r12
    call _ix_fmt_count
    push rax
    ECHO_LIT s_ix_h_cmod1
    lea rdi, [s_ix_tr_cmod]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ix_h_cmod2
.cm_close_div:
    ECHO_LIT s_ix_h_div_c

.sec_stats:
    ECHO_LIT s_ix_h_nl
    ; --- Blog Stats ---
    ECHO_LIT s_ix_h_st1
    ECHO_E s_ix_tr_bstats
    ECHO_LIT s_ix_h_st2

    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_np1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ix_sql_np2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov rdi, rax
    call _ix_fmt_count
    mov r13, rax                ; numposts

    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_np1
    BUF_STR r12, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r12, s_ix_sql_nc2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov rdi, rax
    call _ix_fmt_count
    mov r14, rax                ; numcomms

    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_np1
    BUF_STR r12, [g_wpdb + WPDB_CATEGORIES]
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov rdi, rax
    call _ix_fmt_count
    mov r15, rax                ; numcats

    ; Build 6 ZVal args for rt_sprintf
    mov rdi, r13
    call zval_str
    mov [rsp + 8], rax
    lea rdi, [s_ix_edit_php]
    call zval_str
    mov [rsp + 16], rax
    mov rdi, r14
    call zval_str
    mov [rsp + 24], rax
    lea rdi, [s_ix_editc_php]
    call zval_str
    mov [rsp + 32], rax
    mov rdi, r15
    call zval_str
    mov [rsp + 40], rax
    lea rdi, [s_ix_cats_php]
    call zval_str
    mov [rsp + 48], rax

    lea rdi, [s_ix_tr_statsfmt]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp + 8]
    mov rdx, 6
    call rt_sprintf
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_st3

    ; --- Incoming Links RSS ---
    lea rdi, [s_ix_home_bytes]
    call adm_opt_str
    mov rdi, rax
    call trailingslashit
    mov r13, rax
    lea rdi, [s_ix_url_tech1]
    mov rsi, r13
    lea rdx, [s_ix_url_tech2]
    call adm_str_cat3
    mov rdi, rax
    call fetch_rss
    test rax, rax
    jz .sec_devblog
    mov rdi, rax
    lea rsi, [s_ix_k_items]
    call arr_get_str
    test rax, rax
    jz .sec_devblog
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sec_devblog
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .sec_devblog

    ECHO_LIT s_ix_h_inc1
    ECHO_E s_ix_tr_inclinks
    ECHO_LIT s_ix_h_inc2
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_ix_h_inc3
    ECHO_E s_ix_tr_More
    ECHO_LIT s_ix_h_inc4

    mov rdi, rbx
    xor esi, esi
    mov rdx, 10
    mov rcx, 1
    call arr_slice
    mov rbx, rax
    mov rdi, rbx
    call arr_iter_reset
.inc_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .inc_done
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .inc_loop
    mov r12, [rax + ZVAL_VAL]
    ECHO_LIT s_ix_h_inc_li1
    mov rdi, r12
    lea rsi, [s_ix_k_link_bytes]
    call adm_arr_str
    mov rdi, rax
    call wp_filter_kses
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_inc_li2
    mov rdi, r12
    lea rsi, [s_ix_k_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ix_h_inc_li3
    jmp .inc_loop
.inc_done:
    ECHO_LIT s_ix_h_inc_c

.sec_devblog:
    ECHO_LIT s_ix_h_mid1
    ECHO_E s_ix_tr_dash
    ECHO_LIT s_ix_h_mid2
    ECHO_E s_ix_tr_devintro
    ECHO_LIT s_ix_h_mid3

    ; --- WPASM Development Blog RSS ---
    lea rdi, [s_ix_url_dev]
    call fetch_rss
    test rax, rax
    jz .sec_planet
    mov rdi, rax
    lea rsi, [s_ix_k_items]
    call arr_get_str
    test rax, rax
    jz .sec_planet
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sec_planet
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .sec_planet

    ECHO_LIT s_ix_h_devh3
    mov rdi, rbx
    xor esi, esi
    mov rdx, 3
    mov rcx, 1
    call arr_slice
    mov rbx, rax
    mov rdi, rbx
    call arr_iter_reset
.dev_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .sec_planet
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .dev_loop
    mov r12, [rax + ZVAL_VAL]
    ECHO_LIT s_ix_h_dev1
    mov rdi, r12
    lea rsi, [s_ix_k_link_bytes]
    call adm_arr_str
    mov rdi, rax
    call wp_filter_kses
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_dev2
    mov rdi, r12
    lea rsi, [s_ix_k_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ix_h_dev3
    mov rdi, r12
    lea rsi, [s_ix_k_pubdate_bytes]
    call adm_arr_str
    push rax
    call rt_time
    mov rsi, rax
    pop rdi
    call rt_strtotime
    mov rdi, rax
    xor esi, esi
    call _ix_human_time_diff
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_dev4
    ECHO_E s_ix_tr_ago
    ECHO_LIT s_ix_h_dev5
    mov rdi, r12
    lea rsi, [s_ix_k_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_dev6
    jmp .dev_loop

.sec_planet:
    ; --- Planet WPASM RSS ---
    lea rdi, [s_ix_url_planet]
    call fetch_rss
    test rax, rax
    jz .sec_drafts
    mov rdi, rax
    lea rsi, [s_ix_k_items]
    call arr_get_str
    test rax, rax
    jz .sec_drafts
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sec_drafts
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .sec_drafts

    ECHO_LIT s_ix_h_pl1
    ECHO_E s_ix_tr_othernews
    ECHO_LIT s_ix_h_pl2
    ECHO_E s_ix_tr_more_lo
    ECHO_LIT s_ix_h_pl3

    mov rdi, rbx
    xor esi, esi
    mov rdx, 20
    mov rcx, 1
    call arr_slice
    mov rbx, rax
    mov rdi, rbx
    call arr_iter_reset
.pl_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .pl_done
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .pl_loop
    mov r12, [rax + ZVAL_VAL]
    ECHO_LIT s_ix_h_pl_li1
    mov rdi, r12
    lea rsi, [s_ix_k_link_bytes]
    call adm_arr_str
    mov rdi, rax
    call wp_filter_kses
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ix_h_pl_li2
    mov rdi, r12
    lea rsi, [s_ix_k_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ix_h_pl_li3
    jmp .pl_loop
.pl_done:
    ECHO_LIT s_ix_h_inc_c

.sec_drafts:
    ECHO_LIT s_ix_h_clr

    ; --- Your Drafts ---
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ix_sql_dr1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ix_sql_dr2
    BUF_I64 r12, [g_user_ID]
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .footer
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .footer

    ECHO_LIT s_ix_h_dr1
    ECHO_E s_ix_tr_drafts
    ECHO_LIT s_ix_h_dr2

    xor r13d, r13d              ; i = 0
    mov rdi, rbx
    call arr_iter_reset
.dr_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .dr_done
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    test r13d, r13d
    jz .dr_no_c
    ECHO_LIT s_ix_comma_sp
.dr_no_c:
    inc r13d
    mov rdi, r12
    lea rsi, [s_ix_k_ID_bytes]
    call adm_arr_str
    mov r14, rax
    mov rdi, r12
    lea rsi, [s_ix_k_post_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call str_stripslashes
    mov r15, rax
    cmp qword [r15 + STR_LEN], 0
    jne .dr_emit
    lea rdi, [s_ix_tr_postnum]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r14
    call adm_sprintf1
    mov r15, rax
.dr_emit:
    ECHO_LIT s_ix_h_slink1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_ix_h_slink2
    ECHO_E s_ix_tr_editdr
    ECHO_LIT s_ix_h_slink3
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_ix_h_slink4
    jmp .dr_loop
.dr_done:
    ECHO_LIT s_ix_h_dr3

.footer:
    call wp_admin_footer
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
