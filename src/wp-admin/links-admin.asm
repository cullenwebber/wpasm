; ============================================================================
; src/wp-admin/links-admin.asm — Links Manager, Add, Categories, OPML Import
; Ported from reference/wp-patched/wp-admin/{link-manager,link-add,
;   link-categories,link-import,link-parse-opml,update-links}.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_LINKS
%include "admin_internal.inc"

section .bss
align 8
g_lnk_rel:      resq 1          ; Str* for xfn_check

section .rodata
DEFSTR s_lk_mgr_php,        "link-manager.php"
DEFSTR s_lk_cats_php,       "link-categories.php"
DEFSTR s_lk_add_ok,         "link-add.php?added=true"
DEFSTR s_lk_empty,          ""
DEFSTR s_lk_sp,             " "
DEFSTR s_lk_comma,          ","
DEFSTR s_lk_nl,             10
DEFSTR s_lk_All,            "All"
DEFSTR s_lk_Y,              "Y"
DEFSTR s_lk_N,              "N"
DEFSTR s_lk_http_pfx,       "http://"
DEFSTR s_lk_re_proto,       "/^(https?|ftps?|mailto|news|gopher):/is"
DEFSTR s_lk_re_ws,          "/\s+/"
DEFSTR s_lk_chk_attr,       ' checked="checked"'
DEFSTR s_lk_chk_dq_nosp,    'checked="checked"'
DEFSTR s_lk_chk_sq_nosp,    "checked='checked'"
DEFSTR s_lk_sel_sq,         " selected='selected'"
DEFSTR s_lk_sel_dq,         'selected="selected"'
DEFSTR s_lk_qmark,          "?"
DEFSTR s_lk_q_added,        "?added=true"
DEFSTR s_lk_a_added,        "&added=true"
DEFSTR s_lk_k_http_ref,     "HTTP_REFERER"
DEFSTR s_lk_cls_alt,        ' class="alternate"'
DEFSTR s_lk_cook_cat_pfx,   "links_show_cat_id_"
DEFSTR s_lk_cook_ord_pfx,   "links_show_order_"
DEFSTR s_lk_ord_name,       "order_name"
DEFSTR s_lk_ord_id,         "order_id"
DEFSTR s_lk_ord_url,        "order_url"
DEFSTR s_lk_ord_desc,       "order_desc"
DEFSTR s_lk_ord_owner,      "order_owner"
DEFSTR s_lk_ord_rating,     "order_rating"
DEFSTR s_lk_col_name,       "name"
DEFSTR s_lk_col_id,         "id"
DEFSTR s_lk_col_url,        "url"
DEFSTR s_lk_col_desc,       "description"
DEFSTR s_lk_col_owner,      "owner"
DEFSTR s_lk_col_rating,     "rating"
DEFSTR s_lk_col_updated,    "updated"
DEFSTR s_lk_col_rand,       "rand"
DEFSTR s_lk_col_length,     "length"
DEFSTR s_lk_blank,          "_blank"
DEFSTR s_lk_top,            "_top"
DEFSTR s_lk_OUTLINE,        "OUTLINE"
DEFSTR s_lk_URL,            "URL"
DEFSTR s_lk_HTMLURL,        "HTMLURL"
DEFSTR s_lk_TEXT,           "TEXT"
DEFSTR s_lk_TITLE,          "TITLE"
DEFSTR s_lk_TARGET,         "TARGET"
DEFSTR s_lk_DESCRIPTION,    "DESCRIPTION"
DEFSTR s_lk_XMLURL,         "XMLURL"
DEFSTR s_lk_Last,           "Last"
DEFSTR s_lk_http4,          "http"
DEFSTR s_lk_pingo_url,      "http://api.pingomatic.com/updated-batch/"

; Actions
DEFSTR s_lk_act_assign,     "assign"
DEFSTR s_lk_act_vis,        "visibility"
DEFSTR s_lk_act_move,       "move"
DEFSTR s_lk_act_Add,        "Add"
DEFSTR s_lk_act_editlink,   "editlink"
DEFSTR s_lk_act_Delete,     "Delete"
DEFSTR s_lk_act_linkedit,   "linkedit"
DEFSTR s_lk_act_Show,       "Show"
DEFSTR s_lk_act_popup,      "popup"
DEFSTR s_lk_act_addcat,     "addcat"
DEFSTR s_lk_act_Edit,       "Edit"
DEFSTR s_lk_act_editedcat,  "editedcat"

; XFN words
DEFSTR s_xfn_identity,      "identity"
DEFSTR s_xfn_me,            "me"
DEFSTR s_xfn_friendship,    "friendship"
DEFSTR s_xfn_contact,       "contact"
DEFSTR s_xfn_acquaintance,  "acquaintance"
DEFSTR s_xfn_friend,        "friend"
DEFSTR s_xfn_physical,      "physical"
DEFSTR s_xfn_met,           "met"
DEFSTR s_xfn_professional,  "professional"
DEFSTR s_xfn_coworker,      "co-worker"
DEFSTR s_xfn_colleague,     "colleague"
DEFSTR s_xfn_geographical,  "geographical"
DEFSTR s_xfn_coresident,    "co-resident"
DEFSTR s_xfn_neighbor,      "neighbor"
DEFSTR s_xfn_family,        "family"
DEFSTR s_xfn_child,         "child"
DEFSTR s_xfn_kin,           "kin"
DEFSTR s_xfn_parent,        "parent"
DEFSTR s_xfn_sibling,       "sibling"
DEFSTR s_xfn_spouse,        "spouse"
DEFSTR s_xfn_romantic,      "romantic"
DEFSTR s_xfn_muse,          "muse"
DEFSTR s_xfn_crush,         "crush"
DEFSTR s_xfn_date,          "date"
DEFSTR s_xfn_sweetheart,    "sweetheart"

; Keys
DEFSTR s_lk_k_action,       "action"
DEFSTR s_lk_k_cat_id,       "cat_id"
DEFSTR s_lk_k_cat_name,     "cat_name"
DEFSTR s_lk_k_auto_toggle,  "auto_toggle"
DEFSTR s_lk_k_linkurl,      "linkurl"
DEFSTR s_lk_k_name,         "name"
DEFSTR s_lk_k_image,        "image"
DEFSTR s_lk_k_description,  "description"
DEFSTR s_lk_k_visible,      "visible"
DEFSTR s_lk_k_target,       "target"
DEFSTR s_lk_k_category,     "category"
DEFSTR s_lk_k_link_id,      "link_id"
DEFSTR s_lk_k_submit,       "submit"
DEFSTR s_lk_k_order_by,     "order_by"
DEFSTR s_lk_k_rating,       "rating"
DEFSTR s_lk_k_rel,          "rel"
DEFSTR s_lk_k_notes,        "notes"
DEFSTR s_lk_k_rss_uri,      "rss_uri"
DEFSTR s_lk_k_linkcheck,    "linkcheck"
DEFSTR s_lk_k_newowner,     "newowner"
DEFSTR s_lk_k_assign,       "assign"
DEFSTR s_lk_k_visibility,   "visibility"
DEFSTR s_lk_k_move,         "move"
DEFSTR s_lk_k_added,        "added"
DEFSTR s_lk_k_link_url,     "link_url"
DEFSTR s_lk_k_link_name,    "link_name"
DEFSTR s_lk_k_link_image,   "link_image"
DEFSTR s_lk_k_link_target,  "link_target"
DEFSTR s_lk_k_link_cat,     "link_category"
DEFSTR s_lk_k_link_desc,    "link_description"
DEFSTR s_lk_k_link_vis,     "link_visible"
DEFSTR s_lk_k_link_rating,  "link_rating"
DEFSTR s_lk_k_link_rel,     "link_rel"
DEFSTR s_lk_k_link_notes,   "link_notes"
DEFSTR s_lk_k_link_rss,     "link_rss"
DEFSTR s_lk_k_user_level,   "user_level"
DEFSTR s_lk_k_user_login,   "user_login"
DEFSTR s_lk_k_ID,           "ID"
DEFSTR s_lk_k_show_images,  "show_images"
DEFSTR s_lk_k_show_desc,    "show_description"
DEFSTR s_lk_k_show_rating,  "show_rating"
DEFSTR s_lk_k_show_updated, "show_updated"
DEFSTR s_lk_k_sort_order,   "sort_order"
DEFSTR s_lk_k_sort_desc,    "sort_desc"
DEFSTR s_lk_k_txt_before,   "text_before_link"
DEFSTR s_lk_k_txt_after,    "text_after_link"
DEFSTR s_lk_k_txt_all,      "text_after_all"
DEFSTR s_lk_k_list_limit,   "list_limit"
DEFSTR s_lk_k_step,         "step"
DEFSTR s_lk_k_opml_url,     "opml_url"
DEFSTR s_lk_k_userfile,     "userfile"
DEFSTR s_lk_k_content,      "content"
DEFSTR s_lk_k_tmp_name,     "tmp_name"
DEFSTR s_lk_k_use_lu,       "use_linksupdate"
DEFSTR s_lk_k_siteurl,      "siteurl"
DEFSTR s_lk_k_names,        "names"
DEFSTR s_lk_k_urls,         "urls"
DEFSTR s_lk_k_targets,      "targets"
DEFSTR s_lk_k_descs,        "descriptions"
DEFSTR s_lk_k_feeds,        "feeds"

; Translatable strings
DEFSTR s_lk_tr_ManageLinks, "Manage Links"
DEFSTR s_lk_tr_AddLink,     "Add Link"
DEFSTR s_lk_tr_LinkCats,    "Link Categories"
DEFSTR s_lk_tr_ImpBlogroll, "Import Blogroll"
DEFSTR s_lk_tr_cheat,       "Cheatin' uh ?"
DEFSTR s_lk_tr_cheat2,      "Cheatin&#8217; uh?"
DEFSTR s_lk_tr_noperm,      "You do not have sufficient permissions to edit the links for this blog."
DEFSTR s_lk_tr_noperm_c,    "You have do not have sufficient permissions to edit the link categories for this blog. :)"
DEFSTR s_lk_tr_notfound,    "Link not found."
DEFSTR s_lk_tr_cantdelc,    "Can't delete the <strong>%s</strong> link category: this is the default one"
DEFSTR s_lk_tr_EditLinkH,   "Edit a link:"
DEFSTR s_lk_tr_AddLinkH,    "<strong>Add</strong> a link:"
DEFSTR s_lk_tr_LinkAdded,   "Link added."
DEFSTR s_lk_tr_Basics,      "Basics"
DEFSTR s_lk_tr_URIC,        "URI:"
DEFSTR s_lk_tr_LinkNameC,   "Link Name:"
DEFSTR s_lk_tr_ShortDescC,  "Short description:"
DEFSTR s_lk_tr_CatC,        "Category:"
DEFSTR s_lk_tr_SaveChg,     "Save Changes &raquo;"
DEFSTR s_lk_tr_AddLinkBtn,  "Add Link &raquo;"
DEFSTR s_lk_tr_XFNLeg,      "Link Relationship (XFN)"
DEFSTR s_lk_tr_relC,        "rel:"
DEFSTR s_lk_tr_XFNCre,      '<a href="http://gmpg.org/xfn/">XFN</a> Creator:'
DEFSTR s_lk_tr_mine,        "another web address of mine"
DEFSTR s_lk_tr_none,        "none"
DEFSTR s_lk_tr_Advanced,    "Advanced"
DEFSTR s_lk_tr_ImgURIC,     "Image URI:"
DEFSTR s_lk_tr_RSSURIC,     "RSS URI:"
DEFSTR s_lk_tr_NotesC,      "Notes:"
DEFSTR s_lk_tr_RatingC,     "Rating:"
DEFSTR s_lk_tr_RatingHint,  "(Leave at 0 for no rating.)"
DEFSTR s_lk_tr_Target,      "Target"
DEFSTR s_lk_tr_TargetNote,  "(Note that the <code>target</code> attribute is illegal in XHTML 1.1 and 1.0 Strict.)"
DEFSTR s_lk_tr_VisibleC,    "Visible:"
DEFSTR s_lk_tr_Yes,         "Yes"
DEFSTR s_lk_tr_No,          "No"
DEFSTR s_lk_tr_ShowInCat,   "<strong>Show</strong> links in category:"
DEFSTR s_lk_tr_OrderBy,     "<strong>Order</strong> by:"
DEFSTR s_lk_tr_All,         "All"
DEFSTR s_lk_tr_LinkID,      "Link ID"
DEFSTR s_lk_tr_Name,        "Name"
DEFSTR s_lk_tr_URI,         "URI"
DEFSTR s_lk_tr_Description, "Description"
DEFSTR s_lk_tr_Owner,       "Owner"
DEFSTR s_lk_tr_Rating,      "Rating"
DEFSTR s_lk_tr_Show,        "Show"
DEFSTR s_lk_tr_Category,    "Category"
DEFSTR s_lk_tr_rel,         "rel"
DEFSTR s_lk_tr_Image,       "Image"
DEFSTR s_lk_tr_Visible,     "Visible"
DEFSTR s_lk_tr_Action,      "Action"
DEFSTR s_lk_tr_DescFmt,     "Description: %s"
DEFSTR s_lk_tr_VisitFmt,    "Visit %s"
DEFSTR s_lk_tr_Edit,        "Edit"
DEFSTR s_lk_tr_Delete,      "Delete"
DEFSTR s_lk_tr_DelLnkConf,  "You are about to delete this link.\n  \'Cancel\' to stop, \'OK\' to delete."
DEFSTR s_lk_tr_MgmtMult,    "Manage Multiple Links:"
DEFSTR s_lk_tr_UseChks,     "Use the checkboxes on the right to select multiple links and choose an action below:"
DEFSTR s_lk_tr_AssignOwn,   "Assign ownership to:"
DEFSTR s_lk_tr_Go,          "Go"
DEFSTR s_lk_tr_ToggleVis,   "Toggle Visibility"
DEFSTR s_lk_tr_MoveCat,     "Move to category:"
DEFSTR s_lk_tr_ToggleChks,  "Toggle Checkboxes"
DEFSTR s_lk_tr_LinkThis,    '<p>You can drag <a href="%s" title="Link add bookmarklet">Link This</a> to your toolbar and when you click it a window will pop up that will allow you to add whatever site you&#8217;re on to your links! Right now this only works on Mozilla or Netscape, but we&#8217;re working on it.</p>'
DEFSTR s_lk_tr_EditCatFmt,  "Edit &#8220%s&#8221; Category"
DEFSTR s_lk_tr_CatOpts,     "Category Options"
DEFSTR s_lk_tr_NameC,       "Name:"
DEFSTR s_lk_tr_ShowC,       "Show:"
DEFSTR s_lk_tr_ShownTitle,  "(shown in <code>title</code> regardless)"
DEFSTR s_lk_tr_SortOrdC,    "Sort order:"
DEFSTR s_lk_tr_Id,          "Id"
DEFSTR s_lk_tr_URL,         "URL"
DEFSTR s_lk_tr_Updated,     "Updated"
DEFSTR s_lk_tr_Random,      "Random"
DEFSTR s_lk_tr_NameLen,     "Name Length"
DEFSTR s_lk_tr_Desc,        "Descending"
DEFSTR s_lk_tr_LimitC,      "Limit:"
DEFSTR s_lk_tr_LimitHint,   "(Leave empty for no limit to number of links shown)"
DEFSTR s_lk_tr_ToggleC,     "Toggle:"
DEFSTR s_lk_tr_AutoTogLbl,  "When new link is added toggle all others to be invisible"
DEFSTR s_lk_tr_Formatting,  "Formatting"
DEFSTR s_lk_tr_BefLink,     "Before Link:"
DEFSTR s_lk_tr_BetwLink,    "Between Link and Description:"
DEFSTR s_lk_tr_AftLink,     "After Link:"
DEFSTR s_lk_tr_SaveCatBtn,  "Save Category Settings &raquo;"
DEFSTR s_lk_tr_LinkCatsC,   "Link Categories:"
DEFSTR s_lk_tr_ID,          "ID"
DEFSTR s_lk_tr_ToggleQ,     "Toggle?"
DEFSTR s_lk_tr_SortOrd,     "Sort Order"
DEFSTR s_lk_tr_DescQ,       "Desc?"
DEFSTR s_lk_tr_Limit,       "Limit"
DEFSTR s_lk_tr_Images,      "Images"
DEFSTR s_lk_tr_Before,      "Before"
DEFSTR s_lk_tr_Between,     "Between"
DEFSTR s_lk_tr_After,       "After"
DEFSTR s_lk_tr_DelCatConf,  "You are about to delete this category.\n  \'Cancel\' to stop, \'OK\' to delete."
DEFSTR s_lk_tr_CatDefHint,  "These are the defaults for when you call a link category with no additional arguments. All of these settings may be overwritten."
DEFSTR s_lk_tr_AddLCatH,    "Add a Link Category:"
DEFSTR s_lk_tr_AddCatBtn,   "Add Category &raquo;"
DEFSTR s_lk_tr_NoteC,       "Note:"
DEFSTR s_lk_tr_NoteBody,    "<p>Deleting a link category does not delete links from that category.<br />It will just set them back to the default category <b>%s</b>."
DEFSTR s_lk_tr_ImpHead,     "Import your blogroll from another system"
DEFSTR s_lk_tr_ImpStep1,    'Go to <a href="http://www.blogrolling.com">Blogrolling.com</a> and sign in. Once you&#8217;ve done that, click on <strong>Get Code</strong>, and then look for the <strong><abbr title="Outline Processor Markup Language">OPML</abbr> code</strong>'
DEFSTR s_lk_tr_ImpStep2,    'Or go to <a href="http://blo.gs">Blo.gs</a> and sign in. Once you&#8217;ve done that in the ', 39, 'Welcome Back', 39, ' box on the right, click on <strong>share</strong>, and then look for the <strong><abbr title="Outline Processor Markup Language">OPML</abbr> link</strong> (favorites.opml).'
DEFSTR s_lk_tr_ImpStep3,    "Select that text and copy it or copy the link/shortcut into the box below."
DEFSTR s_lk_tr_YourOPML,    "Your OPML URL:"
DEFSTR s_lk_tr_ImpOrUp,     "<strong>or</strong> you can upload an OPML file from your desktop aggregator:"
DEFSTR s_lk_tr_UpFile,      "Upload this file:"
DEFSTR s_lk_tr_SelCat,      "Now select a category you want to put these links in."
DEFSTR s_lk_tr_ImportBtn,   "Import!"
DEFSTR s_lk_tr_Importing,   "Importing..."
DEFSTR s_lk_tr_UpErr,       "Upload error"
DEFSTR s_lk_tr_InsFmt,      "<p>Inserted <strong>%s</strong></p>"
DEFSTR s_lk_tr_DoneFmt,     'Inserted %1$d links into category %2$s. All done! Go <a href="%3$s">manage those links</a>.'
DEFSTR s_lk_tr_NeedOPML,    "You need to supply your OPML url. Press back on your browser and try again"
DEFSTR s_lk_feat_dis,       "Feature disabled."
DEFSTR s_lk_no_links,       "No links"

; SQL fragments
DEFSTR s_lk_sql_cats1,      "SELECT cat_id, cat_name, auto_toggle FROM "
DEFSTR s_lk_sql_cats2,      " ORDER BY cat_id"
DEFSTR s_lk_sql_atog1,      "SELECT auto_toggle FROM "
DEFSTR s_lk_sql_atog2,      " WHERE cat_id = "
DEFSTR s_lk_sql_ass1,       "SELECT link_id, link_owner, user_level FROM "
DEFSTR s_lk_sql_ass2,       " LEFT JOIN "
DEFSTR s_lk_sql_ass3,       " ON link_owner = ID WHERE link_id in ("
DEFSTR s_lk_sql_rp,         ")"
DEFSTR s_lk_sql_upd1,       "UPDATE "
DEFSTR s_lk_sql_uown2,      " SET link_owner='"
DEFSTR s_lk_sql_in,         "' WHERE link_id IN ("
DEFSTR s_lk_sql_vis1,       "SELECT link_id, link_visible FROM "
DEFSTR s_lk_sql_vis2,       " WHERE link_id in ("
DEFSTR s_lk_sql_voff,       " SET link_visible='N' WHERE link_id IN ("
DEFSTR s_lk_sql_von,        " SET link_visible='Y' WHERE link_id IN ("
DEFSTR s_lk_sql_mov,        " SET link_category='"
DEFSTR s_lk_sql_at_off,     " SET link_visible = 'N' WHERE link_category = "
DEFSTR s_lk_sql_ins1,       "INSERT INTO "
DEFSTR s_lk_sql_ins2,       " (link_url, link_name, link_image, link_target, link_category, link_description, link_visible, link_owner, link_rating, link_rel, link_notes, link_rss) VALUES('"
DEFSTR s_lk_sql_sep,        "', '"
DEFSTR s_lk_sql_ins_num1,   "', "
DEFSTR s_lk_sql_ins_num2,   ", '"
DEFSTR s_lk_sql_ins_end,    "')"
DEFSTR s_lk_sql_ulnk2,      " SET link_url='"
DEFSTR s_lk_sql_ulnk3,      "', link_name='"
DEFSTR s_lk_sql_ulnk4,      "', link_image='"
DEFSTR s_lk_sql_ulnk5,      "', link_target='"
DEFSTR s_lk_sql_ulnk6,      "', link_category="
DEFSTR s_lk_sql_ulnk7,      ", link_visible='"
DEFSTR s_lk_sql_ulnk8,      "', link_description='"
DEFSTR s_lk_sql_ulnk9,      "', link_rating="
DEFSTR s_lk_sql_ulnk10,     ", link_rel='"
DEFSTR s_lk_sql_ulnk11,     "', link_notes='"
DEFSTR s_lk_sql_ulnk12,     "', link_rss = '"
DEFSTR s_lk_sql_ulnk13,     "' WHERE link_id="
DEFSTR s_lk_sql_del1,       "DELETE FROM "
DEFSTR s_lk_sql_del_lid,    " WHERE link_id = "
DEFSTR s_lk_sql_sel_l1,     "SELECT * FROM "
DEFSTR s_lk_sql_list1,      "SELECT link_url, link_name, link_image, link_description, link_visible, link_category AS cat_id, cat_name AS category, "
DEFSTR s_lk_sql_list2,      ".user_login, link_id, link_rating, link_rel, "
DEFSTR s_lk_sql_list3,      ".user_level FROM "
DEFSTR s_lk_sql_list4,      " LEFT JOIN "
DEFSTR s_lk_sql_list5,      " ON "
DEFSTR s_lk_sql_list6,      ".link_category = "
DEFSTR s_lk_sql_list7,      ".cat_id LEFT JOIN "
DEFSTR s_lk_sql_list8,      " ON "
DEFSTR s_lk_sql_list9,      ".ID = "
DEFSTR s_lk_sql_list10,     ".link_owner "
DEFSTR s_lk_sql_list_w,     " WHERE link_category = "
DEFSTR s_lk_sql_list_o,     " ORDER BY link_"
DEFSTR s_lk_sql_usrs1,      "SELECT ID, user_login FROM "
DEFSTR s_lk_sql_usrs2,      " WHERE user_level > 0 ORDER BY ID"
DEFSTR s_lk_sql_lc_ins2,    " (cat_id, cat_name, auto_toggle, show_images, show_description, show_rating, show_updated, sort_order, sort_desc, text_before_link, text_after_link, text_after_all, list_limit) VALUES ('0', '"
DEFSTR s_lk_sql_lc_del2,    " WHERE cat_id='"
DEFSTR s_lk_sql_sq,         "'"
DEFSTR s_lk_sql_lc_mov2,    " SET link_category=1 WHERE link_category='"
DEFSTR s_lk_sql_lc_sel1,    "SELECT cat_id, cat_name, auto_toggle, show_images, show_description, show_rating, show_updated, sort_order, sort_desc, text_before_link, text_after_link, text_after_all, list_limit FROM "
DEFSTR s_lk_sql_lc_sel_w,   " WHERE cat_id="
DEFSTR s_lk_sql_lc_upd2,    " SET cat_name='"
DEFSTR s_lk_sql_lc_upd3,    "', auto_toggle='"
DEFSTR s_lk_sql_lc_upd4,    "', show_images='"
DEFSTR s_lk_sql_lc_upd5,    "', show_description='"
DEFSTR s_lk_sql_lc_upd6,    "', show_rating='"
DEFSTR s_lk_sql_lc_upd7,    "', show_updated='"
DEFSTR s_lk_sql_lc_upd8,    "', sort_order='"
DEFSTR s_lk_sql_lc_upd9,    "', sort_desc='"
DEFSTR s_lk_sql_lc_upd10,   "', text_before_link='"
DEFSTR s_lk_sql_lc_upd11,   "', text_after_link='"
DEFSTR s_lk_sql_lc_upd12,   "', text_after_all='"
DEFSTR s_lk_sql_lc_upd13,   "', list_limit="
DEFSTR s_lk_sql_lc_upd14,   " WHERE cat_id="
DEFSTR s_lk_sql_opml_ins2,  " (link_url, link_name, link_target, link_category, link_description, link_owner, link_rss) VALUES('"
DEFSTR s_lk_sql_opml_t,     "', '', "
DEFSTR s_lk_sql_uris1,      "SELECT link_url FROM "

; HTML fragments — shared dropdown & forms
DEFSTR s_lk_dd1,            10, "<select name='"
DEFSTR s_lk_dd2,            "' size='1'>", 10
DEFSTR s_lk_dd_o1,          9, "<option value='"
DEFSTR s_lk_dd_o2,          "'"
DEFSTR s_lk_dd_gt,          ">"
DEFSTR s_lk_dd_col,         ": "
DEFSTR s_lk_dd_col_sp,      " : "
DEFSTR s_lk_dd_at,          " (auto toggle)"
DEFSTR s_lk_dd_oc,          "</option>", 10, 10
DEFSTR s_lk_dd_oc1,         "</option>", 10
DEFSTR s_lk_dd3,            "</select>", 10

; HTML fragments — link-manager.php
DEFSTR s_lm_js,             '<script type="text/javascript">', 10, "<!--", 10, "function checkAll(form)", 10, "{", 10, 9, "for (i = 0, n = form.elements.length; i < n; i++) {", 10, 9, 9, 'if(form.elements[i].type == "checkbox") {', 10, 9, 9, 9, "if(form.elements[i].checked == true)", 10, 9, 9, 9, 9, "form.elements[i].checked = false;", 10, 9, 9, 9, "else", 10, 9, 9, 9, 9, "form.elements[i].checked = true;", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, "//-->", 10, "</script>", 10, 10, '<div class="wrap">', 10, '    <form name="cats" method="post" action="">', 10, '    <table width="75%" cellpadding="3" cellspacing="3">', 10, "      <tr>", 10, "        <td>", 10, "        "
DEFSTR s_lm_f1,             "<br />", 10, "        </td>", 10, "        <td>", 10, "          "
DEFSTR s_lm_f2,             "        </td>", 10, 9, 9, "<td>&nbsp;</td>", 10, "      </tr>", 10, "      <tr>", 10, "        <td>", 10, '        <select name="cat_id">', 10, '          <option value="All"'
DEFSTR s_lm_f3,             "> "
DEFSTR s_lm_f4,             "</option>", 10
DEFSTR s_lm_f_o1,           '          <option value="'
DEFSTR s_lm_uo_o1,          '            <option value="'
DEFSTR s_li_opt1,           '    <option value="'
DEFSTR s_lm_f_o2,           '"'
DEFSTR s_lm_f5,             '        </select>', 10, '        </td>', 10, '        <td>', 10, '          <select name="order_by">', 10
DEFSTR s_lm_ob1,            '            <option value="order_id"     '
DEFSTR s_lm_ob2,            '            <option value="order_name"   '
DEFSTR s_lm_ob3,            '            <option value="order_url"    '
DEFSTR s_lm_ob4,            '            <option value="order_desc"   '
DEFSTR s_lm_ob5,            '            <option value="order_owner"  '
DEFSTR s_lm_ob6,            '            <option value="order_rating" '
DEFSTR s_lm_f6,             '          </select>', 10, '        </td>', 10, '        <td>', 10, '          <input type="submit" name="action" value="'
DEFSTR s_lm_f7,             '" />', 10, '        </td>', 10, '      </tr>', 10, '    </table>', 10, '    </form>', 10, 10, '</div>', 10, 10, '<form name="links" id="links" method="post" action="">', 10, '<div class="wrap">', 10, 10, '    <input type="hidden" name="link_id" value="" />', 10, '    <input type="hidden" name="action" value="" />', 10, '    <input type="hidden" name="order_by" value="'
DEFSTR s_lm_f8,             '" />', 10, '    <input type="hidden" name="cat_id" value="'
DEFSTR s_lm_f9,             '" />', 10, '  <table width="100%" cellpadding="3" cellspacing="3">', 10, '    <tr>', 10, '      <th width="15%">'
DEFSTR s_lm_th,             "</th>", 10, "      <th>"
DEFSTR s_lm_th2,            '</th>', 10, '      <th colspan="2">'
DEFSTR s_lm_th_c,           "</th>", 10, "      <th>&nbsp;</th>", 10, "  </tr>", 10
DEFSTR s_lm_r1,             '    <tr valign="middle" '
DEFSTR s_lm_r2,             ">", 10, 9, 9, "<td><strong>"
DEFSTR s_lm_r3,             "</strong><br />", 10
DEFSTR s_lm_r4,             '</td><td><a href="'
DEFSTR s_lm_r5,             '" title="'
DEFSTR s_lm_r6,             '">'
DEFSTR s_lm_r7,             "</a></td>        <td>"
DEFSTR s_lm_td,             "</td>", 10, "        <td>"
DEFSTR s_lm_tdc,            "</td>", 10, "        <td align='center'>"
DEFSTR s_lm_tdc_end,        "</td>"
DEFSTR s_lm_ed1,            '<td><a href="link-manager.php?link_id='
DEFSTR s_lm_ed2,            '&amp;action=linkedit" class="edit">'
DEFSTR s_lm_del1,           '</a></td><td><a href="link-manager.php?link_id='
DEFSTR s_lm_del2,           `&amp;action=Delete" onclick="return confirm('`
DEFSTR s_lm_del3,           `');" class="delete">`
DEFSTR s_lm_chk1,           '</a></td><td><input type="checkbox" name="linkcheck[]" value="'
DEFSTR s_lm_chk2,           '" /></td>'
DEFSTR s_lm_nobtn,          "<td>&nbsp;</td><td>&nbsp;</td><td>&nbsp;</td>", 10
DEFSTR s_lm_trc,            10, 9, "</tr>"
DEFSTR s_lm_popup_end,      "</div>", 10, "</form>", 10, 10, 10, 10
DEFSTR s_lm_mult1,          "</table>", 10, 10, "</div>", 10, 10, '<div class="wrap">', 10, '  <table width="100%" cellpadding="3" cellspacing="3">', 10, '    <tr><th colspan="4">'
DEFSTR s_lm_mult2,          '</th></tr>', 10, '    <tr><td colspan="4">'
DEFSTR s_lm_mult3,          "</td></tr>", 10, "    <tr>", 10, "        <td>", 10, "          "
DEFSTR s_lm_mult4,          '          <select name="newowner" size="1">', 10
DEFSTR s_lm_mult5,          '          </select>', 10, '        <input name="assign" type="submit" id="assign" value="'
DEFSTR s_lm_mult6,          '" />', 10, '        </td>', 10, '        <td>', 10, '          <input name="visibility" type="submit" id="visibility" value="'
DEFSTR s_lm_mult7,          '" />', 10, '        </td>', 10, '        <td>', 10, '          '
DEFSTR s_lm_mult8,          ' <input name="move" type="submit" id="move" value="'
DEFSTR s_lm_mult9,          `" />`, 10, `        </td>`, 10, `        <td align="right">`, 10, `          <a href="#" onclick="checkAll(document.getElementById('links')); return false; ">`
DEFSTR s_lm_mult10,         "</a>", 10, "        </td>", 10, "    </tr>", 10, "</table>", 10, 10, "</div>", 10, "</form>", 10, 10, 10, 10

; Shared link edit / add form HTML
DEFSTR s_lf_upd1,           10, '<div class="updated"><p>'
DEFSTR s_lf_upd2,           "</p></div>"
DEFSTR s_lf_o1,             10, '<div class="wrap">', 10, '<h2>'
DEFSTR s_lf_o1_ed,          10, '<div class="wrap"> ', 10, '  <form action="" method="post" name="editlink" id="editlink"> ', 10, '  <h2>'
DEFSTR s_lf_o2_add,         '</h2>', 10, '     <form name="addlink" method="post" action="link-manager.php">', 10, '<fieldset class="options">', 10, 9, '<legend>'
DEFSTR s_lf_o2_ed,          '</h2>', 10, '<fieldset class="options">', 10, '    <legend>'
DEFSTR s_lf_o4,             '</legend>', 10, '        <table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, '         <tr>', 10, '           <th width="33%" scope="row">'
DEFSTR s_lf_url1,           '</th>', 10, '           <td width="67%"><input type="text" name="linkurl" value="'
DEFSTR s_lf_url2,           '" style="width: 95%;" /></td>', 10, '         </tr>', 10, '         <tr>', 10, '           <th scope="row">'
DEFSTR s_lf_nm1,            '</th>', 10, '           <td><input type="text" name="name" value="'
DEFSTR s_lf_nm2,            '" style="width: 95%" /></td>', 10, '         </tr>', 10, '         <tr>', 10, '         ', 9, '<th scope="row">'
DEFSTR s_lf_nm2_ed,         '" style="width: 95%" /></td>', 10, '         </tr>', 10, '         <tr>', 10, '            <th scope="row">'
DEFSTR s_lf_ds1,            '</th>', 10, '         ', 9, '<td><input type="text" name="description" value="'
DEFSTR s_lf_ds2,            '" style="width: 95%" /></td>', 10, '         ', 9, '</tr>', 10, '        <tr>', 10, '           <th scope="row">'
DEFSTR s_lf_cat1,           '</th>', 10, '           <td>'
DEFSTR s_lf_cat2,           '</td>', 10, '         </tr>', 10, '</table>', 10, '</fieldset>', 10, '       <p class="submit">', 10, '         <input type="submit" name="submit" value="'
DEFSTR s_lf_cat2_ed,        '</td>', 10, '         </tr>', 10, '</table>', 10, '</fieldset>', 10, '       <p class="submit">', 10, '       <input type="submit" name="submit" value="'
DEFSTR s_lf_xfn1,           '" /> ', 10, '       </p>', 10, 9, '<fieldset class="options">', 10, 9, '<legend>'
DEFSTR s_lf_xfn1_ed,        '" />', 10, '       </p>', 10, 9, '<fieldset class="options">', 10, '        <legend>'
DEFSTR s_lf_xfn2,           '</legend>', 10, '        <table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, '            <tr>', 10, '                <th width="33%" scope="row">'
DEFSTR s_lf_xfn3,           '</th>', 10, '            ', 9, '<td width="67%"><input type="text" name="rel" id="rel" size="50" value="'
DEFSTR s_lf_xfn4,           '" /></td>', 10, '           ', 9, '</tr>', 10, '            <tr>', 10, '                <th scope="row">'
DEFSTR s_lf_xfn5,           '</th>', 10, '            ', 9, '<td>', 10, 9, 9, 9, 9, 9, '<table cellpadding="3" cellspacing="5">', 10, 9, '          <tr>', 10, '              <th scope="row"> identity </th>', 10, '              <td>', 10, '                <label for="me">', 10, '                <input type="checkbox" name="identity" value="me" id="me" '
DEFSTR s_lf_xfn_me_c,       ' />', 10, '          '
DEFSTR s_lf_xfn_fr1,        '</label>', 10, '              </td>', 10, '            </tr>', 10, '            <tr>', 10, '              <th scope="row"> friendship </th>', 10, '              <td>', 10, 9, 9, 9, '    <label for="contact">', 10, '                <input class="valinp" type="radio" name="friendship" value="contact" id="contact" '
DEFSTR s_lf_xfn_fr2,        ' /> contact</label>', 10, '                <label for="acquaintance">', 10, '                <input class="valinp" type="radio" name="friendship" value="acquaintance" id="acquaintance" '
DEFSTR s_lf_xfn_fr3,        ' />  acquaintance</label>', 10, '                <label id="friend">', 10, '                <input class="valinp" type="radio" name="friendship" value="friend" id="friend" '
DEFSTR s_lf_xfn_fr4,        ' /> friend</label>', 10, '                <label for="friendship">', 10, '                <input name="friendship" type="radio" class="valinp" value="" id="friendship" '
DEFSTR s_lf_xfn_ph1,        ' /> none</label>', 10, '              </td>', 10, '            </tr>', 10, '            <tr>', 10, '              <th scope="row"> physical </th>', 10, '              <td>', 10, '                <label for="met">', 10, '                <input class="valinp" type="checkbox" name="physical" value="met" id="met" '
DEFSTR s_lf_xfn_pr1,        ' />', 10, '          met</label>', 10, '              </td>', 10, '            </tr>', 10, '            <tr>', 10, '              <th scope="row"> professional </th>', 10, '              <td>', 10, '                <label for="co-worker">', 10, '                <input class="valinp" type="checkbox" name="professional" value="co-worker" id="co-worker" '
DEFSTR s_lf_xfn_pr2,        ' />', 10, '          co-worker</label>', 10, '                <label for="colleague">', 10, '                <input class="valinp" type="checkbox" name="professional" value="colleague" id="colleague" '
DEFSTR s_lf_xfn_ge1,        ' />', 10, '          colleague</label>', 10, '              </td>', 10, '            </tr>', 10, '            <tr>', 10, '              <th scope="row"> geographical </th>', 10, '              <td>', 10, '                <label for="co-resident">', 10, '                <input class="valinp" type="radio" name="geographical" value="co-resident" id="co-resident" '
DEFSTR s_lf_xfn_ge2,        ' />', 10, '          co-resident</label>', 10, '                <label for="neighbor">', 10, '                <input class="valinp" type="radio" name="geographical" value="neighbor" id="neighbor" '
DEFSTR s_lf_xfn_ge3,        ' />', 10, '          neighbor</label>', 10, '                <label for="geographical">', 10, '                <input class="valinp" type="radio" name="geographical" value="" id="geographical" '
DEFSTR s_lf_xfn_fa1,        ' />', 10, '          none</label>', 10, '              </td>', 10, '            </tr>', 10, '            <tr>', 10, '              <th scope="row"> family </th>', 10, '              <td>', 10, '                <label for="child">', 10, '                <input class="valinp" type="radio" name="family" value="child" id="child"  '
DEFSTR s_lf_xfn_fa2,        ' />', 10, '          child</label>', 10, '                <label for="kin">', 10, '                <input class="valinp" type="radio" name="family" value="kin" id="kin"  '
DEFSTR s_lf_xfn_fa3,        ' />', 10, '          kin</label>', 10, '                <label for="parent">', 10, '                <input class="valinp" type="radio" name="family" value="parent" id="parent" '
DEFSTR s_lf_xfn_fa4,        ' />', 10, '          parent</label>', 10, '                <label for="sibling">', 10, '                <input class="valinp" type="radio" name="family" value="sibling" id="sibling" '
DEFSTR s_lf_xfn_fa5,        ' />', 10, '          sibling</label>', 10, '                <label for="spouse">', 10, '                <input class="valinp" type="radio" name="family" value="spouse" id="spouse" '
DEFSTR s_lf_xfn_fa6,        ' />', 10, '          spouse</label>', 10, '                <label for="family">', 10, '                <input class="valinp" type="radio" name="family" value="" id="family" '
DEFSTR s_lf_xfn_ro1,        ' />', 10, '          none</label>', 10, '              </td>', 10, '            </tr>', 10, '            <tr>', 10, '              <th scope="row"> romantic </th>', 10, '              <td>', 10, '                <label for="muse">', 10, '                <input class="valinp" type="checkbox" name="romantic" value="muse" id="muse" '
DEFSTR s_lf_xfn_ro2,        ' />', 10, '         muse</label>', 10, '                <label for="crush">', 10, '                <input class="valinp" type="checkbox" name="romantic" value="crush" id="crush" '
DEFSTR s_lf_xfn_ro3,        ' />', 10, '         crush</label>', 10, '                <label for="date">', 10, '                <input class="valinp" type="checkbox" name="romantic" value="date" id="date" '
DEFSTR s_lf_xfn_ro4,        ' />', 10, '         date</label>', 10, '                <label for="romantic">', 10, '                <input class="valinp" type="checkbox" name="romantic" value="sweetheart" id="romantic" '
DEFSTR s_lf_xfn_end,        ' />', 10, '         sweetheart</label>', 10, '              </td>', 10, '            </tr>', 10, '        </table>', 10, 9, 9, '  </td>', 10, '           ', 9, '</tr>', 10, '</table>', 10, '</fieldset>', 10, '       <p class="submit">', 10, '         <input type="submit" name="submit" value="'
DEFSTR s_lf_xfn_end_ed,     ' />', 10, '         sweetheart</label>', 10, '              </td>', 10, '            </tr>', 10, '        </table>', 10, 9, 9, '  </td>', 10, '           ', 9, '</tr>', 10, '</table>', 10, '</fieldset>', 10, '       <p class="submit">', 10, '       <input type="submit" name="submit" value="'
DEFSTR s_lf_adv1,           '" /> ', 10, '       </p>', 10, '<fieldset class="options">', 10, 9, '<legend>'
DEFSTR s_lf_adv1_ed,        '" />', 10, '       </p>', 10, '<fieldset class="options">', 10, '        <legend>'
DEFSTR s_lf_adv2,           '</legend>', 10, '        <table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, '         <tr>', 10, '           <th width="33%" scope="row">'
DEFSTR s_lf_img1,           '</th>', 10, '           <td width="67%"><input type="text" name="image" size="50" value="'
DEFSTR s_lf_img2,           '" style="width: 95%" /></td>', 10, '         </tr>', 10, '<tr>', 10, '           <th scope="row">'
DEFSTR s_lf_rss1,           ' </th>', 10, '           <td><input name="rss_uri" type="text" id="rss_uri" value="'
DEFSTR s_lf_rss2,           '" size="50" style="width: 95%" /></td>', 10, '         </tr>', 10, '         <tr>', 10, '           <th scope="row">'
DEFSTR s_lf_nts1,           '</th>', 10, '           <td><textarea name="notes" cols="50" rows="10" style="width: 95%">'
DEFSTR s_lf_nts2,           '</textarea></td>', 10, '         </tr>', 10, '         <tr>', 10, '           <th scope="row">'
DEFSTR s_lf_rat1,           '</th>', 10, '           <td><select name="rating" size="1">', 10, '             '
DEFSTR s_lf_rat1_ed,        '</th>', 10, '           <td><select name="rating" size="1">', 10
DEFSTR s_lf_rat_o1,         '            <option value="'
DEFSTR s_lf_rat_o2,         '"'
DEFSTR s_lf_rat_o2_ed,      '" '
DEFSTR s_lf_rat_oc,         '</option>'
DEFSTR s_lf_rat2,           '           </select>', 10, '           &nbsp;'
DEFSTR s_lf_rat2_ed,        '           </select>', 10, '         &nbsp;'
DEFSTR s_lf_tgt1,           ' </td>', 10, '         </tr>', 10, '         <tr>', 10, '           <th scope="row">'
DEFSTR s_lf_tgt2,           '</th>', 10, '           <td><label>', 10, '             <input type="radio" name="target" value="_blank"'
DEFSTR s_lf_tgt3,           ' />', 10, '             <code>_blank</code></label>', 10, '<br />', 10, '<label><input type="radio" name="target" value="_top"'
DEFSTR s_lf_tgt4,           ' />', 10, '<code>_top</code></label>', 10, '<br />', 10, '<label><input type="radio" name="target" value=""'
DEFSTR s_lf_tgt5,           ' />', 10
DEFSTR s_lf_tgt6,           '</label>', 10
DEFSTR s_lf_tgt2_ed,        '</th>', 10, '           <td><label>', 10, '          <input type="radio" name="target" value="_blank"   '
DEFSTR s_lf_tgt3_ed,        ' />', 10, '          <code>_blank</code></label><br />', 10, '<label>', 10, '<input type="radio" name="target" value="_top" '
DEFSTR s_lf_tgt4_ed,        ' />', 10, '<code>_top</code></label><br />', 10, '<label>', 10, '<input type="radio" name="target" value=""     '
DEFSTR s_lf_tgt5_ed,        ' />', 10
DEFSTR s_lf_tgt6_ed,        '</label><br />', 10
DEFSTR s_lf_vis1,           '</td>', 10, '         </tr>', 10, '         <tr>', 10, '           <th scope="row">'
DEFSTR s_lf_vis2,           '</th>', 10, '           <td><label>', 10, '             <input type="radio" name="visible"'
DEFSTR s_lf_vis2_ed,        '</th>', 10, '           <td><label>', 10, '             <input type="radio" name="visible" '
DEFSTR s_lf_vis_y,          ' value="Y" />', 10
DEFSTR s_lf_vis4,           '</label><br />', 10, '<label><input type="radio" name="visible"'
DEFSTR s_lf_vis4_ed,        '</label><br /><label>', 10, '<input type="radio" name="visible" '
DEFSTR s_lf_vis_n_add,      ' value="N" /> <input type="hidden" name="action" value="Add" /> ', 10
DEFSTR s_lf_vis_n_ed,       ' value="N" />', 10
DEFSTR s_lf_vis5,           '</label></td>', 10, '         </tr>', 10, '</table>', 10, '</fieldset>', 10, 10, '       <p class="submit">', 10, '         <input type="submit" name="submit" value="'
DEFSTR s_lf_vis5_ed,        '</label></td>', 10, '         </tr>', 10, '</table>', 10, '</fieldset>', 10, '<p class="submit"><input type="submit" name="submit" value="'
DEFSTR s_lf_hid_ed1,        '" />', 10, '          <input type="hidden" name="action" value="editlink" />', 10, '          <input type="hidden" name="link_id" value="'
DEFSTR s_lf_hid_ed2,        '" />', 10, '          <input type="hidden" name="order_by" value="'
DEFSTR s_lf_hid_ed3,        '" />', 10, '          <input type="hidden" name="cat_id" value="'
DEFSTR s_lf_hid_ed4,        '" /></p>', 10, '  </form> ', 10, '</div>', 10, 10
DEFSTR s_lf_hid_add,        '" /> ', 10, '       </p>', 10, '  </form>', 10, '</div>', 10
DEFSTR s_lf_bm_wrap1,       10, '<div class="wrap">', 10
DEFSTR s_lf_bm_js1,         "javascript:void(linkmanpopup=window.open('"
DEFSTR s_lf_bm_js2,         "/wp-admin/link-add.php?action=popup&amp;linkurl='+escape(location.href)+'&amp;name='+escape(document.title),'LinkManager','scrollbars=yes,width=750,height=550,left=15,top=15,status=yes,resizable=yes'));linkmanpopup.focus();window.focus();linkmanpopup.focus();"
DEFSTR s_lf_bm_wrap2,       '</div>', 10, 10

; Link categories HTML
DEFSTR s_lc_t1,             10, '<div class="wrap">', 10, '            <h2>'
DEFSTR s_lc_t2,             '</h2>', 10, '            <table width="100%" cellpadding="5" cellspacing="0" border="0">', 10, '              <tr>', 10, ' ', 9, '        <th rowspan="2" valign="bottom">'
DEFSTR s_lc_th2,            '</th>', 10, '                <th rowspan="2" valign="bottom">'
DEFSTR s_lc_th_sh,          '</th>', 10, '                <th colspan="4" valign="bottom" class="alternate">'
DEFSTR s_lc_th_fm,          '</th>', 10, '                <th colspan="3" valign="bottom" class="alternate">'
DEFSTR s_lc_th_r2,          '</th>', 10, '                <th rowspan="2" colspan="2">&nbsp;</th>', 10, '              </tr>', 10, '              <tr>', 10, '                <th valign="top">'
DEFSTR s_lc_th_t,           '</th>', 10, '                <th valign="top">'
DEFSTR s_lc_th_end,         '</th>', 10, '              </tr>', 10
DEFSTR s_lc_r1,             '              <tr valign="middle" align="center" '
DEFSTR s_lc_r2,             ' style="border-bottom: 1px dotted #9C9A9C;">', 10, '                <td>'
DEFSTR s_lc_td_id,          '</td>', 10, 9, 9, 9, 9, '<td >'
DEFSTR s_lc_td,             '</td>', 10, '                <td>'
DEFSTR s_lc_nw1,            '</td>', 10, '                <td nowrap="nowrap">'
DEFSTR s_lc_nw2,            '&nbsp;</td>', 10, '                <td nowrap="nowrap">'
DEFSTR s_lc_ed1,            '</td>', 10, '                <td><a href="link-categories.php?cat_id='
DEFSTR s_lc_ed2,            '&amp;action=Edit" class="edit">'
DEFSTR s_lc_del1,           '</a></td>', 10, '                <td><a href="link-categories.php?cat_id='
DEFSTR s_lc_del2,           `&amp;action=Delete" onclick="return confirm('`
DEFSTR s_lc_del3,           `');" class="delete">`
DEFSTR s_lc_rc,             '</a></td>', 10, '              </tr>', 10
DEFSTR s_lc_t_end1,         '            </table>', 10, '<p>'
DEFSTR s_lc_t_end2,         '</p>', 10, 10, '</div>', 10, 10
DEFSTR s_lc_f1,             '<div class="wrap">', 10, '    <form name="addcat" method="post">', 10, '      <input type="hidden" name="action" value="'
DEFSTR s_lc_f_cid,          '" /><input type="hidden" name="cat_id" value="'
DEFSTR s_lc_f2,             '" />', 10, 9, '  <h2>'
DEFSTR s_lc_f3,             '</h2>', 10, '<fieldset class="options">', 10, '<legend>'
DEFSTR s_lc_f4,             '</legend>', 10, '<table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, '<tr>', 10, 9, '<th width="33%" scope="row">'
DEFSTR s_lc_f_nm1,          '</th>', 10, 9, '<td width="67%"><input name="cat_name" type="text" value="'
DEFSTR s_lc_f_nm1_add,      '</th>', 10, 9, '<td width="67%"><input type="text" name="cat_name" size="30" /></td>', 10, '</tr>', 10, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_lc_f_nm2,          '" size="30" /></td>', 10, '</tr>', 10, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_lc_f_sh1,          '</th>', 10, '        <td>', 10, '            <label>', 10, '            <input type="checkbox" name="show_images"  value="Y"'
DEFSTR s_lc_f_sh2,          ' /> ', 10, '            '
DEFSTR s_lc_f_sh2_nl,       ' />', 10, '            '
DEFSTR s_lc_f_sh3,          '</label> <br />', 10, '            <label>', 10, '            <input type="checkbox" name="show_description" value="Y"'
DEFSTR s_lc_f_sh3_h,        '</label> ', 10, '            '
DEFSTR s_lc_f_sh4,          '<br />', 10, '            <label>', 10, '            <input type="checkbox" name="show_rating"  value="Y"'
DEFSTR s_lc_f_sh5,          '</label> <br />', 10, '            <label>', 10, '            <input type="checkbox" name="show_updated" value="Y"'
DEFSTR s_lc_f_sh5_h,        '</label>', 10
DEFSTR s_lc_f_so1,          '</td>', 10, '</tr>', 10, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_lc_f_so2,          '</th>', 10, 9, '<td>', 10, 9, '<select name="sort_order" size="1">', 10
DEFSTR s_lc_so_o1,          9, '<option value="'
DEFSTR s_lc_so_o2,          '">'
DEFSTR s_lc_so_oc,          '</option>', 10
DEFSTR s_lc_f_sd1,          9, '</select>', 10, 9, '<label>', 10, 9, '<input type="checkbox" name="sort_desc" value="Y"'
DEFSTR s_lc_f_sd2,          ' /> ', 10, 9
DEFSTR s_lc_f_lim1,         '</label>', 10, 9, '</td>', 10, '</tr>', 10, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_lc_f_lim2,         '</th>', 10, 9, '<td>', 10, 9, '<input type="text" name="list_limit" size="5" value="'
DEFSTR s_lc_f_lim3,         '" /> '
DEFSTR s_lc_f_tog1,         9, '</td>', 10, '</tr>', 10, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_lc_f_tog2,         '</th>', 10, 9, '<td><label>', 10, 9, 9, '<input type="checkbox" name="auto_toggle"  value="Y"'
DEFSTR s_lc_f_tog3,         ' /> ', 10, 9, 9
DEFSTR s_lc_f_fmt1,         '</label></td>', 10, '</tr>', 10, 10, '</table>', 10, '</fieldset>', 10, '<fieldset class="options">', 10, '<legend>'
DEFSTR s_lc_f_fmt2,         '</legend>', 10, '<table class="editform" width="100%" cellspacing="2" cellpadding="5">', 10, '<tr>', 10, 9, '<th width="33%" scope="row">'
DEFSTR s_lc_f_bf1,          '</th>', 10, 9, '<td width="67%"><input type="text" name="text_before_link" size="45" value="'
DEFSTR s_lc_f_bf2,          '" /></td>', 10, '</tr>', 10, '<tr>', 10, '<th scope="row">'
DEFSTR s_lc_f_bt1,          '</th>', 10, '<td><input type="text" name="text_after_link" size="45" value="'
DEFSTR s_lc_f_af1,          '</th>', 10, '<td><input type="text" name="text_after_all" size="45" value="'
DEFSTR s_lc_f_sub1,         '"/></td>', 10, '</tr>', 10, '</table>', 10, '</fieldset>', 10, '<p class="submit"><input type="submit" name="submit" value="'
DEFSTR s_lc_f_sub2,         '" /></p>', 10, '  </form>', 10, '</div>', 10
DEFSTR s_lc_def_li_o,       "&lt;li&gt;"
DEFSTR s_lc_def_br,         "&lt;br /&gt;"
DEFSTR s_lc_def_li_c,       "&lt;/li&gt;"
DEFSTR s_lc_note1,          '<div class="wrap">', 10, '    <h3>'
DEFSTR s_lc_note2,          '</h3>', 10, '    '
DEFSTR s_lc_note3,          '</p>', 10, '</div>', 10

; Link import HTML
DEFSTR s_li_s0_1,           10, '<div class="wrap">', 10, 10, '    <h2>'
DEFSTR s_li_s0_2,           ' </h2>', 10, 9, '<!-- <form name="blogroll" action="link-import.php" method="get"> -->', 10, 9, '<form enctype="multipart/form-data" action="link-import.php" method="post" name="blogroll">', 10, 10, 9, '<ol>', 10, '    <li>'
DEFSTR s_li_s0_3,           '.</li>', 10, '    <li>'
DEFSTR s_li_s0_4,           '</li>', 10, '    <li>'
DEFSTR s_li_s0_5,           '<br />', 10, '       <input type="hidden" name="step" value="1" />', 10, '       '
DEFSTR s_li_s0_6,           ' <input type="text" name="opml_url" size="65" />', 10, 9, '</li>', 10, '    <li>', 10, 9, '   '
DEFSTR s_li_s0_7,           '<br />', 10, '       <input type="hidden" name="MAX_FILE_SIZE" value="30000" />', 10, '       <label>'
DEFSTR s_li_s0_8,           ' <input name="userfile" type="file" /></label>', 10, '    </li>', 10, 10, '    <li>'
DEFSTR s_li_s0_9,           '<br />', 10, 9
DEFSTR s_li_s0_10,          ' <select name="cat_id">', 10
DEFSTR s_li_s0_11,          '    </select>', 10, 10, 9, '</li>', 10, 10, '    <li><input type="submit" name="submit" value="'
DEFSTR s_li_s0_12,          '" /></li>', 10, 9, '</ol>', 10, '    </form>', 10, 10
DEFSTR s_lc_ed_f1,          10, '<div class="wrap">', 10, '  <h2>'
DEFSTR s_lc_ed_f2,          '</h2>', 10, 10, '  <form name="editcat" method="post">', 10, '      <input type="hidden" name="action" value="editedcat" />', 10, '      <input type="hidden" name="cat_id" value="'
DEFSTR s_lc_ed_f3,          '" />', 10, '<fieldset class="options">', 10, '<legend>'
DEFSTR s_lc_ed_sh1,         '</th>', 10, '        <td>', 10, '            <label>', 10, '            <input type="checkbox" name="show_images"  value="Y" '
DEFSTR s_lc_ed_sh3,         '</label> <br />', 10, '            <label>', 10, '            <input type="checkbox" name="show_description" value="Y" '
DEFSTR s_lc_ed_sh4,         '<br />', 10, '            <label>', 10, '            <input type="checkbox" name="show_rating"  value="Y" '
DEFSTR s_lc_ed_sh5,         '</label> <br />', 10, '            <label>', 10, '            <input type="checkbox" name="show_updated" value="Y" '
DEFSTR s_lc_ed_so_name,     '            <option value="name" '
DEFSTR s_lc_ed_so_id,       '            <option value="id"      '
DEFSTR s_lc_ed_so_url,      '            <option value="url"     '
DEFSTR s_lc_ed_so_rating,   '            <option value="rating"  '
DEFSTR s_lc_ed_so_updated,  '            <option value="updated" '
DEFSTR s_lc_ed_so_rand,     '            <option value="rand"  '
DEFSTR s_lc_ed_so_length,   '            <option value="length"  '
DEFSTR s_lc_ed_sd1,         9, '</select>', 10, 9, '<label>', 10, 9, '<input type="checkbox" name="sort_desc" value="Y" '
DEFSTR s_lc_ed_lim3,        '" /> ', 10, 9
DEFSTR s_lc_ed_tog2,        '</th>', 10, 9, '<td><label>', 10, 9, 9, '<input type="checkbox" name="auto_toggle"  value="Y" '
DEFSTR s_lc_ed_sub2,        '" /></p>', 10, '</form>', 10, 10, '</div>', 10
DEFSTR s_li_s1_1,           '<div class="wrap">', 10, 10, '     <h2>'
DEFSTR s_li_s1_2,           "</h2>", 10
DEFSTR s_li_s1_p1,          "<p>"
DEFSTR s_li_s1_p2,          "</p>", 10
DEFSTR s_li_end,            "</div>", 10, "</body>", 10, "</html>", 10

align 8
lk_allowed_sorts:
    dq s_lk_col_name, s_lk_col_id, s_lk_col_url, s_lk_col_rating
    dq s_lk_col_updated, s_lk_col_rand, s_lk_col_length, 0

section .text

; Helper: check auto_toggle for link category
_lk_get_autotoggle:
    push rbx
    mov rbx, rdi
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_lk_sql_atog1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_LINKCATEGORIES]
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_atog2
    mov rax, [rsp]
    BUF_I64 rax, rbx
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .ok
    lea rax, [s_lk_N]
.ok:
    pop rbx
    ret

; Helper: normalize URL with http:// prefix
_lk_norm_url:
    push rbx
    mov rbx, rdi
    lea rdi, [s_lk_re_proto]
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .ok
    lea rdi, [s_lk_http_pfx]
    mov rsi, rbx
    call str_concat
    pop rbx
    ret
.ok:
    mov rax, rbx
    pop rbx
    ret

; Helper: validate sort_order against lk_allowed_sorts (default 'name')
_lk_valid_sort:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea r12, [lk_allowed_sorts]
.loop:
    mov rsi, [r12]
    test rsi, rsi
    jz .def
    mov rdi, rbx
    call str_eq
    test rax, rax
    jnz .ok
    add r12, 8
    jmp .loop
.ok:
    mov rax, [r12]
    add rsp, 8
    pop r12
    pop rbx
    ret
.def:
    lea rax, [s_lk_col_name]
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: _lk_sel_sq(Str* a, Str* b) -> echoes " selected='selected'" if equal
_lk_sel_sq:
    sub rsp, 8
    call str_eq
    test rax, rax
    jz .done
    ECHO_LIT s_lk_sel_sq
.done:
    add rsp, 8
    ret

; Helper: _lk_sel_dq(Str* a, Str* b) -> echoes 'selected="selected"' if equal
_lk_sel_dq:
    sub rsp, 8
    call str_eq
    test rax, rax
    jz .done
    ECHO_LIT s_lk_sel_dq
.done:
    add rsp, 8
    ret

; Helper: _lk_chk_dq_nosp(Str* a, Str* b) -> echoes 'checked="checked"' if equal
_lk_chk_dq_nosp:
    sub rsp, 8
    call str_eq
    test rax, rax
    jz .done
    ECHO_LIT s_lk_chk_dq_nosp
.done:
    add rsp, 8
    ret

; Helper: _lk_chk_sq_nosp(Str* a, Str* b) -> echoes "checked='checked'" if equal
_lk_chk_sq_nosp:
    sub rsp, 8
    call str_eq
    test rax, rax
    jz .done
    ECHO_LIT s_lk_chk_sq_nosp
.done:
    add rsp, 8
    ret

; Helper: _lk_cookie_name(Str* prefix) -> prefix . g_cookiehash
_lk_cookie_name:
    sub rsp, 8
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jnz .cat
    lea rsi, [s_lk_empty]
.cat:
    call str_concat
    add rsp, 8
    ret

; Helper: _lk_get_cookie(Str* prefix) -> Str* cookie value or s_lk_empty
_lk_get_cookie:
    sub rsp, 8
    call _lk_cookie_name
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    ret
.empty:
    lea rax, [s_lk_empty]
    add rsp, 8
    ret

; Helper: _lk_set_cookie(Str* prefix, Str* val) -> setcookie(prefix.COOKIEHASH, val, time()+600)
_lk_set_cookie:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rsi                ; val
    call _lk_cookie_name
    mov r12, rax                ; name
    call sys_time
    add rax, 600
    mov rdi, r12
    mov rsi, rbx
    mov rdx, rax
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: _lk_resolve_cat_cookie() -> resolves $links_show_cat_id (cookie -> cat_id -> 'All')
_lk_resolve_cat_cookie:
    sub rsp, 8
    lea rdi, [s_lk_cook_cat_pfx]
    call _lk_get_cookie
    cmp qword [rax + STR_LEN], 0
    jne .done
    lea rdi, [s_lk_k_cat_id_bytes]
    call adm_req_str
    cmp qword [rax + STR_LEN], 0
    jne .done
    lea rax, [s_lk_All]
.done:
    add rsp, 8
    ret

; Helper: _lk_xfn_chk(Str* word) -> echoes ' checked="checked"' if word is in g_lnk_rel
_lk_xfn_chk:
    sub rsp, 8
    mov rsi, rdi
    mov rdi, [g_lnk_rel]
    test rdi, rdi
    jz .done
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .done
    ECHO_LIT s_lk_chk_attr
.done:
    add rsp, 8
    ret

; Helper: _lk_xfn_has(Str* word) -> 1 if in g_lnk_rel else 0
_lk_xfn_has:
    sub rsp, 8
    mov rsi, rdi
    mov rdi, [g_lnk_rel]
    test rdi, rdi
    jz .no
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .no
    mov eax, 1
    add rsp, 8
    ret
.no:
    xor eax, eax
    add rsp, 8
    ret

; Helper: category_dropdown(cstr fieldname, int64_t selected)
; _lk_category_dropdown_add uses " : " and single newline per option (link-add.php)
_lk_category_dropdown:
    xor edx, edx
    jmp _lk_category_dropdown_ex
_lk_category_dropdown_add:
    mov edx, 1
_lk_category_dropdown_ex:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov r14, rdx                ; is_add

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_cats1
    BUF_STR r13, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r13, s_lk_sql_cats2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r13, rax

    ECHO_LIT s_lk_dd1
    mov rdi, rbx
    call http_echo_cstr
    ECHO_LIT s_lk_dd2
    test r14, r14
    jz .no_add_nl
    ECHO_LIT s_lk_nl
.no_add_nl:

    test r13, r13
    jz .done
    mov rdi, r13
    call arr_iter_reset
.loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .done
    mov rax, [rax + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    lea rsi, [s_lk_k_cat_id_bytes]
    call adm_arr_int
    push rax
    ECHO_LIT s_lk_dd_o1
    mov rdi, [rsp]
    call adm_echo_int
    ECHO_LIT s_lk_dd_o2
    pop rax
    cmp rax, r12
    jne .gt
    ECHO_LIT s_lk_sel_sq
.gt:
    ECHO_LIT s_lk_dd_gt
    mov rdi, rbx
    lea rsi, [s_lk_k_cat_id_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    test r14, r14
    jnz .col_sp
    ECHO_LIT s_lk_dd_col
    jmp .cat_nm
.col_sp:
    ECHO_LIT s_lk_dd_col_sp
.cat_nm:
    mov rdi, rbx
    lea rsi, [s_lk_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    mov rdi, rbx
    lea rsi, [s_lk_k_auto_toggle_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .oc
    ECHO_LIT s_lk_dd_at
.oc:
    test r14, r14
    jnz .oc1
    ECHO_LIT s_lk_dd_oc
    jmp .loop
.oc1:
    ECHO_LIT s_lk_dd_oc1
    jmp .loop
.done:
    ECHO_LIT s_lk_dd3
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: collect sanitized int list from POST['linkcheck'] -> Str* "1,2,3" or NULL
_lk_get_checked_ids:
    push rbx
    push r12
    sub rsp, 8
    mov rdi, [g_POST]
    lea rsi, [s_lk_k_linkcheck_bytes]
    call arr_get_cstr
    test rax, rax
    jz .none
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .none
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .none
    call arr_new
    mov r12, rax
    mov rdi, rbx
    call arr_iter_reset
.loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .join
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_int
    mov rdi, rax
    call str_from_i64
    mov rdi, rax
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    jmp .loop
.join:
    lea rdi, [s_lk_comma]
    mov rsi, r12
    call str_implode
    add rsp, 8
    pop r12
    pop rbx
    ret
.none:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: render shared Link Edit/Add form
; rdi = PhpArray* row (NULL for Add Link), rsi = int64_t is_edit
_lk_render_link_form:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; row (or NULL)
    mov r12, rsi                ; is_edit

    test r12, r12
    jz .h_add
    ECHO_LIT s_lf_o1_ed
    ECHO_E s_lk_tr_EditLinkH
    ECHO_LIT s_lf_o2_ed
    jmp .h_end
.h_add:
    ECHO_LIT s_lf_o1
    ECHO_E s_lk_tr_AddLinkH
    ECHO_LIT s_lf_o2_add
.h_end:
    ECHO_E s_lk_tr_Basics
    ECHO_LIT s_lf_o4
    ECHO_E s_lk_tr_URIC
    ECHO_LIT s_lf_url1
    test rbx, rbx
    jz .u_get
    mov rdi, rbx
    lea rsi, [s_lk_k_link_url_bytes]
    call adm_arr_str
    jmp .u_echo
.u_get:
    lea rdi, [s_lk_k_linkurl_bytes]
    call adm_get_str
.u_echo:
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lf_url2
    ECHO_E s_lk_tr_LinkNameC
    ECHO_LIT s_lf_nm1
    test rbx, rbx
    jz .n_get
    mov rdi, rbx
    lea rsi, [s_lk_k_link_name_bytes]
    call adm_arr_str
    jmp .n_echo
.n_get:
    lea rdi, [s_lk_k_name_bytes]
    call adm_get_str
    mov rdi, rax
    call urldecode
.n_echo:
    mov rdi, rax
    call adm_echo_esc
    test r12, r12
    jnz .nm2_ed
    ECHO_LIT s_lf_nm2
    jmp .nm2_done
.nm2_ed:
    ECHO_LIT s_lf_nm2_ed
.nm2_done:
    ECHO_E s_lk_tr_ShortDescC
    ECHO_LIT s_lf_ds1
    test rbx, rbx
    jz .d_end
    mov rdi, rbx
    lea rsi, [s_lk_k_link_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
.d_end:
    ECHO_LIT s_lf_ds2
    ECHO_E s_lk_tr_CatC
    ECHO_LIT s_lf_cat1
    xor esi, esi
    test rbx, rbx
    jz .c_dd
    mov rdi, rbx
    lea rsi, [s_lk_k_link_cat_bytes]
    call adm_arr_int
    mov rsi, rax
.c_dd:
    lea rdi, [s_lk_k_category_bytes]
    test r12, r12
    jnz .c_dd_ed
    call _lk_category_dropdown_add
    ECHO_LIT s_lf_cat2
    ECHO_E s_lk_tr_AddLinkBtn
    ECHO_LIT s_lf_xfn1
    jmp .b1_end
.c_dd_ed:
    call _lk_category_dropdown
    ECHO_LIT s_lf_cat2_ed
    ECHO_E s_lk_tr_SaveChg
    ECHO_LIT s_lf_xfn1_ed
.b1_end:
    ECHO_E s_lk_tr_XFNLeg
    ECHO_LIT s_lf_xfn2
    ECHO_E s_lk_tr_relC
    ECHO_LIT s_lf_xfn3
    test rbx, rbx
    jz .rel_end
    mov rdi, rbx
    lea rsi, [s_lk_k_link_rel_bytes]
    call adm_arr_str
    mov [g_lnk_rel], rax
    mov rdi, rax
    call adm_echo_esc
.rel_end:
    ECHO_LIT s_lf_xfn4
    ECHO_E s_lk_tr_XFNCre
    ECHO_LIT s_lf_xfn5
    lea rdi, [s_xfn_me]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_me_c
    ECHO_E s_lk_tr_mine

    ; Friendship radio group
    ECHO_LIT s_lf_xfn_fr1
    lea rdi, [s_xfn_contact]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fr2
    lea rdi, [s_xfn_acquaintance]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fr3
    lea rdi, [s_xfn_friend]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fr4
    ; none checked if none of contact/acquaintance/friend
    lea rdi, [s_xfn_contact]
    call _lk_xfn_has
    mov r13, rax
    lea rdi, [s_xfn_acquaintance]
    call _lk_xfn_has
    or r13, rax
    lea rdi, [s_xfn_friend]
    call _lk_xfn_has
    or r13, rax
    test r13, r13
    jnz .xfn_ph
    ECHO_LIT s_lk_chk_attr
.xfn_ph:
    ECHO_LIT s_lf_xfn_ph1
    lea rdi, [s_xfn_met]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_pr1
    lea rdi, [s_xfn_coworker]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_pr2
    lea rdi, [s_xfn_colleague]
    call _lk_xfn_chk

    ; Geographical radio group
    ECHO_LIT s_lf_xfn_ge1
    lea rdi, [s_xfn_coresident]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_ge2
    lea rdi, [s_xfn_neighbor]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_ge3
    lea rdi, [s_xfn_coresident]
    call _lk_xfn_has
    mov r13, rax
    lea rdi, [s_xfn_neighbor]
    call _lk_xfn_has
    or r13, rax
    test r13, r13
    jnz .xfn_fa
    ECHO_LIT s_lk_chk_attr
.xfn_fa:
    ; Family radio group
    ECHO_LIT s_lf_xfn_fa1
    lea rdi, [s_xfn_child]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fa2
    lea rdi, [s_xfn_kin]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fa3
    lea rdi, [s_xfn_parent]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fa4
    lea rdi, [s_xfn_sibling]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fa5
    lea rdi, [s_xfn_spouse]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_fa6
    lea rdi, [s_xfn_child]
    call _lk_xfn_has
    mov r13, rax
    lea rdi, [s_xfn_kin]
    call _lk_xfn_has
    or r13, rax
    lea rdi, [s_xfn_parent]
    call _lk_xfn_has
    or r13, rax
    lea rdi, [s_xfn_sibling]
    call _lk_xfn_has
    or r13, rax
    lea rdi, [s_xfn_spouse]
    call _lk_xfn_has
    or r13, rax
    test r13, r13
    jnz .xfn_ro
    ECHO_LIT s_lk_chk_attr
.xfn_ro:
    ; Romantic checkboxes
    ECHO_LIT s_lf_xfn_ro1
    lea rdi, [s_xfn_muse]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_ro2
    lea rdi, [s_xfn_crush]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_ro3
    lea rdi, [s_xfn_date]
    call _lk_xfn_chk
    ECHO_LIT s_lf_xfn_ro4
    lea rdi, [s_xfn_sweetheart]
    call _lk_xfn_chk

    test r12, r12
    jnz .b2_ed
    ECHO_LIT s_lf_xfn_end
    ECHO_E s_lk_tr_AddLinkBtn
    ECHO_LIT s_lf_adv1
    jmp .b2_end
.b2_ed:
    ECHO_LIT s_lf_xfn_end_ed
    ECHO_E s_lk_tr_SaveChg
    ECHO_LIT s_lf_adv1_ed
.b2_end:
    ECHO_E s_lk_tr_Advanced
    ECHO_LIT s_lf_adv2
    ECHO_E s_lk_tr_ImgURIC
    ECHO_LIT s_lf_img1
    test rbx, rbx
    jz .img_end
    mov rdi, rbx
    lea rsi, [s_lk_k_link_image_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
.img_end:
    ECHO_LIT s_lf_img2
    ECHO_E s_lk_tr_RSSURIC
    ECHO_LIT s_lf_rss1
    test rbx, rbx
    jz .rss_end
    mov rdi, rbx
    lea rsi, [s_lk_k_link_rss_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
.rss_end:
    ECHO_LIT s_lf_rss2
    ECHO_E s_lk_tr_NotesC
    ECHO_LIT s_lf_nts1
    test rbx, rbx
    jz .nts_end
    mov rdi, rbx
    lea rsi, [s_lk_k_link_notes_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
.nts_end:
    ECHO_LIT s_lf_nts2
    ECHO_E s_lk_tr_RatingC
    test r12, r12
    jnz .rat_ed_hdr
    ECHO_LIT s_lf_rat1
    jmp .rat_init
.rat_ed_hdr:
    ECHO_LIT s_lf_rat1_ed
.rat_init:
    mov r13, -1
    test rbx, rbx
    jz .rat_loop_i
    mov rdi, rbx
    lea rsi, [s_lk_k_link_rating_bytes]
    call adm_arr_int
    mov r13, rax
.rat_loop_i:
    xor ecx, ecx
.rat_loop:
    cmp rcx, 10
    jge .rat_done
    push rcx
    ECHO_LIT s_lf_rat_o1
    mov rdi, [rsp]
    call adm_echo_int
    test r12, r12
    jnz .rat_ed_o2
    ECHO_LIT s_lf_rat_o2
    mov rax, [rsp]
    cmp rax, r13
    jne .rat_gt
    ECHO_LIT s_lk_sel_sq
    jmp .rat_gt
.rat_ed_o2:
    ECHO_LIT s_lf_rat_o2_ed
    mov rax, [rsp]
    cmp rax, r13
    jne .rat_gt
    ECHO_LIT s_lk_sel_dq
.rat_gt:
    ECHO_LIT s_lk_dd_gt
    mov rdi, [rsp]
    call adm_echo_int
    ECHO_LIT s_lf_rat_oc
    pop rcx
    inc rcx
    jmp .rat_loop
.rat_done:
    test r12, r12
    jnz .rat_ed_end
    ECHO_LIT s_lf_rat2
    jmp .rat_hint
.rat_ed_end:
    ECHO_LIT s_lf_rat2_ed
.rat_hint:
    ECHO_E s_lk_tr_RatingHint
    ECHO_LIT s_lf_tgt1
    ECHO_E s_lk_tr_Target
    lea r13, [s_lk_empty]
    test rbx, rbx
    jz .tgt_chk
    mov rdi, rbx
    lea rsi, [s_lk_k_link_target_bytes]
    call adm_arr_str
    mov r13, rax
.tgt_chk:
    test r12, r12
    jnz .tgt_ed
    ECHO_LIT s_lf_tgt2
    mov rdi, r13
    lea rsi, [s_lk_blank]
    call checked
    ECHO_LIT s_lf_tgt3
    mov rdi, r13
    lea rsi, [s_lk_top]
    call checked
    ECHO_LIT s_lf_tgt4
    mov rdi, r13
    lea rsi, [s_lk_empty]
    call checked
    ECHO_LIT s_lf_tgt5
    ECHO_E s_lk_tr_none
    ECHO_LIT s_lf_tgt6
    jmp .tgt_note
.tgt_ed:
    ECHO_LIT s_lf_tgt2_ed
    mov rdi, r13
    lea rsi, [s_lk_blank]
    call _lk_chk_dq_nosp
    ECHO_LIT s_lf_tgt3_ed
    mov rdi, r13
    lea rsi, [s_lk_top]
    call _lk_chk_dq_nosp
    ECHO_LIT s_lf_tgt4_ed
    mov rdi, r13
    lea rsi, [s_lk_empty]
    call _lk_chk_dq_nosp
    ECHO_LIT s_lf_tgt5_ed
    ECHO_E s_lk_tr_none
    ECHO_LIT s_lf_tgt6_ed
.tgt_note:
    ECHO_E s_lk_tr_TargetNote

    ECHO_LIT s_lf_vis1
    ECHO_E s_lk_tr_VisibleC
    lea r13, [s_lk_Y]
    test rbx, rbx
    jz .vis_chk
    mov rdi, rbx
    lea rsi, [s_lk_k_link_vis_bytes]
    call adm_arr_str
    mov r13, rax
.vis_chk:
    test r12, r12
    jnz .vis_ed
    ECHO_LIT s_lf_vis2
    mov rdi, r13
    lea rsi, [s_lk_Y]
    call checked
    ECHO_LIT s_lf_vis_y
    ECHO_E s_lk_tr_Yes
    ECHO_LIT s_lf_vis4
    mov rdi, r13
    lea rsi, [s_lk_N]
    call checked
    ECHO_LIT s_lf_vis_n_add
    ECHO_E s_lk_tr_No
    ECHO_LIT s_lf_vis5
    ECHO_E s_lk_tr_AddLinkBtn
    ECHO_LIT s_lf_hid_add
    jmp .done
.vis_ed:
    ECHO_LIT s_lf_vis2_ed
    mov rdi, r13
    lea rsi, [s_lk_Y]
    call _lk_chk_sq_nosp
    ECHO_LIT s_lf_vis_y
    ECHO_E s_lk_tr_Yes
    ECHO_LIT s_lf_vis4_ed
    mov rdi, r13
    lea rsi, [s_lk_N]
    call _lk_chk_sq_nosp
    ECHO_LIT s_lf_vis_n_ed
    ECHO_E s_lk_tr_No
    ECHO_LIT s_lf_vis5_ed
    ECHO_E s_lk_tr_SaveChg
    ECHO_LIT s_lf_hid_ed1
    mov rdi, rbx
    lea rsi, [s_lk_k_link_id_bytes]
    call adm_arr_int
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_lf_hid_ed2
    lea rdi, [s_lk_k_order_by_bytes]
    call adm_req_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lf_hid_ed3
    lea rdi, [s_lk_k_cat_id_bytes]
    call adm_req_int
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_lf_hid_ed4
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/link-manager.php:1
; void wp_admin_link_manager_handler(void) — PATCHED SQLi/CSRF/XSS
; ============================================================================
global wp_admin_link_manager_handler
wp_admin_link_manager_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48

    mov qword [g_lnk_rel], 0
    call wp_admin_boot
    lea rdi, [s_lk_tr_ManageLinks]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_lk_mgr_php]
    mov [g_parent_file], rax

    lea rdi, [s_lk_k_action_bytes]
    call adm_req_str
    mov rbx, rax

    ; Button overrides
    lea rdi, [s_lk_k_assign_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .chk_vis_btn
    lea rbx, [s_lk_act_assign]
.chk_vis_btn:
    lea rdi, [s_lk_k_visibility_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .chk_mov_btn
    lea rbx, [s_lk_act_vis]
.chk_mov_btn:
    lea rdi, [s_lk_k_move_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .dispatch
    lea rbx, [s_lk_act_move]

.dispatch:
    mov rdi, rbx
    lea rsi, [s_lk_act_assign]
    call str_eq
    test rax, rax
    jnz .case_assign

    mov rdi, rbx
    lea rsi, [s_lk_act_vis]
    call str_eq
    test rax, rax
    jnz .case_vis

    mov rdi, rbx
    lea rsi, [s_lk_act_move]
    call str_eq
    test rax, rax
    jnz .case_move

    mov rdi, rbx
    lea rsi, [s_lk_act_Add]
    call str_eq
    test rax, rax
    jnz .case_Add

    mov rdi, rbx
    lea rsi, [s_lk_act_editlink]
    call str_eq
    test rax, rax
    jnz .case_editlink

    mov rdi, rbx
    lea rsi, [s_lk_act_Delete]
    call str_eq
    test rax, rax
    jnz .case_Delete

    mov rdi, rbx
    lea rsi, [s_lk_act_linkedit]
    call str_eq
    test rax, rax
    jnz .case_linkedit

    jmp .case_default

; --- case 'assign' ---
.case_assign:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .as_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.as_ok:
    call _lk_get_checked_ids
    test rax, rax
    jz .redir_mgr
    mov r12, rax                ; "1,2,3"
    lea rdi, [s_lk_k_newowner_bytes]
    call adm_post_int
    mov r13, rax

    mov rdi, 160
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_lk_sql_upd1
    BUF_STR r14, [g_wpdb + WPDB_LINKS]
    BUF_LIT r14, s_lk_sql_uown2
    BUF_I64 r14, r13
    BUF_LIT r14, s_lk_sql_in
    BUF_STR r14, r12
    BUF_LIT r14, s_lk_sql_rp
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .redir_mgr

; --- case 'visibility' ---
.case_vis:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .vs_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.vs_ok:
    call _lk_get_checked_ids
    test rax, rax
    jz .redir_mgr
    mov r12, rax
    mov rdi, 160
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_vis1
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_vis2
    BUF_STR r13, r12
    BUF_LIT r13, s_lk_sql_rp
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .redir_mgr

    call arr_new
    mov r13, rax                ; turnoff
    call arr_new
    mov r14, rax                ; turnon
    mov rdi, rbx
    call arr_iter_reset
.vs_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .vs_apply
    mov rax, [rax + ENTRY_VAL]
    mov r15, [rax + ZVAL_VAL]
    mov rdi, r15
    lea rsi, [s_lk_k_link_id_bytes]
    call adm_arr_int
    mov rdi, rax
    call str_from_i64
    push rax
    mov rdi, r15
    lea rsi, [s_lk_k_link_vis_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    pop rdi
    push rax
    call zval_str
    pop rdx
    test rdx, rdx
    jz .vs_on
    mov rdi, r13
    mov rsi, rax
    call arr_push
    jmp .vs_loop
.vs_on:
    mov rdi, r14
    mov rsi, rax
    call arr_push
    jmp .vs_loop

.vs_apply:
    mov rdi, r13
    call arr_count
    test rax, rax
    jz .vs_do_on
    lea rdi, [s_lk_comma]
    mov rsi, r13
    call str_implode
    push rax
    mov rdi, 160
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_lk_sql_upd1
    BUF_STR r15, [g_wpdb + WPDB_LINKS]
    BUF_LIT r15, s_lk_sql_voff
    pop rax
    BUF_STR r15, rax
    BUF_LIT r15, s_lk_sql_rp
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
.vs_do_on:
    mov rdi, r14
    call arr_count
    test rax, rax
    jz .redir_mgr
    lea rdi, [s_lk_comma]
    mov rsi, r14
    call str_implode
    push rax
    mov rdi, 160
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_lk_sql_upd1
    BUF_STR r15, [g_wpdb + WPDB_LINKS]
    BUF_LIT r15, s_lk_sql_von
    pop rax
    BUF_STR r15, rax
    BUF_LIT r15, s_lk_sql_rp
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .redir_mgr

; --- case 'move' ---
.case_move:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .mv_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.mv_ok:
    call _lk_get_checked_ids
    test rax, rax
    jz .redir_mgr
    mov r12, rax
    lea rdi, [s_lk_k_category_bytes]
    call adm_post_int
    mov r13, rax
    mov rdi, 160
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_lk_sql_upd1
    BUF_STR r14, [g_wpdb + WPDB_LINKS]
    BUF_LIT r14, s_lk_sql_mov
    BUF_I64 r14, r13
    BUF_LIT r14, s_lk_sql_in
    BUF_STR r14, r12
    BUF_LIT r14, s_lk_sql_rp
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .redir_mgr

; --- case 'Add' ---
.case_Add:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .add_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.add_ok:
    lea rdi, [s_lk_k_category_bytes]
    call adm_post_int
    mov r12, rax                ; link_category
    lea rdi, [s_lk_k_visible_bytes]
    call adm_post_str
    mov rdi, rax
    lea rsi, [s_lk_N]
    call str_eq
    test rax, rax
    jz .add_vy
    lea r13, [s_lk_N]
    jmp .add_at
.add_vy:
    lea r13, [s_lk_Y]
.add_at:
    mov rdi, r12
    call _lk_get_autotoggle
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .add_ins
    mov rdi, r13
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .add_ins
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_lk_sql_upd1
    BUF_STR r14, [g_wpdb + WPDB_LINKS]
    BUF_LIT r14, s_lk_sql_at_off
    BUF_I64 r14, r12
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.add_ins:
    mov rdi, 512
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_lk_sql_ins1
    BUF_STR r14, [g_wpdb + WPDB_LINKS]
    BUF_LIT r14, s_lk_sql_ins2
    lea rdi, [s_lk_k_linkurl_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call _lk_norm_url
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_sep
    lea rdi, [s_lk_k_name_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_sep
    lea rdi, [s_lk_k_image_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_sep
    lea rdi, [s_lk_k_target_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ins_num1
    BUF_I64 r14, r12
    BUF_LIT r14, s_lk_sql_ins_num2
    lea rdi, [s_lk_k_description_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_sep
    BUF_STR r14, r13
    BUF_LIT r14, s_lk_sql_ins_num1
    BUF_I64 r14, [g_user_ID]
    BUF_LIT r14, s_lk_comma
    lea rdi, [s_lk_k_rating_bytes]
    call adm_post_int
    BUF_I64 r14, rax
    BUF_LIT r14, s_lk_sql_ins_num2
    lea rdi, [s_lk_k_rel_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_sep
    lea rdi, [s_lk_k_notes_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_sep
    lea rdi, [s_lk_k_rss_uri_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ins_end
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; wp_redirect(add_query_arg('added', 'true', stripslashes($_SERVER['HTTP_REFERER'])))
    mov rdi, [g_SERVER]
    lea rsi, [s_lk_k_http_ref_bytes]
    call adm_arr_str
    mov rdi, rax
    call str_stripslashes
    mov r12, rax
    mov rdi, r12
    lea rsi, [s_lk_qmark]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .add_use_q
    lea rsi, [s_lk_a_added]
    jmp .add_cat_ref
.add_use_q:
    lea rsi, [s_lk_q_added]
.add_cat_ref:
    mov rdi, r12
    call str_concat
    mov rdi, rax
    call adm_redirect

; --- case 'editlink' ---
.case_editlink:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .el_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.el_ok:
    lea rdi, [s_lk_k_link_id_bytes]
    call adm_post_int
    mov r15, rax                ; link_id
    lea rdi, [s_lk_k_category_bytes]
    call adm_post_int
    mov r12, rax
    lea rdi, [s_lk_k_visible_bytes]
    call adm_post_str
    mov rdi, rax
    lea rsi, [s_lk_N]
    call str_eq
    test rax, rax
    jz .el_vy
    lea r13, [s_lk_N]
    jmp .el_upd
.el_vy:
    lea r13, [s_lk_Y]
.el_upd:
    mov rdi, 512
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_lk_sql_upd1
    BUF_STR r14, [g_wpdb + WPDB_LINKS]
    BUF_LIT r14, s_lk_sql_ulnk2
    lea rdi, [s_lk_k_linkurl_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call _lk_norm_url
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk3
    lea rdi, [s_lk_k_name_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk4
    lea rdi, [s_lk_k_image_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk5
    lea rdi, [s_lk_k_target_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk6
    BUF_I64 r14, r12
    BUF_LIT r14, s_lk_sql_ulnk7
    BUF_STR r14, r13
    BUF_LIT r14, s_lk_sql_ulnk8
    lea rdi, [s_lk_k_description_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk9
    lea rdi, [s_lk_k_rating_bytes]
    call adm_post_int
    BUF_I64 r14, rax
    BUF_LIT r14, s_lk_sql_ulnk10
    lea rdi, [s_lk_k_rel_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk11
    lea rdi, [s_lk_k_notes_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk12
    lea rdi, [s_lk_k_rss_uri_bytes]
    call adm_post_str
    BUF_ESC r14, rax
    BUF_LIT r14, s_lk_sql_ulnk13
    BUF_I64 r14, r15
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    call _lk_resolve_cat_cookie
    mov rsi, rax
    lea rdi, [s_lk_cook_cat_pfx]
    call _lk_set_cookie
    jmp .redir_mgr

; --- case 'Delete' ---
.case_Delete:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .dl_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.dl_ok:
    lea rdi, [s_lk_k_link_id_bytes]
    call adm_get_int
    mov r12, rax
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_del1
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_del_lid
    BUF_I64 r13, r12
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    call _lk_resolve_cat_cookie
    mov rsi, rax
    lea rdi, [s_lk_cook_cat_pfx]
    call _lk_set_cookie

.redir_mgr:
    lea rdi, [s_lk_mgr_php]
    call adm_redirect

; --- case 'linkedit' ---
.case_linkedit:
    mov qword [g_adm_xfn], 1
    call wp_admin_header
    cmp qword [g_user_level], 5
    jge .le_ok
    lea rdi, [s_lk_tr_noperm]
    call adm_die_tr
.le_ok:
    lea rdi, [s_lk_k_link_id_bytes]
    call adm_get_int
    mov r12, rax
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_sel_l1
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_del_lid
    BUF_I64 r13, r12
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jnz .le_form
    lea rdi, [s_lk_tr_notfound]
    call adm_die_tr
.le_form:
    mov rdi, rax
    mov rsi, 1
    call _lk_render_link_form
    jmp .footer

; --- default: link listing (also Show / popup fallthrough) ---
.case_default:
    mov [rsp + 24], rbx         ; save action Str* (check for 'popup')
    call _lk_resolve_cat_cookie
    mov [rsp + 0], rax          ; cat_id / links_show_cat_id Str*

    lea rdi, [s_lk_cook_ord_pfx]
    call _lk_get_cookie
    cmp qword [rax + STR_LEN], 0
    jne .df_got_ord
    lea rdi, [s_lk_k_order_by_bytes]
    call adm_req_str
    cmp qword [rax + STR_LEN], 0
    jne .df_got_ord
    lea rax, [s_lk_ord_name]
.df_got_ord:
    mov [rsp + 8], rax          ; order_by / links_show_order Str*

    ; setcookie('links_show_cat_id_' . COOKIEHASH, $links_show_cat_id, time()+600);
    ; setcookie('links_show_order_' . COOKIEHASH, $links_show_order, time()+600);
    lea rdi, [s_lk_cook_cat_pfx]
    mov rsi, [rsp + 0]
    call _lk_set_cookie
    lea rdi, [s_lk_cook_ord_pfx]
    mov rsi, [rsp + 8]
    call _lk_set_cookie

    call wp_admin_header
    cmp qword [g_user_level], 5
    jge .df_ok
    lea rdi, [s_lk_tr_noperm]
    call adm_die_tr
.df_ok:
    ; If action == 'popup', skip table/form body and emit only closing tags (link-manager.php:575-767)
    mov rdi, [rsp + 24]
    lea rsi, [s_lk_act_popup]
    call str_eq
    test rax, rax
    jz .df_not_popup
    ECHO_LIT s_lm_popup_end
    jmp .footer
.df_not_popup:
    ; Map order_by to whitelisted SQL column
    mov rbx, [rsp + 8]
    lea r12, [s_lk_col_name]
    mov rdi, rbx
    lea rsi, [s_lk_ord_id]
    call str_eq
    test rax, rax
    jz .ob2
    lea r12, [s_lk_col_id]
    jmp .ob_done
.ob2:
    mov rdi, rbx
    lea rsi, [s_lk_ord_url]
    call str_eq
    test rax, rax
    jz .ob3
    lea r12, [s_lk_col_url]
    jmp .ob_done
.ob3:
    mov rdi, rbx
    lea rsi, [s_lk_ord_desc]
    call str_eq
    test rax, rax
    jz .ob4
    lea r12, [s_lk_col_desc]
    jmp .ob_done
.ob4:
    mov rdi, rbx
    lea rsi, [s_lk_ord_owner]
    call str_eq
    test rax, rax
    jz .ob5
    lea r12, [s_lk_col_owner]
    jmp .ob_done
.ob5:
    mov rdi, rbx
    lea rsi, [s_lk_ord_rating]
    call str_eq
    test rax, rax
    jz .ob_done
    lea r12, [s_lk_col_rating]
.ob_done:
    mov [rsp + 16], r12         ; sqlorderby

    ; Filter bar
    ECHO_LIT s_lm_js
    ECHO_E s_lk_tr_ShowInCat
    ECHO_LIT s_lm_f1
    ECHO_E s_lk_tr_OrderBy
    ECHO_LIT s_lm_f2
    mov rdi, [rsp + 0]
    lea rsi, [s_lk_All]
    call _lk_sel_sq
    ECHO_LIT s_lm_f3
    ECHO_E s_lk_tr_All
    ECHO_LIT s_lm_f4

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_cats1
    BUF_STR r13, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r13, s_lk_sql_cats2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .df_ord_dd
    mov rdi, rbx
    call arr_iter_reset
.cf_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .df_ord_dd
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    mov rdi, r13
    lea rsi, [s_lk_k_cat_id_bytes]
    call adm_arr_str
    mov r14, rax
    ECHO_LIT s_lm_f_o1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_lm_f_o2
    mov rdi, r14
    mov rsi, [rsp + 0]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_lk_dd_col
    mov rdi, r13
    lea rsi, [s_lk_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_lm_f4
    jmp .cf_loop

.df_ord_dd:
    ECHO_LIT s_lm_f5
    ECHO_LIT s_lm_ob1
    mov rdi, [rsp + 8]
    lea rsi, [s_lk_ord_id]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_LinkID
    ECHO_LIT s_lm_f4
    ECHO_LIT s_lm_ob2
    mov rdi, [rsp + 8]
    lea rsi, [s_lk_ord_name]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Name
    ECHO_LIT s_lm_f4
    ECHO_LIT s_lm_ob3
    mov rdi, [rsp + 8]
    lea rsi, [s_lk_ord_url]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_URI
    ECHO_LIT s_lm_f4
    ECHO_LIT s_lm_ob4
    mov rdi, [rsp + 8]
    lea rsi, [s_lk_ord_desc]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Description
    ECHO_LIT s_lm_f4
    ECHO_LIT s_lm_ob5
    mov rdi, [rsp + 8]
    lea rsi, [s_lk_ord_owner]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Owner
    ECHO_LIT s_lm_f4
    ECHO_LIT s_lm_ob6
    mov rdi, [rsp + 8]
    lea rsi, [s_lk_ord_rating]
    call _lk_sel_sq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Rating
    ECHO_LIT s_lm_f4

    ECHO_LIT s_lm_f6
    ECHO_E s_lk_tr_Show
    ECHO_LIT s_lm_f7
    mov rdi, [rsp + 8]
    call adm_echo_esc
    ECHO_LIT s_lm_f8
    mov rdi, [rsp + 0]
    mov rsi, 10
    call str_intval
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_lm_f9
    ECHO_E s_lk_tr_Name
    ECHO_LIT s_lm_th
    ECHO_E s_lk_tr_URI
    ECHO_LIT s_lm_th
    ECHO_E s_lk_tr_Category
    ECHO_LIT s_lm_th
    ECHO_E s_lk_tr_rel
    ECHO_LIT s_lm_th
    ECHO_E s_lk_tr_Image
    ECHO_LIT s_lm_th
    ECHO_E s_lk_tr_Visible
    ECHO_LIT s_lm_th2
    ECHO_E s_lk_tr_Action
    ECHO_LIT s_lm_th_c

    ; Query links
    mov rdi, 384
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_list1
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_lk_sql_list2
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_lk_sql_list3
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_list4
    BUF_STR r13, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r13, s_lk_sql_list5
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_list6
    BUF_STR r13, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r13, s_lk_sql_list7
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_lk_sql_list8
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_lk_sql_list9
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_list10
    mov rdi, [rsp + 0]
    lea rsi, [s_lk_All]
    call str_eq
    test rax, rax
    jnz .df_ord_sql
    BUF_LIT r13, s_lk_sql_list_w
    mov rdi, [rsp + 0]
    mov rsi, 10
    call str_intval
    BUF_I64 r13, rax
.df_ord_sql:
    BUF_LIT r13, s_lk_sql_list_o
    BUF_STR r13, [rsp + 16]
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .df_mult

    xor r12d, r12d
    mov rdi, rbx
    call arr_iter_reset
.lk_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .df_mult
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    inc r12

    ECHO_LIT s_lm_r1
    test r12, 1
    jnz .lk_r2
    ECHO_LIT s_lk_cls_alt
.lk_r2:
    ECHO_LIT s_lm_r2
    mov rdi, r13
    lea rsi, [s_lk_k_link_name_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov r14, rax                ; escaped link_name
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_lm_r3
    mov rdi, r13
    lea rsi, [s_lk_k_link_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    push rax
    lea rdi, [s_lk_tr_DescFmt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1

    ECHO_LIT s_lm_r4
    mov rdi, r13
    lea rsi, [s_lk_k_link_url_bytes]
    call adm_arr_str
    mov r15, rax
    mov rdi, r15
    call adm_echo_esc
    ECHO_LIT s_lm_r5
    lea rdi, [s_lk_tr_VisitFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r14
    call adm_echo_sprintf1
    ECHO_LIT s_lm_r6
    mov rdi, r15
    call url_shorten
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lm_r7

    mov rdi, r13
    lea rsi, [s_lk_k_category_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lm_td
    mov rdi, r13
    lea rsi, [s_lk_k_link_rel_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lm_tdc

    mov rdi, r13
    lea rsi, [s_lk_k_link_image_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .img_no
    ECHO_E s_lk_tr_Yes
    jmp .vis_col
.img_no:
    ECHO_E s_lk_tr_No
.vis_col:
    ECHO_LIT s_lm_tdc
    mov rdi, r13
    lea rsi, [s_lk_k_link_vis_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .vis_no
    ECHO_E s_lk_tr_Yes
    jmp .act_cols
.vis_no:
    ECHO_E s_lk_tr_No
.act_cols:
    ECHO_LIT s_lm_tdc_end
    mov rdi, r13
    lea rsi, [s_lk_k_user_level_bytes]
    call adm_arr_int
    cmp rax, [g_user_level]
    jg .no_lbtns

    mov rdi, r13
    lea rsi, [s_lk_k_link_id_bytes]
    call adm_arr_int
    mov r14, rax
    ECHO_LIT s_lm_ed1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_lm_ed2
    ECHO_E s_lk_tr_Edit
    ECHO_LIT s_lm_del1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_lm_del2
    ECHO_E s_lk_tr_DelLnkConf
    ECHO_LIT s_lm_del3
    ECHO_E s_lk_tr_Delete
    ECHO_LIT s_lm_chk1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_lm_chk2
    jmp .lk_trc
.no_lbtns:
    ECHO_LIT s_lm_nobtn
.lk_trc:
    ECHO_LIT s_lm_trc
    jmp .lk_loop

.df_mult:
    ECHO_LIT s_lm_mult1
    ECHO_E s_lk_tr_MgmtMult
    ECHO_LIT s_lm_mult2
    ECHO_E s_lk_tr_UseChks
    ECHO_LIT s_lm_mult3
    ECHO_E s_lk_tr_AssignOwn
    ECHO_LIT s_lm_mult4

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_usrs1
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_lk_sql_usrs2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .df_mult_end
    mov rdi, rbx
    call arr_iter_reset
.uo_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .df_mult_end
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    ECHO_LIT s_lm_uo_o1
    mov rdi, r13
    lea rsi, [s_lk_k_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_lm_f_o2
    ECHO_LIT s_lk_dd_gt
    mov rdi, r13
    lea rsi, [s_lk_k_user_login_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lm_f4
    jmp .uo_loop

.df_mult_end:
    ECHO_LIT s_lm_mult5
    ECHO_E s_lk_tr_Go
    ECHO_LIT s_lm_mult6
    ECHO_E s_lk_tr_ToggleVis
    ECHO_LIT s_lm_mult7
    ECHO_E s_lk_tr_MoveCat
    lea rdi, [s_lk_k_category_bytes]
    xor esi, esi
    call _lk_category_dropdown
    ECHO_LIT s_lm_mult8
    ECHO_E s_lk_tr_Go
    ECHO_LIT s_lm_mult9
    ECHO_E s_lk_tr_ToggleChks
    ECHO_LIT s_lm_mult10

.footer:
    call wp_admin_footer
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/link-add.php:1
; void wp_admin_link_add_handler(void)
; ============================================================================
global wp_admin_link_add_handler
wp_admin_link_add_handler:
    sub rsp, 8
    mov qword [g_lnk_rel], 0
    call wp_admin_boot
    lea rdi, [s_lk_tr_AddLink]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_lk_mgr_php]
    mov [g_parent_file], rax
    mov qword [g_adm_xfn], 1
    call wp_admin_header

    lea rdi, [s_lk_k_added_bytes]
    call adm_get_str
    cmp qword [rax + STR_LEN], 0
    je .form
    ECHO_LIT s_lf_upd1
    ECHO_E s_lk_tr_LinkAdded
    ECHO_LIT s_lf_upd2
.form:
    xor edi, edi
    xor esi, esi
    call _lk_render_link_form
    ; Bookmarklet wrap
    ECHO_LIT s_lf_bm_wrap1
    lea rdi, [s_lk_k_siteurl_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_lf_bm_js1]
    lea rdx, [s_lf_bm_js2]
    call adm_str_cat3
    push rax
    lea rdi, [s_lk_tr_LinkThis]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_lf_bm_wrap2
    call wp_admin_footer
    add rsp, 8
    ret

; Helper: read Y/N checkbox POST param (rdi = cstr) -> s_lk_Y or s_lk_N
_lc_yn:
    sub rsp, 8
    call adm_post_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .yn_n
    lea rax, [s_lk_Y]
    add rsp, 8
    ret
.yn_n:
    lea rax, [s_lk_N]
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/link-categories.php:1
; void wp_admin_link_cats_handler(void) — PATCHED CSRF + SQLi + XSS
; ============================================================================
global wp_admin_link_cats_handler
wp_admin_link_cats_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56

    call wp_admin_boot
    lea rdi, [s_lk_tr_LinkCats]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_lk_mgr_php]
    mov [g_parent_file], rax

    lea rdi, [s_lk_k_action_bytes]
    call adm_req_str
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_lk_act_addcat]
    call str_eq
    test rax, rax
    jnz .lc_addcat

    mov rdi, rbx
    lea rsi, [s_lk_act_Delete]
    call str_eq
    test rax, rax
    jnz .lc_delete

    mov rdi, rbx
    lea rsi, [s_lk_act_Edit]
    call str_eq
    test rax, rax
    jnz .lc_edit

    mov rdi, rbx
    lea rsi, [s_lk_act_editedcat]
    call str_eq
    test rax, rax
    jnz .lc_editedcat

    jmp .lc_default

.lc_addcat:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .lca_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.lca_ok:
    mov rdi, 512
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_lk_sql_ins1
    BUF_STR r12, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r12, s_lk_sql_lc_ins2
    lea rdi, [s_lk_k_cat_name_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_auto_toggle_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_show_images_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_show_desc_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_show_rating_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_show_updated_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_sort_order_bytes]
    call adm_post_str
    mov rdi, rax
    call _lk_valid_sort
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_sort_desc_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_txt_before_bytes]
    call adm_post_str
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_txt_after_bytes]
    call adm_post_str
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_sep
    lea rdi, [s_lk_k_txt_all_bytes]
    call adm_post_str
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_ins_num1
    lea rdi, [s_lk_k_list_limit_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .lca_lim
    mov rax, -1
    jmp .lca_lim_ok
.lca_lim:
    mov rdi, rax
    mov rsi, 10
    call str_intval
.lca_lim_ok:
    BUF_I64 r12, rax
    BUF_LIT r12, s_lk_sql_rp
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    lea rdi, [s_lk_cats_php]
    call adm_header_loc

.lc_delete:
    call check_admin_referer
    lea rdi, [s_lk_k_cat_id_bytes]
    call adm_get_int
    mov r12, rax
    cmp r12, 1
    jne .lcd_lvl
    mov rdi, r12
    call get_linkcatname
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    push rax
    lea rdi, [s_lk_tr_cantdelc]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.lcd_lvl:
    cmp qword [g_user_level], 5
    jge .lcd_do
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.lcd_do:
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_del1
    BUF_STR r13, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r13, s_lk_sql_lc_del2
    BUF_I64 r13, r12
    BUF_LIT r13, s_lk_sql_sq
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_upd1
    BUF_STR r13, [g_wpdb + WPDB_LINKS]
    BUF_LIT r13, s_lk_sql_lc_mov2
    BUF_I64 r13, r12
    BUF_LIT r13, s_lk_sql_sq
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    lea rdi, [s_lk_cats_php]
    call adm_header_loc

.lc_editedcat:
    call check_admin_referer
    cmp qword [g_user_level], 5
    jge .lce_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.lce_ok:
    ; link-categories.php:208-209: if (isset($_POST["submit"]))
    mov rdi, [g_POST]
    lea rsi, [s_lk_k_submit_bytes]
    call adm_arr_isset
    test rax, rax
    jz .lce_redir
    lea rdi, [s_lk_k_cat_id_bytes]
    call adm_post_int
    mov r13, rax
    mov rdi, 512
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_lk_sql_upd1
    BUF_STR r12, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r12, s_lk_sql_lc_upd2
    lea rdi, [s_lk_k_cat_name_bytes]
    call adm_post_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd3
    lea rdi, [s_lk_k_auto_toggle_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd4
    lea rdi, [s_lk_k_show_images_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd5
    lea rdi, [s_lk_k_show_desc_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd6
    lea rdi, [s_lk_k_show_rating_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd7
    lea rdi, [s_lk_k_show_updated_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd8
    lea rdi, [s_lk_k_sort_order_bytes]
    call adm_post_str
    mov rdi, rax
    call _lk_valid_sort
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd9
    lea rdi, [s_lk_k_sort_desc_bytes]
    call _lc_yn
    BUF_STR r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd10
    lea rdi, [s_lk_k_txt_before_bytes]
    call adm_post_str
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd11
    lea rdi, [s_lk_k_txt_after_bytes]
    call adm_post_str
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd12
    lea rdi, [s_lk_k_txt_all_bytes]
    call adm_post_str
    BUF_ESC r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd13
    lea rdi, [s_lk_k_list_limit_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .lce_lim
    mov rax, -1
    jmp .lce_lim_ok
.lce_lim:
    mov rdi, rax
    mov rsi, 10
    call str_intval
.lce_lim_ok:
    BUF_I64 r12, rax
    BUF_LIT r12, s_lk_sql_lc_upd14
    BUF_I64 r12, r13
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    call wpdb_query
.lce_redir:
    lea rdi, [s_lk_cats_php]
    call adm_header_loc

.lc_edit:
    call wp_admin_header
    lea rdi, [s_lk_k_cat_id_bytes]
    call adm_get_int
    mov r12, rax
    mov rdi, 256
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_lk_sql_lc_sel1
    BUF_STR r13, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r13, s_lk_sql_lc_sel_w
    BUF_I64 r13, r12
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .lc_footer
    mov r13, rax
    ECHO_LIT s_lc_ed_f1
    mov rdi, r13
    lea rsi, [s_lk_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    push rax
    lea rdi, [s_lk_tr_EditCatFmt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_lc_ed_f2
    mov rdi, r12
    call adm_echo_int
    ECHO_LIT s_lc_ed_f3
    ECHO_E s_lk_tr_CatOpts
    ECHO_LIT s_lc_f4
    ECHO_E s_lk_tr_NameC
    ECHO_LIT s_lc_f_nm1
    mov rdi, r13
    lea rsi, [s_lk_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lc_f_nm2
    ECHO_E s_lk_tr_ShowC
    ECHO_LIT s_lc_ed_sh1
    mov rdi, r13
    lea rsi, [s_lk_k_show_images_bytes]
    call adm_arr_str
    lea rsi, [s_lk_Y]
    mov rdi, rax
    call checked
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Image
    ECHO_LIT s_lc_ed_sh3
    mov rdi, r13
    lea rsi, [s_lk_k_show_desc_bytes]
    call adm_arr_str
    lea rsi, [s_lk_Y]
    mov rdi, rax
    call checked
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Description
    ECHO_LIT s_lc_f_sh3_h
    ECHO_E s_lk_tr_ShownTitle
    ECHO_LIT s_lc_ed_sh4
    mov rdi, r13
    lea rsi, [s_lk_k_show_rating_bytes]
    call adm_arr_str
    lea rsi, [s_lk_Y]
    mov rdi, rax
    call checked
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Rating
    ECHO_LIT s_lc_ed_sh5
    mov rdi, r13
    lea rsi, [s_lk_k_show_updated_bytes]
    call adm_arr_str
    lea rsi, [s_lk_Y]
    mov rdi, rax
    call checked
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Updated
    ECHO_LIT s_lc_f_sh5_h
    ECHO_E s_lk_tr_ShownTitle
    ECHO_LIT s_lc_f_so1
    ECHO_E s_lk_tr_SortOrdC
    ECHO_LIT s_lc_f_so2
    mov rdi, r13
    lea rsi, [s_lk_k_sort_order_bytes]
    call adm_arr_str
    mov r14, rax                ; sort_order Str*
    ECHO_LIT s_lc_ed_so_name
    mov rdi, r14
    lea rsi, [s_lk_col_name]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Name
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_so_id
    mov rdi, r14
    lea rsi, [s_lk_col_id]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Id
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_so_url
    mov rdi, r14
    lea rsi, [s_lk_col_url]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_URL
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_so_rating
    mov rdi, r14
    lea rsi, [s_lk_col_rating]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Rating
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_so_updated
    mov rdi, r14
    lea rsi, [s_lk_col_updated]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Updated
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_so_rand
    mov rdi, r14
    lea rsi, [s_lk_col_rand]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_Random
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_so_length
    mov rdi, r14
    lea rsi, [s_lk_col_length]
    call _lk_sel_dq
    ECHO_LIT s_lk_dd_gt
    ECHO_E s_lk_tr_NameLen
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_ed_sd1
    mov rdi, r13
    lea rsi, [s_lk_k_sort_desc_bytes]
    call adm_arr_str
    lea rsi, [s_lk_Y]
    mov rdi, rax
    call checked
    ECHO_LIT s_lc_f_sd2
    ECHO_E s_lk_tr_Desc
    ECHO_LIT s_lc_f_lim1
    ECHO_E s_lk_tr_LimitC
    ECHO_LIT s_lc_f_lim2
    mov rdi, r13
    lea rsi, [s_lk_k_list_limit_bytes]
    call adm_arr_int
    cmp rax, -1
    je .lce_lim_empty
    mov rdi, rax
    call adm_echo_int
.lce_lim_empty:
    ECHO_LIT s_lc_ed_lim3
    ECHO_E s_lk_tr_LimitHint
    ECHO_LIT s_lc_f_tog1
    ECHO_E s_lk_tr_ToggleC
    ECHO_LIT s_lc_ed_tog2
    mov rdi, r13
    lea rsi, [s_lk_k_auto_toggle_bytes]
    call adm_arr_str
    lea rsi, [s_lk_Y]
    mov rdi, rax
    call checked
    ECHO_LIT s_lc_f_tog3
    ECHO_E s_lk_tr_AutoTogLbl
    ECHO_LIT s_lc_f_fmt1
    ECHO_E s_lk_tr_Formatting
    ECHO_LIT s_lc_f_fmt2
    ECHO_E s_lk_tr_BefLink
    ECHO_LIT s_lc_f_bf1
    mov rdi, r13
    lea rsi, [s_lk_k_txt_before_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lc_f_bf2
    ECHO_E s_lk_tr_BetwLink
    ECHO_LIT s_lc_f_bt1
    mov rdi, r13
    lea rsi, [s_lk_k_txt_after_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lc_f_bf2
    ECHO_E s_lk_tr_AftLink
    ECHO_LIT s_lc_f_af1
    mov rdi, r13
    lea rsi, [s_lk_k_txt_all_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_lc_f_sub1
    ECHO_E s_lk_tr_SaveCatBtn
    ECHO_LIT s_lc_ed_sub2
    jmp .lc_footer

.lc_default:
    call wp_admin_header
    cmp qword [g_user_level], 5
    jge .lcd_list
    lea rdi, [s_lk_tr_noperm_c]
    call adm_die_tr
.lcd_list:
    ECHO_LIT s_lc_t1
    ECHO_E s_lk_tr_LinkCatsC
    ECHO_LIT s_lc_t2
    ECHO_E s_lk_tr_Name
    ECHO_LIT s_lc_th2
    ECHO_E s_lk_tr_ID
    ECHO_LIT s_lc_th2
    ECHO_E s_lk_tr_ToggleQ
    ECHO_LIT s_lc_th_sh
    ECHO_E s_lk_tr_Show
    ECHO_LIT s_lc_th2
    ECHO_E s_lk_tr_SortOrd
    ECHO_LIT s_lc_th2
    ECHO_E s_lk_tr_DescQ
    ECHO_LIT s_lc_th_fm
    ECHO_E s_lk_tr_Formatting
    ECHO_LIT s_lc_th2
    ECHO_E s_lk_tr_Limit
    ECHO_LIT s_lc_th_r2
    ECHO_E s_lk_tr_Images
    ECHO_LIT s_lc_th_t
    ECHO_E s_lk_tr_Description
    ECHO_LIT s_lc_th_t
    ECHO_E s_lk_tr_Rating
    ECHO_LIT s_lc_th_t
    ECHO_E s_lk_tr_Updated
    ECHO_LIT s_lc_th_t
    ECHO_E s_lk_tr_Before
    ECHO_LIT s_lc_th_t
    ECHO_E s_lk_tr_Between
    ECHO_LIT s_lc_th_t
    ECHO_E s_lk_tr_After
    ECHO_LIT s_lc_th_end

    mov rdi, 256
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_lk_sql_lc_sel1
    BUF_STR r12, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r12, s_lk_sql_cats2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .lcd_add
    xor r12d, r12d
    mov rdi, rbx
    call arr_iter_reset
.lcr_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .lcd_add
    mov rax, [rax + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]
    inc r12
    ECHO_LIT s_lc_r1
    test r12, 1
    jz .lcr_r2
    ECHO_LIT s_lk_cls_alt
.lcr_r2:
    ECHO_LIT s_lc_r2
    mov rdi, r13
    lea rsi, [s_lk_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_lc_td_id
    mov rdi, r13
    lea rsi, [s_lk_k_cat_id_bytes]
    call adm_arr_int
    mov r14, rax
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_auto_toggle_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .lcr_atn
    ECHO_E s_lk_tr_Yes
    jmp .lcr_si
.lcr_atn:
    ECHO_E s_lk_tr_No
.lcr_si:
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_show_images_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .lcr_sin
    ECHO_E s_lk_tr_Yes
    jmp .lcr_sd
.lcr_sin:
    ECHO_E s_lk_tr_No
.lcr_sd:
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_show_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .lcr_sdn
    ECHO_E s_lk_tr_Yes
    jmp .lcr_sr
.lcr_sdn:
    ECHO_E s_lk_tr_No
.lcr_sr:
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_show_rating_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .lcr_srn
    ECHO_E s_lk_tr_Yes
    jmp .lcr_su
.lcr_srn:
    ECHO_E s_lk_tr_No
.lcr_su:
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_show_updated_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .lcr_sun
    ECHO_E s_lk_tr_Yes
    jmp .lcr_so
.lcr_sun:
    ECHO_E s_lk_tr_No
.lcr_so:
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_sort_order_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_sort_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_lk_Y]
    call str_eq
    test rax, rax
    jz .lcr_sdesc_n
    ECHO_E s_lk_tr_Yes
    jmp .lcr_bf
.lcr_sdesc_n:
    ECHO_E s_lk_tr_No
.lcr_bf:
    ECHO_LIT s_lc_nw1
    mov rdi, r13
    lea rsi, [s_lk_k_txt_before_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlentities
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_lc_nw2
    mov rdi, r13
    lea rsi, [s_lk_k_txt_after_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlentities
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_lc_nw2
    mov rdi, r13
    lea rsi, [s_lk_k_txt_all_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlentities
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_lc_td
    mov rdi, r13
    lea rsi, [s_lk_k_list_limit_bytes]
    call adm_arr_int
    cmp rax, -1
    jne .lcr_lim_n
    ECHO_E s_lk_tr_none
    jmp .lcr_act
.lcr_lim_n:
    mov rdi, rax
    call adm_echo_int
.lcr_act:
    ECHO_LIT s_lc_ed1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_lc_ed2
    ECHO_E s_lk_tr_Edit
    ECHO_LIT s_lc_del1
    mov rdi, r14
    call adm_echo_int
    ECHO_LIT s_lc_del2
    ECHO_E s_lk_tr_DelCatConf
    ECHO_LIT s_lc_del3
    ECHO_E s_lk_tr_Delete
    ECHO_LIT s_lc_rc
    jmp .lcr_loop

.lcd_add:
    ECHO_LIT s_lc_t_end1
    ECHO_E s_lk_tr_CatDefHint
    ECHO_LIT s_lc_t_end2

    ; Add a Link Category form
    ECHO_LIT s_lc_f1
    lea rdi, [s_lk_act_addcat]
    call adm_echo_s
    ECHO_LIT s_lc_f2
    ECHO_E s_lk_tr_AddLCatH
    ECHO_LIT s_lc_f3
    ECHO_E s_lk_tr_CatOpts
    ECHO_LIT s_lc_f4
    ECHO_E s_lk_tr_NameC
    ECHO_LIT s_lc_f_nm1_add
    ECHO_E s_lk_tr_ShowC
    ECHO_LIT s_lc_f_sh1
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Image
    ECHO_LIT s_lc_f_sh3
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Description
    ECHO_LIT s_lc_f_sh3_h
    ECHO_E s_lk_tr_ShownTitle
    ECHO_LIT s_lc_f_sh4
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Rating
    ECHO_LIT s_lc_f_sh5
    ECHO_LIT s_lc_f_sh2
    ECHO_E s_lk_tr_Updated
    ECHO_LIT s_lc_f_sh5_h
    ECHO_E s_lk_tr_ShownTitle
    ECHO_LIT s_lc_f_so1
    ECHO_E s_lk_tr_SortOrdC
    ECHO_LIT s_lc_f_so2
    ECHO_LIT s_lc_so_o1
    lea rdi, [s_lk_col_name]
    call adm_echo_s
    ECHO_LIT s_lc_so_o2
    ECHO_E s_lk_tr_Name
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_so_o1
    lea rdi, [s_lk_col_id]
    call adm_echo_s
    ECHO_LIT s_lc_so_o2
    ECHO_E s_lk_tr_Id
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_so_o1
    lea rdi, [s_lk_col_url]
    call adm_echo_s
    ECHO_LIT s_lc_so_o2
    ECHO_E s_lk_tr_URL
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_so_o1
    lea rdi, [s_lk_col_rating]
    call adm_echo_s
    ECHO_LIT s_lc_so_o2
    ECHO_E s_lk_tr_Rating
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_so_o1
    lea rdi, [s_lk_col_updated]
    call adm_echo_s
    ECHO_LIT s_lc_so_o2
    ECHO_E s_lk_tr_Updated
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_so_o1
    lea rdi, [s_lk_col_rand]
    call adm_echo_s
    ECHO_LIT s_lc_so_o2
    ECHO_E s_lk_tr_Random
    ECHO_LIT s_lc_so_oc
    ECHO_LIT s_lc_f_sd1
    ECHO_LIT s_lc_f_sd2
    ECHO_E s_lk_tr_Desc
    ECHO_LIT s_lc_f_lim1
    ECHO_E s_lk_tr_LimitC
    ECHO_LIT s_lc_f_lim2
    ECHO_LIT s_lc_f_lim3
    ECHO_E s_lk_tr_LimitHint
    ECHO_LIT s_lc_f_tog1
    ECHO_E s_lk_tr_ToggleC
    ECHO_LIT s_lc_f_tog2
    ECHO_LIT s_lc_f_tog3
    ECHO_E s_lk_tr_AutoTogLbl
    ECHO_LIT s_lc_f_fmt1
    ECHO_E s_lk_tr_Formatting
    ECHO_LIT s_lc_f_fmt2
    ECHO_E s_lk_tr_BefLink
    ECHO_LIT s_lc_f_bf1
    ECHO_LIT s_lc_def_li_o
    ECHO_LIT s_lc_f_bf2
    ECHO_E s_lk_tr_BetwLink
    ECHO_LIT s_lc_f_bt1
    ECHO_LIT s_lc_def_br
    ECHO_LIT s_lc_f_bf2
    ECHO_E s_lk_tr_AftLink
    ECHO_LIT s_lc_f_af1
    ECHO_LIT s_lc_def_li_c
    ECHO_LIT s_lc_f_sub1
    ECHO_E s_lk_tr_AddCatBtn
    ECHO_LIT s_lc_f_sub2

    ECHO_LIT s_lc_note1
    ECHO_E s_lk_tr_NoteC
    ECHO_LIT s_lc_note2
    mov rdi, 1
    call get_linkcatname
    push rax
    lea rdi, [s_lk_tr_NoteBody]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_lc_note3

.lc_footer:
    call wp_admin_footer
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/link-parse-opml.php:21
; XML startElement callback for OPML outline items
; ============================================================================
_opml_start_el:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; result PhpArray* {names, urls, targets, descriptions, feeds}
    mov r12, rdx                ; attrs PhpArray*

    mov rdi, rsi
    lea rsi, [s_lk_OUTLINE]
    call str_ieq
    test rax, rax
    jz .done

    ; Extract URL/HTMLURL, TEXT/TITLE, TARGET, DESCRIPTION, XMLURL
    mov rdi, r12
    lea rsi, [s_lk_HTMLURL_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .got_url
    mov rdi, r12
    lea rsi, [s_lk_URL_bytes]
    call adm_arr_str
.got_url:
    mov r13, rax                ; url

    mov rdi, r12
    lea rsi, [s_lk_TITLE_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .got_nm
    mov rdi, r12
    lea rsi, [s_lk_TEXT_bytes]
    call adm_arr_str
.got_nm:
    mov r14, rax                ; name

    ; Push name
    mov rdi, rbx
    lea rsi, [s_lk_k_names]
    call arr_get_str
    mov rdi, [rax + ZVAL_VAL]
    push rdi
    mov rdi, r14
    call zval_str
    pop rdi
    mov rsi, rax
    call arr_push

    ; Push url
    mov rdi, rbx
    lea rsi, [s_lk_k_urls]
    call arr_get_str
    mov rdi, [rax + ZVAL_VAL]
    push rdi
    mov rdi, r13
    call zval_str
    pop rdi
    mov rsi, rax
    call arr_push

    ; Push target
    mov rdi, rbx
    lea rsi, [s_lk_k_targets]
    call arr_get_str
    push qword [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_lk_TARGET_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    pop rdi
    mov rsi, rax
    call arr_push

    ; Push description
    mov rdi, rbx
    lea rsi, [s_lk_k_descs]
    call arr_get_str
    push qword [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_lk_DESCRIPTION_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    pop rdi
    mov rsi, rax
    call arr_push

    ; Push feed
    mov rdi, rbx
    lea rsi, [s_lk_k_feeds]
    call arr_get_str
    push qword [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_lk_XMLURL_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    pop rdi
    mov rsi, rax
    call arr_push

.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

_opml_end_el:
    ret

; ============================================================================
; source: wp-admin/link-parse-opml.php:1
; PhpArray* wp_admin_parse_opml(Str* opml_xml)
; ============================================================================
global wp_admin_parse_opml
wp_admin_parse_opml:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; opml_xml

    call arr_new
    mov rbx, rax
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_lk_k_names]
    mov rdx, rax
    call arr_set_str

    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_lk_k_urls]
    mov rdx, rax
    call arr_set_str

    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_lk_k_targets]
    mov rdx, rax
    call arr_set_str

    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_lk_k_descs]
    mov rdx, rax
    call arr_set_str

    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_lk_k_feeds]
    mov rdx, rax
    call arr_set_str

    call xml_parser_create
    mov r13, rax
    mov rdi, r13
    mov rsi, rbx
    call xml_set_user_data
    mov rdi, r13
    lea rsi, [_opml_start_el]
    lea rdx, [_opml_end_el]
    call xml_set_element_handler
    mov rdi, r13
    mov rsi, r12
    mov rdx, 1
    call xml_parse

    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/link-import.php:1
; void wp_admin_link_import_handler(void) — PATCHED CSRF + upload + SSRF + SQLi
; ============================================================================
global wp_admin_link_import_handler
wp_admin_link_import_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40

    call wp_admin_boot
    lea rdi, [s_lk_tr_ImpBlogroll]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_lk_mgr_php]
    mov [g_parent_file], rax

    lea rdi, [s_lk_k_step_bytes]
    call adm_post_int
    cmp rax, 1
    je .step1

    ; --- Step 0 ---
    call wp_admin_header
    cmp qword [g_user_level], 5
    jge .s0_ok
    lea rdi, [s_lk_tr_cheat2]
    call adm_die_tr
.s0_ok:
    ECHO_LIT s_li_s0_1
    ECHO_E s_lk_tr_ImpHead
    ECHO_LIT s_li_s0_2
    ECHO_E s_lk_tr_ImpStep1
    ECHO_LIT s_li_s0_3
    ECHO_E s_lk_tr_ImpStep2
    ECHO_LIT s_li_s0_4
    ECHO_E s_lk_tr_ImpStep3
    ECHO_LIT s_li_s0_5
    ECHO_E s_lk_tr_YourOPML
    ECHO_LIT s_li_s0_6
    ECHO_E s_lk_tr_ImpOrUp
    ECHO_LIT s_li_s0_7
    ECHO_E s_lk_tr_UpFile
    ECHO_LIT s_li_s0_8
    ECHO_E s_lk_tr_SelCat
    ECHO_LIT s_li_s0_9
    ECHO_E s_lk_tr_CatC
    ECHO_LIT s_li_s0_10

    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_lk_sql_cats1
    BUF_STR r12, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r12, s_lk_sql_cats2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .s0_end
    mov rdi, rbx
    call arr_iter_reset
.s0_cloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .s0_end
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    ECHO_LIT s_li_opt1
    mov rdi, r12
    lea rsi, [s_lk_k_cat_id_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_lm_f_o2
    ECHO_LIT s_lk_dd_gt
    mov rdi, r12
    lea rsi, [s_lk_k_cat_id_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_lk_dd_col
    mov rdi, r12
    lea rsi, [s_lk_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_lm_f4
    jmp .s0_cloop
.s0_end:
    ECHO_LIT s_li_s0_11
    ECHO_E s_lk_tr_ImportBtn
    ECHO_LIT s_li_s0_12
    jmp .li_done

    ; --- Step 1 (PATCHED) ---
.step1:
    call check_admin_referer
    call wp_admin_header
    cmp qword [g_user_level], 5
    jge .s1_ok
    lea rdi, [s_lk_tr_cheat]
    call adm_die_tr
.s1_ok:
    ECHO_LIT s_li_s1_1
    ECHO_E s_lk_tr_Importing
    ECHO_LIT s_li_s1_2

    lea rdi, [s_lk_k_cat_id_bytes]
    call adm_post_int
    cmp rax, 0
    jg .s1_cid
    mov rax, 1
.s1_cid:
    mov [rsp + 0], rax          ; cat_id

    xor r12d, r12d              ; opml Str*
    lea rdi, [s_lk_k_opml_url_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .s1_upload
    mov rdi, rax
    call wp_remote_fopen
    mov r12, rax
    jmp .s1_parse

.s1_upload:
    ; Read uploaded OPML directly from $_FILES['userfile'] (never write to webroot!)
    mov rdi, [g_FILES]
    lea rsi, [s_lk_k_userfile_bytes]
    call arr_get_cstr
    test rax, rax
    jz .s1_up_err
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .s1_up_err
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    lea rsi, [s_lk_k_content_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .s1_got_up
    mov rdi, rbx
    lea rsi, [s_lk_k_tmp_name_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    je .s1_up_err
    mov rdi, [rax + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .s1_up_err
.s1_got_up:
    mov r12, rax
    jmp .s1_parse
.s1_up_err:
    ECHO_E s_lk_tr_UpErr

.s1_parse:
    test r12, r12
    jz .s1_no_opml
    cmp qword [r12 + STR_LEN], 0
    je .s1_no_opml

    mov rdi, r12
    call wp_admin_parse_opml
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_lk_k_names]
    call arr_get_str
    mov r12, [rax + ZVAL_VAL]   ; names
    mov rdi, rbx
    lea rsi, [s_lk_k_urls]
    call arr_get_str
    mov r13, [rax + ZVAL_VAL]   ; urls
    mov rdi, rbx
    lea rsi, [s_lk_k_descs]
    call arr_get_str
    mov r14, [rax + ZVAL_VAL]   ; descriptions
    mov rdi, rbx
    lea rsi, [s_lk_k_feeds]
    call arr_get_str
    mov r15, [rax + ZVAL_VAL]   ; feeds

    mov rdi, r12
    call arr_count
    mov [rsp + 8], rax          ; link_count
    mov qword [rsp + 16], 0     ; i = 0
.s1_loop:
    mov rcx, [rsp + 16]
    cmp rcx, [rsp + 8]
    jge .s1_done
    mov rdi, 256
    call adm_new_buf
    push rax
    BUF_LIT rax, s_lk_sql_ins1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_LINKS]
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_opml_ins2
    mov rdi, r13
    mov rsi, [rsp + 16 + 8]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; url_sql
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_sep
    mov rdi, r12
    mov rsi, [rsp + 16 + 8]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov [rsp + 24 + 8], rax     ; save name Str*
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; name_sql
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_opml_t
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 0 + 8]  ; cat_id
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_ins_num2
    mov rdi, r14
    mov rsi, [rsp + 16 + 8]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; desc_sql
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_ins_num1
    mov rax, [rsp]
    BUF_I64 rax, [g_user_ID]
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_ins_num2
    mov rdi, r15
    mov rsi, [rsp + 16 + 8]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; feed_sql
    mov rax, [rsp]
    BUF_LIT rax, s_lk_sql_ins_end
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, [rsp + 24]
    mov rsi, 1
    call wp_specialchars
    push rax
    lea rdi, [s_lk_tr_InsFmt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1

    inc qword [rsp + 16]
    jmp .s1_loop

.s1_done:
    ECHO_LIT s_li_s1_p1
    mov rdi, [rsp + 8]
    call str_from_i64
    push rax
    mov rdi, [rsp + 0 + 8]
    call str_from_i64
    push rax
    lea rdi, [s_lk_tr_DoneFmt]
    xor esi, esi
    call __
    pop rdx                     ; cat_id str
    pop rsi                     ; link_count str
    mov rdi, rax
    lea rcx, [s_lk_mgr_php]
    call adm_echo_sprintf3
    ECHO_LIT s_li_s1_p2
    jmp .li_done

.s1_no_opml:
    ECHO_LIT s_li_s1_p1
    ECHO_E s_lk_tr_NeedOPML
    ECHO_LIT s_li_s1_p2

.li_done:
    ECHO_LIT s_li_end
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/update-links.php:1
; void wp_admin_update_links_handler(void)
; ============================================================================
global wp_admin_update_links_handler
wp_admin_update_links_handler:
    push rbx
    push r12
    sub rsp, 8
    lea rdi, [s_lk_k_use_lu_bytes]
    call adm_opt_int
    test rax, rax
    jnz .enabled
    lea rdi, [s_lk_feat_dis]
    call adm_die
.enabled:
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_lk_sql_uris1
    BUF_STR rbx, [g_wpdb + WPDB_LINKS]
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    test rax, rax
    jz .no_links
    mov rbx, rax
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .no_links
    ; Post to api.pingomatic.com via Snoopy with 5s timeout (no-op if offline)
    call snoopy_new
    mov r12, rax
    mov qword [r12 + SNOOPY_READ_TIMEOUT], 5
    mov qword [r12 + SNOOPY_FP_TIMEOUT], 5
    mov rdi, r12
    lea rsi, [s_lk_pingo_url]
    call snoopy_fetch
    add rsp, 8
    pop r12
    pop rbx
    ret
.no_links:
    lea rdi, [s_lk_no_links]
    call adm_die
