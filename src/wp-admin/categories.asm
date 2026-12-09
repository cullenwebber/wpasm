; ============================================================================
; src/wp-admin/categories.asm — WPASM 1.5.2 Categories Admin Screen
; Ported from reference/wp-patched/wp-admin/categories.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_CATEGORIES
%include "admin_internal.inc"

section .rodata
DEFSTR s_ct_edit_php,       "edit.php"
DEFSTR s_ct_act_addcat,     "addcat"
DEFSTR s_ct_act_delete,     "delete"
DEFSTR s_ct_act_edit,       "edit"
DEFSTR s_ct_act_editedcat,  "editedcat"
DEFSTR s_ct_hk_addcat,      "add_category"
DEFSTR s_ct_hk_delcat,      "delete_category"

DEFSTR s_ct_k_action,       "action"
DEFSTR s_ct_k_cat,          "cat"
DEFSTR s_ct_k_cat_ID,       "cat_ID"
DEFSTR s_ct_k_cat_name,     "cat_name"
DEFSTR s_ct_k_cat_nice,     "category_nicename"
DEFSTR s_ct_k_cat_desc,     "category_description"
DEFSTR s_ct_k_cat_par,      "category_parent"
DEFSTR s_ct_k_autoinc,      "Auto_increment"
DEFSTR s_ct_k_message,      "message"

DEFSTR s_ct_loc_m1,         "categories.php?message=1#addcat"
DEFSTR s_ct_loc_m2,         "categories.php?message=2"
DEFSTR s_ct_loc_m3,         "categories.php?message=3"
DEFSTR s_ct_hash_add,       "#addcat"

DEFSTR s_ct_tr_cats,        "Categories"
DEFSTR s_ct_tr_cheat,       "Cheatin&#8217; uh?"
DEFSTR s_ct_tr_cantdel,     "Can't delete the <strong>%s</strong> category: this is the default one"
DEFSTR s_ct_tr_editcat,     "Edit Category"
DEFSTR s_ct_tr_catname,     "Category name:"
DEFSTR s_ct_tr_catslug,     "Category slug:"
DEFSTR s_ct_tr_catpar,      "Category parent:"
DEFSTR s_ct_tr_None,        "None"
DEFSTR s_ct_tr_desc,        "Description:"
DEFSTR s_ct_tr_editbtn,     "Edit category"
DEFSTR s_ct_tr_retlist,     "&laquo; Return to category list"
DEFSTR s_ct_tr_m1,          "Category added."
DEFSTR s_ct_tr_m2,          "Category deleted."
DEFSTR s_ct_tr_m3,          "Category updated."
DEFSTR s_ct_tr_catadd,      'Categories (<a href="%s">add new</a>)'
DEFSTR s_ct_tr_ID,          "ID"
DEFSTR s_ct_tr_Name,        "Name"
DEFSTR s_ct_tr_Desc,        "Description"
DEFSTR s_ct_tr_NumPosts,    "# Posts"
DEFSTR s_ct_tr_Action,      "Action"
DEFSTR s_ct_tr_Note,        "<strong>Note:</strong><br />Deleting a category does not delete posts from that category, it will just set them back to the default category <strong>%s</strong>."
DEFSTR s_ct_tr_addnew,      "Add New Category"
DEFSTR s_ct_tr_name_c,      "Name:"
DEFSTR s_ct_tr_desc_opt,    "Description: (optional)"
DEFSTR s_ct_tr_addbtn,      "Add Category &raquo;"

; SQL fragments
DEFSTR s_ct_sql_status1,    "SHOW TABLE STATUS LIKE '"
DEFSTR s_ct_sql_status2,    "'"
DEFSTR s_ct_sql_ins1,       "INSERT INTO "
DEFSTR s_ct_sql_ins2,       " (cat_ID, cat_name, category_nicename, category_description, category_parent) VALUES ('0', '"
DEFSTR s_ct_sql_ins3,       "', '"
DEFSTR s_ct_sql_ins4,       "')"
DEFSTR s_ct_sql_sel1,       "SELECT * FROM "
DEFSTR s_ct_sql_sel2,       " WHERE cat_ID = '"
DEFSTR s_ct_sql_del1,       "DELETE FROM "
DEFSTR s_ct_sql_upd_p1,     "UPDATE "
DEFSTR s_ct_sql_upd_p2,     " SET category_parent = '"
DEFSTR s_ct_sql_upd_p3,     "' WHERE category_parent = '"
DEFSTR s_ct_sql_upd_p2c1,   "UPDATE "
DEFSTR s_ct_sql_upd_p2c2,   " SET category_id='1' WHERE category_id='"
DEFSTR s_ct_sql_upd1,       "UPDATE "
DEFSTR s_ct_sql_upd2,       " SET cat_name = '"
DEFSTR s_ct_sql_upd3,       "', category_nicename = '"
DEFSTR s_ct_sql_upd4,       "', category_description = '"
DEFSTR s_ct_sql_upd5,       "', category_parent = '"
DEFSTR s_ct_sql_upd6,       "' WHERE cat_ID = '"

; HTML fragments (exact WP 1.5.2 wp-admin/categories.php)
DEFSTR s_ct_ed_1,           10, '<div class="wrap">', 10, " <h2>"
DEFSTR s_ct_ed_2,           "</h2>", 10, ' <form name="editcat" action="categories.php" method="post">', 10, 9, '  <table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, 9, 9, "<tr>", 10, 9, 9, '  <th width="33%" scope="row">'
DEFSTR s_ct_ed_3,           "</th>", 10, 9, 9, '  <td width="67%"><input name="cat_name" type="text" value="'
DEFSTR s_ct_ed_4,           '" size="40" /> <input type="hidden" name="action" value="editedcat" />', 10, '<input type="hidden" name="cat_ID" value="'
DEFSTR s_ct_ed_5,           '" /></td>', 10, 9, 9, "</tr>", 10, 9, 9, "<tr>", 10, 9, 9, 9, '<th scope="row">'
DEFSTR s_ct_ed_6,           "</th>", 10, 9, 9, 9, '<td><input name="category_nicename" type="text" value="'
DEFSTR s_ct_ed_7,           '" size="40" /></td>', 10, 9, 9, "</tr>", 10, 9, 9, "<tr>", 10, 9, 9, 9, '<th scope="row">'
DEFSTR s_ct_ed_8,           "</th>", 10, 9, 9, 9, "<td>        ", 10, 9, 9, 9, "<select name='cat'>", 10, 9, "  <option value='0' "
DEFSTR s_ct_ed_sel,         " selected='selected'"
DEFSTR s_ct_ed_9,           ">"
DEFSTR s_ct_ed_10,          "</option>", 10, 9, "  "
DEFSTR s_ct_ed_11,          9, "  </select></td>", 10, 9, 9, "</tr>", 10, 9, 9, "<tr>", 10, 9, 9, 9, '<th scope="row">'
DEFSTR s_ct_ed_12,          "</th>", 10, 9, 9, 9, '<td><textarea name="category_description" rows="5" cols="50" style="width: 97%;">'
DEFSTR s_ct_ed_13,          "</textarea></td>", 10, 9, 9, "</tr>", 10, 9, 9, "</table>", 10, 9, '  <p class="submit"><input type="submit" name="submit" value="'
DEFSTR s_ct_ed_14,          ' &raquo;" /></p>', 10, " </form>", 10, ' <p><a href="categories.php">'
DEFSTR s_ct_ed_15,          "</a></p>", 10, "</div>", 10, "    "

DEFSTR s_ct_df_msg1,        10, '<div class="updated"><p>'
DEFSTR s_ct_df_msg2,        "</p></div>"
DEFSTR s_ct_nl,             10
DEFSTR s_ct_df_wrap,        10, 10, '<div class="wrap">', 10, 9, "<h2>"
DEFSTR s_ct_df_h2c,         " </h2>", 10, '<table width="100%" cellpadding="3" cellspacing="3">', 10, 9, "<tr>", 10, 9, 9, '<th scope="col">'
DEFSTR s_ct_df_th,          "</th>", 10, '        <th scope="col">'
DEFSTR s_ct_df_th_act,      "</th>", 10, '        <th colspan="2">'
DEFSTR s_ct_df_trc,         "</th>", 10, 9, "</tr>", 10
DEFSTR s_ct_df_tbc,         "</table>", 10, 10, "</div>", 10, 10
DEFSTR s_ct_df_add1,        '<div class="wrap">', 10, "    <p>"
DEFSTR s_ct_df_add2,        "  </p>", 10, "</div>", 10, 10, '<div class="wrap">', 10, "    <h2>"
DEFSTR s_ct_df_add3,        "</h2>", 10, '    <form name="addcat" id="addcat" action="categories.php" method="post">', 10, "        ", 10, "        <p>"
DEFSTR s_ct_df_add4,        "<br />", 10, '        <input type="text" name="cat_name" value="" /></p>', 10, "        <p>"
DEFSTR s_ct_df_add5,        "<br />", 10, "        <select name='cat' class='postform'>", 10, "        <option value='0'>"
DEFSTR s_ct_df_add6,        "</option>", 10, "        "
DEFSTR s_ct_df_add7,        "        </select></p>", 10, "        <p>"
DEFSTR s_ct_df_add8,        " <br />", 10, '        <textarea name="category_description" rows="5" cols="50" style="width: 97%;"></textarea></p>', 10, '        <p class="submit"><input type="hidden" name="action" value="addcat" /><input type="submit" name="submit" value="'
DEFSTR s_ct_df_add9,        '" /></p>', 10, "    </form>", 10, "</div>", 10, 10

section .text

; ============================================================================
; source: wp-admin/categories.php:1
; void wp_admin_categories_handler(void)
; ============================================================================
global wp_admin_categories_handler
wp_admin_categories_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24

    call wp_admin_boot
    lea rdi, [s_ct_tr_cats]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_ct_edit_php]
    mov [g_parent_file], rax

    lea rdi, [s_ct_k_action_bytes]
    call adm_req_str
    mov rbx, rax                ; $action

    ; switch($action)
    mov rdi, rbx
    lea rsi, [s_ct_act_addcat]
    call str_eq
    test rax, rax
    jnz .case_addcat

    mov rdi, rbx
    lea rsi, [s_ct_act_delete]
    call str_eq
    test rax, rax
    jnz .case_delete

    mov rdi, rbx
    lea rsi, [s_ct_act_edit]
    call str_eq
    test rax, rax
    jnz .case_edit

    mov rdi, rbx
    lea rsi, [s_ct_act_editedcat]
    call str_eq
    test rax, rax
    jnz .case_editedcat

    jmp .case_default

; --- case 'addcat' ---
.case_addcat:
    call check_admin_referer
    cmp qword [g_user_level], 3
    jge .add_ok
    lea rdi, [s_ct_tr_cheat]
    call adm_die_tr
.add_ok:
    lea rdi, [s_ct_k_cat_name_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r12, rax                ; cat_name

    ; SHOW TABLE STATUS LIKE '$wpdb->categories'
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_ct_sql_status1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_ct_sql_status2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov rdi, rax
    lea rsi, [s_ct_k_autoinc_bytes]
    call adm_arr_str
    mov r13, rax                ; Auto_increment

    mov rdi, r12
    mov rsi, r13
    call sanitize_title
    mov r13, rax                ; category_nicename

    lea rdi, [s_ct_k_cat_desc_bytes]
    call adm_post_str
    mov r14, rax                ; category_description

    lea rdi, [s_ct_k_cat_bytes]
    call adm_post_int
    mov r15, rax                ; (int) cat

    mov rdi, 256
    call adm_new_buf
    push rax
    BUF_LIT rax, s_ct_sql_ins1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_CATEGORIES]
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_ins2
    mov rax, [rsp]
    BUF_ESC rax, r12
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_ins3
    mov rax, [rsp]
    BUF_ESC rax, r13
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_ins3
    mov rax, [rsp]
    BUF_ESC rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_ins3
    mov rax, [rsp]
    BUF_I64 rax, r15
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_ins4
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, [g_wpdb + WPDB_INSERT_ID]
    call zval_int
    push rax
    lea rdi, [s_ct_hk_addcat]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    lea rdi, [s_ct_loc_m1]
    call adm_header_loc

; --- case 'delete' ---
.case_delete:
    call check_admin_referer
    lea rdi, [s_ct_k_cat_ID_bytes]
    call adm_get_int
    mov r12, rax                ; (int) cat_ID

    mov rdi, r12
    call get_catname
    mov r13, rax                ; cat_name

    cmp r12, 1
    jne .del_lvl
    mov rdi, r13
    xor esi, esi
    call wp_specialchars
    push rax
    lea rdi, [s_ct_tr_cantdel]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    mov rdi, rax
    call adm_die

.del_lvl:
    cmp qword [g_user_level], 3
    jge .del_do
    lea rdi, [s_ct_tr_cheat]
    call adm_die_tr

.del_do:
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_ct_sql_sel1
    BUF_STR r14, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r14, s_ct_sql_sel2
    BUF_I64 r14, r12
    BUF_LIT r14, s_ct_sql_status2
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov rdi, rax
    lea rsi, [s_ct_k_cat_par_bytes]
    call adm_arr_int
    mov r15, rax                ; cat_parent

    ; DELETE category
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_ct_sql_del1
    BUF_STR r14, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r14, s_ct_sql_sel2
    BUF_I64 r14, r12
    BUF_LIT r14, s_ct_sql_status2
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; UPDATE children category_parent
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_ct_sql_upd_p1
    BUF_STR r14, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r14, s_ct_sql_upd_p2
    BUF_I64 r14, r15
    BUF_LIT r14, s_ct_sql_upd_p3
    BUF_I64 r14, r12
    BUF_LIT r14, s_ct_sql_status2
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; UPDATE post2cat SET category_id='1'
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_ct_sql_upd_p2c1
    BUF_STR r14, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT r14, s_ct_sql_upd_p2c2
    BUF_I64 r14, r12
    BUF_LIT r14, s_ct_sql_status2
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, r12
    call zval_int
    push rax
    lea rdi, [s_ct_hk_delcat]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    lea rdi, [s_ct_loc_m2]
    call adm_header_loc

; --- case 'edit' ---
.case_edit:
    call wp_admin_header
    lea rdi, [s_ct_k_cat_ID_bytes]
    call adm_get_int
    mov r12, rax

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_ct_sql_sel1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_ct_sql_sel2
    BUF_I64 r13, r12
    BUF_LIT r13, s_ct_sql_status2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov r13, rax                ; $category

    ECHO_LIT s_ct_ed_1
    ECHO_E s_ct_tr_editcat
    ECHO_LIT s_ct_ed_2
    ECHO_E s_ct_tr_catname
    ECHO_LIT s_ct_ed_3
    mov rdi, r13
    lea rsi, [s_ct_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_ct_ed_4
    mov rdi, r12
    call adm_echo_int
    ECHO_LIT s_ct_ed_5
    ECHO_E s_ct_tr_catslug
    ECHO_LIT s_ct_ed_6
    mov rdi, r13
    lea rsi, [s_ct_k_cat_nice_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ct_ed_7
    ECHO_E s_ct_tr_catpar
    ECHO_LIT s_ct_ed_8

    mov rdi, r13
    lea rsi, [s_ct_k_cat_par_bytes]
    call adm_arr_int
    mov r14, rax                ; category_parent
    test r14, r14
    jnz .ed_has_par
    ECHO_LIT s_ct_ed_sel
.ed_has_par:
    ECHO_LIT s_ct_ed_9
    ECHO_E s_ct_tr_None
    ECHO_LIT s_ct_ed_10
    mov rdi, r12
    mov rsi, r14
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call wp_dropdown_cats
    ECHO_LIT s_ct_ed_11
    ECHO_E s_ct_tr_desc
    ECHO_LIT s_ct_ed_12
    mov rdi, r13
    lea rsi, [s_ct_k_cat_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_ct_ed_13
    ECHO_E s_ct_tr_editbtn
    ECHO_LIT s_ct_ed_14
    ECHO_E s_ct_tr_retlist
    ECHO_LIT s_ct_ed_15
    jmp .footer

; --- case 'editedcat' ---
.case_editedcat:
    call check_admin_referer
    cmp qword [g_user_level], 3
    jge .edc_ok
    lea rdi, [s_ct_tr_cheat]
    call adm_die_tr
.edc_ok:
    lea rdi, [s_ct_k_cat_name_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r12, rax

    lea rdi, [s_ct_k_cat_ID_bytes]
    call adm_post_int
    mov r13, rax                ; (int) cat_ID

    lea rdi, [s_ct_k_cat_bytes]
    call adm_post_int
    mov r14, rax                ; (int) cat

    mov rdi, r13
    call str_from_i64
    push rax
    lea rdi, [s_ct_k_cat_nice_bytes]
    call adm_post_str
    pop rsi
    mov rdi, rax
    call sanitize_title
    mov r15, rax                ; category_nicename

    lea rdi, [s_ct_k_cat_desc_bytes]
    call adm_post_str
    push rax                    ; category_description

    mov rdi, 256
    call adm_new_buf
    push rax
    BUF_LIT rax, s_ct_sql_upd1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_CATEGORIES]
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_upd2
    mov rax, [rsp]
    BUF_ESC rax, r12
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_upd3
    mov rax, [rsp]
    BUF_ESC rax, r15
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_upd4
    mov rdx, [rsp + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_upd5
    mov rax, [rsp]
    BUF_I64 rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_upd6
    mov rax, [rsp]
    BUF_I64 rax, r13
    mov rax, [rsp]
    BUF_LIT rax, s_ct_sql_status2
    pop rdi
    pop rdx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    lea rdi, [s_ct_loc_m3]
    call adm_header_loc

; --- default ---
.case_default:
    call wp_admin_header

    mov rdi, [g_GET]
    lea rsi, [s_ct_k_message_bytes]
    call adm_arr_isset
    test rax, rax
    jz .no_msg
    lea rdi, [s_ct_k_message_bytes]
    call adm_get_int
    mov rbx, rax
    ECHO_LIT s_ct_df_msg1
    cmp rbx, 1
    je .m1
    cmp rbx, 2
    je .m2
    cmp rbx, 3
    je .m3
    jmp .m_end
.m1:
    ECHO_E s_ct_tr_m1
    jmp .m_end
.m2:
    ECHO_E s_ct_tr_m2
    jmp .m_end
.m3:
    ECHO_E s_ct_tr_m3
.m_end:
    ECHO_LIT s_ct_df_msg2

.no_msg:
    ECHO_LIT s_ct_df_wrap
    cmp qword [g_user_level], 3
    jle .h2_plain
    lea rdi, [s_ct_tr_catadd]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_ct_hash_add]
    call adm_echo_sprintf1
    jmp .tbl_hdr
.h2_plain:
    ECHO_E s_ct_tr_cats
.tbl_hdr:
    ECHO_LIT s_ct_df_h2c
    ECHO_E s_ct_tr_ID
    ECHO_LIT s_ct_df_th
    ECHO_E s_ct_tr_Name
    ECHO_LIT s_ct_df_th
    ECHO_E s_ct_tr_Desc
    ECHO_LIT s_ct_df_th
    ECHO_E s_ct_tr_NumPosts
    ECHO_LIT s_ct_df_th_act
    ECHO_E s_ct_tr_Action
    ECHO_LIT s_ct_df_trc

    xor edi, edi
    xor esi, esi
    xor edx, edx
    call cat_rows
    ECHO_LIT s_ct_df_tbc

    cmp qword [g_user_level], 3
    jg .show_add_cat
    ECHO_LIT s_ct_nl
    jmp .footer
.show_add_cat:

    ECHO_LIT s_ct_df_add1
    mov rdi, 1
    call get_catname
    push rax
    lea rdi, [s_ct_tr_Note]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ct_df_add2
    ECHO_E s_ct_tr_addnew
    ECHO_LIT s_ct_df_add3
    ECHO_E s_ct_tr_name_c
    ECHO_LIT s_ct_df_add4
    ECHO_E s_ct_tr_catpar
    ECHO_LIT s_ct_df_add5
    ECHO_E s_ct_tr_None
    ECHO_LIT s_ct_df_add6
    xor edi, edi
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call wp_dropdown_cats
    ECHO_LIT s_ct_df_add7
    ECHO_E s_ct_tr_desc_opt
    ECHO_LIT s_ct_df_add8
    ECHO_E s_ct_tr_addbtn
    ECHO_LIT s_ct_df_add9

.footer:
    call wp_admin_footer
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
