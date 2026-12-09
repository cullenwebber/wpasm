; ============================================================================
; src/wp-admin/users-admin.asm — Users, Edit User, and Profile Admin Screens
; Ported from reference/wp-patched/wp-admin/{users,user-edit,profile}.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_USERS
%include "admin_internal.inc"

section .rodata
DEFSTR s_us_profile_php,    "profile.php"
DEFSTR s_us_users_php,      "users.php"
DEFSTR s_us_users_del,      "users.php?deleted=true"
DEFSTR s_us_prof_upd,       "profile.php?updated=true"
DEFSTR s_us_ued_loc1,       "user-edit.php?user_id="
DEFSTR s_us_ued_loc2,       "&updated=true"
DEFSTR s_us_empty,          ""
DEFSTR s_us_sp,             " "
DEFSTR s_us_comma,          ","
DEFSTR s_us_http_pfx,       "http://"
DEFSTR s_us_www_pfx,        "www."
DEFSTR s_us_dots,           "..."
DEFSTR s_us_zero_dt,        "0000-00-00 00:00:00"
DEFSTR s_us_dt_fmt,         "Y-m-d H:i:s"
DEFSTR s_us_cls_alt,        'class="alternate"'
DEFSTR s_us_sel_attr,       ' selected="selected"'
DEFSTR s_us_re_proto,       "/^(https?|ftps?|mailto|news|gopher):/is"
DEFSTR s_us_re_digits,      "^[0-9]+$"

; Actions & mode values
DEFSTR s_us_act_adduser,    "adduser"
DEFSTR s_us_act_promote,    "promote"
DEFSTR s_us_act_delete,     "delete"
DEFSTR s_us_act_update,     "update"
DEFSTR s_us_act_switch,     "switchposts"
DEFSTR s_us_act_ierc,       "IErightclick"
DEFSTR s_us_up,             "up"
DEFSTR s_us_down,           "down"
DEFSTR s_us_nickname,       "nickname"
DEFSTR s_us_login,          "login"
DEFSTR s_us_firstname,      "firstname"
DEFSTR s_us_lastname,       "lastname"
DEFSTR s_us_namefl,         "namefl"
DEFSTR s_us_namelf,         "namelf"
DEFSTR s_us_hk_ureg,        "user_register"

; Keys
DEFSTR s_us_k_action,       "action"
DEFSTR s_us_k_user_login,   "user_login"
DEFSTR s_us_k_pass1,        "pass1"
DEFSTR s_us_k_pass2,        "pass2"
DEFSTR s_us_k_email,        "email"
DEFSTR s_us_k_firstname,    "firstname"
DEFSTR s_us_k_lastname,     "lastname"
DEFSTR s_us_k_uri,          "uri"
DEFSTR s_us_k_prom,         "prom"
DEFSTR s_us_k_id,           "id"
DEFSTR s_us_k_ID,           "ID"
DEFSTR s_us_k_user_id,      "user_id"
DEFSTR s_us_k_deleted,      "deleted"
DEFSTR s_us_k_updated,      "updated"
DEFSTR s_us_k_user_level,   "user_level"
DEFSTR s_us_k_user_email,   "user_email"
DEFSTR s_us_k_user_url,     "user_url"
DEFSTR s_us_k_user_nick,    "user_nickname"
DEFSTR s_us_k_user_fn,      "user_firstname"
DEFSTR s_us_k_user_ln,      "user_lastname"
DEFSTR s_us_k_user_reg,     "user_registered"
DEFSTR s_us_k_user_desc,    "user_description"
DEFSTR s_us_k_user_icq,     "user_icq"
DEFSTR s_us_k_user_aim,     "user_aim"
DEFSTR s_us_k_user_msn,     "user_msn"
DEFSTR s_us_k_user_yim,     "user_yim"
DEFSTR s_us_k_user_idmode,  "user_idmode"
DEFSTR s_us_k_new_ulogin,   "new_user_login"
DEFSTR s_us_k_new_fn,       "new_firstname"
DEFSTR s_us_k_new_ln,       "new_lastname"
DEFSTR s_us_k_new_nick,     "new_nickname"
DEFSTR s_us_k_new_icq,      "new_icq"
DEFSTR s_us_k_new_aim,      "new_aim"
DEFSTR s_us_k_new_msn,      "new_msn"
DEFSTR s_us_k_new_yim,      "new_yim"
DEFSTR s_us_k_new_email,    "new_email"
DEFSTR s_us_k_new_url,      "new_url"
DEFSTR s_us_k_new_idmode,   "new_idmode"
DEFSTR s_us_k_new_desc,     "new_description"
DEFSTR s_us_k_nu_fn,        "newuser_firstname"
DEFSTR s_us_k_nu_ln,        "newuser_lastname"
DEFSTR s_us_k_nu_nick,      "newuser_nickname"
DEFSTR s_us_k_nu_icq,       "newuser_icq"
DEFSTR s_us_k_nu_aim,       "newuser_aim"
DEFSTR s_us_k_nu_msn,       "newuser_msn"
DEFSTR s_us_k_nu_yim,       "newuser_yim"
DEFSTR s_us_k_nu_email,     "newuser_email"
DEFSTR s_us_k_nu_url,       "newuser_url"
DEFSTR s_us_k_nu_idmode,    "newuser_idmode"
DEFSTR s_us_k_new_can_blog, "new_users_can_blog"
DEFSTR s_us_k_siteurl,      "siteurl"
DEFSTR s_us_k_blogname,     "blogname"
DEFSTR s_us_k_admin_email,  "admin_email"

; Translatable strings
DEFSTR s_us_tr_Users,       "Users"
DEFSTR s_us_tr_EditUser,    "Edit User"
DEFSTR s_us_tr_Profile,     "Profile"
DEFSTR s_us_tr_noadd,       "You do not have permission to add users."
DEFSTR s_us_tr_noedit,      "You do not have permission to edit this user."
DEFSTR s_us_tr_err_uname,   "<strong>ERROR</strong>: Please enter a username."
DEFSTR s_us_tr_err_pw2,     "<strong>ERROR</strong>: Please enter your password twice."
DEFSTR s_us_tr_err_pwdiff,  "<strong>ERROR</strong>: Please type the same password in the two password fields."
DEFSTR s_us_tr_err_exists,  "<strong>ERROR</strong>: This username is already registered, please choose another one."
DEFSTR s_us_tr_err_noem,    "<strong>ERROR</strong>: please type an e-mail address"
DEFSTR s_us_tr_err_badem,   "<strong>ERROR</strong>: the e-mail address isn't correct"
DEFSTR s_us_tr_err_regfail, "<strong>ERROR</strong>: Couldn&#8217;t register you!"
DEFSTR s_us_tr_err_nick,    "<strong>ERROR</strong>: please enter your nickname (can be the same as your username)"
DEFSTR s_us_tr_err_icq,     "<strong>ERROR</strong>: your ICQ UIN can only be a number, no letters allowed"
DEFSTR s_us_tr_err_pnoem,   "<strong>ERROR</strong>: please type your e-mail address"
DEFSTR s_us_tr_err_pwonce,  "<strong>ERROR</strong>: you typed your new password only once. Go back to type it twice."
DEFSTR s_us_tr_err_pw2diff, "<strong>ERROR</strong>: you typed two different passwords. Go back to correct that."
DEFSTR s_us_tr_noprom,      "Can&#8217;t change the level of a user whose level is higher than yours."
DEFSTR s_us_tr_nodel,       "Can&#8217;t delete a user whose level is higher than yours."
DEFSTR s_us_tr_UserDel,     "User deleted."
DEFSTR s_us_tr_UserUpd,     "User updated."
DEFSTR s_us_tr_ProfUpd,     "Profile updated."
DEFSTR s_us_tr_Authors,     "Authors"
DEFSTR s_us_tr_RegUsers,    "Registered Users"
DEFSTR s_us_tr_ID,          "ID"
DEFSTR s_us_tr_Nickname,    "Nickname"
DEFSTR s_us_tr_Name,        "Name"
DEFSTR s_us_tr_Email,       "E-mail"
DEFSTR s_us_tr_Website,     "Website"
DEFSTR s_us_tr_Level,       "Level"
DEFSTR s_us_tr_Posts,       "Posts"
DEFSTR s_us_tr_ViewPosts,   "View posts"
DEFSTR s_us_tr_EmailFmt,    "e-mail: %s"
DEFSTR s_us_tr_Edit,        "Edit"
DEFSTR s_us_tr_Promote,     "Promote"
DEFSTR s_us_tr_Delete,      "Delete"
DEFSTR s_us_tr_DelConf,     "You are about to delete this user \n  OK to delete, Cancel to stop."
DEFSTR s_us_tr_DelWarn,     "Deleting a user also deletes all posts made by that user."
DEFSTR s_us_tr_AddNew,      "Add New User"
DEFSTR s_us_tr_RegHint,     '<p>Users can <a href="%s/wp-register.php">register themselves</a> or you can manually create users here.</p>'
DEFSTR s_us_tr_FirstName,   "First Name"
DEFSTR s_us_tr_LastName,    "Last Name"
DEFSTR s_us_tr_PassTwice,   "Password (twice)"
DEFSTR s_us_tr_AddUser,     "Add User"
DEFSTR s_us_tr_UnameC,      "Username:"
DEFSTR s_us_tr_LevelC,      "Level:"
DEFSTR s_us_tr_PostsC,      "Posts:"
DEFSTR s_us_tr_RegOnC,      "Registered on:"
DEFSTR s_us_tr_FnC,         "First name:"
DEFSTR s_us_tr_LnC,         "Last name:"
DEFSTR s_us_tr_ProfC,       "Profile:"
DEFSTR s_us_tr_NickC,       "Nickname:"
DEFSTR s_us_tr_EmailC,      "E-mail:"
DEFSTR s_us_tr_WebC,        "Website:"
DEFSTR s_us_tr_ICQC,        "ICQ:"
DEFSTR s_us_tr_AIMC,        "AIM:"
DEFSTR s_us_tr_MSNC,        "MSN IM:"
DEFSTR s_us_tr_YIMC,        "Yahoo IM:"
DEFSTR s_us_tr_IdBlogC,     "Identity on blog:"
DEFSTR s_us_tr_HowDisp,     "How to display name:"
DEFSTR s_us_tr_NewPass,     "New <strong>Password</strong> (Leave blank to stay the same.)"
DEFSTR s_us_tr_UpdUserBtn,  "Update User &raquo;"
DEFSTR s_us_tr_UpdProfBtn,  "Update Profile &raquo;"
DEFSTR s_us_tr_SideBar,     "SideBar"
DEFSTR s_us_tr_AddSB,       'Add the <a href="#" onclick="addPanel()">WPASM Sidebar</a>!'
DEFSTR s_us_tr_MailSubj,    "[%s] New User Registration"
DEFSTR s_us_tr_MailBody1,   "New user registration on your blog %s:"
DEFSTR s_us_tr_MailBody2,   "Username: %s"
DEFSTR s_us_tr_MailBody3,   "E-mail: %s"
DEFSTR s_us_crlf2,          13, 10, 13, 10
DEFSTR s_us_crlf,           13, 10

; SQL fragments
DEFSTR s_us_sql_chk1,       "SELECT user_login FROM "
DEFSTR s_us_sql_chk2,       " WHERE user_login = '"
DEFSTR s_us_sql_sq,         "'"
DEFSTR s_us_sql_maxid1,     "SELECT ID FROM "
DEFSTR s_us_sql_maxid2,     " ORDER BY ID DESC LIMIT 1"
DEFSTR s_us_sql_ins1,       "INSERT INTO "
DEFSTR s_us_sql_ins2,       " (user_login, user_pass, user_nickname, user_email, user_ip, user_domain, user_browser, user_registered, user_level, user_idmode, user_firstname, user_lastname, user_nicename, user_url) VALUES ('"
DEFSTR s_us_sql_sep,        "', '"
DEFSTR s_us_sql_mid,        "', '', '', '', '"
DEFSTR s_us_sql_nickmode,   "', 'nickname', '"
DEFSTR s_us_sql_ins3,       "')"
DEFSTR s_us_sql_prom1,      "UPDATE "
DEFSTR s_us_sql_prom2,      " SET user_level="
DEFSTR s_us_sql_prom3,      " WHERE ID = "
DEFSTR s_us_sql_prom4,      " AND "
DEFSTR s_us_sql_prom5,      " < "
DEFSTR s_us_sql_pids1,      "SELECT ID FROM "
DEFSTR s_us_sql_pids2,      " WHERE post_author = "
DEFSTR s_us_sql_del1,       "DELETE FROM "
DEFSTR s_us_sql_del_c,      " WHERE comment_post_ID IN ("
DEFSTR s_us_sql_del_p,      " WHERE post_id IN ("
DEFSTR s_us_sql_rp,         ")"
DEFSTR s_us_sql_del_l,      " WHERE link_owner = "
DEFSTR s_us_sql_del_u,      " WHERE ID = "
DEFSTR s_us_sql_auths1,     "SELECT ID FROM "
DEFSTR s_us_sql_auths2,     " WHERE user_level > 0 ORDER BY ID"
DEFSTR s_us_sql_reg1,       "SELECT * FROM "
DEFSTR s_us_sql_reg2,       " WHERE user_level = 0 ORDER BY ID"
DEFSTR s_us_sql_np1,        "SELECT COUNT(*) FROM "
DEFSTR s_us_sql_np2,        " WHERE post_author = "
DEFSTR s_us_sql_np3,        " and post_status = 'publish'"
DEFSTR s_us_sql_updu1,      "UPDATE "
DEFSTR s_us_sql_updu_ul,    " SET user_login = '"
DEFSTR s_us_sql_updu_fn1,   "', user_firstname = '"
DEFSTR s_us_sql_updu_fn0,   " SET user_firstname = '"
DEFSTR s_us_sql_updu_pw,    "', user_pass='"
DEFSTR s_us_sql_updu_ln,    "', user_lastname='"
DEFSTR s_us_sql_updu_nk,    "', user_nickname='"
DEFSTR s_us_sql_updu_iq,    "', user_icq='"
DEFSTR s_us_sql_updu_em,    "', user_email='"
DEFSTR s_us_sql_updu_ur,    "', user_url='"
DEFSTR s_us_sql_updu_am,    "', user_aim='"
DEFSTR s_us_sql_updu_ms,    "', user_msn='"
DEFSTR s_us_sql_updu_ym,    "', user_yim='"
DEFSTR s_us_sql_updu_im,    "', user_idmode='"
DEFSTR s_us_sql_updu_ds,    "', user_description = '"
DEFSTR s_us_sql_updu_nc,    "', user_nicename = '"
DEFSTR s_us_sql_updu_wh,    "' WHERE ID = "

; HTML fragments — users.php
DEFSTR s_us_h_upd1,         10, '<div class="updated"><p>'
DEFSTR s_us_h_upd2,         "</p></div>"
DEFSTR s_us_h_wrap1,        10, '<div class="wrap">', 10, "  <h2>"
DEFSTR s_us_h_wrap2,        "</h2>", 10, '  <table cellpadding="3" cellspacing="3" width="100%">', 10, 9, "<tr>", 10, 9, "<th>"
DEFSTR s_us_h_th,           "</th>", 10, 9, "<th>"
DEFSTR s_us_h_th_end1,      "</th>", 10, 9, "<th>&nbsp;</th>", 10, 9, "</tr>", 10, 9
DEFSTR s_us_h_reg_w1,       '<div class="wrap">', 10, 9, "<h2>"
DEFSTR s_us_h_reg_w2,       "</h2>", 10, 9, '<table cellpadding="3" cellspacing="3" width="100%">', 10, 9, "<tr>", 10, 9, 9, "<th>"
DEFSTR s_us_h_reg_th,       "</th>", 10, 9, 9, "<th>"
DEFSTR s_us_h_th_end2,      "</th>", 10, 9, 9, "<th></th>", 10, 9, 9, "<th></th>", 10, 9, 9, "<th></th>", 10, 9, "</tr>", 10
DEFSTR s_us_h_tr1,          10, "<tr "
DEFSTR s_us_h_tr2,          ">", 10, 9, "<td align='center'>"
DEFSTR s_us_h_rg_tr2,       ">", 10, "<td align='center'>"
DEFSTR s_us_h_td_st,        "</td>", 10, 9, "<td><strong>"
DEFSTR s_us_h_rg_td_st,     "</td>", 10, "<td><strong>"
DEFSTR s_us_h_td_nm,        "</strong></td>", 10, 9, "<td>"
DEFSTR s_us_h_rg_td_nm,     "</strong></td>", 10, "<td>"
DEFSTR s_us_h_td_em1,       "</td>", 10, 9, "<td><a href='mailto:"
DEFSTR s_us_h_rg_td_em1,    "</td>", 10, "<td><a href='mailto:"
DEFSTR s_us_h_td_em2,       "' title='"
DEFSTR s_us_h_td_em3,       "'>"
DEFSTR s_us_h_td_ur1,       "</a></td>", 10, 9, "<td><a href='"
DEFSTR s_us_h_rg_td_ur1,    "</a></td>", 10, "<td><a href='"
DEFSTR s_us_h_td_ur2,       "' title='website: "
DEFSTR s_us_h_td_lv,        "</a></td>", 10, 9, "<td align='center'>"
DEFSTR s_us_h_rg_td_lv,     "</a></td>", 10, "<td align='center'>"
DEFSTR s_us_h_dn1,          ' <a href="users.php?action=promote&amp;id='
DEFSTR s_us_h_dn2,          '&amp;prom=down">-</a> '
DEFSTR s_us_h_up2,          '&amp;prom=up">+</a> '
DEFSTR s_us_h_td_np,        "</td><td align='right'>"
DEFSTR s_us_h_np_a1,        "<a href='edit.php?author="
DEFSTR s_us_h_td_ed,        "</td><td>"
DEFSTR s_us_h_rg_td_ed,     "</td>", 10, "<td>"
DEFSTR s_us_h_ed_a1,        "<a href='user-edit.php?user_id="
DEFSTR s_us_h_ed_a2,        "' class='edit'>"
DEFSTR s_us_h_ac,           "</a>"
DEFSTR s_us_h_trc,          "</td></tr>"
DEFSTR s_us_h_prom1,        "<a href='users.php?action=promote&amp;id="
DEFSTR s_us_h_prom2,        "&amp;prom=up' class='edit'>"
DEFSTR s_us_h_del1,         "<a href='users.php?action=delete&amp;id="
DEFSTR s_us_h_del2,         `' class='delete' onclick='return confirm("`
DEFSTR s_us_h_del3,         `")'>`
DEFSTR s_us_h_tbc,          9, 10, "  </table>", 10, "</div>", 10, 10
DEFSTR s_us_h_reg_end1,     9, 10, 9, "</table>", 10, 9, "  <p>"
DEFSTR s_us_h_reg_end2,     "</p>", 10, "</div>", 10, 10, 9
DEFSTR s_us_h_add1,         '<div class="wrap">', 10, "<h2>"
DEFSTR s_us_h_add2,         "</h2>", 10
DEFSTR s_us_h_add3,         '<form action="" method="post" name="adduser" id="adduser">', 10, '  <table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, "    <tr>", 10, '      <th scope="row" width="33%">'
DEFSTR s_us_h_add4,         '      <input name="action" type="hidden" id="action" value="adduser" /></th>', 10, '      <td width="66%"><input name="user_login" type="text" id="user_login" /></td>', 10, "    </tr>", 10, "    <tr>", 10, '      <th scope="row">'
DEFSTR s_us_h_add5,         ' </th>', 10, '      <td><input name="firstname" type="text" id="firstname" /></td>', 10, "    </tr>", 10, "    <tr>", 10, '      <th scope="row">'
DEFSTR s_us_h_add6,         ' </th>', 10, '      <td><input name="lastname" type="text" id="lastname" /></td>', 10, "    </tr>", 10, "    <tr>", 10, '      <th scope="row">'
DEFSTR s_us_h_add7,         '</th>', 10, '      <td><input name="email" type="text" id="email" /></td>', 10, "    </tr>", 10, "    <tr>", 10, '      <th scope="row">'
DEFSTR s_us_h_add8,         '</th>', 10, '      <td><input name="uri" type="text" id="uri" /></td>', 10, "    </tr>", 10, "    <tr>", 10, '      <th scope="row">'
DEFSTR s_us_h_add9,         ' </th>', 10, '      <td><input name="pass1" type="password" id="pass1" />', 10, "      <br />", 10, '      <input name="pass2" type="password" id="pass2" /></td>', 10, "    </tr>", 10, "  </table>", 10, '  <p class="submit">', 10, '    <input name="adduser" type="submit" id="adduser" value="'
DEFSTR s_us_h_add10,        ' &raquo;" />', 10, "  </p>", 10, "  </form>", 10, "</div>", 10, 9

; HTML fragments — user-edit.php & profile.php
DEFSTR s_ue_upd1,           10, '<div class="updated">', 10, 9, "<p><strong>"
DEFSTR s_ue_upd2,           "</strong></p>", 10, "</div>"
DEFSTR s_ue_f1,             10, 10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_ue_f2,             "</h2>", 10, '<form name="edituser" id="edituser" action="user-edit.php" method="post">', 10, '<table width="99%"  border="0" cellspacing="2" cellpadding="3">', 10
DEFSTR s_ue_r_o,            9, "<tr>", 10, 9, 9, '<th scope="row">'
DEFSTR s_ue_r_w,            9, "<tr>", 10, 9, 9, '<th width="33%" scope="row">'
DEFSTR s_ue_td_o,           "</th>", 10, 9, 9, "<td>"
DEFSTR s_ue_td_w73,         "</th>", 10, 9, 9, '<td width="73%">'
DEFSTR s_ue_td_tt,          9, 9, "</th>", 10, 9, 9, "<td>"
DEFSTR s_ue_td_c,           "</td>", 10, 9, "</tr>", 10
DEFSTR s_ue_td_c_nl,        10, 9, 9, "</td>", 10, 9, "</tr>", 10
DEFSTR s_ue_inp1,           '<input type="text" name="'
DEFSTR s_ue_inp2,           '" id="'
DEFSTR s_ue_inp3,           '" value="'
DEFSTR s_ue_inp3_2,         '2" value="'
DEFSTR s_ue_inp4,           '" />'
DEFSTR s_ue_ta1,            '<textarea name="'
DEFSTR s_ue_ta2_ue,         '" rows="5" id="new_description" style="width: 99%; ">'
DEFSTR s_ue_ta2_pr,         '" rows="5" id="textarea2" style="width: 99%; ">'
DEFSTR s_ue_ta3,            "</textarea>"
DEFSTR s_ue_sel1,           '<select name="'
DEFSTR s_ue_sel2,           '">', 10
DEFSTR s_ue_opt1,           9, 9, 9, 9, '<option value="'
DEFSTR s_ue_opt2,           '"'
DEFSTR s_ue_opt3,           ">"
DEFSTR s_ue_opt4,           "</option>", 10
DEFSTR s_ue_sel3,           9, 9, 9, "</select>", 10, 9, 9
DEFSTR s_ue_pw,             '<input type="password" name="pass1" size="16" value="" />', 10, 9, 9, 9, "<br />", 10, 9, 9, 9, '<input type="password" name="pass2" size="16" value="" />'
DEFSTR s_ue_sub1,           "</table>", 10, '  <p class="submit">', 10, '	<input type="hidden" name="action" value="update" />', 10, '	<input type="hidden" name="user_id" id="user_id" value="'
DEFSTR s_ue_sub2,           '" />', 10, '    <input type="submit" value="'
DEFSTR s_ue_sub3,           '" name="submit" />', 10, "  </p>", 10, "</form>", 10, "</div>", 10, 10

DEFSTR s_pr_f1,             '<div class="wrap">', 10, "<h2>"
DEFSTR s_pr_f2,             "</h2>", 10, '<form name="profile" id="profile" action="profile.php" method="post">', 10, 9, "<p>", 10, '    <input type="hidden" name="action" value="update" />', 10, '    <input type="hidden" name="checkuser_id" value="'
DEFSTR s_pr_f3,             '" />', 10, "  </p>", 10, 10, '  <table width="99%"  border="0" cellspacing="2" cellpadding="3" class="editform">', 10
DEFSTR s_pr_r_o,            '    <tr>', 10, '      <th scope="row">'
DEFSTR s_pr_r_w,            '    <tr>', 10, '      <th width="33%" scope="row">'
DEFSTR s_pr_td_o,           '</th>', 10, '      <td>'
DEFSTR s_pr_td_w67,         '</th>', 10, '      <td width="67%">'
DEFSTR s_pr_td_sp,          ' </th>', 10, '      <td>'
DEFSTR s_pr_td_p4,          '</th>', 10, '      <td>    '
DEFSTR s_pr_td_yim1,        ' </th>', 10, '      <td>        '
DEFSTR s_pr_td_yim2,        '      </td>', 10, '    </tr>', 10
DEFSTR s_pr_td_c,           '</td>', 10, '    </tr>', 10
DEFSTR s_pr_opt_0,          '        <option value="'
DEFSTR s_pr_opt_t1,         9, '        <option value="'
DEFSTR s_pr_opt_t2,         9, 9, '        <option value="'
DEFSTR s_pr_sel3,           9, '      </select>        '
DEFSTR s_pr_pw,             '<input type="password" name="pass1" size="16" value="" />', 10, '      ', 9, '<br />', 10, '        <input type="password" name="pass2" size="16" value="" />'
DEFSTR s_pr_sub1,           "  </table>", 10, '  <p class="submit">', 10, '    <input type="submit" value="'
DEFSTR s_pr_sub2,           '" name="submit" />', 10, "  </p>", 10, "</form>", 10, "</div>", 10, 10, 10
DEFSTR s_pr_sb_gecko1,      '<div class="wrap">', 10, '    <script type="text/javascript">', 10, '//<![CDATA[', 10, 'function addPanel()', 10, '        {', 10, '          if ((typeof window.sidebar == "object") && (typeof window.sidebar.addPanel == "function"))', 10, '            window.sidebar.addPanel("WPASM Post: '
DEFSTR s_pr_sb_gecko2,      '","'
DEFSTR s_pr_sb_gecko3,      '/wp-admin/sidebar.php","");', 10, '          else', 10, '            alert();', 10, '        }', 10, '//]]>', 10, '</script>', 10, '    <strong>'
DEFSTR s_pr_sb_gecko4,      '</strong><br />', 10, '    '
DEFSTR s_pr_sb_gecko5,      ' ', 10, '    '
DEFSTR s_pr_sb_ie1,         '    <strong>'
DEFSTR s_pr_sb_ie2,         '</strong><br />', 10, '    <br />', 10, `<a href="javascript:Q='';if(top.frames.length==0)Q=document.selection.createRange().text;void(_search=open('`
DEFSTR s_pr_sb_ie3,         `/wp-admin/sidebar.php?text='+escape(Q)+'&popupurl='+escape(location.href)+'&popuptitle='+escape(document.title),'_search'))">`
DEFSTR s_pr_sb_ie4,         '</a>. ', 10, '    ', 10, '</div>', 10
DEFSTR s_pr_tr_WPSB,        "WPASM Sidebar"
DEFSTR s_pr_end_div,        "</div>", 10, 9
DEFSTR s_pr_ie1,            10, 9, '<div class="menutop">&nbsp;IE one-click bookmarklet</div>', 10, 10, 9, '<table width="100%" cellpadding="20">', 10, 9, '<tr><td>', 10, 10, 9, '<p>To have a one-click bookmarklet, just copy and paste this<br />into a new text file:</p>', 10, 9, 9, '<pre style="margin: 20px; background-color: #cccccc; border: 1px dashed #333333; padding: 5px; font-size: 12px;">REGEDIT4', 13, 10, "[HKEY_CURRENT_USER\Software\Microsoft\Internet Explorer\MenuExt\Post To &WP : "
DEFSTR s_pr_ie2,            "]", 13, 10, `@="javascript:doc=external.menuArguments.document;Q=doc.selection.createRange().text;void(btw=window.open('`
DEFSTR s_pr_ie3,            `/wp-admin/bookmarklet.php?text='+escape(Q)+'&popupurl='+escape(doc.location.href)+'&popuptitle='+escape(doc.title),'bookmarklet','scrollbars=no,width=480,height=550,left=100,top=150,status=yes'));btw.focus();"`, 13, 10, `"contexts"=hex:31"`, `</pre>`, 10, 9, `<p>Save it as wordpress.reg, and double-click on this file in an Explorer<br />`, 10, 9, `window. Answer Yes to the question, and restart Internet Explorer.<br /><br />`, 10, 9, `That's it, you can now right-click in an IE window and select <br />`, 10, 9, `'Post to WP' to make the bookmarklet appear. :)</p>`, 10, 10, 9, `<p align="center">`, 10, 9, `  <form>`, 10, 9, 9, `<input class="search" type="button" value="1" name="Close this window" />`, 10, 9, `  </form>`, 10, 9, `</p>`, 10, 9, `</td></tr>`, 10, 9, `</table>`, 10, 9

section .text

; Internal helper: get_usernumposts(int64_t uid) -> int64_t
_us_numposts:
    push rbx
    mov rbx, rdi
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_us_sql_np1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_np2
    mov rax, [rsp]
    BUF_I64 rax, rbx
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_np3
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .zero
    mov rdi, rax
    mov rsi, 10
    call str_intval
    pop rbx
    ret
.zero:
    xor eax, eax
    pop rbx
    ret

; Internal helper: normalize URL with http:// prefix if no scheme
; rdi = Str* url -> Str*
_us_norm_url:
    push rbx
    mov rbx, rdi
    lea rdi, [s_us_re_proto]
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .ret_orig
    lea rdi, [s_us_http_pfx]
    mov rsi, rbx
    call str_concat
    pop rbx
    ret
.ret_orig:
    mov rax, rbx
    pop rbx
    ret

; Internal helper: emit a labeled text input table row (user-edit)
; rdi = label DEFSTR, rsi = name cstr, rdx = value Str*
_us_emit_text_row:
    xor ecx, ecx
_us_emit_text_row_ex:
    ; rcx flags: bit0=id2 suffix, bit1=th width33+td width73, bit2=th trailing \t\t, bit3=td closing newline
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    test r14, 2
    jnz .row_w
    ECHO_LIT s_ue_r_o
    jmp .lbl
.row_w:
    ECHO_LIT s_ue_r_w
.lbl:
    mov rdi, rbx
    xor esi, esi
    call _e
    test r14, 2
    jnz .td_w73
    test r14, 4
    jnz .td_tt
    ECHO_LIT s_ue_td_o
    jmp .inp
.td_w73:
    ECHO_LIT s_ue_td_w73
    jmp .inp
.td_tt:
    ECHO_LIT s_ue_td_tt
.inp:
    ECHO_LIT s_ue_inp1
    mov rdi, r12
    call http_echo_cstr
    ECHO_LIT s_ue_inp2
    mov rdi, r12
    call http_echo_cstr
    test r14, 1
    jnz .id2
    ECHO_LIT s_ue_inp3
    jmp .val
.id2:
    ECHO_LIT s_ue_inp3_2
.val:
    mov rdi, r13
    call adm_echo_esc
    ECHO_LIT s_ue_inp4
    test r14, 8
    jnz .td_cnl
    ECHO_LIT s_ue_td_c
    jmp .done
.td_cnl:
    ECHO_LIT s_ue_td_c_nl
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: emit a labeled text input table row (profile.php 4-space indent)
; rdi = label DEFSTR, rsi = name cstr, rdx = value Str*, rcx = flags (bit0=id2, bit1=th trailing space, bit2=yim padding)
_pr_emit_text_row:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    ECHO_LIT s_pr_r_o
    mov rdi, rbx
    xor esi, esi
    call _e
    test r14, 4
    jnz .td_yim
    test r14, 2
    jnz .td_sp
    ECHO_LIT s_pr_td_o
    jmp .inp
.td_sp:
    ECHO_LIT s_pr_td_sp
    jmp .inp
.td_yim:
    ECHO_LIT s_pr_td_yim1
.inp:
    ECHO_LIT s_ue_inp1
    mov rdi, r12
    call http_echo_cstr
    ECHO_LIT s_ue_inp2
    mov rdi, r12
    call http_echo_cstr
    test r14, 1
    jnz .id2
    ECHO_LIT s_ue_inp3
    jmp .val
.id2:
    ECHO_LIT s_ue_inp3_2
.val:
    mov rdi, r13
    call adm_echo_esc
    ECHO_LIT s_ue_inp4
    test r14, 4
    jnz .td_yim_c
    ECHO_LIT s_pr_td_c
    jmp .done
.td_yim_c:
    ECHO_LIT s_pr_td_yim2
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: emit <option value="val" selected>text</option>
; rdi = opt_val Str*, rsi = cur_mode Str*, rdx = label Str*, rcx = prefix DEFSTR (or 0 for s_ue_opt1)
_us_emit_idmode_opt:
    xor ecx, ecx
_us_emit_idmode_opt_pfx:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
    test r14, r14
    jnz .use_pfx
    ECHO_LIT s_ue_opt1
    jmp .emit_v
.use_pfx:
    mov rdi, r14
    call adm_echo_s
.emit_v:
    mov rdi, rbx
    call adm_echo_s
    ECHO_LIT s_ue_opt2
    mov rdi, r12
    mov rsi, rbx
    call selected
    ECHO_LIT s_ue_opt3
    mov rdi, r13
    call adm_echo_esc
    ECHO_LIT s_ue_opt4
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/users.php:1
; void wp_admin_users_handler(void) — PATCHED SQLi/priv-esc/XSS/CSRF
; ============================================================================
global wp_admin_users_handler
wp_admin_users_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64

    call wp_admin_boot
    lea rdi, [s_us_tr_Users]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_us_profile_php]
    mov [g_parent_file], rax

    lea rdi, [s_us_k_action_bytes]
    call adm_req_str
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_us_act_adduser]
    call str_eq
    test rax, rax
    jnz .case_adduser

    mov rdi, rbx
    lea rsi, [s_us_act_promote]
    call str_eq
    test rax, rax
    jnz .case_promote

    mov rdi, rbx
    lea rsi, [s_us_act_delete]
    call str_eq
    test rax, rax
    jnz .case_delete

    jmp .case_default

; --- case 'adduser' ---
.case_adduser:
    call check_admin_referer
    cmp qword [g_user_level], 2
    jge .au_ok
    lea rdi, [s_us_tr_noadd]
    call adm_die_tr
.au_ok:
    lea rdi, [s_us_k_user_login_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r12, rax                ; user_login
    cmp qword [r12 + STR_LEN], 0
    jne .au_pw
    lea rdi, [s_us_tr_err_uname]
    call adm_die_tr
.au_pw:
    lea rdi, [s_us_k_pass1_bytes]
    call adm_post_str
    mov r13, rax
    lea rdi, [s_us_k_pass2_bytes]
    call adm_post_str
    mov r14, rax
    cmp qword [r13 + STR_LEN], 0
    je .au_pw_empty
    cmp qword [r14 + STR_LEN], 0
    jne .au_pw_cmp
.au_pw_empty:
    lea rdi, [s_us_tr_err_pw2]
    call adm_die_tr
.au_pw_cmp:
    mov rdi, r13
    mov rsi, r14
    call str_eq
    test rax, rax
    jnz .au_chk_dup
    lea rdi, [s_us_tr_err_pwdiff]
    call adm_die_tr
.au_chk_dup:
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_chk1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_chk2
    BUF_ESC rbx, r12
    BUF_LIT rbx, s_us_sql_sq
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .au_chk_em
    lea rdi, [s_us_tr_err_exists]
    call adm_die_tr
.au_chk_em:
    lea rdi, [s_us_k_email_bytes]
    call adm_post_str
    mov r15, rax
    cmp qword [r15 + STR_LEN], 0
    jne .au_val_em
    lea rdi, [s_us_tr_err_noem]
    call adm_die_tr
.au_val_em:
    mov rdi, r15
    call is_email
    test rax, rax
    jnz .au_ins
    lea rdi, [s_us_tr_err_badem]
    call adm_die_tr

.au_ins:
    mov rdi, r15
    xor esi, esi
    call str_trim
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r15, rax                ; user_email

    ; Hash password with MD5(stripslashes(pass1))
    mov rdi, r13
    call str_stripslashes
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov [rsp + 0], rax          ; pass_md5

    ; nicename
    mov rdi, r12
    xor esi, esi
    call sanitize_title
    mov [rsp + 8], rax          ; user_nicename

    ; user_uri
    lea rdi, [s_us_k_uri_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call _us_norm_url
    mov [rsp + 16], rax         ; user_uri

    call rt_time
    lea rdi, [s_us_dt_fmt]
    mov rsi, rax
    call rt_gmdate
    mov [rsp + 24], rax         ; now

    lea rdi, [s_us_k_new_can_blog_bytes]
    call adm_opt_int
    mov [rsp + 32], rax         ; new_users_can_blog

    mov rdi, 512
    call adm_new_buf
    push rax
    BUF_LIT rax, s_us_sql_ins1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_USERS]
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_ins2
    mov rax, [rsp]
    BUF_ESC rax, r12            ; user_login
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    mov rdx, [rsp + 0 + 8]
    mov rax, [rsp]
    BUF_STR rax, rdx            ; pass_md5
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r12            ; user_nickname
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r15            ; user_email
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_mid   ; ip, domain, browser = ''
    mov rdx, [rsp + 24 + 8]
    mov rax, [rsp]
    BUF_STR rax, rdx            ; now
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 32 + 8] ; user_level
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_nickmode
    lea rdi, [s_us_k_firstname_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; user_firstname
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    lea rdi, [s_us_k_lastname_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; user_lastname
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    mov rdx, [rsp + 8 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; user_nicename
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_sep
    mov rdx, [rsp + 16 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; user_url
    mov rax, [rsp]
    BUF_LIT rax, s_us_sql_ins3
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, [g_wpdb + WPDB_INSERT_ID]
    call zval_int
    push rax
    lea rdi, [s_us_hk_ureg]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    lea rdi, [s_us_users_php]
    call adm_header_loc

; --- case 'promote' ---
.case_promote:
    call check_admin_referer
    lea rdi, [s_us_k_prom_bytes]
    call adm_get_str
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    jne .pr_id
    lea rdi, [s_us_users_php]
    call adm_header_loc
.pr_id:
    lea rdi, [s_us_k_id_bytes]
    call adm_get_int
    mov r13, rax
    mov rdi, r13
    call get_userdata
    mov rdi, rax
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    mov r14, rax                ; target level

    cmp [g_user_level], r14
    jg .pr_dir
    lea rdi, [s_us_tr_noprom]
    call adm_die_tr
.pr_dir:
    mov rdi, r12
    lea rsi, [s_us_up]
    call str_eq
    test rax, rax
    jz .pr_chk_dn
    inc r14
    jmp .pr_upd
.pr_chk_dn:
    mov rdi, r12
    lea rsi, [s_us_down]
    call str_eq
    test rax, rax
    jz .pr_done
    dec r14
.pr_upd:
    mov rdi, 160
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_prom1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_prom2
    BUF_I64 rbx, r14
    BUF_LIT rbx, s_us_sql_prom3
    BUF_I64 rbx, r13
    BUF_LIT rbx, s_us_sql_prom4
    BUF_I64 rbx, r14
    BUF_LIT rbx, s_us_sql_prom5
    BUF_I64 rbx, [g_user_level]
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query
.pr_done:
    lea rdi, [s_us_users_php]
    call adm_header_loc

; --- case 'delete' ---
.case_delete:
    call check_admin_referer
    lea rdi, [s_us_k_id_bytes]
    call adm_get_int
    mov r12, rax
    test r12, r12
    jnz .du_chk
    lea rdi, [s_us_users_php]
    call adm_header_loc
.du_chk:
    mov rdi, r12
    call get_userdata
    mov rdi, rax
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    cmp [g_user_level], rax
    jg .du_posts
    lea rdi, [s_us_tr_nodel]
    call adm_die_tr
.du_posts:
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_pids1
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_us_sql_pids2
    BUF_I64 rbx, r12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    test rax, rax
    jz .du_user
    mov rdi, rax
    call arr_count
    test rax, rax
    jz .du_user
    lea rdi, [s_us_comma]
    mov rsi, rax
    ; Re-get col? No, save col! Let's re-query cleanly or save in r13
    ; Wait: let's just do DELETE directly using saved r13
    jmp .du_user_clean
.du_user_clean:
    ; Re-fetch post_ids into r13
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_pids1
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_us_sql_pids2
    BUF_I64 rbx, r12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    lea rdi, [s_us_comma]
    mov rsi, rax
    call str_implode
    mov r13, rax

    ; DELETE comments
    mov rdi, 160
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_del1
    BUF_STR rbx, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT rbx, s_us_sql_del_c
    BUF_STR rbx, r13
    BUF_LIT rbx, s_us_sql_rp
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE post2cat
    mov rdi, 160
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_del1
    BUF_STR rbx, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT rbx, s_us_sql_del_p
    BUF_STR rbx, r13
    BUF_LIT rbx, s_us_sql_rp
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE postmeta
    mov rdi, 160
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_del1
    BUF_STR rbx, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT rbx, s_us_sql_del_p
    BUF_STR rbx, r13
    BUF_LIT rbx, s_us_sql_rp
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE links
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_del1
    BUF_STR rbx, [g_wpdb + WPDB_LINKS]
    BUF_LIT rbx, s_us_sql_del_l
    BUF_I64 rbx, r12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; DELETE posts
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_del1
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_us_sql_pids2
    BUF_I64 rbx, r12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.du_user:
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_del1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_del_u
    BUF_I64 rbx, r12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    lea rdi, [s_us_users_del]
    call adm_header_loc

; --- default: Authors table + Registered Users table + Add New User form ---
.case_default:
    call wp_admin_header

    mov rdi, [g_GET]
    lea rsi, [s_us_k_deleted_bytes]
    call adm_arr_isset
    test rax, rax
    jz .u_auths
    ECHO_LIT s_us_h_upd1
    ECHO_E s_us_tr_UserDel
    ECHO_LIT s_us_h_upd2

.u_auths:
    ECHO_LIT s_us_h_wrap1
    ECHO_E s_us_tr_Authors
    ECHO_LIT s_us_h_wrap2
    ECHO_E s_us_tr_ID
    ECHO_LIT s_us_h_th
    ECHO_E s_us_tr_Nickname
    ECHO_LIT s_us_h_th
    ECHO_E s_us_tr_Name
    ECHO_LIT s_us_h_th
    ECHO_E s_us_tr_Email
    ECHO_LIT s_us_h_th
    ECHO_E s_us_tr_Website
    ECHO_LIT s_us_h_th
    ECHO_E s_us_tr_Level
    ECHO_LIT s_us_h_th
    ECHO_E s_us_tr_Posts
    ECHO_LIT s_us_h_th_end1

    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_auths1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_auths2
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    xor r12d, r12d              ; alt toggle
    test rbx, rbx
    jz .u_auths_end
    mov rdi, rbx
    call arr_iter_reset
.au_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .u_auths_end
    mov rax, [rax + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_us_k_ID_bytes]
    call adm_arr_int
    mov r13, rax                ; uid
    mov rdi, r13
    call get_userdata
    mov r14, rax                ; user_data
    xor r12d, 1

    ECHO_LIT s_us_h_tr1
    test r12d, r12d
    jz .au_tr2
    ECHO_LIT s_us_cls_alt
.au_tr2:
    ECHO_LIT s_us_h_tr2
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_td_st
    mov rdi, r14
    lea rsi, [s_us_k_user_nick_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_us_h_td_nm
    mov rdi, r14
    lea rsi, [s_us_k_user_fn_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_us_sp
    mov rdi, r14
    lea rsi, [s_us_k_user_ln_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc

    ; Email
    mov rdi, r14
    lea rsi, [s_us_k_user_email_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov r15, rax
    ECHO_LIT s_us_h_td_em1
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_us_h_td_em2
    lea rdi, [s_us_tr_EmailFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r15
    call adm_echo_sprintf1
    ECHO_LIT s_us_h_td_em3
    mov rdi, r15
    call adm_echo_s

    ; Website
    mov rdi, r14
    lea rsi, [s_us_k_user_url_bytes]
    call adm_arr_str
    push rax
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov r15, rax
    pop rdi
    call url_shorten
    push rax
    ECHO_LIT s_us_h_td_ur1
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_us_h_td_ur2
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_us_h_td_em3
    pop rdi
    call adm_echo_esc

    ; Level + +/- promote links
    ECHO_LIT s_us_h_td_lv
    mov rdi, r14
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    mov r15, rax                ; target user_level
    cmp qword [g_user_level], 2
    jl .au_lvl_num
    cmp [g_user_level], r15
    jle .au_lvl_num
    cmp r15, 0
    jle .au_lvl_num
    ECHO_LIT s_us_h_dn1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_dn2
.au_lvl_num:
    mov rdi, r15
    call adm_echo_int
    cmp qword [g_user_level], 2
    jl .au_posts
    lea rax, [r15 + 1]
    cmp [g_user_level], rax
    jle .au_posts
    ECHO_LIT s_us_h_dn1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_up2

.au_posts:
    ECHO_LIT s_us_h_td_np
    mov rdi, r13
    call _us_numposts
    test rax, rax
    jle .au_np0
    push rax
    ECHO_LIT s_us_h_np_a1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_td_em2
    ECHO_E s_us_tr_ViewPosts
    ECHO_LIT s_us_h_td_em3
    pop rdi
    call adm_echo_int
    ECHO_LIT s_us_h_ac
    jmp .au_ed
.au_np0:
    xor edi, edi
    call adm_echo_int
.au_ed:
    ECHO_LIT s_us_h_td_ed
    cmp qword [g_user_level], 2
    jl .au_trc
    cmp [g_user_level], r15
    jle .au_trc
    ECHO_LIT s_us_h_ed_a1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_ed_a2
    ECHO_E s_us_tr_Edit
    ECHO_LIT s_us_h_ac
.au_trc:
    ECHO_LIT s_us_h_trc
    jmp .au_loop
.u_auths_end:
    ECHO_LIT s_us_h_tbc

    ; Registered Users (level == 0)
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_reg1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_reg2
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .u_addform
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .u_addform

    ECHO_LIT s_us_h_reg_w1
    ECHO_E s_us_tr_RegUsers
    ECHO_LIT s_us_h_reg_w2
    ECHO_E s_us_tr_ID
    ECHO_LIT s_us_h_reg_th
    ECHO_E s_us_tr_Nickname
    ECHO_LIT s_us_h_reg_th
    ECHO_E s_us_tr_Name
    ECHO_LIT s_us_h_reg_th
    ECHO_E s_us_tr_Email
    ECHO_LIT s_us_h_reg_th
    ECHO_E s_us_tr_Website
    ECHO_LIT s_us_h_th_end2

    xor r12d, r12d
    mov rdi, rbx
    call arr_iter_reset
.rg_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .rg_end
    mov rax, [rax + ENTRY_VAL]
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_us_k_ID_bytes]
    call adm_arr_int
    mov r13, rax
    mov rdi, r13
    call get_userdata
    mov r14, rax
    xor r12d, 1

    ECHO_LIT s_us_h_tr1
    test r12d, r12d
    jz .rg_tr2
    ECHO_LIT s_us_cls_alt
.rg_tr2:
    ECHO_LIT s_us_h_rg_tr2
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_rg_td_st
    mov rdi, r14
    lea rsi, [s_us_k_user_nick_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_us_h_rg_td_nm
    mov rdi, r14
    lea rsi, [s_us_k_user_fn_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_us_sp
    mov rdi, r14
    lea rsi, [s_us_k_user_ln_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc

    mov rdi, r14
    lea rsi, [s_us_k_user_email_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov r15, rax
    ECHO_LIT s_us_h_rg_td_em1
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_us_h_td_em2
    lea rdi, [s_us_tr_EmailFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r15
    call adm_echo_sprintf1
    ECHO_LIT s_us_h_td_em3
    mov rdi, r15
    call adm_echo_s

    mov rdi, r14
    lea rsi, [s_us_k_user_url_bytes]
    call adm_arr_str
    push rax
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov r15, rax
    pop rdi
    call url_shorten
    push rax
    ECHO_LIT s_us_h_rg_td_ur1
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_us_h_td_ur2
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_us_h_td_em3
    pop rdi
    call adm_echo_esc

    ECHO_LIT s_us_h_rg_td_lv
    cmp qword [g_user_level], 6
    jl .rg_c2
    ECHO_LIT s_us_h_prom1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_prom2
    ECHO_E s_us_tr_Promote
    ECHO_LIT s_us_h_ac
.rg_c2:
    ECHO_LIT s_us_h_rg_td_ed
    cmp qword [g_user_level], 6
    jl .rg_c3
    ECHO_LIT s_us_h_ed_a1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_ed_a2
    ECHO_E s_us_tr_Edit
    ECHO_LIT s_us_h_ac
.rg_c3:
    ECHO_LIT s_us_h_td_ed
    cmp qword [g_user_level], 6
    jl .rg_trc
    ECHO_LIT s_us_h_del1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_us_h_del2
    ECHO_E s_us_tr_DelConf
    ECHO_LIT s_us_h_del3
    ECHO_E s_us_tr_Delete
    ECHO_LIT s_us_h_ac
.rg_trc:
    ECHO_LIT s_us_h_trc
    jmp .rg_loop
.rg_end:
    ECHO_LIT s_us_h_reg_end1
    ECHO_E s_us_tr_DelWarn
    ECHO_LIT s_us_h_reg_end2

.u_addform:
    ECHO_LIT s_us_h_add1
    ECHO_E s_us_tr_AddNew
    ECHO_LIT s_us_h_add2
    lea rdi, [s_us_k_siteurl_bytes]
    call adm_opt_str
    push rax
    lea rdi, [s_us_tr_RegHint]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_us_h_add3
    ECHO_E s_us_tr_Nickname
    ECHO_LIT s_us_h_add4
    ECHO_E s_us_tr_FirstName
    ECHO_LIT s_us_h_add5
    ECHO_E s_us_tr_LastName
    ECHO_LIT s_us_h_add6
    ECHO_E s_us_tr_Email
    ECHO_LIT s_us_h_add7
    ECHO_E s_us_tr_Website
    ECHO_LIT s_us_h_add8
    ECHO_E s_us_tr_PassTwice
    ECHO_LIT s_us_h_add9
    ECHO_E s_us_tr_AddUser
    ECHO_LIT s_us_h_add10

    call wp_admin_footer
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/user-edit.php:1
; void wp_admin_user_edit_handler(void) — PATCHED CSRF + SQLi + XSS
; ============================================================================
global wp_admin_user_edit_handler
wp_admin_user_edit_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24

    call wp_admin_boot
    lea rdi, [s_us_tr_EditUser]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_us_profile_php]
    mov [g_parent_file], rax
    lea rax, [s_us_users_php]
    mov [g_submenu_file], rax

    lea rdi, [s_us_k_user_id_bytes]
    call adm_req_int
    mov r12, rax                ; (int) user_id

    lea rdi, [s_us_k_action_bytes]
    call adm_req_str
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_us_act_update]
    call str_eq
    test rax, rax
    jnz .ue_update

    mov rdi, rbx
    lea rsi, [s_us_act_switch]
    call str_eq
    test rax, rax
    jnz .ue_switch

    jmp .ue_form

.ue_switch:
    call check_admin_referer
    jmp .ue_footer

.ue_update:
    call check_admin_referer
    call get_currentuserinfo
    mov rdi, r12
    call get_userdata
    test rax, rax
    jz .ue_deny
    mov rdi, rax
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    cmp rax, [g_user_level]
    jl .ue_perm_ok
.ue_deny:
    lea rdi, [s_us_tr_noedit]
    call adm_die_tr
.ue_perm_ok:
    lea rdi, [s_us_k_new_nick_bytes]
    call adm_post_str
    mov r13, rax
    cmp qword [r13 + STR_LEN], 0
    jne .ue_pw
    lea rdi, [s_us_tr_err_nick]
    call adm_die_tr
.ue_pw:
    lea rdi, [s_us_k_pass1_bytes]
    call adm_post_str
    mov r14, rax
    lea rdi, [s_us_k_pass2_bytes]
    call adm_post_str
    mov r15, rax
    mov qword [rsp + 0], 0      ; pass_md5 (NULL if unchanged)
    cmp qword [r14 + STR_LEN], 0
    jne .ue_has_p1
    cmp qword [r15 + STR_LEN], 0
    je .ue_do_upd
    lea rdi, [s_us_tr_err_pwonce]
    call adm_die_tr
.ue_has_p1:
    cmp qword [r15 + STR_LEN], 0
    jne .ue_cmp_pw
    lea rdi, [s_us_tr_err_pwonce]
    call adm_die_tr
.ue_cmp_pw:
    mov rdi, r14
    mov rsi, r15
    call str_eq
    test rax, rax
    jnz .ue_hash_pw
    lea rdi, [s_us_tr_err_pw2diff]
    call adm_die_tr
.ue_hash_pw:
    mov rdi, r14
    call str_stripslashes
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex
    mov [rsp + 0], rax

.ue_do_upd:
    mov rdi, 512
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_updu1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_updu_ul
    lea rdi, [s_us_k_new_ulogin_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_fn1
    lea rdi, [s_us_k_new_fn_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    cmp qword [rsp + 0], 0
    je .ue_no_pw_sql
    BUF_LIT rbx, s_us_sql_updu_pw
    BUF_STR rbx, [rsp + 0]
.ue_no_pw_sql:
    BUF_LIT rbx, s_us_sql_updu_ln
    lea rdi, [s_us_k_new_ln_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_nk
    BUF_ESC rbx, r13
    BUF_LIT rbx, s_us_sql_updu_iq
    lea rdi, [s_us_k_new_icq_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_em
    lea rdi, [s_us_k_new_email_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ur
    lea rdi, [s_us_k_new_url_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call _us_norm_url
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_am
    lea rdi, [s_us_k_new_aim_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ms
    lea rdi, [s_us_k_new_msn_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ym
    lea rdi, [s_us_k_new_yim_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_im
    lea rdi, [s_us_k_new_idmode_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ds
    lea rdi, [s_us_k_new_desc_bytes]
    call adm_post_str
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_nc
    mov rdi, r12
    call str_from_i64
    mov rsi, rax
    mov rdi, r13
    call sanitize_title
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_wh
    BUF_I64 rbx, r12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, r12
    call str_from_i64
    lea rdi, [s_us_ued_loc1]
    mov rsi, rax
    lea rdx, [s_us_ued_loc2]
    call adm_str_cat3
    mov rdi, rax
    call adm_header_loc

.ue_form:
    call wp_admin_header
    mov rdi, r12
    call get_userdata
    mov r13, rax
    test r13, r13
    jz .ue_deny
    mov rdi, r13
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    cmp rax, [g_user_level]
    jge .ue_deny

    mov rdi, [g_GET]
    lea rsi, [s_us_k_updated_bytes]
    call adm_arr_isset
    test rax, rax
    jz .ue_render
    ECHO_LIT s_ue_upd1
    ECHO_E s_us_tr_UserUpd
    ECHO_LIT s_ue_upd2

.ue_render:
    ECHO_LIT s_ue_f1
    ECHO_E s_us_tr_EditUser
    ECHO_LIT s_ue_f2

    ; Username
    mov rdi, r13
    lea rsi, [s_us_k_user_login_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_UnameC]
    lea rsi, [s_us_k_new_ulogin_bytes]
    mov ecx, 2
    call _us_emit_text_row_ex

    ; Level
    ECHO_LIT s_ue_r_o
    ECHO_E s_us_tr_LevelC
    ECHO_LIT s_ue_td_o
    mov rdi, r13
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_ue_td_c

    ; Posts
    ECHO_LIT s_ue_r_o
    ECHO_E s_us_tr_PostsC
    ECHO_LIT s_ue_td_o
    mov rdi, r12
    call _us_numposts
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_ue_td_c

    ; Registered on
    mov rdi, r13
    lea rsi, [s_us_k_user_reg_bytes]
    call adm_arr_str
    mov r14, rax
    mov rdi, r14
    lea rsi, [s_us_zero_dt]
    call str_eq
    test rax, rax
    jnz .ue_fn
    ECHO_LIT s_ue_r_o
    ECHO_E s_us_tr_RegOnC
    ECHO_LIT s_ue_td_o
    mov rdi, r14
    xor esi, esi
    mov rdx, 11
    mov rcx, 1
    call str_substr
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ue_td_c

.ue_fn:
    mov rdi, r13
    lea rsi, [s_us_k_user_fn_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_FnC]
    lea rsi, [s_us_k_new_fn_bytes]
    call _us_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_ln_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_LnC]
    lea rsi, [s_us_k_new_ln_bytes]
    mov ecx, 1
    call _us_emit_text_row_ex

    ; Profile textarea
    ECHO_LIT s_ue_r_o
    ECHO_E s_us_tr_ProfC
    ECHO_LIT s_ue_td_o
    ECHO_LIT s_ue_ta1
    lea rdi, [s_us_k_new_desc_bytes]
    call http_echo_cstr
    ECHO_LIT s_ue_ta2_ue
    mov rdi, r13
    lea rsi, [s_us_k_user_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_ue_ta3
    ECHO_LIT s_ue_td_c

    mov rdi, r13
    lea rsi, [s_us_k_user_nick_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_NickC]
    lea rsi, [s_us_k_new_nick_bytes]
    call _us_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_email_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_EmailC]
    lea rsi, [s_us_k_new_email_bytes]
    call _us_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_url_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_WebC]
    lea rsi, [s_us_k_new_url_bytes]
    call _us_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_icq_bytes]
    call adm_arr_int
    cmp rax, 0
    jg .ue_icq_v
    lea rdx, [s_us_empty]
    jmp .ue_icq_e
.ue_icq_v:
    mov rdi, r13
    lea rsi, [s_us_k_user_icq_bytes]
    call adm_arr_str
    mov rdx, rax
.ue_icq_e:
    lea rdi, [s_us_tr_ICQC]
    lea rsi, [s_us_k_new_icq_bytes]
    call _us_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_aim_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_AIMC]
    lea rsi, [s_us_k_new_aim_bytes]
    call _us_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_msn_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_MSNC]
    lea rsi, [s_us_k_new_msn_bytes]
    mov ecx, 4
    call _us_emit_text_row_ex

    mov rdi, r13
    lea rsi, [s_us_k_user_yim_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_YIMC]
    lea rsi, [s_us_k_new_yim_bytes]
    mov ecx, 12
    call _us_emit_text_row_ex

    ; Identity on blog dropdown
    ECHO_LIT s_ue_r_o
    ECHO_E s_us_tr_IdBlogC
    ECHO_LIT s_ue_td_tt
    ECHO_LIT s_ue_sel1
    lea rdi, [s_us_k_new_idmode_bytes]
    call http_echo_cstr
    ECHO_LIT s_ue_sel2
    mov rdi, r13
    lea rsi, [s_us_k_user_idmode_bytes]
    call adm_arr_str
    mov r14, rax                ; current idmode

    mov rdi, r13
    lea rsi, [s_us_k_user_nick_bytes]
    call adm_arr_str
    lea rdi, [s_us_nickname]
    mov rsi, r14
    mov rdx, rax
    call _us_emit_idmode_opt

    mov rdi, r13
    lea rsi, [s_us_k_user_login_bytes]
    call adm_arr_str
    lea rdi, [s_us_login]
    mov rsi, r14
    mov rdx, rax
    call _us_emit_idmode_opt

    mov rdi, r13
    lea rsi, [s_us_k_user_fn_bytes]
    call adm_arr_str
    mov r15, rax
    lea rdi, [s_us_firstname]
    mov rsi, r14
    mov rdx, r15
    call _us_emit_idmode_opt

    mov rdi, r13
    lea rsi, [s_us_k_user_ln_bytes]
    call adm_arr_str
    mov rbx, rax
    lea rdi, [s_us_lastname]
    mov rsi, r14
    mov rdx, rbx
    call _us_emit_idmode_opt

    mov rdi, r15
    lea rsi, [s_us_sp]
    mov rdx, rbx
    call adm_str_cat3
    lea rdi, [s_us_namefl]
    mov rsi, r14
    mov rdx, rax
    call _us_emit_idmode_opt

    mov rdi, rbx
    lea rsi, [s_us_sp]
    mov rdx, r15
    call adm_str_cat3
    lea rdi, [s_us_namelf]
    mov rsi, r14
    mov rdx, rax
    call _us_emit_idmode_opt
    ECHO_LIT s_ue_sel3
    ECHO_LIT s_ue_td_c

    ; Password row
    ECHO_LIT s_ue_r_o
    ECHO_E s_us_tr_NewPass
    ECHO_LIT s_ue_td_o
    ECHO_LIT s_ue_pw
    ECHO_LIT s_ue_td_c

    ECHO_LIT s_ue_sub1
    mov rdi, r12
    call adm_echo_int
    ECHO_LIT s_ue_sub2
    ECHO_E s_us_tr_UpdUserBtn
    ECHO_LIT s_ue_sub3

.ue_footer:
    call wp_admin_footer
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/profile.php:1
; void wp_admin_profile_handler(void) — PATCHED CSRF + SQLi + XSS
; ============================================================================
global wp_admin_profile_handler
wp_admin_profile_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24

    call wp_admin_boot
    lea rax, [s_us_tr_Profile]
    mov [g_title], rax
    lea rax, [s_us_profile_php]
    mov [g_parent_file], rax

    lea rdi, [s_us_k_action_bytes]
    call adm_req_str
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_us_act_update]
    call str_eq
    test rax, rax
    jnz .pr_update

    mov rdi, rbx
    lea rsi, [s_us_act_ierc]
    call str_eq
    test rax, rax
    jnz .pr_ierc

    jmp .pr_form

.pr_ierc:
    ECHO_LIT s_pr_ie1
    lea rdi, [s_us_k_blogname_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pr_ie2
    lea rdi, [s_us_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pr_ie3
    jmp .pr_footer

.pr_update:
    call check_admin_referer
    call get_currentuserinfo

    lea rdi, [s_us_k_nu_nick_bytes]
    call adm_post_str
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    jne .pr_icq
    lea rdi, [s_us_tr_err_nick]
    call adm_die_tr
.pr_icq:
    lea rdi, [s_us_k_nu_icq_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .pr_em
    mov rsi, rax
    lea rdi, [s_us_re_digits]
    xor edx, edx
    xor ecx, ecx
    call ereg_match
    test rax, rax
    jnz .pr_em
    lea rdi, [s_us_tr_err_icq]
    call adm_die_tr
.pr_em:
    lea rdi, [s_us_k_nu_email_bytes]
    call adm_post_str
    mov r13, rax
    cmp qword [r13 + STR_LEN], 0
    jne .pr_val_em
    lea rdi, [s_us_tr_err_pnoem]
    call adm_die_tr
.pr_val_em:
    mov rdi, r13
    call is_email
    test rax, rax
    jnz .pr_pw
    lea rdi, [s_us_tr_err_badem]
    call adm_die_tr

.pr_pw:
    lea rdi, [s_us_k_pass1_bytes]
    call adm_post_str
    mov r14, rax
    lea rdi, [s_us_k_pass2_bytes]
    call adm_post_str
    mov r15, rax
    mov qword [rsp + 0], 0
    cmp qword [r14 + STR_LEN], 0
    jne .pr_has_p1
    cmp qword [r15 + STR_LEN], 0
    je .pr_do_upd
    lea rdi, [s_us_tr_err_pwonce]
    call adm_die_tr
.pr_has_p1:
    cmp qword [r15 + STR_LEN], 0
    jne .pr_cmp_pw
    lea rdi, [s_us_tr_err_pwonce]
    call adm_die_tr
.pr_cmp_pw:
    mov rdi, r14
    mov rsi, r15
    call str_eq
    test rax, rax
    jnz .pr_hash_pw
    lea rdi, [s_us_tr_err_pw2diff]
    call adm_die_tr
.pr_hash_pw:
    mov rdi, r14
    call str_stripslashes
    mov r14, rax
    mov rdi, [r14 + STR_PTR]
    mov rsi, [r14 + STR_LEN]
    call md5_hex
    mov [rsp + 0], rax
    call wp_clearcookie
    mov rdi, [g_user_login]
    mov rsi, r14
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    call wp_setcookie

.pr_do_upd:
    mov rdi, 512
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_us_sql_updu1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_us_sql_updu_fn0
    lea rdi, [s_us_k_nu_fn_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    cmp qword [rsp + 0], 0
    je .pr_no_pw_sql
    BUF_LIT rbx, s_us_sql_updu_pw
    BUF_STR rbx, [rsp + 0]
.pr_no_pw_sql:
    BUF_LIT rbx, s_us_sql_updu_ln
    lea rdi, [s_us_k_nu_ln_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_nk
    BUF_ESC rbx, r12
    BUF_LIT rbx, s_us_sql_updu_iq
    lea rdi, [s_us_k_nu_icq_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_em
    mov rdi, r13
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ur
    lea rdi, [s_us_k_nu_url_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call _us_norm_url
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_am
    lea rdi, [s_us_k_nu_aim_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ms
    lea rdi, [s_us_k_nu_msn_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ym
    lea rdi, [s_us_k_nu_yim_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_im
    lea rdi, [s_us_k_nu_idmode_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_ds
    lea rdi, [s_us_k_user_desc_bytes]
    call adm_post_str
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_nc
    mov rdi, r12
    xor esi, esi
    call sanitize_title
    BUF_ESC rbx, rax
    BUF_LIT rbx, s_us_sql_updu_wh
    BUF_I64 rbx, [g_user_ID]
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    lea rdi, [s_us_prof_upd]
    call adm_redirect

.pr_form:
    call wp_admin_header
    mov rdi, [g_user_ID]
    call get_userdata
    mov r13, rax

    ; reference/wp-patched/wp-admin/profile.php:136 checks isset($updated) (unset under register_globals=Off)
.pr_render:
    ECHO_LIT s_pr_f1
    ECHO_E s_us_tr_Profile
    ECHO_LIT s_pr_f2
    mov rdi, [g_user_ID]
    call adm_echo_int
    ECHO_LIT s_pr_f3

    ; Username (static)
    ECHO_LIT s_pr_r_w
    ECHO_E s_us_tr_UnameC
    ECHO_LIT s_pr_td_w67
    mov rdi, r13
    lea rsi, [s_us_k_user_login_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_pr_td_c

    ; Level
    ECHO_LIT s_pr_r_o
    ECHO_E s_us_tr_LevelC
    ECHO_LIT s_pr_td_o
    mov rdi, r13
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_pr_td_c

    ; Posts
    ECHO_LIT s_pr_r_o
    ECHO_E s_us_tr_PostsC
    ECHO_LIT s_pr_td_p4
    mov rdi, [g_user_ID]
    call _us_numposts
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_pr_td_c

    mov rdi, r13
    lea rsi, [s_us_k_user_fn_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_FnC]
    lea rsi, [s_us_k_nu_fn_bytes]
    xor ecx, ecx
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_ln_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_LnC]
    lea rsi, [s_us_k_nu_ln_bytes]
    mov ecx, 1
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_nick_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_NickC]
    lea rsi, [s_us_k_nu_nick_bytes]
    mov ecx, 1
    call _pr_emit_text_row

    ; How to display name
    ECHO_LIT s_pr_r_o
    ECHO_E s_us_tr_HowDisp
    ECHO_LIT s_pr_td_sp
    ECHO_LIT s_ue_sel1
    lea rdi, [s_us_k_nu_idmode_bytes]
    call http_echo_cstr
    ECHO_LIT s_ue_sel2
    mov rdi, r13
    lea rsi, [s_us_k_user_idmode_bytes]
    call adm_arr_str
    mov r14, rax

    mov rdi, r13
    lea rsi, [s_us_k_user_nick_bytes]
    call adm_arr_str
    lea rdi, [s_us_nickname]
    mov rsi, r14
    mov rdx, rax
    lea rcx, [s_pr_opt_0]
    call _us_emit_idmode_opt_pfx

    mov rdi, r13
    lea rsi, [s_us_k_user_login_bytes]
    call adm_arr_str
    lea rdi, [s_us_login]
    mov rsi, r14
    mov rdx, rax
    lea rcx, [s_pr_opt_0]
    call _us_emit_idmode_opt_pfx

    mov rdi, r13
    lea rsi, [s_us_k_user_fn_bytes]
    call adm_arr_str
    mov r15, rax
    cmp qword [r15 + STR_LEN], 0
    je .pr_id_ln
    lea rdi, [s_us_firstname]
    mov rsi, r14
    mov rdx, r15
    lea rcx, [s_pr_opt_t1]
    call _us_emit_idmode_opt_pfx
.pr_id_ln:
    mov rdi, r13
    lea rsi, [s_us_k_user_ln_bytes]
    call adm_arr_str
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .pr_id_end
    lea rdi, [s_us_lastname]
    mov rsi, r14
    mov rdx, rbx
    lea rcx, [s_pr_opt_t2]
    call _us_emit_idmode_opt_pfx
    cmp qword [r15 + STR_LEN], 0
    je .pr_id_end
    mov rdi, r15
    lea rsi, [s_us_sp]
    mov rdx, rbx
    call adm_str_cat3
    lea rdi, [s_us_namefl]
    mov rsi, r14
    mov rdx, rax
    lea rcx, [s_pr_opt_t2]
    call _us_emit_idmode_opt_pfx
    mov rdi, rbx
    lea rsi, [s_us_sp]
    mov rdx, r15
    call adm_str_cat3
    lea rdi, [s_us_namelf]
    mov rsi, r14
    mov rdx, rax
    lea rcx, [s_pr_opt_t2]
    call _us_emit_idmode_opt_pfx
.pr_id_end:
    ECHO_LIT s_pr_sel3
    ECHO_LIT s_pr_td_c

    mov rdi, r13
    lea rsi, [s_us_k_user_email_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_EmailC]
    lea rsi, [s_us_k_nu_email_bytes]
    mov ecx, 1
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_url_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_WebC]
    lea rsi, [s_us_k_nu_url_bytes]
    mov ecx, 1
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_icq_bytes]
    call adm_arr_int
    cmp rax, 0
    jg .pr_icq_v
    lea rdx, [s_us_empty]
    jmp .pr_icq_e
.pr_icq_v:
    mov rdi, r13
    lea rsi, [s_us_k_user_icq_bytes]
    call adm_arr_str
    mov rdx, rax
.pr_icq_e:
    lea rdi, [s_us_tr_ICQC]
    lea rsi, [s_us_k_nu_icq_bytes]
    mov ecx, 1
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_aim_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_AIMC]
    lea rsi, [s_us_k_nu_aim_bytes]
    mov ecx, 1
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_msn_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_MSNC]
    lea rsi, [s_us_k_nu_msn_bytes]
    mov ecx, 3
    call _pr_emit_text_row

    mov rdi, r13
    lea rsi, [s_us_k_user_yim_bytes]
    call adm_arr_str
    mov rdx, rax
    lea rdi, [s_us_tr_YIMC]
    lea rsi, [s_us_k_nu_yim_bytes]
    mov ecx, 5
    call _pr_emit_text_row

    ; Profile textarea
    ECHO_LIT s_pr_r_o
    ECHO_E s_us_tr_ProfC
    ECHO_LIT s_pr_td_o
    ECHO_LIT s_ue_ta1
    lea rdi, [s_us_k_user_desc_bytes]
    call http_echo_cstr
    ECHO_LIT s_ue_ta2_pr
    mov rdi, r13
    lea rsi, [s_us_k_user_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_ue_ta3
    ECHO_LIT s_pr_td_c

    ; Password row
    ECHO_LIT s_pr_r_o
    ECHO_E s_us_tr_NewPass
    ECHO_LIT s_pr_td_o
    ECHO_LIT s_pr_pw
    ECHO_LIT s_pr_td_c

    ECHO_LIT s_pr_sub1
    ECHO_E s_us_tr_UpdProfBtn
    ECHO_LIT s_pr_sub2

    ; Browser-specific sidebar panel block (profile.php:255-278)
    cmp qword [g_is_gecko], 0
    je .pr_chk_ie
    mov rdi, r13
    lea rsi, [s_us_k_user_level_bytes]
    call adm_arr_int
    test rax, rax
    jz .pr_chk_ie
    ECHO_LIT s_pr_sb_gecko1
    lea rdi, [s_us_k_blogname_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pr_sb_gecko2
    lea rdi, [s_us_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pr_sb_gecko3
    ECHO_E s_us_tr_SideBar
    ECHO_LIT s_pr_sb_gecko4
    ECHO_E s_us_tr_AddSB
    ECHO_LIT s_pr_sb_gecko5
    jmp .pr_after_sb
.pr_chk_ie:
    mov rax, [g_is_winIE]
    or rax, [g_is_macIE]
    jz .pr_after_sb
    ECHO_LIT s_pr_sb_ie1
    ECHO_E s_us_tr_SideBar
    ECHO_LIT s_pr_sb_ie2
    lea rdi, [s_us_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pr_sb_ie3
    ECHO_E s_pr_tr_WPSB
    ECHO_LIT s_pr_sb_ie4
.pr_after_sb:
    ECHO_LIT s_pr_end_div

.pr_footer:
    call wp_admin_footer
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
