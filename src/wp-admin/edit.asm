; ============================================================================
; src/wp-admin/edit.asm — Posts, Pages, Comments, Moderation Admin Screens
; Ported from reference/wp-patched/wp-admin/{edit,edit-pages,edit-comments,
;   moderation}.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_EDIT
%include "admin_internal.inc"

section .rodata
DEFSTR s_ed_edit_php,       "edit.php"
DEFSTR s_ed_posts,          "posts"
DEFSTR s_ed_paged,          "paged"
DEFSTR s_ed_1,              "1"
DEFSTR s_ed_0,              "0"
DEFSTR s_ed_pct,            "%"
DEFSTR s_ed_sp,             " "
DEFSTR s_ed_comma,          ","
DEFSTR s_ed_comma_sp,       ", "
DEFSTR s_ed_empty,          ""
DEFSTR s_ed_alt,            "alternate"
DEFSTR s_ed_sp_alt,         " alternate"
DEFSTR s_ed_sp_unapp,       " unapproved"
DEFSTR s_ed_cls_alt,        'class="alternate"'
DEFSTR s_ed_private,        "private"
DEFSTR s_ed_view,           "view"
DEFSTR s_ed_edit,           "edit"
DEFSTR s_ed_update,         "update"
DEFSTR s_ed_later,          "later"
DEFSTR s_ed_delete,         "delete"
DEFSTR s_ed_spam,           "spam"
DEFSTR s_ed_approve,        "approve"
DEFSTR s_ed_approved,       "approved"
DEFSTR s_ed_unapproved,     "unapproved"
DEFSTR s_ed_deleted,        "deleted"
DEFSTR s_ed_none,           "none"
DEFSTR s_ed_date_post,      "Y-m-d \<\b\r \/\> g:i:s a"
DEFSTR s_ed_date_cm,        "Y-n-j"
DEFSTR s_ed_time_cm,        "g:m:s a"
DEFSTR s_ed_date_ec,        "M j, g:i A"
DEFSTR s_ed_hash_sp,        "# "

; Keys
DEFSTR s_ed_k_m,            "m"
DEFSTR s_ed_k_s,            "s"
DEFSTR s_ed_k_ID,           "ID"
DEFSTR s_ed_k_post_title,   "post_title"
DEFSTR s_ed_k_post_status,  "post_status"
DEFSTR s_ed_k_yyear,        "yyear"
DEFSTR s_ed_k_mmonth,       "mmonth"
DEFSTR s_ed_k_user_level,   "user_level"
DEFSTR s_ed_k_user_login,   "user_login"
DEFSTR s_ed_k_c_ID,         "comment_ID"
DEFSTR s_ed_k_c_post_ID,    "comment_post_ID"
DEFSTR s_ed_k_c_author,     "comment_author"
DEFSTR s_ed_k_c_email,      "comment_author_email"
DEFSTR s_ed_k_c_url,        "comment_author_url"
DEFSTR s_ed_k_c_date,       "comment_date"
DEFSTR s_ed_k_mode,         "mode"
DEFSTR s_ed_k_offset,       "offset"
DEFSTR s_ed_k_del_comms,    "delete_comments"
DEFSTR s_ed_k_action,       "action"
DEFSTR s_ed_k_comment,      "comment"
DEFSTR s_ed_k_feelinglucky, "feelinglucky"
DEFSTR s_ed_k_c_notify,     "comments_notify"
DEFSTR s_ed_k_ignored,      "ignored"

; Translatable strings
DEFSTR s_ed_tr_Posts,       "Posts"
DEFSTR s_ed_tr_Pages,       "Pages"
DEFSTR s_ed_tr_EditComm,    "Edit Comments"
DEFSTR s_ed_tr_ModComm,     "Moderate comments"
DEFSTR s_ed_tr_YourDrafts,  "Your Drafts:"
DEFSTR s_ed_tr_OtherDrafts, "Other&#8217;s Drafts:"
DEFSTR s_ed_tr_PostNum,     "Post #%s"
DEFSTR s_ed_tr_EditDraft,   "Edit this draft"
DEFSTR s_ed_tr_SearchFor,   "Search for &#8220;%s&#8221;"
DEFSTR s_ed_tr_Last15,      "Last 15 Posts"
DEFSTR s_ed_tr_PrevPosts,   "Previous Posts"
DEFSTR s_ed_tr_SearchLeg,   "Search Posts&hellip;"
DEFSTR s_ed_tr_Search,      "Search"
DEFSTR s_ed_tr_BrowseMo,    "Browse Month&hellip;"
DEFSTR s_ed_tr_ShowMo,      "Show Month"
DEFSTR s_ed_tr_ID,          "ID"
DEFSTR s_ed_tr_When,        "When"
DEFSTR s_ed_tr_Title,       "Title"
DEFSTR s_ed_tr_Categories,  "Categories"
DEFSTR s_ed_tr_Comments,    "Comments"
DEFSTR s_ed_tr_Author,      "Author"
DEFSTR s_ed_tr_Private,     " - <strong>Private</strong>"
DEFSTR s_ed_tr_View,        "View"
DEFSTR s_ed_tr_Edit,        "Edit"
DEFSTR s_ed_tr_Delete,      "Delete"
DEFSTR s_ed_tr_Unapprove,   "Unapprove"
DEFSTR s_ed_tr_Approve,     "Approve"
DEFSTR s_ed_tr_Spam,        "Spam"
DEFSTR s_ed_tr_NoPosts,     "No posts found."
DEFSTR s_ed_tr_PrevEnt,     "&laquo; Previous Entries"
DEFSTR s_ed_tr_NextEnt,     "Next Entries &raquo;"
DEFSTR s_ed_tr_DelPostConf, "You are about to delete this post \'%s\'\n  \'OK\' to delete, \'Cancel\' to stop."
DEFSTR s_ed_tr_DelCommConf, "You are about to delete this comment by \'%s\'\n  \'OK\' to delete, \'Cancel\' to stop."
DEFSTR s_ed_tr_DelCommConf2,"You are about to delete this comment by \'%s\'\n  \'Cancel\' to stop, \'OK\' to delete."
DEFSTR s_ed_tr_PageMgmt,    "Page Management"
DEFSTR s_ed_tr_Owner,       "Owner"
DEFSTR s_ed_tr_Updated,     "Updated"
DEFSTR s_ed_tr_NoPages,     "No pages yet."
DEFSTR s_ed_tr_PagesHelp,   "Pages are like posts except they live outside of the normal blog chronology. You can use pages to organize and manage any amount of content."
DEFSTR s_ed_tr_CreatePage,  "Create New Page"
DEFSTR s_ed_tr_ShowCommLeg, "Show Comments That Contain..."
DEFSTR s_ed_tr_SearchHint,  "(Searches within comment text, e-mail, URI, and IP address.)"
DEFSTR s_ed_tr_ViewMode,    "View Mode"
DEFSTR s_ed_tr_MassMode,    "Mass Edit Mode"
DEFSTR s_ed_tr_NCommDel,    "%s comments deleted."
DEFSTR s_ed_tr_NameC,       "Name:"
DEFSTR s_ed_tr_EmailC,      "E-mail:"
DEFSTR s_ed_tr_URIC,        "URI:"
DEFSTR s_ed_tr_IPC,         "IP:"
DEFSTR s_ed_tr_Posted,      "Posted"
DEFSTR s_ed_tr_EditComment, "Edit Comment"
DEFSTR s_ed_tr_DelComment,  "Delete Comment"
DEFSTR s_ed_tr_EditPostFmt, "Edit Post &#8220;%s&#8221;"
DEFSTR s_ed_tr_ViewPost,    "View Post"
DEFSTR s_ed_tr_NoComms,     "No comments found."
DEFSTR s_ed_tr_Name,        "Name"
DEFSTR s_ed_tr_Email,       "E-mail"
DEFSTR s_ed_tr_IP,          "IP"
DEFSTR s_ed_tr_CommExc,     "Comment Excerpt"
DEFSTR s_ed_tr_Actions,     "Actions"
DEFSTR s_ed_tr_InvertSel,   "Invert Checkbox Selection"
DEFSTR s_ed_tr_DelChecked,  "Delete Checked Comments"
DEFSTR s_ed_tr_DelPermConf, "You are about to delete these comments permanently \n  \'Cancel\' to stop, \'OK\' to delete."
DEFSTR s_ed_tr_NoResults,   "No results found."
DEFSTR s_ed_tr_ModDeny,     "<p>Your level is not high enough to moderate comments.</p>"
DEFSTR s_ed_tr_1app,        "1 comment approved <br />"
DEFSTR s_ed_tr_Napp,        "%s comments approved <br />"
DEFSTR s_ed_tr_1del,        "1 comment deleted <br />"
DEFSTR s_ed_tr_Ndel,        "%s comments deleted <br />"
DEFSTR s_ed_tr_1spm,        "1 comment marked as spam <br />"
DEFSTR s_ed_tr_Nspm,        "%s comments marked as spam <br />"
DEFSTR s_ed_tr_1ign,        "1 comment unchanged <br />"
DEFSTR s_ed_tr_Nign,        "%s comments unchanged <br />"
DEFSTR s_ed_tr_ModQueue,    "Moderation Queue"
DEFSTR s_ed_tr_DelJust,     "Delete just this comment"
DEFSTR s_ed_tr_BulkAct,     "Bulk action:"
DEFSTR s_ed_tr_Defer,       "Defer until later"
DEFSTR s_ed_tr_ModBtn,      "Moderate Comments &raquo;"
DEFSTR s_ed_tr_MarkApp,     "Mark all for approval"
DEFSTR s_ed_tr_MarkSpm,     "Mark all as spam"
DEFSTR s_ed_tr_MarkDel,     "Mark all for deletion"
DEFSTR s_ed_tr_MarkDef,     "Mark all for later"
DEFSTR s_ed_tr_LuckyLbl,    'Delete every comment marked "defer." <strong>Warning: This can&#8217;t be undone.</strong>'
DEFSTR s_ed_tr_NoModComms,  "<p>Currently there are no comments for you to moderate.</p>"

; SQL fragments
DEFSTR s_ed_sql_dr1,        "SELECT ID, post_title FROM "
DEFSTR s_ed_sql_dr2,        " WHERE post_status = 'draft' AND post_author = "
DEFSTR s_ed_sql_ed1,        "SELECT ID FROM "
DEFSTR s_ed_sql_ed2,        " WHERE user_level <= '"
DEFSTR s_ed_sql_ed3,        "' AND ID != "
DEFSTR s_ed_sql_odr2,       " WHERE post_status = 'draft' AND post_author IN ("
DEFSTR s_ed_sql_odr3,       ") "
DEFSTR s_ed_sql_arc1,       "SELECT DISTINCT YEAR(post_date) AS yyear, MONTH(post_date) AS mmonth FROM "
DEFSTR s_ed_sql_arc2,       " ORDER BY post_date DESC"
DEFSTR s_ed_sql_pcom1,      "SELECT * FROM "
DEFSTR s_ed_sql_pcom2,      " WHERE comment_post_ID = "
DEFSTR s_ed_sql_pcom3,      " AND comment_approved != 'spam' ORDER BY comment_date"
DEFSTR s_ed_sql_cst1,       "SELECT comment_approved FROM "
DEFSTR s_ed_sql_cst2,       " WHERE comment_ID='"
DEFSTR s_ed_sql_cst3,       "' LIMIT 1"
DEFSTR s_ed_sql_epg1,       "SELECT "
DEFSTR s_ed_sql_epg2,       ".*, "
DEFSTR s_ed_sql_epg3,       ".user_level FROM "
DEFSTR s_ed_sql_epg4,       " INNER JOIN "
DEFSTR s_ed_sql_epg5,       " ON ("
DEFSTR s_ed_sql_epg6,       ".post_author = "
DEFSTR s_ed_sql_epg7,       ".ID) WHERE "
DEFSTR s_ed_sql_epg8,       ".post_status = 'static' AND ("
DEFSTR s_ed_sql_epg9,       ".user_level < "
DEFSTR s_ed_sql_epg10,      " OR "
DEFSTR s_ed_sql_epg11,      ".post_author = "
DEFSTR s_ed_sql_epg12,      ")"
DEFSTR s_ed_sql_cpid1,      "SELECT comment_post_ID FROM "
DEFSTR s_ed_sql_cpid2,      " WHERE comment_ID = "
DEFSTR s_ed_sql_delc1,      "DELETE FROM "
DEFSTR s_ed_sql_pauth1,     "SELECT post_author FROM "
DEFSTR s_ed_sql_pauth2,     " WHERE ID = "
DEFSTR s_ed_sql_ptit1,      "SELECT post_title FROM "
DEFSTR s_ed_sql_cs1,        "SELECT * FROM "
DEFSTR s_ed_sql_cs2,        " WHERE (comment_author LIKE '%"
DEFSTR s_ed_sql_cs3,        "%' OR comment_author_email LIKE '%"
DEFSTR s_ed_sql_cs4,        "%' OR comment_author_url LIKE ('%"
DEFSTR s_ed_sql_cs5,        "%') OR comment_author_IP LIKE ('%"
DEFSTR s_ed_sql_cs6,        "%') OR comment_content LIKE ('%"
DEFSTR s_ed_sql_cs7,        "%') ) AND comment_approved != 'spam' ORDER BY comment_date DESC"
DEFSTR s_ed_sql_cl2,        " WHERE comment_approved = '0' OR comment_approved = '1' ORDER BY comment_date DESC LIMIT "
DEFSTR s_ed_sql_cl3,        ",20"
DEFSTR s_ed_sql_mod2,       " WHERE comment_approved = '0'"

; HTML fragments — edit.php
DEFSTR s_ed_h_wrap,         10, '<div class="wrap">', 10
DEFSTR s_ed_h_dr_wrap,      ' ', 10, '<div class="wrap">', 10
DEFSTR s_ed_h_divc,         "</div>", 10
DEFSTR s_ed_h_dr_divc,      10, "</div>", 10
DEFSTR s_ed_h_end_divc,     ' ', 10, "</div> ", 10
DEFSTR s_ed_h_divc_nl,      "</div>", 10, 10
DEFSTR s_ed_sp_nl,          ' ', 10
DEFSTR s_ed_tt,             9, 9
DEFSTR s_ed_h_drp1,         "    <p><strong>"
DEFSTR s_ed_h_odrp1,        ' ', 10, "    <p><strong>"
DEFSTR s_ed_h_drp2,         "</strong> ", 10, "    "
DEFSTR s_ed_h_drp3,         " ", 10, "    .</p> ", 10
DEFSTR s_ed_h_odrp3,        " ", 10, "    .</p> ", 10, 10
DEFSTR s_ed_h_dra1,         "<a href='post.php?action=edit&amp;post="
DEFSTR s_ed_h_dra2,         "' title='"
DEFSTR s_ed_h_dra3,         "'>"
DEFSTR s_ed_h_ac,           "</a>"
DEFSTR s_ed_h_h2o,          "<h2>", 10
DEFSTR s_ed_h_h2c,          "</h2>", 10, 10
DEFSTR s_ed_h_sf1,          '<form name="searchform" action="" method="get" style="float: left; width: 16em; margin-right: 3em;"> ', 10, "  <fieldset> ", 10, "  <legend>"
DEFSTR s_ed_h_sf2,          "</legend> ", 10, '  <input type="text" name="s" value="'
DEFSTR s_ed_h_sf3,          '" size="17" /> ', 10, '  <input type="submit" name="submit" value="'
DEFSTR s_ed_h_sf4,          '"  /> ', 10, "  </fieldset>", 10, "</form>", 10, 10
DEFSTR s_ed_h_af1,          '<form name="viewarc" action="" method="get" style="float: left; width: 20em; margin-bottom: 1em;">', 10, 9, "<fieldset>", 10, 9, "<legend>"
DEFSTR s_ed_h_af2,          "</legend>", 10, "    <select name='m'>", 10, 9
DEFSTR s_ed_h_opt1,         "<option "
DEFSTR s_ed_h_optsel,       'selected="selected"'
DEFSTR s_ed_h_opt2,         ' value="'
DEFSTR s_ed_h_opt3,         '">'
DEFSTR s_ed_h_opt4,         "</option>", 10
DEFSTR s_ed_h_af3,          9, "</select>", 10, 9, 9, '<input type="submit" name="submit" value="'
DEFSTR s_ed_h_af4,          '"  /> ', 10, 9, "</fieldset>", 10, "</form>", 10, 10, '<br style="clear:both;" />', 10, 10, 10
DEFSTR s_ed_h_tbl1,         '<table width="100%" cellpadding="3" cellspacing="3"> ', 10, 9, "<tr>", 10, 10
DEFSTR s_ed_h_th1,          9, '<th scope="col">'
DEFSTR s_ed_h_th2,          "</th>", 10
DEFSTR s_ed_h_tr_h_c,       10, 9, "</tr>", 10, ' ', 10
DEFSTR s_ed_h_r_o,          9, "<tr class='"
DEFSTR s_ed_h_r_o2,         "'>", 10, 10
DEFSTR s_ed_h_r_id1,        9, 9, '<th scope="row">'
DEFSTR s_ed_h_r_id2,        "</th>", 10
DEFSTR s_ed_h_tdo,          9, 9, 9, 9, "<td>"
DEFSTR s_ed_h_tdc,          "</td>", 10
DEFSTR s_ed_h_rcm1,         9, 9, 9, 9, '<td><a href="edit.php?p='
DEFSTR s_ed_h_rcm2,         '&amp;c=1"> ', 10, "      "
DEFSTR s_ed_h_rcm3,         " ", 10, "      </a></td>", 10
DEFSTR s_ed_h_rvw1,         9, 9, 9, 9, '<td><a href="'
DEFSTR s_ed_h_rvw2,         '" rel="permalink" class="edit">'
DEFSTR s_ed_h_rvw3,         "</a></td>", 10
DEFSTR s_ed_h_red1,         "<a href='post.php?action=edit&amp;post="
DEFSTR s_ed_h_red2,         "' class='edit'>"
DEFSTR s_ed_h_rdel1,        "<a href='post.php?action=delete&amp;post="
DEFSTR s_ed_h_rdel2,        `' class='delete' onclick="return confirm('`
DEFSTR s_ed_h_rdel3,        `')">`
DEFSTR s_ed_h_r_c,          9, 9, 9, "</tr> ", 10, ' ', 10
DEFSTR s_ed_h_nop1,         "  <tr style='background-color: '> ", 10, '    <td colspan="8">'
DEFSTR s_ed_h_nop2,         "</td> ", 10, "  </tr> ", 10
DEFSTR s_ed_h_nav1,         "</table> ", 10, 10, '<div class="navigation">', 10, '<div class="alignleft">'
DEFSTR s_ed_h_nav2,         '</div>', 10, '<div class="alignright">'
DEFSTR s_ed_h_nav3,         "</div>", 10, "</div>", 10, 10

; Single-post comments under edit.php
DEFSTR s_ed_sc_h3o,         ' ', 10, "<h3>"
DEFSTR s_ed_sc_h3c,         "</h3> ", 10, '<ol id="comments"> ', 10
DEFSTR s_ed_sc_lio,         ' ', 10, 10, "<li "
DEFSTR s_ed_sc_unapp,       "class='unapproved'"
DEFSTR s_ed_sc_gt,          " >", 10, "  "
DEFSTR s_ed_sc_at,          " ", 10, "  @", 10, "  "
DEFSTR s_ed_sc_sp,          " ", 10, "  "
DEFSTR s_ed_sc_ed1,         '[ <a href="post.php?action=editcomment&amp;comment='
DEFSTR s_ed_sc_ed2,         '">'
DEFSTR s_ed_sc_del1,        '</a> - <a href="post.php?action=deletecomment&amp;p='
DEFSTR s_ed_sc_del2,        "&amp;comment="
DEFSTR s_ed_sc_del3,        '" onclick="return confirm(', "'"
DEFSTR s_ed_sc_del4,        `')">`
DEFSTR s_ed_sc_del5,        "</a> "
DEFSTR s_ed_sc_un1,         ' - <a href="post.php?action=unapprovecomment&amp;p='
DEFSTR s_ed_sc_ap1,         ' - <a href="post.php?action=approvecomment&amp;p='
DEFSTR s_ed_sc_rb,          "]"
DEFSTR s_ed_sc_body1,       ' ', 10, "  <br /> ", 10, "  <strong> ", 10, "  "
DEFSTR s_ed_sc_body2,       " ", 10, "  (", 10, "  "
DEFSTR s_ed_sc_body3,       " ", 10, "  /", 10, "  "
DEFSTR s_ed_sc_body4,       " ", 10, "  )</strong> (IP:", 10, "  "
DEFSTR s_ed_sc_body5,       " ", 10, "  )", 10, "  "
DEFSTR s_ed_sc_lic,         " ", 10, 10, "</li> ", 10, "<!-- /comment --> ", 10
DEFSTR s_ed_sc_olc,         "</ol>"

; HTML fragments — edit-pages.php
DEFSTR s_ep_h1,             10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_ep_h2,             "</h2>", 10, 10
DEFSTR s_ep_t1,             '<table width="100%" cellpadding="3" cellspacing="3"> ', 10, "  <tr> ", 10, '    <th scope="col">'
DEFSTR s_ep_t2,             "</th> ", 10, '    <th scope="col">'
DEFSTR s_ep_t3,             "</th>", 10, 9, '<th scope="col">'
DEFSTR s_ep_t4,             "</th>", 10, 9, '<th scope="col"></th> ', 10, '    <th scope="col"></th> ', 10, '    <th scope="col"></th> ', 10, "  </tr> ", 10
DEFSTR s_ep_tc,             "</table> ", 10, ' ', 10
DEFSTR s_ep_np1,            "<p>"
DEFSTR s_ep_np2,            "</p>", 10, ' ', 10
DEFSTR s_ep_ft1,            "<p>"
DEFSTR s_ep_ft2,            "</p>", 10, '<h3><a href="page-new.php">'
DEFSTR s_ep_ft3,            " &raquo;</a></h3>", 10, "</div> ", 10, 10, 10

; HTML fragments — edit-comments.php
DEFSTR s_ec_js,             10, '<script type="text/javascript">', 10, "<!--", 10, "function checkAll(form)", 10, "{", 10, 9, "for (i = 0, n = form.elements.length; i < n; i++) {", 10, 9, 9, 'if(form.elements[i].type == "checkbox") {', 10, 9, 9, 9, "if(form.elements[i].checked == true)", 10, 9, 9, 9, 9, "form.elements[i].checked = false;", 10, 9, 9, 9, "else", 10, 9, 9, 9, 9, "form.elements[i].checked = true;", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, "//-->", 10, "</script>", 10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_ec_h2c,            "</h2>", 10, '<form name="searchform" action="" method="get"> ', 10, "  <fieldset> ", 10, "  <legend>"
DEFSTR s_ec_sf1,            "</legend> ", 10, '  <input type="text" name="s" value="'
DEFSTR s_ec_sf2,            '" size="17" /> ', 10, '  <input type="submit" name="submit" value="'
DEFSTR s_ec_sf3,            '"  />  ', 10, '  <input type="hidden" name="mode" value="'
DEFSTR s_ec_sf4,            '" />', 10, "  "
DEFSTR s_ec_sf5,            "  </fieldset> ", 10, "</form>", 10, '<p><a href="?mode=view">'
DEFSTR s_ec_sf6,            '</a> | <a href="?mode=edit">'
DEFSTR s_ec_sf7,            "</a></p>", 10
DEFSTR s_ec_delmsg1,        "<div class='wrap'><p>"
DEFSTR s_ec_delmsg2,        "</p></div>"
DEFSTR s_ec_ol1,            "<ol class='commentlist' "
DEFSTR s_ec_start1,         " start='"
DEFSTR s_ec_sq,             "'"
DEFSTR s_ec_gt,             ">"
DEFSTR s_ec_li1,            "<li class='"
DEFSTR s_ec_li2,            "'>", 9, 9, 10, "        <p><strong>"
DEFSTR s_ec_st_c,           "</strong> "
DEFSTR s_ec_em_bar,         " | <strong>"
DEFSTR s_ec_bar_st,         "| <strong>"
DEFSTR s_ec_ip_a,           '<a href="http://ws.arin.net/cgi-bin/whois.pl?queryinput='
DEFSTR s_ec_ip_c,           '</a></p>', 10, 9, 9, 10, 9, 9
DEFSTR s_mo_ip_c,           '</a></p>', 10
DEFSTR s_ec_post_p,         10, "        <p>"
DEFSTR s_ec_edl1,           ' | <a href="post.php?action=editcomment&amp;comment='
DEFSTR s_ec_dll1,           ' | <a href="post.php?action=deletecomment&amp;p='
DEFSTR s_ec_dll2,           "</a> &#8212; "
DEFSTR s_ec_ep1,            ' <a href="post.php?action=edit&amp;post='
DEFSTR s_ec_ep_tail,        "</a>", 10, 9, 9, 9, 9
DEFSTR s_ec_vp1,            9, 9, 9, ' | <a href="'
DEFSTR s_ec_vp2,            "</a></p>", 10, 9, 9, "</li>", 10, 10
DEFSTR s_ec_olc,            "</ol>", 10, 10, 10
DEFSTR s_ec_noc1,           9, 9, "<p>", 10, "        <strong>"
DEFSTR s_ec_noc2,           "</strong></p>", 10, 9, 9, 10, 9, 9, 10
DEFSTR s_ec_me_noc1,        "<p>", 10, "<strong>"
DEFSTR s_ec_me_noc2,        "</strong>", 10, "</p>", 10, 10

; Mass edit mode table
DEFSTR s_ec_me1,            '<form name="deletecomments" id="deletecomments" action="" method="post"> ', 10, 9, 9, '<table width="100%" cellpadding="3" cellspacing="3">', 10, "  <tr>", 10, '    <th scope="col">*</th>', 10, '    <th scope="col">'
DEFSTR s_ec_me_th,          "</th>", 10, '    <th scope="col">'
DEFSTR s_ec_me_th3,         "</th>", 10, 9, '<th scope="col" colspan="3">'
DEFSTR s_ec_me_trc,         "</th>", 10, "  </tr>"
DEFSTR s_ec_mr1,            "  <tr class='"
DEFSTR s_ec_mr2,            "'>", 10, "    <td>"
DEFSTR s_ec_mchk1,          '<input type="checkbox" name="delete_comments[]" value="'
DEFSTR s_ec_mchk2,          '" />'
DEFSTR s_ec_mtd,            "</td>", 10, "    <td>"
DEFSTR s_ec_mvp1,           '<a href="'
DEFSTR s_ec_mvp2,           "#comment-"
DEFSTR s_ec_mvp3,           '" class="edit">'
DEFSTR s_ec_med1,           "<a href='post.php?action=editcomment&amp;comment="
DEFSTR s_ec_mdl1,           '<a href="post.php?action=deletecomment&amp;p='
DEFSTR s_ec_mdl2,           `')"    class='delete'>`
DEFSTR s_ec_mrc,            "</td>", 10, "  </tr>", 10, 9, 9
DEFSTR s_ec_mfoot1,         `</table>`, 10, `    <p><a href="javascript:;" onclick="checkAll(document.getElementById('deletecomments')); return false; ">`
DEFSTR s_ec_mfoot2,         `</a></p>`, 10, `            <p class="submit"><input type="submit" name="Submit" value="`
DEFSTR s_ec_mfoot3,         ` &raquo;" onclick="return confirm('`
DEFSTR s_ec_mfoot4,         `')" />`, 9, `</p>`, 10, `  </form>`, 10, 10

; Moderation screen
DEFSTR s_mo_loc1,           "moderation.php?ignored="
DEFSTR s_mo_loc2,           "&deleted="
DEFSTR s_mo_loc3,           "&approved="
DEFSTR s_mo_loc4,           "&spam="
DEFSTR s_mo_upd1,           "<div class='updated'>", 10, "<p>"
DEFSTR s_mo_upd2,           "</p></div>", 10
DEFSTR s_mo_nl,             10
DEFSTR s_mo_nl2,            10, 10
DEFSTR s_ed_h_query_string, "query_string"
DEFSTR s_ed_qv_tail,        "posts_per_page=15&posts_per_archive_page=-1&what_to_show=posts"
DEFSTR s_ed_qv_posts,       "posts"
; Query vars matching wp-blog-header.php:93 $wpvarstoreset (excluding 'm' which is int-cast)
s_ed_qv_names:
    dq .q0, .q1, .q2, .q3, .q4, .q5, .q6, .q7, .q8, .q9
    dq .q10, .q11, .q12, .q13, .q14, .q15, .q16, .q17, .q18, .q19
    dq .q20, .q21, .q22, .q23, .q24, .q25, .q26, .q27, .q28, .q29
    dq .q30, .q31, .q32, .q33, .q34, 0
.q0:  db "m", 0
.q1:  db "p", 0
.q2:  db "posts", 0
.q3:  db "w", 0
.q4:  db "cat", 0
.q5:  db "withcomments", 0
.q6:  db "s", 0
.q7:  db "search", 0
.q8:  db "exact", 0
.q9:  db "sentence", 0
.q10: db "debug", 0
.q11: db "calendar", 0
.q12: db "page", 0
.q13: db "paged", 0
.q14: db "more", 0
.q15: db "tb", 0
.q16: db "pb", 0
.q17: db "author", 0
.q18: db "order", 0
.q19: db "orderby", 0
.q20: db "year", 0
.q21: db "monthnum", 0
.q22: db "day", 0
.q23: db "hour", 0
.q24: db "minute", 0
.q25: db "second", 0
.q26: db "name", 0
.q27: db "category_name", 0
.q28: db "feed", 0
.q29: db "author_name", 0
.q30: db "static", 0
.q31: db "pagename", 0
.q32: db "page_id", 0
.q33: db "error", 0
.q34: db "comments_popup", 0
DEFSTR s_mo_h_wrap,         9, 10, '<div class="wrap">', 10, 10
DEFSTR s_mo_f1,             "    <h2>"
DEFSTR s_mo_f2,             "</h2>", 10, '    <form name="approval" action="moderation.php" method="post">', 10, '    <input type="hidden" name="action" value="update" />', 10, '    <ol id="comments" class="commentlist">', 10
DEFSTR s_mo_li1,            10, 9, "<li id='comment-"
DEFSTR s_mo_li2,            "' "
DEFSTR s_mo_li3,            ">", 9, 9, 9, "<p><strong>"
DEFSTR s_mo_act1,           '<p><a href="post.php?action=editcomment&amp;comment='
DEFSTR s_mo_act2,           "</a> | "
DEFSTR s_mo_act3,           '<a href="'
DEFSTR s_mo_act4,           "</a> | ", 10, ' <a href="post.php?action=deletecomment&amp;p='
DEFSTR s_mo_act5,           "</a> |   "
DEFSTR s_mo_r1_first,       9, '<input type="radio" name="comment['
DEFSTR s_mo_r1,             10, 9, '<input type="radio" name="comment['
DEFSTR s_mo_r_app1,         ']" id="comment['
DEFSTR s_mo_r_app2,         ']-approve" value="approve" /> <label for="comment['
DEFSTR s_mo_r_app3,         ']-approve">'
DEFSTR s_mo_r_spm2,         ']-spam" value="spam" /> <label for="comment['
DEFSTR s_mo_r_spm3,         ']-spam">'
DEFSTR s_mo_r_del2,         ']-delete" value="delete" /> <label for="comment['
DEFSTR s_mo_r_del3,         ']-delete">'
DEFSTR s_mo_r_def2,         ']-nothing" value="later" checked="checked" /> <label for="comment['
DEFSTR s_mo_r_def3,         ']-nothing">'
DEFSTR s_mo_lblc,           "</label>"
DEFSTR s_mo_lic,            10, 9, "</p>", 10, 10, 9, "</li>", 10
DEFSTR s_mo_sub1,           "    </ol>", 10, 10, '    <p class="submit"><input type="submit" name="submit" value="'
DEFSTR s_mo_sub2,           '" /></p>', 10, '<script type="text/javascript">', 10, "// <![CDATA[", 10, "function markAllForDelete() {", 10, 9, "for (var i=0; i< document.approval.length; i++) {", 10, 9, 9, 'if (document.approval[i].value == "delete") {', 10, 9, 9, 9, "document.approval[i].checked = true;", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, "function markAllForApprove() {", 10, 9, "for (var i=0; i< document.approval.length; i++) {", 10, 9, 9, 'if (document.approval[i].value == "approve") {', 10, 9, 9, 9, "document.approval[i].checked = true;", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, "function markAllForDefer() {", 10, 9, "for (var i=0; i< document.approval.length; i++) {", 10, 9, 9, 'if (document.approval[i].value == "later") {', 10, 9, 9, 9, "document.approval[i].checked = true;", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, "function markAllAsSpam() {", 10, 9, "for (var i=0; i< document.approval.length; i++) {", 10, 9, 9, 'if (document.approval[i].value == "spam") {', 10, 9, 9, 9, "document.approval[i].checked = true;", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, `document.write('<ul><li><a href="javascript:markAllForApprove()">`
DEFSTR s_mo_js2,            `</a></li><li><a href="javascript:markAllAsSpam()">`
DEFSTR s_mo_js3,            `</a></li><li><a href="javascript:markAllForDelete()">`
DEFSTR s_mo_js4,            `</a></li><li><a href="javascript:markAllForDefer()">`
DEFSTR s_mo_js5,            `</a></li></ul>');`, 10, "// ]]>", 10, "</script>", 10, 10, "<noscript>", 10, 9, "<p>", 10, 9, 9, '<input name="feelinglucky" type="checkbox" id="feelinglucky" value="true" /> <label for="feelinglucky">'
DEFSTR s_mo_sub3,           "</label>", 10, 9, "</p>", 10, "</noscript>", 10, "    </form>", 10, 10

section .text

; Internal helper: wp_get_comment_status(int64_t comment_id) -> Str*
_ed_get_comment_status:
    push rbx
    mov rbx, rdi
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_ed_sql_cst1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_COMMENTS]
    mov rax, [rsp]
    BUF_LIT rax, s_ed_sql_cst2
    mov rax, [rsp]
    BUF_I64 rax, rbx
    mov rax, [rsp]
    BUF_LIT rax, s_ed_sql_cst3
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .deleted
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_ed_1]
    call str_eq
    test rax, rax
    jnz .app
    mov rdi, rbx
    lea rsi, [s_ed_0]
    call str_eq
    test rax, rax
    jnz .unapp
    mov rdi, rbx
    lea rsi, [s_ed_spam]
    call str_eq
    test rax, rax
    jnz .spm
    lea rax, [s_ed_none]
    pop rbx
    ret
.deleted:
    lea rax, [s_ed_deleted]
    pop rbx
    ret
.app:
    lea rax, [s_ed_approved]
    pop rbx
    ret
.unapp:
    lea rax, [s_ed_unapproved]
    pop rbx
    ret
.spm:
    lea rax, [s_ed_spam]
    pop rbx
    ret

; Internal helper: render comma-separated draft links list
; rdi = PhpArray* drafts
_ed_render_drafts_list:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    xor r12d, r12d
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .done
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    test r12d, r12d
    jz .no_c
    ECHO_LIT s_ed_comma_sp
.no_c:
    inc r12d
    mov rdi, r13
    lea rsi, [s_ed_k_ID_bytes]
    call adm_arr_str
    mov r14, rax
    mov rdi, r13
    lea rsi, [s_ed_k_post_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call str_stripslashes
    cmp qword [rax + STR_LEN], 0
    jne .emit
    lea rdi, [s_ed_tr_PostNum]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r14
    call adm_sprintf1
.emit:
    push rax
    ECHO_LIT s_ed_h_dra1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_ed_h_dra2
    ECHO_E s_ed_tr_EditDraft
    ECHO_LIT s_ed_h_dra3
    pop rdi
    call adm_echo_esc0
    ECHO_LIT s_ed_h_ac
    jmp .loop
.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: run edit.php's wp-blog-header query WITHOUT emitting X-Pingback/Content-Type headers
; (In PHP, admin-header.php already sent output, so header() calls in wp-blog-header.php are ignored.)
; Returns eax = 1 if $_GET['posts']/$_POST['posts'] was non-empty (scalar $posts overwrite quirk), else 0.
_ed_run_query:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [rsp+0]=scalar_posts

    mov qword [rsp + 0], 0
    mov rdi, 256
    call adm_new_buf
    mov r12, rax                ; query_string StrBuf*

    lea rbx, [s_ed_qv_names]
.qv_loop:
    mov r13, [rbx]
    test r13, r13
    jz .qv_tail
    add rbx, 8

    ; Check $_POST[name], then $_GET[name] (wp-blog-header.php:97-113)
    mov rdi, [g_POST]
    mov rsi, r13
    call adm_arr_isset
    test rax, rax
    jz .qv_try_get
    mov rdi, [g_POST]
    mov rsi, r13
    call adm_arr_str
    jmp .qv_got
.qv_try_get:
    mov rdi, [g_GET]
    mov rsi, r13
    call adm_arr_isset
    test rax, rax
    jz .qv_loop
    mov rdi, [g_GET]
    mov rsi, r13
    call adm_arr_str
.qv_got:
    test rax, rax
    jz .qv_loop
    cmp qword [rax + STR_LEN], 0
    je .qv_loop
    mov r14, rax                ; val Str*

    ; Special case: edit.php:8 does $_GET['m'] = (int) $_GET['m']; 0 == '' in PHP so skip if 0
    cmp byte [r13], 'm'
    jne .qv_chk_posts
    cmp byte [r13 + 1], 0
    jne .qv_chk_posts
    mov rdi, r14
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .qv_loop
    mov rdi, rax
    call str_from_i64
    mov r14, rax
    jmp .qv_append

.qv_chk_posts:
    ; Track non-empty 'posts' param (extract($wp_query->query_vars) overwrites $posts in PHP)
    mov rdi, r13
    call str_from_cstr
    mov rdi, rax
    lea rsi, [s_ed_qv_posts]
    call str_eq
    test rax, rax
    jz .qv_append
    mov qword [rsp + 0], 1

.qv_append:
    cmp qword [r12 + BUF_LEN], 0
    je .qv_noamp
    mov rdi, r12
    mov esi, '&'
    call buf_append_byte
.qv_noamp:
    mov rdi, r12
    mov rsi, r13
    call buf_append_cstr
    mov rdi, r12
    mov esi, '='
    call buf_append_byte
    mov rdi, r14
    call rawurlencode
    mov rdi, r12
    mov rsi, rax
    call buf_append_str
    jmp .qv_loop

.qv_tail:
    cmp qword [r12 + BUF_LEN], 0
    je .qv_tail_noamp
    mov rdi, r12
    mov esi, '&'
    call buf_append_byte
.qv_tail_noamp:
    BUF_LIT r12, s_ed_qv_tail

    mov rdi, r12
    call buf_to_str
    mov r13, rax

    ; apply_filters('query_string', $query_string)
    mov rdi, r13
    call zval_str
    lea rdi, [s_ed_h_query_string]
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov [g_query_string], rax
    mov r13, rax

    call update_category_cache
    call get_currentuserinfo

    mov rdi, r13
    call query_posts
    mov [g_posts], rax
    mov rax, [g_wp_query + WPQ_POST]
    mov [g_post], rax

    ; Export s, m, paged globals from $wp_query->query_vars
    mov r14, [g_wp_query + WPQ_QUERY_VARS]
    test r14, r14
    jz .qv_flags
    mov rdi, r14
    lea rsi, [s_ed_k_s_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .qv_exp_m
    mov [g_s], rax
.qv_exp_m:
    mov rdi, r14
    lea rsi, [s_ed_k_m_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .qv_exp_paged
    mov [g_m], rax
.qv_exp_paged:
    mov rdi, r14
    lea rsi, [s_ed_paged_bytes]
    call adm_arr_int
    mov [g_paged], rax

.qv_flags:
    cmp qword [g_wp_query + WPQ_IS_SINGLE], 0
    jne .qv_single
    cmp qword [g_wp_query + WPQ_IS_PAGE], 0
    je .qv_ret
.qv_single:
    mov qword [g_more], 1
    mov qword [g_single], 1

.qv_ret:
    mov rax, [rsp + 0]
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/edit.php:1
; void wp_admin_edit_handler(void)
; ============================================================================
global wp_admin_edit_handler
wp_admin_edit_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40

    call wp_admin_boot
    lea rdi, [s_ed_tr_Posts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_ed_edit_php]
    mov [g_parent_file], rax
    call wp_admin_header

    call get_currentuserinfo

    ; Query user drafts
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ed_sql_dr1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ed_sql_dr2
    BUF_I64 r12, [g_user_ID]
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov [rsp + 0], rax          ; drafts

    ; Query others' drafts if user_level > 1
    mov qword [rsp + 8], 0      ; other_drafts
    cmp qword [g_user_level], 1
    jle .chk_draft_box
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ed_sql_ed1
    BUF_STR r12, [g_wpdb + WPDB_USERS]
    BUF_LIT r12, s_ed_sql_ed2
    BUF_I64 r12, [g_user_level]
    BUF_LIT r12, s_ed_sql_ed3
    BUF_I64 r12, [g_user_ID]
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    test rax, rax
    jz .chk_draft_box
    mov rbx, rax
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .chk_draft_box
    lea rdi, [s_ed_comma]
    mov rsi, rbx
    call str_implode
    push rax
    mov rdi, 160
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ed_sql_dr1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ed_sql_odr2
    pop rax
    BUF_STR r12, rax
    BUF_LIT r12, s_ed_sql_odr3
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov [rsp + 8], rax

.chk_draft_box:
    xor ebx, ebx
    mov rdi, [rsp + 0]
    test rdi, rdi
    jz .chk_od
    call arr_count
    add rbx, rax
.chk_od:
    mov rdi, [rsp + 8]
    test rdi, rdi
    jz .emit_dr
    call arr_count
    add rbx, rax
.emit_dr:
    test rbx, rbx
    jz .main_wrap

    ECHO_LIT s_ed_h_dr_wrap
    mov rdi, [rsp + 0]
    test rdi, rdi
    jz .emit_od
    call arr_count
    test rax, rax
    jz .emit_od
    ECHO_LIT s_ed_h_drp1
    ECHO_E s_ed_tr_YourDrafts
    ECHO_LIT s_ed_h_drp2
    mov rdi, [rsp + 0]
    call _ed_render_drafts_list
    ECHO_LIT s_ed_h_drp3
.emit_od:
    ECHO_LIT s_mo_nl
    mov rdi, [rsp + 8]
    test rdi, rdi
    jz .end_dr_wrap
    call arr_count
    test rax, rax
    jz .end_dr_wrap
    ECHO_LIT s_ed_h_odrp1
    ECHO_E s_ed_tr_OtherDrafts
    ECHO_LIT s_ed_h_drp2
    mov rdi, [rsp + 8]
    call _ed_render_drafts_list
    ECHO_LIT s_ed_h_odrp3
.end_dr_wrap:
    ECHO_LIT s_ed_h_dr_divc

.main_wrap:
    ECHO_LIT s_ed_h_wrap
    ECHO_LIT s_ed_h_h2o

    lea rax, [s_ed_posts]
    mov [g_what_to_show], rax
    mov qword [g_posts_per_page], 15
    call _ed_run_query
    mov [rsp + 32], rax         ; scalar_posts quirk flag

    call is_month
    test rax, rax
    jz .chk_srch
    lea rdi, [s_ed_sp]
    mov rsi, 1
    call single_month_title
    jmp .h2_close
.chk_srch:
    call is_search
    test rax, rax
    jz .chk_paged
    lea rdi, [s_ed_k_s_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    push rax
    lea rdi, [s_ed_tr_SearchFor]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    jmp .h2_close
.chk_paged:
    call is_paged
    test rax, rax
    jz .last15
    lea rdi, [s_ed_paged]
    call get_query_var
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp rax, 1
    je .last15
    ECHO_E s_ed_tr_PrevPosts
    jmp .h2_close
.last15:
    ECHO_E s_ed_tr_Last15
.h2_close:
    ECHO_LIT s_ed_h_h2c

    ; Search form
    ECHO_LIT s_ed_h_sf1
    ECHO_E s_ed_tr_SearchLeg
    ECHO_LIT s_ed_h_sf2
    mov rdi, [g_s]
    test rdi, rdi
    jz .no_s
    call adm_echo_esc
.no_s:
    ECHO_LIT s_ed_h_sf3
    ECHO_E s_ed_tr_Search
    ECHO_LIT s_ed_h_sf4

    ; Browse month dropdown
    ECHO_LIT s_ed_h_af1
    ECHO_E s_ed_tr_BrowseMo
    ECHO_LIT s_ed_h_af2
    lea rdi, [s_ed_k_m_bytes]
    call adm_get_int
    mov [rsp + 16], rax         ; (int) $_GET['m']

    mov rdi, 160
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ed_sql_arc1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_ed_sql_arc2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .arc_done
    mov rdi, rbx
    call arr_iter_reset
.arc_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .arc_done
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_ed_k_yyear_bytes]
    call adm_arr_str
    mov r13, rax                ; arc_year
    mov rdi, r12
    lea rsi, [s_ed_k_mmonth_bytes]
    call adm_arr_int
    mov rdi, rax
    mov rsi, 2
    call zeroise
    mov r14, rax                ; zeroised month
    mov rdi, r13
    mov rsi, r14
    call str_concat
    mov r15, rax                ; YYYYMM

    ECHO_LIT s_ed_h_opt1
    mov rdi, [g_GET]
    lea rsi, [s_ed_k_m_bytes]
    call adm_arr_isset
    test rax, rax
    jz .arc_nosel
    mov rdi, r15
    mov rsi, 10
    call str_intval
    cmp rax, [rsp + 16]
    jne .arc_nosel
    ECHO_LIT s_ed_h_optsel
.arc_nosel:
    ECHO_LIT s_ed_h_opt2
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_ed_h_opt3
    mov rdi, [g_month]
    mov rsi, r14
    call arr_get_str
    test rax, rax
    jz .arc_yr
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call adm_echo_s
.arc_yr:
    ECHO_LIT s_ed_sp
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_ed_h_opt4
    jmp .arc_loop
.arc_done:
    ECHO_LIT s_ed_h_af3
    ECHO_E s_ed_tr_ShowMo
    ECHO_LIT s_ed_h_af4

    ; Posts table header
    ECHO_LIT s_ed_h_tbl1
    ECHO_LIT s_ed_h_th1
    ECHO_E s_ed_tr_ID
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_E s_ed_tr_When
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_E s_ed_tr_Title
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_E s_ed_tr_Categories
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_E s_ed_tr_Comments
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_E s_ed_tr_Author
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_th1
    ECHO_LIT s_ed_h_th2
    ECHO_LIT s_ed_h_tr_h_c

    cmp qword [rsp + 32], 0
    je .normal_posts
    ; PHP 4.4 quirk: extract($wp_query->query_vars) overwrote $posts with non-empty scalar $_GET['posts']
    ; if ($posts) is true, foreach runs 0 iterations, count($posts) == 1, $id is empty.
    mov qword [rsp + 24], 1
    jmp .after_tbl

.normal_posts:
    mov rbx, [g_posts]
    test rbx, rbx
    jz .no_posts
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .no_posts
    mov [rsp + 24], rax         ; post_count

    mov rdi, rbx
    call arr_iter_reset
.ploop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .after_tbl
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov [g_post], r12
    mov rdi, r12
    call setup_postdata

    ; Toggle g_adm_class
    mov rdi, [g_adm_class]
    test rdi, rdi
    jz .p_alt
    lea rsi, [s_ed_alt]
    call str_eq
    test rax, rax
    jz .p_alt
    lea rax, [s_ed_empty]
    jmp .p_cls
.p_alt:
    lea rax, [s_ed_alt]
.p_cls:
    mov [g_adm_class], rax

    mov rdi, r12
    lea rsi, [s_ed_k_ID_bytes]
    call adm_arr_int
    mov r13, rax                ; post->ID

    ECHO_LIT s_ed_h_r_o
    mov rdi, [g_adm_class]
    call adm_echo_s
    ECHO_LIT s_ed_h_r_o2

    ; id
    ECHO_LIT s_ed_h_r_id1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_h_r_id2

    ; date
    ECHO_LIT s_ed_h_tdo
    lea rdi, [s_ed_date_post]
    call the_time
    ECHO_LIT s_ed_h_tdc

    ; title
    ECHO_LIT s_ed_h_tdo
    xor edi, edi
    xor esi, esi
    mov rdx, 1
    call the_title
    ECHO_LIT s_ed_tt
    mov rdi, r12
    lea rsi, [s_ed_k_post_status_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_ed_private]
    call str_eq
    test rax, rax
    jz .t_end
    ECHO_E s_ed_tr_Private
.t_end:
    ECHO_LIT s_ed_h_tdc

    ; categories
    ECHO_LIT s_ed_h_tdo
    lea rdi, [s_ed_comma]
    xor esi, esi
    call the_category
    ECHO_LIT s_ed_h_tdc

    ; comments count link
    ECHO_LIT s_ed_h_rcm1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_h_rcm2
    lea rdi, [s_ed_0]
    lea rsi, [s_ed_1]
    lea rdx, [s_ed_pct]
    xor ecx, ecx
    call comments_number
    ECHO_LIT s_ed_h_rcm3

    ; author
    ECHO_LIT s_ed_h_tdo
    xor edi, edi
    mov rsi, 1
    call the_author
    ECHO_LIT s_ed_h_tdc

    ; view
    ECHO_LIT s_ed_h_rvw1
    call the_permalink
    ECHO_LIT s_ed_h_rvw2
    ECHO_E s_ed_tr_View
    ECHO_LIT s_ed_h_rvw3

    ; edit
    ECHO_LIT s_ed_h_tdo
    mov rdi, [g_user_ID]
    mov rsi, r13
    mov rdx, [g_blog_id]
    call user_can_edit_post
    mov r14, rax
    test r14, r14
    jz .no_ped
    ECHO_LIT s_ed_h_red1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_h_red2
    ECHO_E s_ed_tr_Edit
    ECHO_LIT s_ed_h_ac
.no_ped:
    ECHO_LIT s_ed_h_tdc

    ; delete
    ECHO_LIT s_ed_h_tdo
    test r14, r14
    jz .no_pdel
    ECHO_LIT s_ed_h_rdel1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_h_rdel2
    mov rdi, r13
    call get_the_title
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    push rax
    lea rdi, [s_ed_tr_DelPostConf]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ed_h_rdel3
    ECHO_E s_ed_tr_Delete
    ECHO_LIT s_ed_h_ac
.no_pdel:
    ECHO_LIT s_ed_h_tdc
    ECHO_LIT s_ed_h_r_c
    jmp .ploop

.no_posts:
    mov qword [rsp + 24], 0
    ECHO_LIT s_ed_h_nop1
    ECHO_E s_ed_tr_NoPosts
    ECHO_LIT s_ed_h_nop2

.after_tbl:
    ECHO_LIT s_ed_h_nav1
    lea rdi, [s_ed_tr_PrevEnt]
    xor esi, esi
    call __
    mov rdi, rax
    xor esi, esi
    call next_posts_link
    ECHO_LIT s_ed_h_nav2
    lea rdi, [s_ed_tr_NextEnt]
    xor esi, esi
    call __
    mov rdi, rax
    call previous_posts_link
    ECHO_LIT s_ed_h_nav3

    ; If 1 == count($posts), list comments for that post
    cmp qword [rsp + 24], 1
    jne .end_edit
    mov rdi, 160
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ed_sql_pcom1
    BUF_STR r12, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r12, s_ed_sql_pcom2
    cmp qword [rsp + 32], 0
    jne .pcom_empty_id
    BUF_I64 r12, [g_id]
.pcom_empty_id:
    BUF_LIT r12, s_ed_sql_pcom3
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .end_edit
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .end_edit

    ECHO_LIT s_ed_sc_h3o
    ECHO_E s_ed_tr_Comments
    ECHO_LIT s_ed_sc_h3c

    mov rdi, rbx
    call arr_iter_reset
.scloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .sc_end
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov [g_comment], r12
    mov rdi, r12
    lea rsi, [s_ed_k_c_ID_bytes]
    call adm_arr_int
    mov r13, rax
    mov rdi, r13
    call _ed_get_comment_status
    mov r14, rax

    ECHO_LIT s_ed_sc_lio
    mov rdi, r14
    lea rsi, [s_ed_unapproved]
    call str_eq
    test rax, rax
    jz .sc_gt
    ECHO_LIT s_ed_sc_unapp
.sc_gt:
    ECHO_LIT s_ed_sc_gt
    lea rdi, [s_ed_date_cm]
    call comment_date
    ECHO_LIT s_ed_sc_at
    lea rdi, [s_ed_time_cm]
    call comment_time
    ECHO_LIT s_ed_sc_sp

    ; Check edit permission
    mov rdi, [g_authordata]
    lea rsi, [s_ed_k_user_level_bytes]
    call adm_arr_int
    cmp [g_user_level], rax
    jg .sc_edit
    mov rdi, [g_authordata]
    lea rsi, [s_ed_k_user_login_bytes]
    call adm_arr_str
    mov rdi, [g_user_login]
    test rdi, rdi
    jz .sc_body
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .sc_body
.sc_edit:
    ECHO_LIT s_ed_sc_ed1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_Edit
    ECHO_LIT s_ed_sc_del1
    mov rdi, [g_id]
    call adm_echo_int
    ECHO_LIT s_ed_sc_del2
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_sc_del3
    mov rdi, r12
    lea rsi, [s_ed_k_c_author_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_ed_tr_DelCommConf]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ed_sc_del4
    ECHO_E s_ed_tr_Delete
    ECHO_LIT s_ed_sc_del5

    cmp qword [g_user_level], 3
    jl .sc_rb
    mov rdi, r14
    lea rsi, [s_ed_none]
    call str_eq
    test rax, rax
    jnz .sc_rb
    mov rdi, r14
    lea rsi, [s_ed_approved]
    call str_eq
    test rax, rax
    jz .sc_app_lnk
    ECHO_LIT s_ed_sc_un1
    mov rdi, [g_id]
    call adm_echo_int
    ECHO_LIT s_ed_sc_del2
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_Unapprove
    ECHO_LIT s_ed_sc_del5
    jmp .sc_rb
.sc_app_lnk:
    ECHO_LIT s_ed_sc_ap1
    mov rdi, [g_id]
    call adm_echo_int
    ECHO_LIT s_ed_sc_del2
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_Approve
    ECHO_LIT s_ed_sc_del5
.sc_rb:
    ECHO_LIT s_ed_sc_rb

.sc_body:
    ECHO_LIT s_ed_sc_body1
    call comment_author
    ECHO_LIT s_ed_sc_body2
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_email_link
    ECHO_LIT s_ed_sc_body3
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_url_link
    ECHO_LIT s_ed_sc_body4
    call comment_author_IP
    ECHO_LIT s_ed_sc_body5
    call comment_text
    ECHO_LIT s_ed_sc_lic
    jmp .scloop
.sc_end:
    ECHO_LIT s_ed_sc_olc

.end_edit:
    ECHO_LIT s_ed_h_end_divc
    call wp_admin_footer
    ECHO_LIT s_ed_sp_nl
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/edit-pages.php:1
; void wp_admin_edit_pages_handler(void)
; ============================================================================
global wp_admin_edit_pages_handler
wp_admin_edit_pages_handler:
    push rbx
    call wp_admin_boot
    lea rdi, [s_ed_tr_Pages]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_ed_edit_php]
    mov [g_parent_file], rax
    call wp_admin_header
    call get_currentuserinfo

    ECHO_LIT s_ep_h1
    ECHO_E s_ed_tr_PageMgmt
    ECHO_LIT s_ep_h2

    mov rdi, 256
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_ed_sql_epg1
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_ed_sql_epg2
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_ed_sql_epg3
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_ed_sql_epg4
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_ed_sql_epg5
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_ed_sql_epg6
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_ed_sql_epg7
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_ed_sql_epg8
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_ed_sql_epg9
    BUF_I64 rbx, [g_user_level]
    BUF_LIT rbx, s_ed_sql_epg10
    BUF_STR rbx, [g_wpdb + WPDB_POSTS]
    BUF_LIT rbx, s_ed_sql_epg11
    BUF_I64 rbx, [g_user_ID]
    BUF_LIT rbx, s_ed_sql_epg12
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    test rax, rax
    jz .no_pages
    mov rdi, rax
    call arr_count
    test rax, rax
    jz .no_pages

    ECHO_LIT s_ep_t1
    ECHO_E s_ed_tr_ID
    ECHO_LIT s_ep_t2
    ECHO_E s_ed_tr_Title
    ECHO_LIT s_ep_t2
    ECHO_E s_ed_tr_Owner
    ECHO_LIT s_ep_t3
    ECHO_E s_ed_tr_Updated
    ECHO_LIT s_ep_t4
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call page_rows
    ECHO_LIT s_ep_tc
    jmp .foot_text
.no_pages:
    ECHO_LIT s_ep_np1
    ECHO_E s_ed_tr_NoPages
    ECHO_LIT s_ep_np2
.foot_text:
    ECHO_LIT s_ep_ft1
    ECHO_E s_ed_tr_PagesHelp
    ECHO_LIT s_ep_ft2
    ECHO_E s_ed_tr_CreatePage
    ECHO_LIT s_ep_ft3
    call wp_admin_footer
    ECHO_LIT s_ed_sp_nl
    pop rbx
    ret

; ============================================================================
; source: wp-admin/edit-comments.php:1
; void wp_admin_edit_comments_handler(void) — PATCHED CSRF + XSS
; ============================================================================
global wp_admin_edit_comments_handler
wp_admin_edit_comments_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40

    call wp_admin_boot
    lea rdi, [s_ed_tr_EditComm]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_ed_edit_php]
    mov [g_parent_file], rax
    call wp_admin_header

    lea rdi, [s_ed_k_mode_bytes]
    call adm_get_str
    cmp qword [rax + STR_LEN], 0
    jne .esc_mode
    lea rax, [s_ed_view]
    jmp .save_mode
.esc_mode:
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
.save_mode:
    mov [rsp + 0], rax          ; $mode

    ECHO_LIT s_ec_js
    ECHO_E s_ed_tr_Comments
    ECHO_LIT s_ec_h2c
    ECHO_E s_ed_tr_ShowCommLeg
    ECHO_LIT s_ec_sf1
    mov rdi, [g_GET]
    lea rsi, [s_ed_k_s_bytes]
    call adm_arr_isset
    test rax, rax
    jz .ec_no_s
    lea rdi, [s_ed_k_s_bytes]
    call adm_get_str
    mov rdi, rax
    call adm_echo_esc
.ec_no_s:
    ECHO_LIT s_ec_sf2
    ECHO_E s_ed_tr_Search
    ECHO_LIT s_ec_sf3
    mov rdi, [rsp + 0]
    call adm_echo_s
    ECHO_LIT s_ec_sf4
    ECHO_E s_ed_tr_SearchHint
    ECHO_LIT s_ec_sf5
    ECHO_E s_ed_tr_ViewMode
    ECHO_LIT s_ec_sf6
    ECHO_E s_ed_tr_MassMode
    ECHO_LIT s_ec_sf7

    ; Handle mass delete_comments POST — PATCHED check_admin_referer()
    mov rdi, [g_POST]
    lea rsi, [s_ed_k_del_comms_bytes]
    call arr_get_cstr
    test rax, rax
    jz .query_comms
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .query_comms
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .query_comms

    call check_admin_referer
    xor r12d, r12d              ; deleted count i = 0
    mov rdi, rbx
    call arr_iter_reset
.dloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .ddone
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_int
    mov r13, rax                ; (int) comment_ID

    ; post_id = SELECT comment_post_ID ...
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_ed_sql_cpid1
    BUF_STR r14, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r14, s_ed_sql_cpid2
    BUF_I64 r14, r13
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .dloop
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov r14, rax                ; post_id

    mov rdi, [g_user_ID]
    mov rsi, r14
    mov rdx, [g_blog_id]
    call user_can_delete_post_comments
    test rax, rax
    jz .dloop

    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_ed_sql_delc1
    BUF_STR r15, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r15, s_ed_sql_cpid2
    BUF_I64 r15, r13
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    inc r12
    jmp .dloop
.ddone:
    ECHO_LIT s_ec_delmsg1
    mov rdi, r12
    call str_from_i64
    push rax
    lea rdi, [s_ed_tr_NCommDel]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ec_delmsg2

.query_comms:
    mov qword [rsp + 8], 0      ; offset
    mov rdi, [g_GET]
    lea rsi, [s_ed_k_s_bytes]
    call adm_arr_isset
    test rax, rax
    jz .list_recent

    lea rdi, [s_ed_k_s_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call wpdb_escape
    mov r12, rax

    mov rdi, 384
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_ed_sql_cs1
    BUF_STR r13, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r13, s_ed_sql_cs2
    BUF_STR r13, r12
    BUF_LIT r13, s_ed_sql_cs3
    BUF_STR r13, r12
    BUF_LIT r13, s_ed_sql_cs4
    BUF_STR r13, r12
    BUF_LIT r13, s_ed_sql_cs5
    BUF_STR r13, r12
    BUF_LIT r13, s_ed_sql_cs6
    BUF_STR r13, r12
    BUF_LIT r13, s_ed_sql_cs7
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    jmp .render_mode

.list_recent:
    lea rdi, [s_ed_k_offset_bytes]
    call adm_get_int
    imul rax, rax, 20
    mov [rsp + 8], rax
    mov rdi, 192
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_ed_sql_cs1
    BUF_STR r13, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r13, s_ed_sql_cl2
    BUF_I64 r13, [rsp + 8]
    BUF_LIT r13, s_ed_sql_cl3
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax

.render_mode:
    mov rdi, [rsp + 0]
    lea rsi, [s_ed_view]
    call str_eq
    test rax, rax
    jnz .mode_view

    mov rdi, [rsp + 0]
    lea rsi, [s_ed_edit]
    call str_eq
    test rax, rax
    jnz .mode_edit
    jmp .ec_end

.mode_view:
    test rbx, rbx
    jz .vw_none
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .vw_none

    ECHO_LIT s_ec_ol1
    cmp qword [rsp + 8], 0
    je .vw_olgt
    ECHO_LIT s_ec_start1
    mov rdi, [rsp + 8]
    call adm_echo_int
    ECHO_LIT s_ec_sq
.vw_olgt:
    ECHO_LIT s_ec_gt

    xor r12d, r12d              ; i = 0
    mov rdi, rbx
    call arr_iter_reset
.vw_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .vw_olc
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    mov [g_comment], r13
    inc r12

    mov rdi, r13
    lea rsi, [s_ed_k_c_ID_bytes]
    call adm_arr_int
    mov r14, rax                ; comment_ID
    mov rdi, r13
    lea rsi, [s_ed_k_c_post_ID_bytes]
    call adm_arr_int
    mov r15, rax                ; comment_post_ID

    ; Set g_authordata for post_author
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_ed_sql_pauth1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_ed_sql_pauth2
    mov rax, [rsp]
    BUF_I64 rax, r15
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .vw_cls
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, rax
    call get_userdata
    mov [g_authordata], rax

.vw_cls:
    lea rax, [s_ed_empty]
    mov [rsp + 16], rax         ; class
    mov rdi, r14
    call _ed_get_comment_status
    mov rdi, rax
    lea rsi, [s_ed_unapproved]
    call str_eq
    test rax, rax
    jz .vw_alt
    lea rax, [s_ed_sp_unapp]
    mov [rsp + 16], rax
.vw_alt:
    test r12, 1
    jz .vw_li
    mov rdi, [rsp + 16]
    lea rsi, [s_ed_sp_alt]
    call str_concat
    mov [rsp + 16], rax
.vw_li:
    ECHO_LIT s_ec_li1
    mov rdi, [rsp + 16]
    call adm_echo_s
    ECHO_LIT s_ec_li2
    ECHO_E s_ed_tr_NameC
    ECHO_LIT s_ec_st_c
    call comment_author
    ECHO_LIT s_ed_sp

    mov rdi, r13
    lea rsi, [s_ed_k_c_email_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .vw_url
    ECHO_LIT s_ec_bar_st
    ECHO_E s_ed_tr_EmailC
    ECHO_LIT s_ec_st_c
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_email_link
    ECHO_LIT s_ed_sp
.vw_url:
    mov rdi, r13
    lea rsi, [s_ed_k_c_url_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .vw_ip
    ECHO_LIT s_ec_em_bar
    ECHO_E s_ed_tr_URIC
    ECHO_LIT s_ec_st_c
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_url_link
    ECHO_LIT s_ed_sp
.vw_ip:
    ECHO_LIT s_ec_bar_st
    ECHO_E s_ed_tr_IPC
    ECHO_LIT s_ec_st_c
    ECHO_LIT s_ec_ip_a
    call comment_author_IP
    ECHO_LIT s_ed_sc_ed2
    call comment_author_IP
    ECHO_LIT s_ec_ip_c
    call comment_text
    ECHO_LIT s_ec_post_p
    ECHO_E s_ed_tr_Posted
    ECHO_LIT s_ed_sp
    lea rdi, [s_ed_date_ec]
    call comment_date

    mov rdi, [g_user_ID]
    mov rsi, r15
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jz .vw_del
    ECHO_LIT s_ec_edl1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_EditComment
    ECHO_LIT s_ed_h_ac
.vw_del:
    mov rdi, [g_user_ID]
    mov rsi, r15
    mov rdx, [g_blog_id]
    call user_can_delete_post_comments
    test rax, rax
    jz .vw_ep
    ECHO_LIT s_ec_dll1
    mov rdi, r15
    call adm_echo_int
    ECHO_LIT s_ed_sc_del2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ed_sc_del3
    mov rdi, r13
    lea rsi, [s_ed_k_c_author_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_ed_tr_DelCommConf2]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ed_sc_del4
    ECHO_E s_ed_tr_DelComment
    ECHO_LIT s_ec_dll2
.vw_ep:
    mov rdi, [g_user_ID]
    mov rsi, r15
    mov rdx, [g_blog_id]
    call user_can_edit_post
    test rax, rax
    jz .vw_vp
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_ed_sql_ptit1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_ed_sql_pauth2
    mov rax, [rsp]
    BUF_I64 rax, r15
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .vw_pt_empty
    cmp qword [rax + STR_LEN], 0
    jne .vw_pt_ok
.vw_pt_empty:
    mov rdi, r15
    call str_from_i64
    lea rdi, [s_ed_hash_sp]
    mov rsi, rax
    call str_concat
.vw_pt_ok:
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    push rax
    ECHO_LIT s_ec_ep1
    mov rdi, r15
    call adm_echo_int
    ECHO_LIT s_ed_sc_ed2
    lea rdi, [s_ed_tr_EditPostFmt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ec_ep_tail
.vw_vp:
    ECHO_LIT s_ec_vp1
    mov rdi, r15
    call get_permalink
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_ViewPost
    ECHO_LIT s_ec_vp2
    jmp .vw_loop
.vw_olc:
    ECHO_LIT s_ec_olc
    jmp .ec_end
.vw_none:
    ECHO_LIT s_ec_noc1
    ECHO_E s_ed_tr_NoComms
    ECHO_LIT s_ec_noc2
    jmp .ec_end

.mode_edit:
    test rbx, rbx
    jz .me_none
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .me_none

    ECHO_LIT s_ec_me1
    ECHO_E s_ed_tr_Name
    ECHO_LIT s_ec_me_th
    ECHO_E s_ed_tr_Email
    ECHO_LIT s_ec_me_th
    ECHO_E s_ed_tr_IP
    ECHO_LIT s_ec_me_th
    ECHO_E s_ed_tr_CommExc
    ECHO_LIT s_ec_me_th3
    ECHO_E s_ed_tr_Actions
    ECHO_LIT s_ec_me_trc

    mov rdi, rbx
    call arr_iter_reset
.me_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .me_foot
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    mov [g_comment], r13

    mov rdi, r13
    lea rsi, [s_ed_k_c_ID_bytes]
    call adm_arr_int
    mov r14, rax
    mov rdi, r13
    lea rsi, [s_ed_k_c_post_ID_bytes]
    call adm_arr_int
    mov r15, rax

    ; Toggle class
    mov rdi, [g_adm_class]
    test rdi, rdi
    jz .m_alt
    lea rsi, [s_ed_alt]
    call str_eq
    test rax, rax
    jz .m_alt
    lea rax, [s_ed_empty]
    jmp .m_cls
.m_alt:
    lea rax, [s_ed_alt]
.m_cls:
    mov [g_adm_class], rax

    ECHO_LIT s_ec_mr1
    mov rdi, [g_adm_class]
    call adm_echo_s
    ECHO_LIT s_ec_mr2
    mov rdi, [g_user_ID]
    mov rsi, r15
    mov rdx, [g_blog_id]
    call user_can_delete_post_comments
    mov r12, rax
    test r12, r12
    jz .me_c2
    ECHO_LIT s_ec_mchk1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ec_mchk2
.me_c2:
    ECHO_LIT s_ec_mtd
    call comment_author_link
    ECHO_LIT s_ec_mtd
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_email_link
    ECHO_LIT s_ec_mtd
    ECHO_LIT s_ec_ip_a
    call comment_author_IP
    ECHO_LIT s_ed_sc_ed2
    call comment_author_IP
    ECHO_LIT s_ed_h_ac
    ECHO_LIT s_ec_mtd
    call comment_excerpt
    ECHO_LIT s_ec_mtd
    ECHO_LIT s_ec_mvp1
    mov rdi, r15
    call get_permalink
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ec_mvp2
    call comment_ID
    ECHO_LIT s_ec_mvp3
    ECHO_E s_ed_tr_View
    ECHO_LIT s_ed_h_ac
    ECHO_LIT s_ec_mtd
    mov rdi, [g_user_ID]
    mov rsi, r15
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jz .me_c8
    ECHO_LIT s_ec_med1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ed_h_red2
    ECHO_E s_ed_tr_Edit
    ECHO_LIT s_ed_h_ac
.me_c8:
    ECHO_LIT s_ec_mtd
    test r12, r12
    jz .me_rc
    ECHO_LIT s_ec_mdl1
    mov rdi, r15
    call adm_echo_int
    ECHO_LIT s_ed_sc_del2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ed_sc_del3
    mov rdi, r13
    lea rsi, [s_ed_k_c_author_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_ed_tr_DelCommConf2]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ec_mdl2
    ECHO_E s_ed_tr_Delete
    ECHO_LIT s_ed_h_ac
.me_rc:
    ECHO_LIT s_ec_mrc
    jmp .me_loop

.me_foot:
    ECHO_LIT s_ec_mfoot1
    ECHO_E s_ed_tr_InvertSel
    ECHO_LIT s_ec_mfoot2
    ECHO_E s_ed_tr_DelChecked
    ECHO_LIT s_ec_mfoot3
    ECHO_E s_ed_tr_DelPermConf
    ECHO_LIT s_ec_mfoot4
    jmp .ec_end

.me_none:
    ECHO_LIT s_ec_me_noc1
    ECHO_E s_ed_tr_NoResults
    ECHO_LIT s_ec_me_noc2

.ec_end:
    ECHO_LIT s_ed_h_divc_nl
    call wp_admin_footer
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/moderation.php:1
; void wp_admin_moderation_handler(void) — PATCHED CSRF + XSS
; ============================================================================
global wp_admin_moderation_handler
wp_admin_moderation_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48

    call wp_admin_boot
    lea rdi, [s_ed_tr_ModComm]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_ed_edit_php]
    mov [g_parent_file], rax

    lea rdi, [s_ed_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_ed_update]
    call str_eq
    test rax, rax
    jz .mo_default

    ; --- case 'update' ---
    call check_admin_referer
    cmp qword [g_user_level], 3
    jge .mo_lvl_ok
    lea rdi, [s_ed_tr_ModDeny]
    call adm_die_tr
.mo_lvl_ok:
    mov qword [rsp + 0], 0      ; item_ignored
    mov qword [rsp + 8], 0      ; item_deleted
    mov qword [rsp + 16], 0     ; item_approved
    mov qword [rsp + 24], 0     ; item_spam
    lea rdi, [s_ed_k_feelinglucky_bytes]
    call adm_req_str
    mov rax, [rax + STR_LEN]
    mov [rsp + 32], rax         ; feelinglucky bool

    mov rdi, [g_POST]
    lea rsi, [s_ed_k_comment_bytes]
    call arr_get_cstr
    test rax, rax
    jz .mo_redir
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .mo_redir
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_iter_reset
.mo_uloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .mo_redir
    mov r12, rax
    cmp qword [r12 + ENTRY_KEY_IS_INT], 0
    jne .mo_ki
    mov rdi, [r12 + ENTRY_KEY_STR]
    mov rsi, 10
    call str_intval
    mov r13, rax
    jmp .mo_val
.mo_ki:
    mov r13, [r12 + ENTRY_KEY_INT]
.mo_val:
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_str
    mov r14, rax                ; value

    cmp qword [rsp + 32], 0
    je .mo_sw
    mov rdi, r14
    lea rsi, [s_ed_later]
    call str_eq
    test rax, rax
    jz .mo_sw
    lea r14, [s_ed_delete]
.mo_sw:
    mov rdi, r14
    lea rsi, [s_ed_later]
    call str_eq
    test rax, rax
    jz .mo_s_del
    inc qword [rsp + 0]
    jmp .mo_uloop
.mo_s_del:
    mov rdi, r14
    lea rsi, [s_ed_delete]
    call str_eq
    test rax, rax
    jz .mo_s_spm
    mov rdi, r13
    lea rsi, [s_ed_delete]
    call wp_set_comment_status
    inc qword [rsp + 8]
    jmp .mo_uloop
.mo_s_spm:
    mov rdi, r14
    lea rsi, [s_ed_spam]
    call str_eq
    test rax, rax
    jz .mo_s_app
    mov rdi, r13
    lea rsi, [s_ed_spam]
    call wp_set_comment_status
    inc qword [rsp + 24]
    jmp .mo_uloop
.mo_s_app:
    mov rdi, r14
    lea rsi, [s_ed_approve]
    call str_eq
    test rax, rax
    jz .mo_uloop
    mov rdi, r13
    lea rsi, [s_ed_approve]
    call wp_set_comment_status
    lea rdi, [s_ed_k_c_notify_bytes]
    call adm_opt_int
    test rax, rax
    jz .mo_app_inc
    mov rdi, r13
    xor esi, esi
    call wp_notify_postauthor
.mo_app_inc:
    inc qword [rsp + 16]
    jmp .mo_uloop

.mo_redir:
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_mo_loc1
    BUF_I64 r12, [rsp + 0]
    BUF_LIT r12, s_mo_loc2
    BUF_I64 r12, [rsp + 8]
    BUF_LIT r12, s_mo_loc3
    BUF_I64 r12, [rsp + 16]
    BUF_LIT r12, s_mo_loc4
    BUF_I64 r12, [rsp + 24]
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    call adm_header_loc

; --- default ---
.mo_default:
    call wp_admin_header

    ; Status notice if deleted/approved/ignored present
    mov rdi, [g_GET]
    lea rsi, [s_ed_deleted_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .mo_banner
    mov rdi, [g_GET]
    lea rsi, [s_ed_approved_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .mo_banner
    mov rdi, [g_GET]
    lea rsi, [s_ed_k_ignored_bytes]
    call adm_arr_isset
    test rax, rax
    jz .mo_wrap

.mo_banner:
    ECHO_LIT s_mo_upd1
    lea rdi, [s_ed_approved_bytes]
    call adm_get_int
    test rax, rax
    jz .b_del
    cmp rax, 1
    jne .b_napp
    ECHO_E s_ed_tr_1app
    ECHO_LIT s_mo_nl
    jmp .b_del
.b_napp:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ed_tr_Napp]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_mo_nl
.b_del:
    lea rdi, [s_ed_deleted_bytes]
    call adm_get_int
    test rax, rax
    jz .b_spm
    cmp rax, 1
    jne .b_ndel
    ECHO_E s_ed_tr_1del
    ECHO_LIT s_mo_nl
    jmp .b_spm
.b_ndel:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ed_tr_Ndel]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_mo_nl
.b_spm:
    lea rdi, [s_ed_spam_bytes]
    call adm_get_int
    test rax, rax
    jz .b_ign
    cmp rax, 1
    jne .b_nspm
    ECHO_E s_ed_tr_1spm
    ECHO_LIT s_mo_nl
    jmp .b_ign
.b_nspm:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ed_tr_Nspm]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_mo_nl
.b_ign:
    lea rdi, [s_ed_k_ignored_bytes]
    call adm_get_int
    test rax, rax
    jz .b_end
    cmp rax, 1
    jne .b_nign
    ECHO_E s_ed_tr_1ign
    ECHO_LIT s_mo_nl
    jmp .b_end
.b_nign:
    mov rdi, rax
    call str_from_i64
    push rax
    lea rdi, [s_ed_tr_Nign]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_mo_nl
.b_end:
    ECHO_LIT s_mo_upd2

.mo_wrap:
    ECHO_LIT s_mo_h_wrap
    xor ebx, ebx
    cmp qword [g_user_level], 3
    jle .mo_none
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_ed_sql_cs1
    BUF_STR r12, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT r12, s_ed_sql_mod2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .mo_none
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .mo_none

    ECHO_LIT s_mo_f1
    ECHO_E s_ed_tr_ModQueue
    ECHO_LIT s_mo_f2

    xor r12d, r12d
    mov rdi, rbx
    call arr_iter_reset
.mo_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .mo_sub
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    mov [g_comment], r13
    inc r12
    mov rdi, r13
    lea rsi, [s_ed_k_c_ID_bytes]
    call adm_arr_int
    mov r14, rax
    mov rdi, r13
    lea rsi, [s_ed_k_c_post_ID_bytes]
    call adm_arr_int
    mov r15, rax

    ECHO_LIT s_mo_li1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_li2
    test r12, 1
    jz .mo_noalt
    ECHO_LIT s_ed_cls_alt
.mo_noalt:
    ECHO_LIT s_mo_li3
    ECHO_E s_ed_tr_NameC
    ECHO_LIT s_ec_st_c
    call comment_author_link
    ECHO_LIT s_ed_sp

    mov rdi, r13
    lea rsi, [s_ed_k_c_email_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .mo_ip
    ECHO_LIT s_ec_bar_st
    ECHO_E s_ed_tr_EmailC
    ECHO_LIT s_ec_st_c
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_email_link
    ECHO_LIT s_ed_sp
    ECHO_LIT s_ec_em_bar
    ECHO_E s_ed_tr_URIC
    ECHO_LIT s_ec_st_c
    xor edi, edi
    xor esi, esi
    xor edx, edx
    call comment_author_url_link
    ECHO_LIT s_ed_sp
.mo_ip:
    ECHO_LIT s_ec_bar_st
    ECHO_E s_ed_tr_IPC
    ECHO_LIT s_ec_st_c
    ECHO_LIT s_ec_ip_a
    call comment_author_IP
    ECHO_LIT s_ed_sc_ed2
    call comment_author_IP
    ECHO_LIT s_mo_ip_c
    call comment_text

    ECHO_LIT s_mo_act1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_Edit
    ECHO_LIT s_mo_act2
    ECHO_LIT s_mo_act3
    mov rdi, r15
    call get_permalink
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ed_sc_ed2
    ECHO_E s_ed_tr_ViewPost
    ECHO_LIT s_mo_act4
    mov rdi, r15
    call adm_echo_int
    ECHO_LIT s_ed_sc_del2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_ed_sc_del3
    mov rdi, r13
    lea rsi, [s_ed_k_c_author_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_ed_tr_DelCommConf2]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_ed_sc_del4
    ECHO_E s_ed_tr_DelJust
    ECHO_LIT s_mo_act5
    ECHO_E s_ed_tr_BulkAct

    ; Approve radio
    ECHO_LIT s_mo_r1_first
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_app1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_app2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_app3
    ECHO_E s_ed_tr_Approve
    ECHO_LIT s_mo_lblc

    ; Spam radio
    ECHO_LIT s_mo_r1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_app1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_spm2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_spm3
    ECHO_E s_ed_tr_Spam
    ECHO_LIT s_mo_lblc

    ; Delete radio
    ECHO_LIT s_mo_r1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_app1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_del2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_del3
    ECHO_E s_ed_tr_Delete
    ECHO_LIT s_mo_lblc

    ; Defer radio
    ECHO_LIT s_mo_r1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_app1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_def2
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_mo_r_def3
    ECHO_E s_ed_tr_Defer
    ECHO_LIT s_mo_lblc
    ECHO_LIT s_mo_lic
    jmp .mo_loop

.mo_sub:
    ECHO_LIT s_mo_sub1
    ECHO_E s_ed_tr_ModBtn
    ECHO_LIT s_mo_sub2
    ECHO_E s_ed_tr_MarkApp
    ECHO_LIT s_mo_js2
    ECHO_E s_ed_tr_MarkSpm
    ECHO_LIT s_mo_js3
    ECHO_E s_ed_tr_MarkDel
    ECHO_LIT s_mo_js4
    ECHO_E s_ed_tr_MarkDef
    ECHO_LIT s_mo_js5
    ECHO_E s_ed_tr_LuckyLbl
    ECHO_LIT s_mo_sub3
    jmp .mo_end

.mo_none:
    ECHO_E s_ed_tr_NoModComms
    ECHO_LIT s_mo_nl2
.mo_end:
    ECHO_LIT s_ed_h_divc_nl
    call wp_admin_footer
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
