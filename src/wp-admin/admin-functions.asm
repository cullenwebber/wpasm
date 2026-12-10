; ============================================================================
; src/wp-admin/admin-functions.asm — WPASM 1.5.2 Admin Functions & Helpers
; Ported from reference/wp-patched/wp-admin/admin-functions.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_ADMIN_FUNCTIONS
%include "admin_internal.inc"

section .rodata
DEFSTR s_af_empty,          ""
DEFSTR s_af_http_pfx,       "http://"
DEFSTR s_af_www_pfx,        "www."
DEFSTR s_af_slash,          "/"
DEFSTR s_af_dots,           "..."
DEFSTR s_af_sel_attr,       ' selected="selected"'
DEFSTR s_af_sel_sq,         " selected='selected'"
DEFSTR s_af_chk_attr,       ' checked="checked"'
DEFSTR s_af_chk_sp,         'checked="checked" '
DEFSTR s_af_sp,             " "
DEFSTR s_af_nl,             10
DEFSTR s_af_tab,            9
DEFSTR s_af_alt,            "alternate"
DEFSTR s_af_hidden,         " hidden"
DEFSTR s_af_emdash_sp,      "&#8212; "
DEFSTR s_af_endash_sp,      "&#8211; "
DEFSTR s_af_nbsp,           "&nbsp;"
DEFSTR s_af_none,           "#NONE#"
DEFSTR s_af_default,        "default"
DEFSTR s_af_Default,        "Default"
DEFSTR s_af_classic,        "classic"
DEFSTR s_af_admin_php,      "admin.php"
DEFSTR s_af_opt_gen,        "options-general.php"
DEFSTR s_af_edit_php,       "edit.php"
DEFSTR s_af_index_php,      "index.php"
DEFSTR s_af_htaccess,       ".htaccess"
DEFSTR s_af_WPASM,      "WPASM"
DEFSTR s_af_wp_admin,       "/wp-admin"
DEFSTR s_af_wp_admin_sl,    "/wp-admin/"
DEFSTR s_af_themes_dir,     "wp-content/themes"
DEFSTR s_af_plugins_dir,    "wp-content/plugins"
DEFSTR s_af_index_rel,      "/index.php"
DEFSTR s_af_style_rel,      "/style.css"
DEFSTR s_af_dotdot,         ".."
DEFSTR s_af_dotslash,       "./"
DEFSTR s_af_bslash,         "\"
DEFSTR s_af_Safari,         "Safari"
DEFSTR s_af_Firefox,        "Firefox"
DEFSTR s_af_draft,          "draft"
DEFSTR s_af_loc_pfx,        "Location: "
DEFSTR s_af_page_uris,      "page_uris"
DEFSTR s_af_template,       "template"
DEFSTR s_af_stylesheet,     "stylesheet"
DEFSTR s_af_switch_theme,   "switch_theme"
DEFSTR s_af_rec_edited,     "recently_edited"
DEFSTR s_af_chk_ref_act,    "check_admin_referer"
DEFSTR s_af_admin_footer,   "admin_footer"
DEFSTR s_af_toplevel,       "toplevel"
DEFSTR s_af_admin_str,      "admin"
DEFSTR s_af_page_mid,       "_page_"
DEFSTR s_af_re_php_ext,     "!\.php!"
DEFSTR s_af_re_plug_base,   "/^.*wp-content[\\\/]plugins[\\\/]/"
DEFSTR s_af_re_dots,        "|^\.+$|"
DEFSTR s_af_re_dotphp,      "|\.php$|"
DEFSTR s_af_re_tpl_name,    "|Template Name:(.*)|i"
DEFSTR s_af_re_plug_name,   "|Plugin Name:(.*)|i"
DEFSTR s_af_re_plug_uri,    "|Plugin URI:(.*)|i"
DEFSTR s_af_re_plug_desc,   "|Description:(.*)|i"
DEFSTR s_af_re_plug_auth,   "|Author:(.*)|i"
DEFSTR s_af_re_plug_auri,   "|Author URI:(.*)|i"
DEFSTR s_af_re_plug_ver,    "|Version:(.*)|i"

; Keys
DEFSTR s_af_k_cat_ID,       "cat_ID"
DEFSTR s_af_k_cat_name,     "cat_name"
DEFSTR s_af_k_cat_parent,   "category_parent"
DEFSTR s_af_k_cat_desc,     "category_description"
DEFSTR s_af_k_children,     "children"
DEFSTR s_af_k_checked,      "checked"
DEFSTR s_af_k_ID,           "ID"
DEFSTR s_af_k_post_parent,  "post_parent"
DEFSTR s_af_k_post_title,   "post_title"
DEFSTR s_af_k_post_name,    "post_name"
DEFSTR s_af_k_post_status,  "post_status"
DEFSTR s_af_k_post_date,    "post_date"
DEFSTR s_af_k_post_mod,     "post_modified"
DEFSTR s_af_k_comment_date, "comment_date"
DEFSTR s_af_k_user_level,   "user_level"
DEFSTR s_af_k_user_login,   "user_login"
DEFSTR s_af_k_meta_id,      "meta_id"
DEFSTR s_af_k_meta_key,     "meta_key"
DEFSTR s_af_k_meta_value,   "meta_value"
DEFSTR s_af_k_siteurl,      "siteurl"
DEFSTR s_af_k_home,         "home"
DEFSTR s_af_k_gmt_offset,   "gmt_offset"
DEFSTR s_af_k_path,         "path"
DEFSTR s_af_k_tpl_files,    "Template Files"
DEFSTR s_af_k_Name,         "Name"
DEFSTR s_af_k_Title,        "Title"
DEFSTR s_af_k_Description,  "Description"
DEFSTR s_af_k_Author,       "Author"
DEFSTR s_af_k_Version,      "Version"
DEFSTR s_af_k_Template,     "Template"
DEFSTR s_af_k_HTTP_REF,     "HTTP_REFERER"
DEFSTR s_af_k_HTTP_UA,      "HTTP_USER_AGENT"
DEFSTR s_af_k_PHP_SELF,     "PHP_SELF"
DEFSTR s_af_k_SCRIPT_FN,    "SCRIPT_FILENAME"
DEFSTR s_af_k_mksel,        "metakeyselect"
DEFSTR s_af_k_mkinp,        "metakeyinput"
DEFSTR s_af_k_mkval,        "metavalue"

; SQL fragments
DEFSTR s_af_sql_cats1,      "SELECT cat_ID FROM "
DEFSTR s_af_sql_cats2,      " WHERE category_parent = "
DEFSTR s_af_sql_cats_ord_id," ORDER BY cat_id"
DEFSTR s_af_sql_cats_ord_nm," ORDER BY cat_name"
DEFSTR s_af_sql_p2c1,       "SELECT category_id FROM "
DEFSTR s_af_sql_p2c2,       ", "
DEFSTR s_af_sql_p2c3,       " WHERE "
DEFSTR s_af_sql_p2c4,       ".category_id = cat_ID AND "
DEFSTR s_af_sql_p2c5,       ".post_id = '"
DEFSTR s_af_sql_p2c6,       "'"
DEFSTR s_af_sql_allcats1,   "SELECT * FROM "
DEFSTR s_af_sql_allcats2,   " ORDER BY cat_name"
DEFSTR s_af_sql_cnt1,       "SELECT COUNT(post_id) FROM "
DEFSTR s_af_sql_cnt2,       " WHERE category_id = "
DEFSTR s_af_sql_pages1,     "SELECT * FROM "
DEFSTR s_af_sql_pages2,     " WHERE post_status = 'static' ORDER BY menu_order"
DEFSTR s_af_sql_pdrop1,     "SELECT ID, post_parent, post_title FROM "
DEFSTR s_af_sql_pdrop2,     " WHERE post_parent = "
DEFSTR s_af_sql_pdrop3,     " AND post_status = 'static' ORDER BY menu_order"
DEFSTR s_af_sql_prule1,     "SELECT ID, post_name FROM "
DEFSTR s_af_sql_prule2,     " WHERE post_status = 'static' ORDER BY post_parent DESC"
DEFSTR s_af_sql_hmeta1,     "SELECT meta_key, meta_value, meta_id, post_id FROM "
DEFSTR s_af_sql_hmeta2,     " WHERE post_id = '"
DEFSTR s_af_sql_hmeta3,     "' ORDER BY meta_key,meta_id"
DEFSTR s_af_sql_mkeys1,     "SELECT meta_key FROM "
DEFSTR s_af_sql_mkeys2,     " GROUP BY meta_key ORDER BY meta_key"
DEFSTR s_af_sql_mform2,     " GROUP BY meta_key ORDER BY meta_id DESC LIMIT 10"
DEFSTR s_af_sql_ameta1,     "INSERT INTO "
DEFSTR s_af_sql_ameta2,     " (post_id,meta_key,meta_value) VALUES ('"
DEFSTR s_af_sql_ameta3,     "','"
DEFSTR s_af_sql_ameta4,     "')"
DEFSTR s_af_sql_dmeta1,     "DELETE FROM "
DEFSTR s_af_sql_dmeta2,     " WHERE meta_id = '"
DEFSTR s_af_sql_dmeta3,     "' AND post_id = '"
DEFSTR s_af_sql_umeta1,     "UPDATE "
DEFSTR s_af_sql_umeta2,     " SET meta_key = '"
DEFSTR s_af_sql_umeta3,     "', meta_value = '"
DEFSTR s_af_sql_umeta4,     "' WHERE meta_id = '"

; HTML fragments — exact byte-for-byte WP 1.5.2 markup
DEFSTR s_af_wnc_1,          '<label for="category-'
DEFSTR s_af_wnc_2,          '" class="selectit"><input value="'
DEFSTR s_af_wnc_3,          '" type="checkbox" name="post_category[]" id="category-'
DEFSTR s_af_wnc_4,          '"'
DEFSTR s_af_wnc_5,          '/> '
DEFSTR s_af_wnc_6,          "</label>", 10
DEFSTR s_af_wnc_nest_o,     10, "<span class='cat-nest'>", 10
DEFSTR s_af_wnc_nest_c,     "</span>", 10

DEFSTR s_af_cr_ed1,         "<a href='categories.php?action=edit&amp;cat_ID="
DEFSTR s_af_cr_ed2,         "' class='edit'>"
DEFSTR s_af_cr_ed3,         "</a></td><td><a href='categories.php?action=delete&amp;cat_ID="
DEFSTR s_af_cr_ed4,         `' onclick="return confirm('`
DEFSTR s_af_cr_ed5,         `')" class='delete'>`
DEFSTR s_af_cr_ed6,         "</a>"
DEFSTR s_af_cr_confirm,     "You are about to delete the category \'%s\'.  All of its posts will go to the default category.\n  \'OK\' to delete, \'Cancel\' to stop."
DEFSTR s_af_tr_o,           "<tr class='"
DEFSTR s_af_tr_th,          "'><th scope='row'>"
DEFSTR s_af_th_td,          "</th><td>"
DEFSTR s_af_cr_td2,         "</td>", 10, 9, 9, 9, 9, "<td>"
DEFSTR s_af_cr_end,         "</td>", 10, 9, 9, 9, 9, "</tr>"

DEFSTR s_af_pr_1,           "  <tr class='"
DEFSTR s_af_pr_2,           "'> ", 10, '    <th scope="row">'
DEFSTR s_af_pr_3,           "</th> ", 10, "    <td>", 10, "      "
DEFSTR s_af_pr_4,           " ", 10, "    </td> ", 10, "    <td>"
DEFSTR s_af_pr_5,           "</td>", 10, "    <td>"
DEFSTR s_af_pr_6,           "</td> ", 10, 9, '<td><a href="'
DEFSTR s_af_pr_7,           '" rel="permalink" class="edit">'
DEFSTR s_af_pr_8,           "</a></td>", 10, "    <td>"
DEFSTR s_af_pr_9,           "</td> ", 10, "    <td>"
DEFSTR s_af_pr_10,          "</td> ", 10, "  </tr> ", 10, 10
DEFSTR s_af_pr_ed1,         "<a href='post.php?action=edit&amp;post="
DEFSTR s_af_pr_del1,        "<a href='post.php?action=delete&amp;post="
DEFSTR s_af_pr_del2,        `' class='delete' onclick="return confirm('`
DEFSTR s_af_pr_del3,        `')">`
DEFSTR s_af_pr_confirm,     "You are about to delete this post \'%s\'\n  \'OK\' to delete, \'Cancel\' to stop."
DEFSTR s_af_date_pg,        "Y-m-d g:i a"

DEFSTR s_af_opt_o,          10, 9, "<option value='"
DEFSTR s_af_opt_m,          "'>"
DEFSTR s_af_opt_m2,         "'"
DEFSTR s_af_opt_gt,         ">"
DEFSTR s_af_opt_c,          "</option>"

DEFSTR s_af_lm_head1,       "<table id='meta-list' cellpadding=", '"3">', 10, 9, "<tr>", 10, 9, 9, "<th>"
DEFSTR s_af_lm_head2,       "</th>", 10, 9, 9, "<th>"
DEFSTR s_af_lm_head3,       "</th>", 10, 9, 9, "<th colspan='2'>"
DEFSTR s_af_lm_head4,       "</th>", 10, 9, "</tr>", 10
DEFSTR s_af_lm_r1,          10, 9, "<tr class='"
DEFSTR s_af_lm_r2,          "'>", 10, 9, 9, "<td valign='top'><input name='meta["
DEFSTR s_af_lm_r3,          "][key]' tabindex='6' type='text' size='20' value='"
DEFSTR s_af_lm_r4,          "' /></td>", 10, 9, 9, "<td><textarea name='meta["
DEFSTR s_af_lm_r5,          "][value]' tabindex='6' rows='2' cols='30'>"
DEFSTR s_af_lm_r6,          "</textarea></td>", 10, 9, 9, "<td align='center' width='10%'><input name='updatemeta' type='submit' class='updatemeta' tabindex='6' value='"
DEFSTR s_af_lm_r7,          "' /></td>", 10, 9, 9, "<td align='center' width='10%'><input name='deletemeta["
DEFSTR s_af_lm_r8,          "]' type='submit' class='deletemeta' tabindex='6' value='"
DEFSTR s_af_lm_r9,          "' /></td>", 10, 9, "</tr>", 10
DEFSTR s_af_lm_foot,        10, 9, "</table>", 10

DEFSTR s_af_mf_1,           "<h3>"
DEFSTR s_af_mf_2,           "</h3>", 10, '<table cellspacing="3" cellpadding="3">', 10, 9, "<tr>", 10, '<th colspan="2">'
DEFSTR s_af_mf_3,           "</th>", 10, "<th>"
DEFSTR s_af_mf_4,           "</th>", 10, "</tr>", 10, 9, '<tr valign="top">', 10, 9, 9, '<td align="right" width="18%">', 10
DEFSTR s_af_mf_sel1,        '<select id="metakeyselect" name="metakeyselect" tabindex="7">', 10, '<option value="#NONE#">'
DEFSTR s_af_mf_sel2,        "</option>", 10
DEFSTR s_af_mf_sel3,        "</select> "
DEFSTR s_af_mf_inp,         "</td>", 10, '<td><input type="text" id="metakeyinput" name="metakeyinput" tabindex="7" /></td>', 10, 9, 9, '<td><textarea id="metavalue" name="metavalue" rows="3" cols="25" tabindex="8"></textarea></td>', 10, 9, "</tr>", 10, 10, "</table>", 10, '<p class="submit"><input type="submit" name="updatemeta" tabindex="9" value="'
DEFSTR s_af_mf_end,         '" /></p>', 10

DEFSTR s_af_tt_1,           '<fieldset><legend><input type="checkbox" class="checkbox" name="edit_date" value="1" id="timestamp" '
DEFSTR s_af_tt_2,           '/> <label for="timestamp">'
DEFSTR s_af_tt_3,           "</label></legend><select name=", '"mm">', 10
DEFSTR s_af_tt_opt1,        9, 9, 9, '<option value="'
DEFSTR s_af_tt_opt2,        '"'
DEFSTR s_af_tt_opt3,        "</option>", 10
DEFSTR s_af_tt_m1,          "</select>", 10, '<input type="text" name="jj" value="'
DEFSTR s_af_tt_m2,          '" size="2" maxlength="2" />', 10, '<input type="text" name="aa" value="'
DEFSTR s_af_tt_m3,          '" size="4" maxlength="5" /> @ ', 10, '<input type="text" name="hh" value="'
DEFSTR s_af_tt_m4,          '" size="2" maxlength="2" /> : ', 10, '<input type="text" name="mn" value="'
DEFSTR s_af_tt_m5,          '" size="2" maxlength="2" /> ', 10, '<input type="hidden" name="ss" value="'
DEFSTR s_af_tt_m6,          '" size="2" maxlength="2" /> ', 10
DEFSTR s_af_tt_ex,          ": ", 10, 9
DEFSTR s_af_tt_comma,       ", "
DEFSTR s_af_tt_at,          " @ "
DEFSTR s_af_tt_colon,       ":"
DEFSTR s_af_tt_end,         "</fieldset>", 10, 9

DEFSTR s_af_qt_1,           10, 9, '<div id="quicktags">', 10, 9, '<a href="http://wordpress.org/docs/reference/post/#quicktags" title="'
DEFSTR s_af_qt_2,           '">'
DEFSTR s_af_qt_3,           "</a>:", 10, 9, '<script src="quicktags.js" type="text/javascript"></script>', 10, 9, '<script type="text/javascript">edToolbar();</script>', 10, "</div>"

DEFSTR s_af_ff_1,           10, 9, '<p id="firefoxlink" style="text-align: center;"><a href="http://spreadfirefox.com/community/?q=affiliates&amp;id=2490&amp;t=1" title="'
DEFSTR s_af_ff_2,           '"><img src="../wp-images/get-firefox.png" alt="Get Firefox" /></a></p>', 10, 9

; Translatable strings
DEFSTR s_af_tr_Edit,        "Edit"
DEFSTR s_af_tr_Delete,      "Delete"
DEFSTR s_af_tr_View,        "View"
DEFSTR s_af_tr_Key,         "Key"
DEFSTR s_af_tr_Value,       "Value"
DEFSTR s_af_tr_Action,      "Action"
DEFSTR s_af_tr_Update,      "Update"
DEFSTR s_af_tr_AddCFHead,   "Add a new custom field to this post:"
DEFSTR s_af_tr_Select,      "- Select -"
DEFSTR s_af_tr_or,          "or"
DEFSTR s_af_tr_AddCFBtn,    "Add Custom Field &raquo;"
DEFSTR s_af_tr_EditTs,      "Edit timestamp"
DEFSTR s_af_tr_ExistTs,     "Existing timestamp"
DEFSTR s_af_tr_RefErr,      'Sorry, you need to <a href="http://codex.wordpress.org/Enable_Sending_Referrers">enable sending referrers</a> for this feature to work.'
DEFSTR s_af_tr_HelpQT,      "Help with quicktags"
DEFSTR s_af_tr_QT,          "Quicktags"
DEFSTR s_af_tr_ThumbErr,    "Filetype not supported. Thumbnail not created."
DEFSTR s_af_tr_Val1,        'Sorry, can&#8217;t edit files with ".." in the name. If you are trying to edit a file in your WPASM home directory, you can just type the name of the file in.'
DEFSTR s_af_tr_Val2,        "Sorry, can&#8217;t call files with their real path."
DEFSTR s_af_tr_Val3,        "Sorry, that file cannot be edited."
DEFSTR s_af_tr_Firefox,     "WPASM recommends the open-source Firefox browser"
DEFSTR s_af_tr_PlugHome,    "Visit plugin homepage"
DEFSTR s_af_tr_AuthHome,    "Visit author homepage"

; Date format chars
DEFSTR s_af_d,              "d"
DEFSTR s_af_m,              "m"
DEFSTR s_af_Y,              "Y"
DEFSTR s_af_H,              "H"
DEFSTR s_af_i,              "i"
DEFSTR s_af_s,              "s"

; Markers
DEFSTR s_af_begin_pfx,      "# BEGIN "
DEFSTR s_af_end_pfx,        "# END "

; Plugin anchor fragments
DEFSTR s_af_a1,             '<a href="'
DEFSTR s_af_a2,             '" title="'
DEFSTR s_af_a3,             '">'
DEFSTR s_af_a4,             "</a>"

; File descriptions table (admin-functions.php:927-948)
DEFSTR s_fd_k0,  "index.php"
DEFSTR s_fd_v0,  "Main Template"
DEFSTR s_fd_k1,  "style.css"
DEFSTR s_fd_v1,  "Stylesheet"
DEFSTR s_fd_k2,  "comments.php"
DEFSTR s_fd_v2,  "Comments Template"
DEFSTR s_fd_k3,  "comments-popup.php"
DEFSTR s_fd_v3,  "Popup Comments Template"
DEFSTR s_fd_k4,  "footer.php"
DEFSTR s_fd_v4,  "Footer Template"
DEFSTR s_fd_k5,  "header.php"
DEFSTR s_fd_v5,  "Header Template"
DEFSTR s_fd_k6,  "sidebar.php"
DEFSTR s_fd_v6,  "Sidebar Template"
DEFSTR s_fd_k7,  "archive.php"
DEFSTR s_fd_v7,  "Archive Template"
DEFSTR s_fd_k8,  "category.php"
DEFSTR s_fd_v8,  "Category Template"
DEFSTR s_fd_k9,  "page.php"
DEFSTR s_fd_v9,  "Page Template"
DEFSTR s_fd_k10, "search.php"
DEFSTR s_fd_v10, "Search Template"
DEFSTR s_fd_k11, "single.php"
DEFSTR s_fd_v11, "Post Template"
DEFSTR s_fd_k12, "404.php"
DEFSTR s_fd_v12, "404 Template"
DEFSTR s_fd_k13, "my-hacks.php"
DEFSTR s_fd_v13, "my-hacks.php (legacy hacks support)"
DEFSTR s_fd_k14, ".htaccess"
DEFSTR s_fd_v14, ".htaccess (for rewrite rules)"
DEFSTR s_fd_k15, "wp-layout.css"
DEFSTR s_fd_v15, "Stylesheet"
DEFSTR s_fd_k16, "wp-comments.php"
DEFSTR s_fd_v16, "Comments Template"
DEFSTR s_fd_k17, "wp-comments-popup.php"
DEFSTR s_fd_v17, "Popup Comments Template"

align 8
file_desc_tbl:
    dq s_fd_k0,  s_fd_v0
    dq s_fd_k1,  s_fd_v1
    dq s_fd_k2,  s_fd_v2
    dq s_fd_k3,  s_fd_v3
    dq s_fd_k4,  s_fd_v4
    dq s_fd_k5,  s_fd_v5
    dq s_fd_k6,  s_fd_v6
    dq s_fd_k7,  s_fd_v7
    dq s_fd_k8,  s_fd_v8
    dq s_fd_k9,  s_fd_v9
    dq s_fd_k10, s_fd_v10
    dq s_fd_k11, s_fd_v11
    dq s_fd_k12, s_fd_v12
    dq s_fd_k13, s_fd_v13
    dq s_fd_k14, s_fd_v14
    dq s_fd_k15, s_fd_v15
    dq s_fd_k16, s_fd_v16
    dq s_fd_k17, s_fd_v17
    dq 0, 0

section .text

; ============================================================================
; Internal Ergonomics Helpers (used by all A5 modules)
; ============================================================================

global adm_new_buf
adm_new_buf:
    push rbx
    mov rbx, rdi
    mov rdi, BUF_SIZE
    call req_alloc
    push rax
    mov rdi, rax
    mov rsi, rbx
    call buf_init
    pop rax
    pop rbx
    ret

global adm_echo_s
adm_echo_s:
    test rdi, rdi
    jz .done
    mov rsi, [rdi + STR_LEN]
    test rsi, rsi
    jz .done
    mov rdi, [rdi + STR_PTR]
    jmp http_write
.done:
    ret

global adm_echo_esc
adm_echo_esc:
    test rdi, rdi
    jz .done
    sub rsp, 8
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call adm_echo_s
    add rsp, 8
.done:
    ret

global adm_echo_esc0
adm_echo_esc0:
    test rdi, rdi
    jz .done
    sub rsp, 8
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call adm_echo_s
    add rsp, 8
.done:
    ret

global adm_echo_int
adm_echo_int:
    sub rsp, 8
    call str_from_i64
    mov rdi, rax
    call adm_echo_s
    add rsp, 8
    ret

global adm_echo_tr
adm_echo_tr:
    xor esi, esi
    jmp _e

global adm_buf_str
adm_buf_str:
    test rsi, rsi
    jz .done
    jmp buf_append_str
.done:
    ret

global adm_buf_sql_esc
adm_buf_sql_esc:
    push rbx
    mov rbx, rdi
    test rsi, rsi
    jz .done
    mov rdi, rsi
    call wpdb_escape
    mov rdi, rbx
    mov rsi, rax
    call adm_buf_str
.done:
    pop rbx
    ret

; Str* adm_arr_str(PhpArray* arr, char* key_cstr) — never NULL
global adm_arr_str
adm_arr_str:
    sub rsp, 8
    test rdi, rdi
    jz .empty
    call arr_get_cstr
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .empty
    add rsp, 8
    ret
.empty:
    lea rax, [s_af_empty]
    add rsp, 8
    ret

global adm_arr_int
adm_arr_int:
    sub rsp, 8
    test rdi, rdi
    jz .zero
    call arr_get_cstr
    test rax, rax
    jz .zero
    mov rdi, rax
    call zval_to_int
    add rsp, 8
    ret
.zero:
    xor eax, eax
    add rsp, 8
    ret

global adm_arr_isset
adm_arr_isset:
    sub rsp, 8
    test rdi, rdi
    jz .no
    call arr_get_cstr
    test rax, rax
    jz .no
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .no
    mov rax, 1
    add rsp, 8
    ret
.no:
    xor eax, eax
    add rsp, 8
    ret

global adm_get_str
adm_get_str:
    mov rsi, rdi
    mov rdi, [g_GET]
    jmp adm_arr_str

global adm_post_str
adm_post_str:
    mov rsi, rdi
    mov rdi, [g_POST]
    jmp adm_arr_str

global adm_req_str
adm_req_str:
    push rbx
    mov rbx, rdi
    mov rdi, [g_POST]
    mov rsi, rbx
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .done
    mov rdi, [g_GET]
    mov rsi, rbx
    call adm_arr_str
.done:
    pop rbx
    ret

global adm_cookie_str
adm_cookie_str:
    mov rsi, rdi
    mov rdi, [g_COOKIE]
    jmp adm_arr_str

global adm_server_str
adm_server_str:
    mov rsi, rdi
    mov rdi, [g_SERVER]
    jmp adm_arr_str

global adm_get_int
adm_get_int:
    mov rsi, rdi
    mov rdi, [g_GET]
    jmp adm_arr_int

global adm_post_int
adm_post_int:
    mov rsi, rdi
    mov rdi, [g_POST]
    jmp adm_arr_int

global adm_req_int
adm_req_int:
    sub rsp, 8
    call adm_req_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    add rsp, 8
    ret

global adm_opt_str
adm_opt_str:
    sub rsp, 8
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jnz .ok
    lea rax, [s_af_empty]
.ok:
    add rsp, 8
    ret

global adm_opt_int
adm_opt_int:
    sub rsp, 8
    call adm_opt_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    add rsp, 8
    ret

global adm_die
adm_die:
    sub rsp, 8
    call adm_echo_s
    xor edi, edi
    call wp_die_abort
    add rsp, 8
    ret

global adm_die_cstr
adm_die_cstr:
    sub rsp, 8
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort
    add rsp, 8
    ret

global adm_die_tr
adm_die_tr:
    sub rsp, 8
    xor esi, esi
    call __
    mov rdi, rax
    call adm_echo_s
    xor edi, edi
    call wp_die_abort
    add rsp, 8
    ret

global adm_redirect
adm_redirect:
    sub rsp, 8
    call wp_redirect
    xor edi, edi
    call wp_die_abort
    add rsp, 8
    ret

global adm_header_loc
adm_header_loc:
    sub rsp, 8
    lea rsi, [s_af_loc_pfx]
    xchg rdi, rsi
    call str_concat
    mov rdi, rax
    mov rsi, 1
    mov rdx, 302
    call http_header
    xor edi, edi
    call wp_die_abort
    add rsp, 8
    ret

global adm_file_exists
adm_file_exists:
    sub rsp, 8
    test rdi, rdi
    jz .no
    mov rdi, [rdi + STR_PTR]
    xor esi, esi                ; F_OK
    call sys_access
    test rax, rax
    jnz .no
    mov rax, 1
    add rsp, 8
    ret
.no:
    xor eax, eax
    add rsp, 8
    ret

global adm_is_writable
adm_is_writable:
    sub rsp, 8
    test rdi, rdi
    jz .no
    mov rdi, [rdi + STR_PTR]
    mov esi, W_OK
    call sys_access
    test rax, rax
    jnz .no
    mov rax, 1
    add rsp, 8
    ret
.no:
    xor eax, eax
    add rsp, 8
    ret

global adm_is_dir
adm_is_dir:
    sub rsp, 152
    test rdi, rdi
    jz .no
    mov rdi, [rdi + STR_PTR]
    mov rsi, rsp
    call sys_stat
    test rax, rax
    jnz .no
    mov eax, [rsp + STAT_ST_MODE]
    and eax, S_IFMT
    cmp eax, S_IFDIR
    jne .no
    mov rax, 1
    add rsp, 152
    ret
.no:
    xor eax, eax
    add rsp, 152
    ret

global adm_file_mtime
adm_file_mtime:
    sub rsp, 152
    test rdi, rdi
    jz .zero
    mov rdi, [rdi + STR_PTR]
    mov rsi, rsp
    call sys_stat
    test rax, rax
    jnz .zero
    mov rax, [rsp + STAT_ST_MTIME]
    add rsp, 152
    ret
.zero:
    xor eax, eax
    add rsp, 152
    ret

; PhpArray* adm_readdir_list(Str* dirpath)
global adm_readdir_list
adm_readdir_list:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    call arr_new
    mov rbx, rax                ; result array
    test r12, r12
    jz .done
    mov rdi, [r12 + STR_PTR]
    mov rsi, O_RDONLY | O_DIRECTORY
    xor edx, edx
    call sys_open
    test rax, rax
    js .done
    mov r13, rax                ; dir fd
    mov rdi, 4096
    call req_alloc
    mov r14, rax                ; dirent buffer
.rd_loop:
    mov rdi, r13
    mov rsi, r14
    mov rdx, 4096
    call sys_getdents64
    test rax, rax
    jle .rd_close
    mov r15, rax                ; nbytes
    xor ecx, ecx                ; offset
.ent_loop:
    cmp rcx, r15
    jge .rd_loop
    ; linux_dirent64: +0 d_ino(8), +8 d_off(8), +16 d_reclen(2), +18 d_type(1), +19 d_name
    movzx edx, word [r14 + rcx + 16]
    test edx, edx
    jz .rd_close
    push rcx
    push rdx
    lea rdi, [r14 + rcx + 19]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    pop rdx
    pop rcx
    add rcx, rdx
    jmp .ent_loop
.rd_close:
    mov rdi, r13
    call sys_close
.done:
    mov rax, rbx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Str* adm_sprintf1(Str* fmt, Str* a1)
global adm_sprintf1
adm_sprintf1:
    push rbx
    sub rsp, 16
    mov rbx, rdi
    mov rdi, rsi
    call zval_str
    mov [rsp], rax
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 1
    call rt_sprintf
    add rsp, 16
    pop rbx
    ret

; Str* adm_sprintf2(Str* fmt, Str* a1, Str* a2)
global adm_sprintf2
adm_sprintf2:
    push rbx
    push r12
    sub rsp, 24
    mov rbx, rdi
    mov r12, rdx
    mov rdi, rsi
    call zval_str
    mov [rsp], rax
    mov rdi, r12
    call zval_str
    mov [rsp + 8], rax
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 2
    call rt_sprintf
    add rsp, 24
    pop r12
    pop rbx
    ret

; Str* adm_sprintf3(Str* fmt, Str* a1, Str* a2, Str* a3)
global adm_sprintf3
adm_sprintf3:
    push rbx
    push r12
    push r13
    sub rsp, 32
    mov rbx, rdi
    mov r12, rdx
    mov r13, rcx
    mov rdi, rsi
    call zval_str
    mov [rsp], rax
    mov rdi, r12
    call zval_str
    mov [rsp + 8], rax
    mov rdi, r13
    call zval_str
    mov [rsp + 16], rax
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 3
    call rt_sprintf
    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret

global adm_echo_sprintf1
adm_echo_sprintf1:
    sub rsp, 8
    call adm_sprintf1
    mov rdi, rax
    call adm_echo_s
    add rsp, 8
    ret

global adm_echo_sprintf2
adm_echo_sprintf2:
    sub rsp, 8
    call adm_sprintf2
    mov rdi, rax
    call adm_echo_s
    add rsp, 8
    ret

global adm_echo_sprintf3
adm_echo_sprintf3:
    sub rsp, 8
    call adm_sprintf3
    mov rdi, rax
    call adm_echo_s
    add rsp, 8
    ret

global adm_str_cat2
adm_str_cat2:
    test rdi, rdi
    jnz .ok1
    lea rdi, [s_af_empty]
.ok1:
    test rsi, rsi
    jnz .ok2
    lea rsi, [s_af_empty]
.ok2:
    jmp str_concat

global adm_str_cat3
adm_str_cat3:
    push rbx
    mov rbx, rdx
    call adm_str_cat2
    mov rdi, rax
    mov rsi, rbx
    call adm_str_cat2
    pop rbx
    ret

global adm_str_cat4
adm_str_cat4:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdx
    mov r12, rcx
    call adm_str_cat2
    mov rdi, rax
    mov rsi, rbx
    call adm_str_cat2
    mov rdi, rax
    mov rsi, r12
    call adm_str_cat2
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:3
; Str* url_shorten(Str* url)
; ============================================================================
global url_shorten
url_shorten:
    push rbx
    call str_stripslashes
    lea rdi, [s_af_http_pfx]
    lea rsi, [s_af_empty]
    mov rdx, rax
    call str_replace
    lea rdi, [s_af_www_pfx]
    lea rsi, [s_af_empty]
    mov rdx, rax
    call str_replace
    mov rbx, rax
    ; if '/' == substr($short_url, -1) -> strip trailing '/'
    mov rcx, [rbx + STR_LEN]
    test rcx, rcx
    jz .chk_len
    mov rax, [rbx + STR_PTR]
    cmp byte [rax + rcx - 1], '/'
    jne .chk_len
    mov rdi, rbx
    xor esi, esi
    mov rdx, -1
    mov rcx, 1
    call str_substr
    mov rbx, rax
.chk_len:
    cmp qword [rbx + STR_LEN], 35
    jle .done
    mov rdi, rbx
    xor esi, esi
    mov rdx, 32
    mov rcx, 1
    call str_substr
    mov rdi, rax
    lea rsi, [s_af_dots]
    call str_concat
    mov rbx, rax
.done:
    mov rax, rbx
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:13
; void selected(Str* selected, Str* current)
; ============================================================================
global selected
selected:
    sub rsp, 8
    test rdi, rdi
    jz .done
    test rsi, rsi
    jz .done
    call str_eq
    test rax, rax
    jz .done
    ECHO_LIT s_af_sel_attr
.done:
    add rsp, 8
    ret

global selected_int
selected_int:
    cmp rdi, rsi
    jne .done
    sub rsp, 8
    ECHO_LIT s_af_sel_attr
    add rsp, 8
.done:
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:17
; void checked(Str* checked, Str* current)
; ============================================================================
global checked
checked:
    sub rsp, 8
    test rdi, rdi
    jz .done
    test rsi, rsi
    jz .done
    call str_eq
    test rax, rax
    jz .done
    ECHO_LIT s_af_chk_attr
.done:
    add rsp, 8
    ret

global checked_int
checked_int:
    cmp rdi, rsi
    jne .done
    sub rsp, 8
    ECHO_LIT s_af_chk_attr
    add rsp, 8
.done:
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:21
; PhpArray* return_categories_list(int64_t parent, int64_t sortbyname)
; ============================================================================
global return_categories_list
return_categories_list:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; parent
    mov r12, rsi                ; sortbyname

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_af_sql_cats1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_af_sql_cats2
    BUF_I64 r13, rbx
    test r12, r12
    jz .ord_id
    BUF_LIT r13, s_af_sql_cats_ord_nm
    jmp .run_q
.ord_id:
    BUF_LIT r13, s_af_sql_cats_ord_id
.run_q:
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax

    call arr_new
    mov rbx, rax                ; $cats = array()
    test r12, r12
    jz .done
    mov rdi, r12
    call arr_iter_reset
.loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .done
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .got_row
    cmp qword [rax + ZVAL_TYPE], Z_OBJ
    jne .loop
.got_row:
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_af_k_cat_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:55
; PhpArray* get_nested_categories(int64_t default_cat, int64_t parent)
; ============================================================================
global get_nested_categories
get_nested_categories:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; default
    mov r12, rsi                ; parent

    ; Build checked_categories
    mov rax, [g_adm_post_ID]
    test rax, rax
    jz .use_def
    mov rdi, 192
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_af_sql_p2c1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_af_sql_p2c2
    BUF_STR r13, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT r13, s_af_sql_p2c3
    BUF_STR r13, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT r13, s_af_sql_p2c4
    BUF_STR r13, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT r13, s_af_sql_p2c5
    BUF_I64 r13, [g_adm_post_ID]
    BUF_LIT r13, s_af_sql_p2c6
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    mov r13, rax
    test r13, r13
    jz .use_def
    mov rdi, r13
    call arr_count
    test rax, rax
    jnz .have_chk
.use_def:
    call arr_new
    mov r13, rax
    mov rdi, rbx
    call zval_int
    mov rdi, r13
    mov rsi, rax
    call arr_push
.have_chk:
    ; cats = return_categories_list(parent, 1)
    mov rdi, r12
    mov rsi, 1
    call return_categories_list
    mov r14, rax

    call arr_new
    mov r15, rax                ; result

    mov rdi, r14
    call arr_iter_reset
.loop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_int
    push rax                    ; cat_id

    call arr_new
    push rax                    ; item array

    ; children = get_nested_categories(default, cat)
    mov rdi, rbx
    mov rsi, [rsp + 8]
    call get_nested_categories
    mov rdi, rax
    call zval_array
    mov rdi, [rsp]
    lea rsi, [s_af_k_children]
    mov rdx, rax
    call arr_set_str

    ; cat_ID = cat
    mov rdi, [rsp + 8]
    call zval_int
    mov rdi, [rsp]
    lea rsi, [s_af_k_cat_ID]
    mov rdx, rax
    call arr_set_str

    ; checked = in_array(cat, checked_categories)
    mov rdi, [rsp + 8]
    call zval_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call arr_in_array
    mov rdi, rax
    call zval_bool
    mov rdi, [rsp]
    lea rsi, [s_af_k_checked]
    mov rdx, rax
    call arr_set_str

    ; cat_name = get_catname(cat)
    mov rdi, [rsp + 8]
    call get_catname
    test rax, rax
    jnz .got_cname
    lea rax, [s_af_empty]
.got_cname:
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [s_af_k_cat_name]
    mov rdx, rax
    call arr_set_str

    ; result[cat] = item
    pop rdi                     ; item
    call zval_array
    pop rsi                     ; cat_id
    mov rdi, r15
    mov rdx, rax
    call arr_set_int
    jmp .loop
.done:
    mov rax, r15
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:89
; void write_nested_categories(PhpArray* categories)
; ============================================================================
global write_nested_categories
write_nested_categories:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    test rbx, rbx
    jz .done
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .done
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .loop
    mov r12, [rax + ZVAL_VAL]   ; category array

    mov rdi, r12
    lea rsi, [s_af_k_cat_ID_bytes]
    call adm_arr_str
    mov r13, rax                ; cat_ID Str*

    ECHO_LIT s_af_wnc_1
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_af_wnc_2
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_af_wnc_3
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_af_wnc_4

    mov rdi, r12
    lea rsi, [s_af_k_checked]
    call arr_get_str
    test rax, rax
    jz .not_chk
    mov rdi, rax
    call zval_to_bool
    test rax, rax
    jz .not_chk
    ECHO_LIT s_af_chk_attr
.not_chk:
    ECHO_LIT s_af_wnc_5
    mov rdi, r12
    lea rsi, [s_af_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_af_wnc_6

    mov rdi, r12
    lea rsi, [s_af_k_children]
    call arr_get_str
    test rax, rax
    jz .loop
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .loop
    mov r13, [rax + ZVAL_VAL]
    ECHO_LIT s_af_wnc_nest_o
    mov rdi, r13
    call write_nested_categories
    ECHO_LIT s_af_wnc_nest_c
    jmp .loop
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:103
; void dropdown_categories(int64_t default_cat)
; ============================================================================
global dropdown_categories
dropdown_categories:
    sub rsp, 8
    xor esi, esi
    call get_nested_categories
    mov rdi, rax
    call write_nested_categories
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:108
; int64_t cat_rows(int64_t parent, int64_t level, PhpArray* categories)
; ============================================================================
global cat_rows
cat_rows:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    mov [rsp + 0], rdi          ; parent
    mov [rsp + 8], rsi          ; level
    mov r12, rdx                ; categories

    test r12, r12
    jnz .have_cats
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_af_sql_allcats1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_af_sql_allcats2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax
.have_cats:
    test r12, r12
    jz .ret_false
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .ret_false

    ; Iterate using index (since recursion shares r12, do NOT use shared arr_iter!)
    mov rdi, r12
    call arr_values
    mov r13, rax
    mov rdi, r13
    call arr_count
    mov [rsp + 16], rax         ; total count
    xor r14d, r14d              ; idx
.loop:
    cmp r14, [rsp + 16]
    jge .ret_true
    mov rdi, r13
    mov rsi, r14
    call arr_get_int
    inc r14
    test rax, rax
    jz .loop
    mov rdx, [rax + ZVAL_TYPE]
    cmp rdx, Z_ARRAY
    je .row_ok
    cmp rdx, Z_OBJ
    jne .loop
.row_ok:
    mov r15, [rax + ZVAL_VAL]   ; category row
    mov rdi, r15
    lea rsi, [s_af_k_cat_parent_bytes]
    call adm_arr_int
    cmp rax, [rsp + 0]
    jne .loop

    ; cat_ID
    mov rdi, r15
    lea rsi, [s_af_k_cat_ID_bytes]
    call adm_arr_int
    mov [rsp + 24], rax         ; cat_ID

    ; cat_name = wp_specialchars(cat->cat_name)
    mov rdi, r15
    lea rsi, [s_af_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rbx, rax                ; escaped cat_name

    ; Toggle g_adm_class between 'alternate' and ''
    mov rdi, [g_adm_class]
    test rdi, rdi
    jz .set_alt
    lea rsi, [s_af_alt]
    call str_eq
    test rax, rax
    jz .set_alt
    lea rax, [s_af_empty]
    jmp .save_cls
.set_alt:
    lea rax, [s_af_alt]
.save_cls:
    mov [g_adm_class], rax

    ; Emit row
    ECHO_LIT s_af_tr_o
    mov rdi, [g_adm_class]
    call adm_echo_s
    ECHO_LIT s_af_tr_th
    mov rdi, [rsp + 24]
    call adm_echo_int
    ECHO_LIT s_af_th_td

    ; $pad . ' ' . $cat_name
    lea rdi, [s_af_emdash_sp]
    mov rsi, [rsp + 8]
    call str_repeat
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_af_sp
    mov rdi, rbx
    call adm_echo_s
    ECHO_LIT s_af_cr_td2

    ; $cat_desc = wp_specialchars(category_description)
    mov rdi, r15
    lea rsi, [s_af_k_cat_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_af_cr_td2

    ; $count = SELECT COUNT(post_id) FROM post2cat WHERE category_id = cat_ID
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_af_sql_cnt1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POST2CAT]
    mov rax, [rsp]
    BUF_LIT rax, s_af_sql_cnt2
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 24 + 8]
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .cnt_0
    mov rdi, rax
    call adm_echo_s
    jmp .after_cnt
.cnt_0:
    xor edi, edi
    call adm_echo_int
.after_cnt:
    ECHO_LIT s_af_cr_td2

    ; if user_level > 3: edit + delete links
    cmp qword [g_user_level], 3
    jle .after_edit
    ECHO_LIT s_af_cr_ed1
    mov rdi, [rsp + 24]
    call adm_echo_int
    ECHO_LIT s_af_cr_ed2
    ECHO_E s_af_tr_Edit
    ECHO_LIT s_af_cr_ed3
    mov rdi, [rsp + 24]
    call adm_echo_int
    ECHO_LIT s_af_cr_ed4
    mov rdi, rbx
    call str_addslashes
    push rax
    lea rdi, [s_af_cr_confirm]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_af_cr_ed5
    ECHO_E s_af_tr_Delete
    ECHO_LIT s_af_cr_ed6
.after_edit:
    ECHO_LIT s_af_cr_end

    ; Recurse cat_rows(cat_ID, level + 1, categories)
    mov rdi, [rsp + 24]
    mov rsi, [rsp + 8]
    inc rsi
    mov rdx, r12
    call cat_rows
    jmp .loop

.ret_true:
    mov rax, 1
    jmp .out
.ret_false:
    xor eax, eax
.out:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:139
; int64_t page_rows(int64_t parent, int64_t level, PhpArray* pages)
; ============================================================================
global page_rows
page_rows:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    mov [rsp + 0], rdi          ; parent
    mov [rsp + 8], rsi          ; level
    mov r12, rdx                ; pages

    test r12, r12
    jnz .have_pages
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_af_sql_pages1
    BUF_STR r13, [g_wpdb + WPDB_POSTS]
    BUF_LIT r13, s_af_sql_pages2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax
.have_pages:
    test r12, r12
    jz .ret_false
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .ret_false

    mov rdi, r12
    call arr_values
    mov r13, rax
    mov rdi, r13
    call arr_count
    mov [rsp + 16], rax
    xor r14d, r14d
.loop:
    cmp r14, [rsp + 16]
    jge .ret_true
    mov rdi, r13
    mov rsi, r14
    call arr_get_int
    inc r14
    test rax, rax
    jz .loop
    mov rdx, [rax + ZVAL_TYPE]
    cmp rdx, Z_ARRAY
    je .row_ok
    cmp rdx, Z_OBJ
    jne .loop
.row_ok:
    mov r15, [rax + ZVAL_VAL]   ; post
    mov [g_post], r15
    mov rdi, r15
    call setup_postdata

    mov rdi, r15
    lea rsi, [s_af_k_post_parent_bytes]
    call adm_arr_int
    cmp rax, [rsp + 0]
    jne .loop

    mov rdi, r15
    lea rsi, [s_af_k_ID_bytes]
    call adm_arr_int
    mov [rsp + 24], rax         ; $id

    ; Toggle g_adm_class
    mov rdi, [g_adm_class]
    test rdi, rdi
    jz .set_alt
    lea rsi, [s_af_alt]
    call str_eq
    test rax, rax
    jz .set_alt
    lea rax, [s_af_empty]
    jmp .save_cls
.set_alt:
    lea rax, [s_af_alt]
.save_cls:
    mov [g_adm_class], rax

    ECHO_LIT s_af_pr_1
    mov rdi, [g_adm_class]
    call adm_echo_s
    ECHO_LIT s_af_pr_2
    mov rdi, [rsp + 24]
    call adm_echo_int
    ECHO_LIT s_af_pr_3

    lea rdi, [s_af_emdash_sp]
    mov rsi, [rsp + 8]
    call str_repeat
    mov rdi, rax
    call adm_echo_s

    ; wp_specialchars(post_title) then the_title
    mov rdi, r15
    lea rsi, [s_af_k_post_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0

    ECHO_LIT s_af_pr_4
    xor edi, edi
    mov rsi, 1
    call the_author
    ECHO_LIT s_af_pr_5

    ; mysql2date('Y-m-d g:i a', $post->post_modified)
    mov rdi, r15
    lea rsi, [s_af_k_post_mod_bytes]
    call adm_arr_str
    lea rdi, [s_af_date_pg]
    mov rsi, rax
    mov rdx, 1
    call mysql2date
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_af_pr_6

    call the_permalink
    ECHO_LIT s_af_pr_7
    ECHO_E s_af_tr_View
    ECHO_LIT s_af_pr_8

    ; Check edit permission: (user_level > authordata->user_level) || (user_login == authordata->user_login)
    xor ebx, ebx
    mov rdi, [g_authordata]
    lea rsi, [s_af_k_user_level_bytes]
    call adm_arr_int
    cmp [g_user_level], rax
    jg .can_edit
    mov rdi, [g_authordata]
    lea rsi, [s_af_k_user_login_bytes]
    call adm_arr_str
    mov rdi, [g_user_login]
    test rdi, rdi
    jz .no_edit
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .no_edit
.can_edit:
    mov ebx, 1
    ECHO_LIT s_af_pr_ed1
    mov rdi, [rsp + 24]
    call adm_echo_int
    ECHO_LIT s_af_cr_ed2
    ECHO_E s_af_tr_Edit
    ECHO_LIT s_af_cr_ed6
.no_edit:
    ECHO_LIT s_af_pr_9
    test ebx, ebx
    jz .no_del
    ECHO_LIT s_af_pr_del1
    mov rdi, [rsp + 24]
    call adm_echo_int
    ECHO_LIT s_af_pr_del2
    mov rdi, [rsp + 24]
    call get_the_title
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_af_pr_confirm]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_af_pr_del3
    ECHO_E s_af_tr_Delete
    ECHO_LIT s_af_cr_ed6
.no_del:
    ECHO_LIT s_af_pr_10

    ; Recurse page_rows(id, level + 1, pages)
    mov rdi, [rsp + 24]
    mov rsi, [rsp + 8]
    inc rsi
    mov rdx, r12
    call page_rows
    jmp .loop

.ret_true:
    mov rax, 1
    jmp .out
.ret_false:
    xor eax, eax
.out:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:173
; int64_t wp_dropdown_cats(currentcat, currentparent, parent, level, categories)
; ============================================================================
global wp_dropdown_cats
wp_dropdown_cats:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    mov [rsp + 0], rdi          ; currentcat
    mov [rsp + 8], rsi          ; currentparent
    mov [rsp + 16], rdx         ; parent
    mov [rsp + 24], rcx         ; level
    mov r12, r8                 ; categories

    test r12, r12
    jnz .have_cats
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_af_sql_allcats1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_af_sql_allcats2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax
.have_cats:
    test r12, r12
    jz .ret_false
    mov rdi, r12
    call arr_values
    mov r13, rax
    mov rdi, r13
    call arr_count
    mov [rsp + 32], rax
    xor r14d, r14d
.loop:
    cmp r14, [rsp + 32]
    jge .ret_true
    mov rdi, r13
    mov rsi, r14
    call arr_get_int
    inc r14
    test rax, rax
    jz .loop
    mov rdx, [rax + ZVAL_TYPE]
    cmp rdx, Z_ARRAY
    je .ok
    cmp rdx, Z_OBJ
    jne .loop
.ok:
    mov r15, [rax + ZVAL_VAL]
    mov rdi, r15
    lea rsi, [s_af_k_cat_ID_bytes]
    call adm_arr_int
    mov [rsp + 40], rax         ; cat_ID
    cmp rax, [rsp + 0]
    je .loop
    mov rdi, r15
    lea rsi, [s_af_k_cat_parent_bytes]
    call adm_arr_int
    cmp rax, [rsp + 16]
    jne .loop

    ECHO_LIT s_af_opt_o
    mov rdi, [rsp + 40]
    call adm_echo_int
    ECHO_LIT s_af_opt_m2
    mov rax, [rsp + 40]
    cmp rax, [rsp + 8]
    jne .no_sel
    ECHO_LIT s_af_sel_sq
.no_sel:
    ECHO_LIT s_af_opt_gt
    lea rdi, [s_af_endash_sp]
    mov rsi, [rsp + 24]
    call str_repeat
    mov rdi, rax
    call adm_echo_s
    mov rdi, r15
    lea rsi, [s_af_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_af_opt_c

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    mov rdx, [rsp + 40]
    mov rcx, [rsp + 24]
    inc rcx
    mov r8, r12
    call wp_dropdown_cats
    jmp .loop

.ret_true:
    mov rax, 1
    jmp .out
.ret_false:
    xor eax, eax
.out:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:194
; ZVal* wp_create_thumbnail(Str* file, int64_t max_side, Str* effect)
; ============================================================================
global wp_create_thumbnail
wp_create_thumbnail:
    push rbx
    mov rbx, rdi
    call adm_file_exists
    test rax, rax
    jz .ret_one
    ; Zero-libc runtime has no GD library (matches PHP 4.4 without GD):
    ; return __('Filetype not supported. Thumbnail not created.')
    lea rdi, [s_af_tr_ThumbErr]
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    pop rbx
    ret
.ret_one:
    mov rdi, 1
    call zval_int
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:282
; PhpArray* has_meta(int64_t postid) — PATCHED: (int) postid
; ============================================================================
global has_meta
has_meta:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov rdi, 160
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_af_sql_hmeta1
    BUF_STR r12, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT r12, s_af_sql_hmeta2
    BUF_I64 r12, rbx
    BUF_LIT r12, s_af_sql_hmeta3
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:294
; void list_meta(PhpArray* meta) — PATCHED: wp_specialchars(..., 1) + (int) id
; ============================================================================
global list_meta
list_meta:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    test rbx, rbx
    jz .done
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .done

    ECHO_LIT s_af_lm_head1
    ECHO_E s_af_tr_Key
    ECHO_LIT s_af_lm_head2
    ECHO_E s_af_tr_Value
    ECHO_LIT s_af_lm_head3
    ECHO_E s_af_tr_Action
    ECHO_LIT s_af_lm_head4

    xor r12d, r12d              ; count
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .foot
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .loop
    mov r13, [rax + ZVAL_VAL]
    inc r12
    test r12, 1
    jz .even
    lea r14, [s_af_alt]
    jmp .chk_hid
.even:
    lea r14, [s_af_empty]
.chk_hid:
    mov rdi, r13
    lea rsi, [s_af_k_meta_key_bytes]
    call adm_arr_str
    mov r15, rax                ; raw meta_key
    cmp qword [r15 + STR_LEN], 0
    je .emit
    mov rax, [r15 + STR_PTR]
    cmp byte [rax], '_'
    jne .emit
    mov rdi, r14
    lea rsi, [s_af_hidden]
    call str_concat
    mov r14, rax
.emit:
    mov rdi, r13
    lea rsi, [s_af_k_meta_id_bytes]
    call adm_arr_int
    push rax                    ; meta_id

    ECHO_LIT s_af_lm_r1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_af_lm_r2
    mov rdi, [rsp]
    call adm_echo_int
    ECHO_LIT s_af_lm_r3
    mov rdi, r15
    call adm_echo_esc
    ECHO_LIT s_af_lm_r4
    mov rdi, [rsp]
    call adm_echo_int
    ECHO_LIT s_af_lm_r5
    mov rdi, r13
    lea rsi, [s_af_k_meta_value_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_af_lm_r6
    ECHO_E s_af_tr_Update
    ECHO_LIT s_af_lm_r7
    pop rdi                     ; meta_id
    call adm_echo_int
    ECHO_LIT s_af_lm_r8
    ECHO_E s_af_tr_Delete
    ECHO_LIT s_af_lm_r9
    jmp .loop
.foot:
    ECHO_LIT s_af_lm_foot
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:331
; PhpArray* get_meta_keys(void)
; ============================================================================
global get_meta_keys
get_meta_keys:
    push rbx
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_af_sql_mkeys1
    BUF_STR rbx, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT rbx, s_af_sql_mkeys2
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:343
; void meta_form(void) — PATCHED: wp_specialchars($key, 1)
; ============================================================================
global meta_form
meta_form:
    push rbx
    push r12
    sub rsp, 8
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_af_sql_mkeys1
    BUF_STR rbx, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT rbx, s_af_sql_mform2
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    mov rbx, rax

    ECHO_LIT s_af_mf_1
    ECHO_E s_af_tr_AddCFHead
    ECHO_LIT s_af_mf_2
    ECHO_E s_af_tr_Key
    ECHO_LIT s_af_mf_3
    ECHO_E s_af_tr_Value
    ECHO_LIT s_af_mf_4

    test rbx, rbx
    jz .no_keys
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .no_keys

    ECHO_LIT s_af_mf_sel1
    ECHO_E s_af_tr_Select
    ECHO_LIT s_af_mf_sel2
    mov rdi, rbx
    call arr_iter_reset
.kloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .kdone
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov r12, rax
    ECHO_LIT s_af_opt_o
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_af_opt_m
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_af_opt_c
    jmp .kloop
.kdone:
    ECHO_LIT s_af_mf_sel3
    ECHO_E s_af_tr_or
.no_keys:
    ECHO_LIT s_af_mf_inp
    ECHO_E s_af_tr_AddCFBtn
    ECHO_LIT s_af_mf_end
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:381
; void add_meta(int64_t post_ID) — PATCHED
; ============================================================================
global add_meta
add_meta:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; (int) post_ID

    lea rdi, [s_af_k_mksel_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r12, rax                ; metakeyselect

    lea rdi, [s_af_k_mkinp_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r13, rax                ; metakeyinput

    lea rdi, [s_af_k_mkval_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r14, rax                ; metavalue

    cmp qword [r14 + STR_LEN], 0
    je .done

    ; Choose metakey (input takes precedence over select)
    xor r15d, r15d
    cmp qword [r12 + STR_LEN], 0
    je .chk_inp
    mov rdi, r12
    lea rsi, [s_af_none]
    call str_eq
    test rax, rax
    jnz .chk_inp
    mov r15, r12
.chk_inp:
    cmp qword [r13 + STR_LEN], 0
    je .chk_key
    mov r15, r13
.chk_key:
    test r15, r15
    jz .done

    mov rdi, 256
    call adm_new_buf
    push rax
    BUF_LIT rax, s_af_sql_ameta1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTMETA]
    mov rax, [rsp]
    BUF_LIT rax, s_af_sql_ameta2
    mov rax, [rsp]
    BUF_I64 rax, rbx
    mov rax, [rsp]
    BUF_LIT rax, s_af_sql_ameta3
    mov rax, [rsp]
    BUF_STR rax, r15
    mov rax, [rsp]
    BUF_LIT rax, s_af_sql_ameta3
    mov rax, [rsp]
    BUF_STR rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_af_sql_ameta4
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:407
; void delete_meta(int64_t mid, int64_t post_id) — PATCHED
; ============================================================================
global delete_meta
delete_meta:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; mid
    mov r12, rsi                ; post_id
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_af_sql_dmeta1
    BUF_STR r13, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT r13, s_af_sql_dmeta2
    BUF_I64 r13, rbx
    cmp r12, 0
    jle .close_q
    BUF_LIT r13, s_af_sql_dmeta3
    BUF_I64 r13, r12
.close_q:
    BUF_LIT r13, s_af_sql_p2c6
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:418
; int64_t update_meta(int64_t mid, Str* mkey, Str* mvalue, int64_t post_id) — PATCHED
; ============================================================================
global update_meta
update_meta:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; mid
    mov r13, rdx                ; mvalue (save before calls clobber rdx!)
    mov r14, rcx                ; post_id
    mov rdi, rsi
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r12, rax                ; mkey
    mov rdi, r13
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r13, rax                ; mvalue

    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_af_sql_umeta1
    BUF_STR r15, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT r15, s_af_sql_umeta2
    BUF_STR r15, r12
    BUF_LIT r15, s_af_sql_umeta3
    BUF_STR r15, r13
    BUF_LIT r15, s_af_sql_umeta4
    BUF_I64 r15, rbx
    cmp r14, 0
    jle .end_q
    BUF_LIT r15, s_af_sql_dmeta3
    BUF_I64 r15, r14
.end_q:
    BUF_LIT r15, s_af_sql_p2c6
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:430
; void touch_time(int64_t edit, int64_t for_post)
; ============================================================================
global touch_time
touch_time:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64
    ; [rsp+0]=edit, [rsp+8]=for_post, [rsp+16]=post_date, [rsp+24]=jj, [rsp+32]=mm, [rsp+40]=aa, [rsp+48]=hh, [rsp+56]=mn
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi

    lea r12, [s_af_sp]          ; checked = ' '
    test rsi, rsi
    jz .not_draft
    mov rdi, [g_adm_postdata]
    lea rsi, [s_af_k_post_status_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_af_draft]
    call str_eq
    test rax, rax
    jz .not_draft
    lea r12, [s_af_chk_sp]
    mov qword [rsp + 0], 0      ; edit = false
.not_draft:
    ECHO_LIT s_af_tt_1
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_af_tt_2
    ECHO_E s_af_tr_EditTs
    ECHO_LIT s_af_tt_3

    ; time_adj = time() + (gmt_offset * 3600)
    lea rdi, [s_af_k_gmt_offset_bytes]
    call adm_opt_int
    imul r13, rax, 3600
    call rt_time
    add r13, rax                ; time_adj

    cmp qword [rsp + 8], 0
    je .use_cdate
    mov rdi, [g_adm_postdata]
    lea rsi, [s_af_k_post_date_bytes]
    call adm_arr_str
    jmp .got_pdate
.use_cdate:
    mov rdi, [g_adm_commentdata]
    lea rsi, [s_af_k_comment_date_bytes]
    call adm_arr_str
.got_pdate:
    mov [rsp + 16], rax         ; post_date

    cmp qword [rsp + 0], 0
    je .use_now
    ; mysql2date for jj, mm, aa, hh, mn, ss
    lea rdi, [s_af_d]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 24], rax
    lea rdi, [s_af_m]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 32], rax
    lea rdi, [s_af_Y]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 40], rax
    lea rdi, [s_af_H]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 48], rax
    lea rdi, [s_af_i]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 56], rax
    lea rdi, [s_af_s]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov r14, rax                ; ss
    jmp .emit_months
.use_now:
    lea rdi, [s_af_d]
    mov rsi, r13
    call rt_gmdate
    mov [rsp + 24], rax
    lea rdi, [s_af_m]
    mov rsi, r13
    call rt_gmdate
    mov [rsp + 32], rax
    lea rdi, [s_af_Y]
    mov rsi, r13
    call rt_gmdate
    mov [rsp + 40], rax
    lea rdi, [s_af_H]
    mov rsi, r13
    call rt_gmdate
    mov [rsp + 48], rax
    lea rdi, [s_af_i]
    mov rsi, r13
    call rt_gmdate
    mov [rsp + 56], rax
    lea rdi, [s_af_s]
    mov rsi, r13
    call rt_gmdate
    mov r14, rax                ; ss

.emit_months:
    mov rdi, [rsp + 32]
    mov rsi, 10
    call str_intval
    mov r15, rax                ; mm int
    mov rbx, 1                  ; i = 1..12
.mloop:
    cmp rbx, 13
    jge .mdone
    ECHO_LIT s_af_tt_opt1
    mov rdi, rbx
    call adm_echo_int
    ECHO_LIT s_af_tt_opt2
    cmp rbx, r15
    jne .m_nosel
    ECHO_LIT s_af_sel_sq
.m_nosel:
    ECHO_LIT s_af_opt_gt
    mov rdi, rbx
    mov rsi, 2
    call zeroise
    mov rdi, [g_month]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .m_close
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call adm_echo_s
.m_close:
    ECHO_LIT s_af_tt_opt3
    inc rbx
    jmp .mloop
.mdone:
    ECHO_LIT s_af_tt_m1
    mov rdi, [rsp + 24]
    call adm_echo_s
    ECHO_LIT s_af_tt_m2
    mov rdi, [rsp + 40]
    call adm_echo_s
    ECHO_LIT s_af_tt_m3
    mov rdi, [rsp + 48]
    call adm_echo_s
    ECHO_LIT s_af_tt_m4
    mov rdi, [rsp + 56]
    call adm_echo_s
    ECHO_LIT s_af_tt_m5
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_af_tt_m6
    ECHO_E s_af_tr_ExistTs
    ECHO_LIT s_af_tt_ex

    ; If for_post && post_status=='draft', re-extract from post_date
    cmp qword [rsp + 8], 0
    je .show_ex
    mov rdi, [g_adm_postdata]
    lea rsi, [s_af_k_post_status_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_af_draft]
    call str_eq
    test rax, rax
    jz .show_ex
    lea rdi, [s_af_d]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 24], rax
    lea rdi, [s_af_m]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 32], rax
    lea rdi, [s_af_Y]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 40], rax
    lea rdi, [s_af_H]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 48], rax
    lea rdi, [s_af_i]
    mov rsi, [rsp + 16]
    xor edx, edx
    call mysql2date
    mov [rsp + 56], rax
.show_ex:
    mov rdi, [g_month]
    mov rsi, [rsp + 32]
    call arr_get_str
    test rax, rax
    jz .ex_sp
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call adm_echo_s
.ex_sp:
    ECHO_LIT s_af_sp
    mov rdi, [rsp + 24]
    call adm_echo_s
    ECHO_LIT s_af_tt_comma
    mov rdi, [rsp + 40]
    call adm_echo_s
    ECHO_LIT s_af_tt_at
    mov rdi, [rsp + 48]
    call adm_echo_s
    ECHO_LIT s_af_tt_colon
    mov rdi, [rsp + 56]
    call adm_echo_s
    ECHO_LIT s_af_tt_end

    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:486
; void check_admin_referer(void) — PATCHED (CVE-2006-0985 strict prefix match)
; ============================================================================
global check_admin_referer
check_admin_referer:
    push rbx
    push r12
    push r13
    ; $adminurl = strtolower(get_settings('siteurl')) . '/wp-admin';
    lea rdi, [s_af_k_siteurl]
    call get_settings
    test rax, rax
    jnz .got_su
    lea rax, [s_af_empty]
.got_su:
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    lea rsi, [s_af_wp_admin]
    call str_concat
    mov rbx, rax                ; $adminurl

    ; $referer = strtolower(stripslashes($_SERVER['HTTP_REFERER']));
    lea rdi, [s_af_k_HTTP_REF_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call str_tolower
    mov r12, rax                ; $referer

    ; Check 0 === strpos($referer, $adminurl . '/') || $referer === $adminurl
    mov rdi, rbx
    lea rsi, [s_af_slash]
    call str_concat
    mov r13, rax                ; $adminurl . '/'

    mov rdi, r12
    mov rsi, r13
    xor edx, edx
    call str_pos
    test rax, rax
    jz .ok                      ; strpos == 0 -> valid prefix!

    mov rdi, r12
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .ok                     ; exact equality -> valid!

    ; Reject!
    lea rdi, [s_af_tr_RefErr]
    call adm_die_tr

.ok:
    lea rdi, [s_af_chk_ref_act]
    xor esi, esi
    xor edx, edx
    call do_action
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:499
; int64_t insert_with_markers(Str* filename, Str* marker, PhpArray* insertion)
; ============================================================================
global insert_with_markers
insert_with_markers:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    mov [rsp + 0], rdi          ; filename
    mov [rsp + 8], rsi          ; marker
    mov [rsp + 16], rdx         ; insertion

    ; if (!file_exists || is_writable)
    call adm_file_exists
    mov [rsp + 24], rax         ; existed
    test rax, rax
    jz .can_write
    mov rdi, [rsp + 0]
    call adm_is_writable
    test rax, rax
    jz .ret_false

.can_write:
    lea rdi, [s_af_begin_pfx]
    mov rsi, [rsp + 8]
    call str_concat
    mov [rsp + 32], rax         ; "# BEGIN " . marker

    lea rdi, [s_af_end_pfx]
    mov rsi, [rsp + 8]
    call str_concat
    mov [rsp + 40], rax         ; "# END " . marker

    mov rdi, 512
    call adm_new_buf
    mov r12, rax                ; output StrBuf*
    xor r13d, r13d              ; foundit = 0

    cmp qword [rsp + 24], 0
    je .chk_found
    mov rdi, [rsp + 0]
    mov rdi, [rdi + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .chk_found
    lea rdi, [s_af_nl]
    mov rsi, rax
    xor edx, edx
    call str_explode
    mov r14, rax                ; markerdata lines
    mov r15, 1                  ; state = true
    xor ebx, ebx                ; has_nl = 0
    mov rdi, r14
    call arr_iter_reset
.mloop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .chk_found
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    push rax                    ; markerline

    ; if strstr(markerline, "# BEGIN $marker") state = false
    mov rdi, rax
    mov rsi, [rsp + 32 + 8]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .chk_state
    xor r15d, r15d
.chk_state:
    test r15, r15
    jz .chk_end
    test ebx, ebx
    jz .no_nl1
    BUF_LIT r12, s_af_nl
.no_nl1:
    mov rsi, [rsp]
    BUF_STR r12, rsi
.chk_end:
    mov rdi, [rsp]
    mov rsi, [rsp + 40 + 8]
    xor edx, edx
    call str_pos
    pop rax
    cmp rax, 0
    jl .next_ml
    ; Emit replaced block
    test ebx, ebx
    jz .no_nl2
    BUF_LIT r12, s_af_nl
.no_nl2:
    BUF_STR r12, [rsp + 32]
    mov rdi, [rsp + 16]
    test rdi, rdi
    jz .end_ins
    call arr_iter_reset
.iloop1:
    mov rdi, [rsp + 16]
    call arr_iter_next
    test rax, rax
    jz .end_ins
    push rax
    BUF_LIT r12, s_af_nl
    pop rax
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    BUF_STR r12, rax
    jmp .iloop1
.end_ins:
    BUF_LIT r12, s_af_nl
    BUF_STR r12, [rsp + 40]
    mov r15, 1
    mov r13, 1                  ; foundit = 1
.next_ml:
    mov ebx, 1
    jmp .mloop

.chk_found:
    test r13, r13
    jnz .write_out
    BUF_STR r12, [rsp + 32]
    BUF_LIT r12, s_af_nl
    mov rdi, [rsp + 16]
    test rdi, rdi
    jz .app_end
    call arr_iter_reset
.iloop2:
    mov rdi, [rsp + 16]
    call arr_iter_next
    test rax, rax
    jz .app_end
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    BUF_STR r12, rax
    BUF_LIT r12, s_af_nl
    jmp .iloop2
.app_end:
    BUF_STR r12, [rsp + 40]

.write_out:
    mov rdi, r12
    call buf_to_str
    mov rdx, [rax + STR_LEN]
    mov rsi, [rax + STR_PTR]
    mov rdi, [rsp + 0]
    mov rdi, [rdi + STR_PTR]
    call sys_write_file_all
    test rax, rax
    js .ret_false
    mov rax, 1
    jmp .out
.ret_false:
    xor eax, eax
.out:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:540
; PhpArray* extract_from_markers(Str* filename, Str* marker)
; ============================================================================
global extract_from_markers
extract_from_markers:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov rbx, rdi                ; filename
    mov r12, rsi                ; marker
    call arr_new
    mov r13, rax                ; result

    mov rdi, rbx
    call adm_file_exists
    test rax, rax
    jz .done
    mov rdi, [rbx + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .done

    push rax
    lea rdi, [s_af_begin_pfx]
    mov rsi, r12
    call str_concat
    mov [rsp + 8], rax          ; BEGIN
    lea rdi, [s_af_end_pfx]
    mov rsi, r12
    call str_concat
    mov [rsp + 16], rax         ; END
    pop rsi

    lea rdi, [s_af_nl]
    xor edx, edx
    call str_explode
    mov r14, rax
    xor r15d, r15d              ; state = false
    mov rdi, r14
    call arr_iter_reset
.loop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax
    mov rdi, rbx
    mov rsi, [rsp + 8]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .chk_add
    xor r15d, r15d
.chk_add:
    test r15, r15
    jz .chk_beg
    mov rdi, rbx
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
.chk_beg:
    mov rdi, rbx
    mov rsi, [rsp + 0]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .loop
    mov r15, 1
    jmp .loop
.done:
    mov rax, r13
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:560
; void save_mod_rewrite_rules(void)
; ============================================================================
global save_mod_rewrite_rules
save_mod_rewrite_rules:
    push rbx
    push r12
    sub rsp, 8
    call get_home_path
    mov rbx, rax
    call wp_rewrite_using_mod_rewrite_permalinks
    test rax, rax
    jz .done
    mov rdi, rbx
    lea rsi, [s_af_htaccess]
    call str_concat
    mov r12, rax                ; home_path . '.htaccess'

    mov rdi, r12
    call adm_file_exists
    test rax, rax
    jnz .chk_wr_ht
    mov rdi, rbx
    call adm_is_writable
    test rax, rax
    jz .done
    jmp .chk_apache
.chk_wr_ht:
    mov rdi, r12
    call adm_is_writable
    test rax, rax
    jz .done
.chk_apache:
    cmp qword [g_is_apache], 0
    je .done
    call wp_rewrite_mod_rewrite_rules
    lea rdi, [s_af_nl]
    mov rsi, rax
    xor edx, edx
    call str_explode
    mov rdi, r12
    lea rsi, [s_af_WPASM]
    mov rdx, rax
    call insert_with_markers
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions.php:1059 (local helper for generate_page_rewrite_rules)
; Str* adm_get_page_uri(int64_t page_id)
; ============================================================================
global adm_get_page_uri
adm_get_page_uri:
    push rbx
    push r12
    sub rsp, 8
    call get_page
    test rax, rax
    jz .empty
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_af_k_post_name_bytes]
    call adm_arr_str
    mov r12, rax                ; uri
.loop:
    mov rdi, rbx
    lea rsi, [s_af_k_post_parent_bytes]
    call adm_arr_int
    test rax, rax
    jz .done
    mov rdi, rax
    call get_page
    test rax, rax
    jz .done
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_af_k_post_name_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_af_slash]
    mov rdx, r12
    call adm_str_cat3
    mov r12, rax
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret
.empty:
    lea rax, [s_af_empty]
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:577
; void generate_page_rewrite_rules(void)
; ============================================================================
global generate_page_rewrite_rules
generate_page_rewrite_rules:
    push rbx
    push r12
    push r13
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_af_sql_prule1
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_af_sql_prule2
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .done

    call arr_new
    mov r12, rax                ; page_rewrite_rules
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .save
    mov rax, [rax + ENTRY_VAL]
    mov rdx, [rax + ZVAL_TYPE]
    cmp rdx, Z_ARRAY
    je .ok
    cmp rdx, Z_OBJ
    jne .loop
.ok:
    mov r13, [rax + ZVAL_VAL]
    mov rdi, r13
    lea rsi, [s_af_k_ID_bytes]
    call adm_arr_int
    mov rdi, rax
    call adm_get_page_uri
    push rax                    ; uri
    mov rdi, r13
    lea rsi, [s_af_k_post_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    pop rsi                     ; uri
    mov rdi, r12
    mov rdx, rax
    call arr_set_str
    jmp .loop
.save:
    mov rdi, r12
    call zval_array
    lea rdi, [s_af_page_uris]
    mov rsi, rax
    call update_option
    call save_mod_rewrite_rules
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:597
; void the_quicktags(void)
; ============================================================================
global the_quicktags
the_quicktags:
    sub rsp, 8
    lea rdi, [s_af_k_HTTP_UA_bytes]
    call adm_server_str
    mov rdi, rax
    lea rsi, [s_af_Safari]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .done
    ECHO_LIT s_af_qt_1
    lea rdi, [s_af_tr_HelpQT]
    xor esi, esi
    call _e
    ECHO_LIT s_af_qt_2
    lea rdi, [s_af_tr_QT]
    xor esi, esi
    call _e
    ECHO_LIT s_af_qt_3
.done:
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:610
; int64_t validate_current_theme(void)
; ============================================================================
global validate_current_theme
validate_current_theme:
    push rbx
    push r12
    sub rsp, 8
    lea rdi, [s_af_template]
    call get_settings
    mov rbx, rax
    lea rdi, [s_af_stylesheet]
    call get_settings
    mov r12, rax

    ; Compiled themes: 'default' and 'classic' are always valid; check disk for others
    test rbx, rbx
    jz .reset_def
    mov rdi, rbx
    lea rsi, [s_af_default]
    call str_eq
    test rax, rax
    jnz .chk_ss
    mov rdi, rbx
    lea rsi, [s_af_classic]
    call str_eq
    test rax, rax
    jnz .chk_ss
    mov rdi, [g_abspath]
    lea rsi, [s_af_themes_dir]
    lea rdx, [s_af_slash]
    mov rcx, rbx
    call adm_str_cat4
    mov rdi, rax
    lea rsi, [s_af_index_rel]
    call str_concat
    mov rdi, rax
    call adm_file_exists
    test rax, rax
    jz .reset_def

.chk_ss:
    test r12, r12
    jz .reset_def
    mov rdi, r12
    lea rsi, [s_af_default]
    call str_eq
    test rax, rax
    jnz .ok
    mov rdi, r12
    lea rsi, [s_af_classic]
    call str_eq
    test rax, rax
    jnz .ok
    mov rdi, [g_abspath]
    lea rsi, [s_af_themes_dir]
    lea rdx, [s_af_slash]
    mov rcx, r12
    call adm_str_cat4
    mov rdi, rax
    lea rsi, [s_af_style_rel]
    call str_concat
    mov rdi, rax
    call adm_file_exists
    test rax, rax
    jz .reset_def
.ok:
    mov rax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret

.reset_def:
    lea rdi, [s_af_template]
    lea rsi, [s_af_default]
    call update_option_str
    lea rdi, [s_af_stylesheet]
    lea rsi, [s_af_default]
    call update_option_str
    lea rdi, [s_af_Default]
    call zval_str
    push rax
    lea rdi, [s_af_switch_theme]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:634
; PhpArray* get_broken_themes(void)
; ============================================================================
global get_broken_themes
get_broken_themes:
    sub rsp, 8
    call get_themes
    mov rax, [g_adm_wp_broken_themes]
    test rax, rax
    jnz .ok
    call arr_new
    mov [g_adm_wp_broken_themes], rax
.ok:
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:641
; PhpArray* get_page_templates(void)
; ============================================================================
global get_page_templates
get_page_templates:
    push rbx
    push r12
    push r13
    push r14
    push r15
    call arr_new
    mov r12, rax                ; page_templates
    call get_themes
    mov rbx, rax
    call get_current_theme
    test rbx, rbx
    jz .done
    test rax, rax
    jz .done
    mov rdi, rbx
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_af_k_tpl_files]
    call arr_get_str
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov r13, [rax + ZVAL_VAL]   ; templates list

    lea rdi, [s_af_re_tpl_name]
    call regex_compile
    mov r14, rax
    test r14, r14
    jz .done

    mov rdi, r13
    call arr_iter_reset
.loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; template rel path
    mov rdi, [g_abspath]
    mov rsi, r15
    call adm_str_cat2
    mov rdi, [rax + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .loop
    mov rbx, rax
    call arr_new
    push rax
    mov rdi, r14
    mov rsi, rbx
    mov rdx, rax
    call regex_match
    pop rdx
    test rax, rax
    jz .loop
    mov rdi, rdx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .loop
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .loop
    push rax                    ; name
    mov rdi, r15
    xor esi, esi
    call str_basename
    mov rdi, rax
    call zval_str
    pop rsi                     ; name
    mov rdi, r12
    mov rdx, rax
    call arr_set_str
    jmp .loop
.done:
    mov rax, r12
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:665
; void page_template_dropdown(Str* default_tpl)
; ============================================================================
global page_template_dropdown
page_template_dropdown:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; default_tpl
    call get_page_templates
    mov r12, rax
    test r12, r12
    jz .done
    mov rdi, r12
    call arr_iter_reset
.loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .done
    mov r13, rax                ; entry: key=template name, val=filename
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    push rax                    ; filename

    ECHO_LIT s_af_opt_o
    mov rdi, [rsp]
    call adm_echo_s
    ECHO_LIT s_af_opt_m2
    ECHO_LIT s_af_sp
    pop rdi                     ; filename
    test rbx, rbx
    jz .no_sel
    mov rsi, rbx
    call str_eq
    test rax, rax
    jz .no_sel
    ECHO_LIT s_af_sel_sq
.no_sel:
    ECHO_LIT s_af_opt_gt
    mov rdi, [r13 + ENTRY_KEY_STR]
    call adm_echo_s
    ECHO_LIT s_af_opt_c
    jmp .loop
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:674
; int64_t parent_dropdown(int64_t default_id, int64_t parent, int64_t level)
; ============================================================================
global parent_dropdown
parent_dropdown:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    mov [rsp + 0], rdi          ; default
    mov [rsp + 8], rsi          ; parent
    mov [rsp + 16], rdx         ; level

    mov rdi, 160
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_af_sql_pdrop1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_af_sql_pdrop2
    BUF_I64 r12, [rsp + 8]
    BUF_LIT r12, s_af_sql_pdrop3
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax
    test r12, r12
    jz .ret_false
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .ret_false

    mov rdi, r12
    call arr_values
    mov r13, rax
    mov rdi, r13
    call arr_count
    mov [rsp + 24], rax
    xor r14d, r14d
.loop:
    cmp r14, [rsp + 24]
    jge .ret_true
    mov rdi, r13
    mov rsi, r14
    call arr_get_int
    inc r14
    test rax, rax
    jz .loop
    mov rdx, [rax + ZVAL_TYPE]
    cmp rdx, Z_ARRAY
    je .ok
    cmp rdx, Z_OBJ
    jne .loop
.ok:
    mov r15, [rax + ZVAL_VAL]
    mov rdi, r15
    lea rsi, [s_af_k_ID_bytes]
    call adm_arr_int
    mov rbx, rax                ; item->ID
    ; Page cannot be its own parent
    cmp qword [g_adm_post_ID], 0
    je .not_self
    cmp rbx, [g_adm_post_ID]
    je .loop
.not_self:
    ECHO_LIT s_af_opt_o
    mov rdi, rbx
    call adm_echo_int
    ECHO_LIT s_af_opt_m2
    cmp rbx, [rsp + 0]
    jne .no_sel
    ECHO_LIT s_af_sel_attr
.no_sel:
    ECHO_LIT s_af_opt_gt
    lea rdi, [s_af_nbsp]
    mov rsi, [rsp + 16]
    imul rsi, rsi, 3
    call str_repeat
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_af_sp
    mov rdi, r15
    lea rsi, [s_af_k_post_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_af_opt_c

    mov rdi, [rsp + 0]
    mov rsi, rbx
    mov rdx, [rsp + 16]
    inc rdx
    call parent_dropdown
    jmp .loop
.ret_true:
    mov rax, 1
    jmp .out
.ret_false:
    xor eax, eax
.out:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:777
; Str* get_admin_page_parent(void)
; ============================================================================
global get_admin_page_parent
get_admin_page_parent:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    mov rax, [g_parent_file]
    test rax, rax
    jz .search
    cmp qword [rax + STR_LEN], 0
    jne .done

.search:
    ; if pagenow == 'admin.php' && isset(plugin_page)
    mov rax, [g_adm_plugin_page]
    test rax, rax
    jz .scan_sub
    cmp qword [rax + STR_LEN], 0
    je .scan_sub
    mov rdi, [g_pagenow]
    test rdi, rdi
    jz .scan_sub
    lea rsi, [s_af_admin_php]
    call str_eq
    test rax, rax
    jz .scan_sub

    mov rbx, [g_menu]
    test rbx, rbx
    jz .scan_sub
    mov rdi, rbx
    call arr_iter_reset
.mloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .scan_sub
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .mloop
    mov rdi, [rax + ZVAL_VAL]
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .mloop
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, [g_adm_plugin_page]
    call str_eq
    test rax, rax
    jz .mloop
    mov rax, [g_adm_plugin_page]
    mov [g_parent_file], rax
    jmp .done

.scan_sub:
    mov rbx, [g_submenu]
    test rbx, rbx
    jz .ret_empty
    mov rdi, rbx
    call arr_iter_reset
.ploop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .ret_empty
    mov r12, [rax + ENTRY_KEY_STR] ; parent key
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ploop
    mov r13, [rax + ZVAL_VAL]   ; submenu[parent]
    mov rdi, r13
    call arr_iter_reset
.sloop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .ploop
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sloop
    mov rdi, [rax + ZVAL_VAL]
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .sloop
    mov rdi, rax
    call zval_to_str
    mov r14, rax                ; submenu_array[2]
    mov rdi, [g_pagenow]
    test rdi, rdi
    jz .chk_pp
    mov rsi, r14
    call str_eq
    test rax, rax
    jnz .found_p
.chk_pp:
    mov rdi, [g_adm_plugin_page]
    test rdi, rdi
    jz .sloop
    mov rsi, r14
    call str_eq
    test rax, rax
    jz .sloop
.found_p:
    mov [g_parent_file], r12
    mov rax, r12
    jmp .done

.ret_empty:
    lea rax, [s_af_empty]
    mov [g_parent_file], rax
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:700
; int64_t user_can_access_admin_page(void)
; ============================================================================
global user_can_access_admin_page
user_can_access_admin_page:
    push rbx
    push r12
    push r13
    call get_admin_page_parent
    mov rbx, rax                ; parent

    ; Check top-level $menu for $parent
    mov r12, [g_menu]
    test r12, r12
    jz .chk_sub
    mov rdi, r12
    call arr_iter_reset
.mloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .chk_sub
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .mloop
    mov r13, [rax + ZVAL_VAL]
    mov rdi, r13
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .mloop
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jz .mloop
    ; Match found! Check user_level < menu_array[1]
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .chk_sub
    mov rdi, rax
    call zval_to_int
    cmp [g_user_level], rax
    jl .ret_false
    jmp .chk_sub

.chk_sub:
    mov r12, [g_submenu]
    test r12, r12
    jz .ret_true
    test rbx, rbx
    jz .ret_true
    mov rdi, r12
    mov rsi, rbx
    call arr_get_str
    test rax, rax
    jz .ret_true
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ret_true
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    call arr_iter_reset
.sloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .ret_true
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sloop
    mov r13, [rax + ZVAL_VAL]
    mov rdi, r13
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .sloop
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, [g_pagenow]
    test rsi, rsi
    jz .sloop
    call str_eq
    test rax, rax
    jz .sloop
    ; Match found in submenu!
    mov rdi, r13
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .ret_true
    mov rdi, rax
    call zval_to_int
    cmp [g_user_level], rax
    jl .ret_false
    jmp .ret_true

.ret_true:
    mov rax, 1
    pop r13
    pop r12
    pop rbx
    ret
.ret_false:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:734
; Str* get_admin_page_title(void)
; ============================================================================
global get_admin_page_title
get_admin_page_title:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rax, [g_title]
    test rax, rax
    jz .find
    cmp qword [rax + STR_LEN], 0
    jne .done
.find:
    call get_admin_page_parent
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    jne .scan_sub

    mov r12, [g_menu]
    test r12, r12
    jz .ret_empty
    mov rdi, r12
    call arr_iter_reset
.mloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .ret_empty
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .mloop
    mov r13, [rax + ZVAL_VAL]
    mov rdi, r13
    mov rsi, 3
    call arr_get_int
    test rax, rax
    jz .mloop
    push rax
    mov rdi, r13
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, [g_pagenow]
    test rdi, rdi
    jz .m_pp
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .m_hit
.m_pp:
    mov rdi, [g_adm_plugin_page]
    test rdi, rdi
    jz .m_pop
    mov rsi, rbx
    call str_eq
    test rax, rax
    jz .m_pop
.m_hit:
    pop rdi
    call zval_to_str
    mov [g_title], rax
    jmp .done
.m_pop:
    pop rax
    jmp .mloop

.scan_sub:
    mov r14, [g_submenu]
    test r14, r14
    jz .ret_empty
    mov r14, [r14 + ARR_HEAD]
.next_parent:
    test r14, r14
    jz .ret_empty
    mov rax, [r14 + ENTRY_VAL]
    mov r14, [r14 + ENTRY_NEXT]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .next_parent
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    call arr_iter_reset
.sloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .next_parent
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sloop
    mov r13, [rax + ZVAL_VAL]
    mov rdi, r13
    mov rsi, 3
    call arr_get_int
    test rax, rax
    jz .sloop
    push rax
    mov rdi, r13
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, [g_pagenow]
    test rdi, rdi
    jz .s_pp
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .s_hit
.s_pp:
    mov rdi, [g_adm_plugin_page]
    test rdi, rdi
    jz .s_pop
    mov rsi, rbx
    call str_eq
    test rax, rax
    jz .s_pop
.s_hit:
    pop rdi
    call zval_to_str
    mov [g_title], rax
    jmp .done
.s_pop:
    pop rax
    jmp .sloop

.ret_empty:
    lea rax, [s_af_empty]
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:813
; Str* plugin_basename(Str* file)
; ============================================================================
global plugin_basename
plugin_basename:
    push rbx
    mov rbx, rdi
    lea rdi, [s_af_re_plug_base]
    call regex_compile
    test rax, rax
    jz .ret_orig
    mov rdi, rax
    lea rsi, [s_af_empty]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    pop rbx
    ret
.ret_orig:
    mov rax, rbx
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:817..867
; add_menu_page / add_submenu_page / add_options_page / add_management_page
; ============================================================================
global add_menu_page
add_menu_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; page_title
    mov r13, rsi                ; menu_title
    mov r14, rdx                ; access_level
    mov rbx, r8                 ; fn
    mov rdi, rcx
    call plugin_basename
    mov r15, rax                ; file

    call arr_new
    push rax
    mov rdi, r13
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r14
    call zval_int
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r15
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r12
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    pop rdi
    call zval_array
    mov rdi, [g_menu]
    mov rsi, rax
    call arr_push

    ; admin_page_hooks[file] = sanitize_title(menu_title)
    mov rdi, r13
    xor esi, esi
    call sanitize_title
    mov rdi, rax
    call zval_str
    mov rdi, [g_adm_admin_page_hooks]
    test rdi, rdi
    jnz .have_aph
    push rax
    call arr_new
    mov [g_adm_admin_page_hooks], rax
    mov rdi, rax
    pop rax
.have_aph:
    mov rsi, r15
    mov rdx, rax
    call arr_set_str

    mov rdi, r15
    lea rsi, [s_af_empty]
    call get_plugin_page_hookname
    mov r12, rax
    test rbx, rbx
    jz .done
    mov rdi, r12
    mov rsi, rbx
    mov rdx, 10
    mov rcx, 1
    call add_action
.done:
    mov rax, r12
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global add_submenu_page
add_submenu_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    mov [rsp + 0], rsi          ; page_title
    mov [rsp + 8], rdx          ; menu_title
    mov r14, rcx                ; access_level
    mov r15, r8                 ; file
    mov rbx, r9                 ; fn
    call plugin_basename
    mov r12, rax                ; parent
    mov rdi, r15
    call plugin_basename
    mov r15, rax                ; file

    ; Ensure submenu[parent] exists
    mov rdi, [g_submenu]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jnz .have_sub
    call arr_new
    mov r13, rax
    mov rdi, r13
    call zval_array
    mov rdi, [g_submenu]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    mov rdi, r12
    mov rsi, r15
    call str_eq
    test rax, rax
    jnz .push_item
    mov rax, [g_menu]
    mov rax, [rax + ARR_HEAD]
.copy_parent:
    test rax, rax
    jz .push_item
    mov [rsp + 16], rax
    mov rax, [rax + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]
    mov esi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r12
    call str_eq
    mov rcx, [rsp + 16]
    test rax, rax
    jnz .add_parent
    mov rax, [rcx + ENTRY_NEXT]
    jmp .copy_parent
.add_parent:
    mov rdi, r13
    mov rsi, [rcx + ENTRY_VAL]
    call arr_push
    jmp .push_item
.have_sub:
    mov r13, [rax + ZVAL_VAL]
.push_item:
    call arr_new
    push rax
    mov rdi, [rsp + 8 + 8]      ; menu_title
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r14
    call zval_int
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r15
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, [rsp + 0 + 8]      ; page_title
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    pop rdi
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push

    mov rdi, r15
    mov rsi, r12
    call get_plugin_page_hookname
    mov r12, rax
    test rbx, rbx
    jz .done
    mov rdi, r12
    mov rsi, rbx
    mov rdx, 10
    mov rcx, 1
    call add_action
.done:
    mov rax, r12
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global add_options_page
add_options_page:
    mov r9, r8
    mov r8, rcx
    mov rcx, rdx
    mov rdx, rsi
    mov rsi, rdi
    lea rdi, [s_af_opt_gen]
    jmp add_submenu_page

global add_management_page
add_management_page:
    mov r9, r8
    mov r8, rcx
    mov rcx, rdx
    mov rdx, rsi
    mov rsi, rdi
    lea rdi, [s_af_edit_php]
    jmp add_submenu_page

; ============================================================================
; source: wp-admin/admin-functions.php:869
; int64_t validate_file(Str* file, PhpArray* allowed_files) — PATCHED
; Returns:
;   1 if file contains '..', './', '\', or '\0'
;   2 if file starts with '/' or has ':' at index 1
;   3 if allowed_files is non-empty and file is not in allowed_files
;   0 if valid
; ============================================================================
global validate_file
validate_file:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; file
    mov r12, rsi                ; allowed_files

    test rbx, rbx
    jz .chk_allowed

    ; Binary-safe check for embedded NUL byte across STR_LEN
    mov rdi, [rbx + STR_PTR]
    xor esi, esi
    mov rdx, [rbx + STR_LEN]
    call rt_memchr
    test rax, rax
    jnz .ret1

    ; Check '..'
    mov rdi, rbx
    lea rsi, [s_af_dotdot]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .ret1

    ; Check './'
    mov rdi, rbx
    lea rsi, [s_af_dotslash]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .ret1

    ; Check '\'
    mov rdi, rbx
    lea rsi, [s_af_bslash]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .ret1

    ; Code 2: ':' == substr($file, 1, 1) || '/' == substr($file, 0, 1)
    mov rcx, [rbx + STR_LEN]
    mov rdx, [rbx + STR_PTR]
    cmp rcx, 1
    jb .chk_allowed
    cmp byte [rdx], '/'
    je .ret2
    cmp rcx, 2
    jb .chk_allowed
    cmp byte [rdx + 1], ':'
    je .ret2

.chk_allowed:
    test r12, r12
    jz .ret0
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .ret0
    mov rdi, rbx
    call zval_str
    mov rdi, rax
    mov rsi, r12
    xor edx, edx
    call arr_in_array
    test rax, rax
    jz .ret3
.ret0:
    xor eax, eax
    jmp .done
.ret1:
    mov rax, 1
    jmp .done
.ret2:
    mov rax, 2
    jmp .done
.ret3:
    mov rax, 3
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:882
; Str* validate_file_to_edit(Str* file, PhpArray* allowed_files)
; ============================================================================
global validate_file_to_edit
validate_file_to_edit:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi
    call str_stripslashes
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call validate_file
    test rax, rax
    jz .ok
    cmp rax, 1
    je .err1
    cmp rax, 2
    je .err2
    lea rdi, [s_af_tr_Val3]
    call adm_die_tr
.err1:
    lea rdi, [s_af_tr_Val1]
    call adm_die_tr
.err2:
    lea rdi, [s_af_tr_Val2]
    call adm_die_tr
.ok:
    mov rax, rbx
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:902
; Str* get_home_path(void)
; ============================================================================
global get_home_path
get_home_path:
    push rbx
    push r12
    sub rsp, 8
    lea rdi, [s_af_k_home]
    call get_settings
    mov rbx, rax
    test rbx, rbx
    jz .use_abs
    cmp qword [rbx + STR_LEN], 0
    je .use_abs
    lea rdi, [s_af_k_siteurl]
    call get_settings
    test rax, rax
    jz .use_abs
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .use_abs

    mov rdi, rbx
    call parse_url
    mov rdi, rax
    lea rsi, [s_af_k_path_bytes]
    call adm_arr_str
    mov r12, rax
    lea rdi, [s_af_k_PHP_SELF_bytes]
    call adm_server_str
    push rax
    lea rdi, [s_af_k_SCRIPT_FN_bytes]
    call adm_server_str
    mov rdx, rax
    pop rdi
    lea rsi, [s_af_empty]
    call str_replace
    mov rdi, rax
    mov rsi, r12
    call str_concat
    mov rdi, rax
    call trailingslashit
    add rsp, 8
    pop r12
    pop rbx
    ret
.use_abs:
    mov rax, [g_abspath]
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:916
; Str* get_real_file_to_edit(Str* file)
; ============================================================================
global get_real_file_to_edit
get_real_file_to_edit:
    push rbx
    mov rbx, rdi
    lea rsi, [s_af_index_php]
    call str_eq
    test rax, rax
    jnz .use_home
    mov rdi, rbx
    lea rsi, [s_af_htaccess]
    call str_eq
    test rax, rax
    jnz .use_home
    mov rdi, [g_abspath]
    mov rsi, rbx
    call adm_str_cat2
    pop rbx
    ret
.use_home:
    call get_home_path
    mov rdi, rax
    mov rsi, rbx
    call adm_str_cat2
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:950
; Str* get_file_description(Str* file)
; ============================================================================
global get_file_description
get_file_description:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; file
    xor esi, esi
    call str_basename
    mov r12, rax                ; basename

    lea r13, [file_desc_tbl]
.tloop:
    mov rsi, [r13]
    test rsi, rsi
    jz .try_disk
    mov rdi, r12
    call str_eq
    test rax, rax
    jnz .found_tbl
    add r13, 16
    jmp .tloop
.found_tbl:
    mov rdi, [r13 + 8]
    xor esi, esi
    call __
    pop r13
    pop r12
    pop rbx
    ret

.try_disk:
    mov rdi, [g_abspath]
    mov rsi, rbx
    call adm_str_cat2
    mov r13, rax
    mov rdi, r13
    call adm_file_exists
    test rax, rax
    jz .ret_base
    mov rdi, [r13 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .ret_base
    mov rbx, rax
    call arr_new
    push rax
    lea rdi, [s_af_re_tpl_name]
    mov rsi, rbx
    mov rdx, rax
    call regex_match_pat
    pop rdx
    test rax, rax
    jz .ret_base
    mov rdi, rdx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .ret_base
    mov rdi, rax
    call zval_to_str
    pop r13
    pop r12
    pop rbx
    ret
.ret_base:
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:964
; void update_recently_edited(Str* file)
; ============================================================================
global update_recently_edited
update_recently_edited:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [s_af_rec_edited]
    call get_option_zval
    test rax, rax
    jz .new_arr
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .new_arr
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .new_arr
    mov rdi, r12
    xor esi, esi
    call arr_reverse
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    mov rdi, r12
    xor esi, esi
    call arr_reverse
    mov rdi, rax
    call arr_unique
    mov r12, rax
    mov rdi, r12
    call arr_count
    cmp rax, 5
    jle .save
    mov rdi, r12
    call arr_pop
    jmp .save
.new_arr:
    ; PHP 4.4: (array) get_option('recently_edited') when empty is array(0 => false),
    ; so array_reverse + push($file) + array_reverse + array_unique => array(0 => $file, 1 => false).
    call arr_new
    mov r12, rax
    mov rdi, rbx
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    xor edi, edi
    call zval_bool
    mov rdi, r12
    mov rsi, rax
    call arr_push
.save:
    mov rdi, r12
    call zval_array
    lea rdi, [s_af_rec_edited]
    mov rsi, rax
    call update_option
    add rsp, 8
    pop r12
    pop rbx
    ret

; Internal helper: extract group 1 of regex pattern from text, return Str* (empty if no match)
_af_match1:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    call arr_new
    push rax
    mov rdi, rbx
    mov rsi, r12
    mov rdx, rax
    call regex_match_pat
    pop rdx
    test rax, rax
    jz .empty
    mov rdi, rdx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    pop r12
    pop rbx
    ret
.empty:
    lea rax, [s_af_empty]
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:979
; PhpArray* get_plugin_data(Str* plugin_file)
; ============================================================================
global get_plugin_data
get_plugin_data:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40
    mov rdi, [rdi + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jnz .got_data
    lea rax, [s_af_empty]
.got_data:
    mov rbx, rax                ; plugin_data

    lea rdi, [s_af_re_plug_name]
    mov rsi, rbx
    call _af_match1
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r12, rax                ; Name

    lea rdi, [s_af_re_plug_uri]
    mov rsi, rbx
    call _af_match1
    mov [rsp + 0], rax          ; plugin_uri

    lea rdi, [s_af_re_plug_desc]
    mov rsi, rbx
    call _af_match1
    mov rdi, rax
    call wptexturize
    mov [rsp + 8], rax          ; Description

    lea rdi, [s_af_re_plug_auth]
    mov rsi, rbx
    call _af_match1
    mov r13, rax                ; author_name

    lea rdi, [s_af_re_plug_auri]
    mov rsi, rbx
    call _af_match1
    mov r14, rax                ; author_uri

    lea rdi, [s_af_re_plug_ver]
    mov rsi, rbx
    call _af_match1
    mov [rsp + 16], rax         ; Version

    ; Build Title (link if plugin_uri && Name)
    mov r15, r12
    mov rax, [rsp + 0]
    cmp qword [rax + STR_LEN], 0
    je .build_auth
    cmp qword [r12 + STR_LEN], 0
    je .build_auth
    mov rdi, 256
    call adm_new_buf
    push rax
    BUF_LIT rax, s_af_a1
    mov rax, [rsp]
    BUF_STR rax, [rsp + 8]
    mov rax, [rsp]
    BUF_LIT rax, s_af_a2
    lea rdi, [s_af_tr_PlugHome]
    xor esi, esi
    call __
    mov rdi, [rsp]
    BUF_STR rdi, rax
    mov rax, [rsp]
    BUF_LIT rax, s_af_a3
    mov rax, [rsp]
    BUF_STR rax, r12
    mov rax, [rsp]
    BUF_LIT rax, s_af_a4
    pop rdi
    call buf_to_str
    mov r15, rax

.build_auth:
    cmp qword [r14 + STR_LEN], 0
    je .mk_res
    mov rdi, 256
    call adm_new_buf
    push rax
    BUF_LIT rax, s_af_a1
    mov rax, [rsp]
    BUF_STR rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_af_a2
    lea rdi, [s_af_tr_AuthHome]
    xor esi, esi
    call __
    mov rdi, [rsp]
    BUF_STR rdi, rax
    mov rax, [rsp]
    BUF_LIT rax, s_af_a3
    mov rax, [rsp]
    BUF_STR rax, r13
    mov rax, [rsp]
    BUF_LIT rax, s_af_a4
    pop rdi
    call buf_to_str
    mov r13, rax

.mk_res:
    call arr_new
    mov rbx, rax
    mov rdi, r12
    call zval_str
    mov rdi, rbx
    lea rsi, [s_af_k_Name]
    mov rdx, rax
    call arr_set_str
    mov rdi, r15
    call zval_str
    mov rdi, rbx
    lea rsi, [s_af_k_Title]
    mov rdx, rax
    call arr_set_str
    mov rdi, [rsp + 8]
    call zval_str
    mov rdi, rbx
    lea rsi, [s_af_k_Description]
    mov rdx, rax
    call arr_set_str
    mov rdi, r13
    call zval_str
    mov rdi, rbx
    lea rsi, [s_af_k_Author]
    mov rdx, rax
    call arr_set_str
    mov rdi, [rsp + 16]
    call zval_str
    mov rdi, rbx
    lea rsi, [s_af_k_Version]
    mov rdx, rax
    call arr_set_str
    lea rdi, [s_af_empty]
    call zval_str
    mov rdi, rbx
    lea rsi, [s_af_k_Template]
    mov rdx, rax
    call arr_set_str

    mov rax, rbx
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:1009
; PhpArray* get_plugins(void)
; ============================================================================
global get_plugins
get_plugins:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24

    mov rax, [g_adm_wp_plugins]
    test rax, rax
    jnz .ret_cached

    call arr_new
    mov [g_adm_wp_plugins], rax
    call arr_new
    mov r12, rax                ; plugin_files

    mov rdi, [g_abspath]
    lea rsi, [s_af_plugins_dir]
    call adm_str_cat2
    mov r13, rax                ; plugin_root

    mov rdi, r13
    call adm_readdir_list
    mov r14, rax
    mov rdi, r14
    call arr_iter_reset
.dloop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .sort_files
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; file
    lea rdi, [s_af_re_dots]
    mov rsi, r15
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .dloop

    mov rdi, r13
    lea rsi, [s_af_slash]
    mov rdx, r15
    call adm_str_cat3
    mov rbx, rax
    mov rdi, rbx
    call adm_is_dir
    test rax, rax
    jz .chk_php

    ; Subdir scan
    mov rdi, rbx
    call adm_readdir_list
    mov [rsp + 0], rax
    mov rdi, rax
    call arr_iter_reset
.sdloop:
    mov rdi, [rsp + 0]
    call arr_iter_next
    test rax, rax
    jz .dloop
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax                ; subfile
    lea rdi, [s_af_re_dots]
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .sdloop
    lea rdi, [s_af_re_dotphp]
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .sdloop
    mov rdi, r15
    lea rsi, [s_af_slash]
    mov rdx, rbx
    call adm_str_cat3
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    jmp .sdloop

.chk_php:
    lea rdi, [s_af_re_dotphp]
    mov rsi, r15
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .dloop
    mov rdi, r15
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    jmp .dloop

.sort_files:
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .ret_cached
    mov rdi, r12
    call arr_sort

    mov rdi, r12
    call arr_iter_reset
.floop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .ret_cached
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; plugin_file
    mov rdi, r13
    lea rsi, [s_af_slash]
    mov rdx, r15
    call adm_str_cat3
    mov rdi, rax
    call get_plugin_data
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_af_k_Name_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .floop
    mov rdi, r15
    call plugin_basename
    push rax
    mov rdi, rbx
    call zval_array
    pop rsi
    mov rdi, [g_adm_wp_plugins]
    mov rdx, rax
    call arr_set_str
    jmp .floop

.ret_cached:
    mov rax, [g_adm_wp_plugins]
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:1062
; Str* get_plugin_page_hookname(Str* plugin_page, Str* parent_page)
; ============================================================================
global get_plugin_page_hookname
get_plugin_page_hookname:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; plugin_page
    mov r12, rsi                ; parent_page
    call get_admin_page_parent
    mov r13, rax                ; parent

    test r12, r12
    jz .chk_top
    cmp qword [r12 + STR_LEN], 0
    je .chk_top
    mov rdi, r12
    lea rsi, [s_af_admin_php]
    call str_eq
    test rax, rax
    jnz .chk_top

    mov rdi, [g_adm_admin_page_hooks]
    test rdi, rdi
    jz .use_admin
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .use_admin
    mov rdi, rax
    call zval_to_str
    mov r13, rax
    jmp .mk_name

.chk_top:
    mov rdi, [g_adm_admin_page_hooks]
    test rdi, rdi
    jz .use_admin
    mov rsi, rbx
    call arr_isset_str
    test rax, rax
    jz .chk_par_hook
    lea r13, [s_af_toplevel]
    jmp .mk_name
.chk_par_hook:
    mov rdi, [g_adm_admin_page_hooks]
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jz .use_admin
    mov rdi, rax
    call zval_to_str
    mov r13, rax
    jmp .mk_name
.use_admin:
    lea r13, [s_af_admin_str]
.mk_name:
    lea rdi, [s_af_re_php_ext]
    call regex_compile
    test rax, rax
    jz .no_re
    mov rdi, rax
    lea rsi, [s_af_empty]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax
.no_re:
    mov rdi, r13
    lea rsi, [s_af_page_mid]
    mov rdx, rbx
    call adm_str_cat3
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:1083
; Str* get_plugin_page_hook(Str* plugin_page, Str* parent_page)
; ============================================================================
global get_plugin_page_hook
extern hook_tag_exists
get_plugin_page_hook:
    push rbx
    call get_plugin_page_hookname
    mov rbx, rax
    mov rdi, rax
    call hook_tag_exists
    test rax, rax
    lea rax, [s_af_empty]
    cmovnz rax, rbx
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-functions.php:1093
; void pimp_firefox(void)
; ============================================================================
global pimp_firefox
pimp_firefox:
    sub rsp, 8
    lea rdi, [s_af_k_HTTP_UA_bytes]
    call adm_server_str
    mov rdi, rax
    lea rsi, [s_af_Firefox]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .done
    ECHO_LIT s_af_ff_1
    lea rdi, [s_af_tr_Firefox]
    xor esi, esi
    call _e
    ECHO_LIT s_af_ff_2
.done:
    add rsp, 8
    ret
