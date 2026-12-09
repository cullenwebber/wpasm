; ============================================================================
; src/wp-admin/post.asm — Post/Page/Comment Editor, CRUD, Bookmarklet, Sidebar
; Ported from reference/wp-patched/wp-admin/{post,edit-form,edit-form-advanced,
;   edit-page-form,edit-form-comment,page-new,bookmarklet,sidebar}.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_POST
%include "admin_internal.inc"

section .bss
align 8
post_state_start:
g_p_content:        resq 1
g_p_excerpt:        resq 1
g_p_edited_title:   resq 1
g_p_post_status:    resq 1
g_p_comment_status: resq 1
g_p_ping_status:    resq 1
g_p_post_password:  resq 1
g_p_to_ping:        resq 1
g_p_pinged:         resq 1
g_p_post_name:      resq 1
g_p_post_parent:    resq 1
g_p_post_author:    resq 1
g_p_menu_order:     resq 1
g_p_page_template:  resq 1
g_p_default_cat:    resq 1
g_p_comment_id:     resq 1
post_state_end:

section .rodata
; Actions & values
DEFSTR s_po_empty,          ""
DEFSTR s_po_post,           "post"
DEFSTR s_po_edit,           "edit"
DEFSTR s_po_editpost,       "editpost"
DEFSTR s_po_delete,         "delete"
DEFSTR s_po_editcomment,    "editcomment"
DEFSTR s_po_confdelcomm,    "confirmdeletecomment"
DEFSTR s_po_delcomm,        "deletecomment"
DEFSTR s_po_unappcomm,      "unapprovecomment"
DEFSTR s_po_mailappcomm,    "mailapprovecomment"
DEFSTR s_po_appcomm,        "approvecomment"
DEFSTR s_po_editedcomm,     "editedcomment"
DEFSTR s_po_draft,          "draft"
DEFSTR s_po_publish,        "publish"
DEFSTR s_po_private,        "private"
DEFSTR s_po_static,         "static"
DEFSTR s_po_open,           "open"
DEFSTR s_po_closed,         "closed"
DEFSTR s_po_hold,           "hold"
DEFSTR s_po_approve,        "approve"
DEFSTR s_po_1,              "1"
DEFSTR s_po_0,              "0"
DEFSTR s_po_spam,           "spam"
DEFSTR s_po_b,              "b"
DEFSTR s_po_redo,           "redo"
DEFSTR s_po_default,        "default"
DEFSTR s_po_mysql,          "mysql"
DEFSTR s_po_bookmarklet,    "bookmarklet"
DEFSTR s_po_sidebar,        "sidebar"
DEFSTR s_po_edit_php,       "edit.php"
DEFSTR s_po_post_php,       "post.php"
DEFSTR s_po_page_new_php,   "page-new.php"
DEFSTR s_po_edit_pages_php, "edit-pages.php"
DEFSTR s_po_slash,          "/"
DEFSTR s_po_dash,           "-"
DEFSTR s_po_sp,             " "
DEFSTR s_po_colon,          ":"
DEFSTR s_po_nl,             10
DEFSTR s_po_comma,          ","
DEFSTR s_po_comma_sp,       ", "
DEFSTR s_po_tpl_meta,       "_wp_page_template"
DEFSTR s_po_home,           "home"
DEFSTR s_po_name,           "name"
DEFSTR s_po_html_type,      "html_type"
DEFSTR s_po_blog_charset,   "blog_charset"

; Regexes
DEFSTR s_po_re_ws,          "|\s+|"
DEFSTR s_po_re_url,         "|[^a-z0-9-~+_.?#=&;,/:]|i"

; Filters & hooks
DEFSTR s_po_f_content_sp,   "content_save_pre"
DEFSTR s_po_f_excerpt_sp,   "excerpt_save_pre"
DEFSTR s_po_f_title_sp,     "title_save_pre"
DEFSTR s_po_f_status_sp,    "status_save_pre"
DEFSTR s_po_f_name_sp,      "name_save_pre"
DEFSTR s_po_f_content_ep,   "content_edit_pre"
DEFSTR s_po_f_excerpt_ep,   "excerpt_edit_pre"
DEFSTR s_po_f_title_ep,     "title_edit_pre"
DEFSTR s_po_f_comm_ep,      "comment_edit_pre"
DEFSTR s_po_f_comm_sp,      "comment_save_pre"
DEFSTR s_po_f_def_cont,     "default_content"
DEFSTR s_po_f_def_tit,      "default_title"
DEFSTR s_po_f_def_exc,      "default_excerpt"
DEFSTR s_po_f_the_cont,     "the_content"
DEFSTR s_po_hk_save,        "save_post"
DEFSTR s_po_hk_edit,        "edit_post"
DEFSTR s_po_hk_pub,         "publish_post"
DEFSTR s_po_hk_priv2pub,    "private_to_published"
DEFSTR s_po_hk_del,         "delete_post"
DEFSTR s_po_hk_delc,        "delete_comment"
DEFSTR s_po_hk_editc,       "edit_comment"
DEFSTR s_po_hk_simp_form,   "simple_edit_form"
DEFSTR s_po_hk_adv_form,    "edit_form_advanced"
DEFSTR s_po_hk_page_form,   "edit_page_form"
DEFSTR s_po_hk_footer,      "admin_footer"

; Form / DB / Option keys
DEFSTR s_po_k_action,       "action"
DEFSTR s_po_k_deletepost,   "deletepost"
DEFSTR s_po_k_HTTP_REF,     "HTTP_REFERER"
DEFSTR s_po_k_post_pb,      "post_pingback"
DEFSTR s_po_k_content,      "content"
DEFSTR s_po_k_excerpt,      "excerpt"
DEFSTR s_po_k_post_title,   "post_title"
DEFSTR s_po_k_post_cat,     "post_category"
DEFSTR s_po_k_post_status,  "post_status"
DEFSTR s_po_k_prev_status,  "prev_status"
DEFSTR s_po_k_post_name,    "post_name"
DEFSTR s_po_k_parent_id,    "parent_id"
DEFSTR s_po_k_menu_order,   "menu_order"
DEFSTR s_po_k_pauth_ov,     "post_author_override"
DEFSTR s_po_k_post_author,  "post_author"
DEFSTR s_po_k_user_ID,      "user_ID"
DEFSTR s_po_k_comm_status,  "comment_status"
DEFSTR s_po_k_ping_status,  "ping_status"
DEFSTR s_po_k_adv_view,     "advanced_view"
DEFSTR s_po_k_def_cstat,    "default_comment_status"
DEFSTR s_po_k_def_pstat,    "default_ping_status"
DEFSTR s_po_k_def_pbflag,   "default_pingback_flag"
DEFSTR s_po_k_def_cat,      "default_category"
DEFSTR s_po_k_def_rows,     "default_post_edit_rows"
DEFSTR s_po_k_adv_edit,     "advanced_edit"
DEFSTR s_po_k_use_tb,       "use_trackback"
DEFSTR s_po_k_siteurl,      "siteurl"
DEFSTR s_po_k_blogname,     "blogname"
DEFSTR s_po_k_admin_email,  "admin_email"
DEFSTR s_po_k_comm_notify,  "comments_notify"
DEFSTR s_po_k_post_pass,    "post_password"
DEFSTR s_po_k_tb_url,       "trackback_url"
DEFSTR s_po_k_edit_date,    "edit_date"
DEFSTR s_po_k_aa,           "aa"
DEFSTR s_po_k_mm,           "mm"
DEFSTR s_po_k_jj,           "jj"
DEFSTR s_po_k_hh,           "hh"
DEFSTR s_po_k_mn,           "mn"
DEFSTR s_po_k_ss,           "ss"
DEFSTR s_po_k_saveasdraft,  "saveasdraft"
DEFSTR s_po_k_saveaspriv,   "saveasprivate"
DEFSTR s_po_k_publish,      "publish"
DEFSTR s_po_k_advanced,     "advanced"
DEFSTR s_po_k_savepage,     "savepage"
DEFSTR s_po_k_save,         "save"
DEFSTR s_po_k_mode,         "mode"
DEFSTR s_po_k_autoinc,      "Auto_increment"
DEFSTR s_po_k_page_tpl,     "page_template"
DEFSTR s_po_k_post,         "post"
DEFSTR s_po_k_post_ID,      "post_ID"
DEFSTR s_po_k_ID,           "ID"
DEFSTR s_po_k_post_content, "post_content"
DEFSTR s_po_k_post_excerpt, "post_excerpt"
DEFSTR s_po_k_to_ping,      "to_ping"
DEFSTR s_po_k_pinged,       "pinged"
DEFSTR s_po_k_post_parent,  "post_parent"
DEFSTR s_po_k_updatemeta,   "updatemeta"
DEFSTR s_po_k_deletemeta,   "deletemeta"
DEFSTR s_po_k_referredby,   "referredby"
DEFSTR s_po_k_meta,         "meta"
DEFSTR s_po_k_key,          "key"
DEFSTR s_po_k_value,        "value"
DEFSTR s_po_k_comment,      "comment"
DEFSTR s_po_k_p,            "p"
DEFSTR s_po_k_noredir,      "noredir"
DEFSTR s_po_k_c_ID,         "comment_ID"
DEFSTR s_po_k_c_post_ID,    "comment_post_ID"
DEFSTR s_po_k_c_content,    "comment_content"
DEFSTR s_po_k_c_approved,   "comment_approved"
DEFSTR s_po_k_c_author,     "comment_author"
DEFSTR s_po_k_c_email,      "comment_author_email"
DEFSTR s_po_k_c_url,        "comment_author_url"
DEFSTR s_po_k_nc_author,    "newcomment_author"
DEFSTR s_po_k_nc_email,     "newcomment_author_email"
DEFSTR s_po_k_nc_url,       "newcomment_author_url"
DEFSTR s_po_k_posted,       "posted"
DEFSTR s_po_k_saved,        "saved"
DEFSTR s_po_k_message,      "message"
DEFSTR s_po_k_a,            "a"
DEFSTR s_po_k_popupurl,     "popupurl"
DEFSTR s_po_k_user_login,   "user_login"
DEFSTR s_po_k_user_fn,      "user_firstname"
DEFSTR s_po_k_user_ln,      "user_lastname"

; Redirect URLs
DEFSTR s_po_loc_bm,         "bookmarklet.php?a=b"
DEFSTR s_po_loc_sb,         "sidebar.php?a=b"
DEFSTR s_po_loc_posted,     "post.php?posted=true"
DEFSTR s_po_loc_pgsaved,    "page-new.php?saved=true"
DEFSTR s_po_loc_edit1,      "post.php?action=edit&post="
DEFSTR s_po_loc_m2,         "&message=2#postcustom"
DEFSTR s_po_loc_m3,         "&message=3#postcustom"
DEFSTR s_po_loc_adpost,     "/wp-admin/post.php"
DEFSTR s_po_loc_admod,      "/wp-admin/moderation.php?approved=1"
DEFSTR s_po_loc_aded1,      "/wp-admin/edit.php?p="
DEFSTR s_po_loc_aded2,      "&c=1#comments"
DEFSTR s_po_loc_ed1,        "edit.php?p="
DEFSTR s_po_js_back,        "javascript:history.go(-1)"

; Translatable messages / labels
DEFSTR s_po_tr_nodraft,     "You are not allowed to create posts or drafts on this blog."
DEFSTR s_po_tr_noasuser,    "You cannot post as this user."
DEFSTR s_po_tr_noedit,      "You are not allowed to edit this post."
DEFSTR s_po_tr_nopriv,      "You are not allowed to view other users' private posts."
DEFSTR s_po_tr_nodel,       "You are not allowed to delete this post."
DEFSTR s_po_tr_errdel,      "Error in deleting..."
DEFSTR s_po_tr_Edit,        "Edit"
DEFSTR s_po_tr_EditComm,    "Edit Comment"
DEFSTR s_po_tr_NewPost,     "Create New Post"
DEFSTR s_po_tr_NewPage,     "New Page"
DEFSTR s_po_tr_nocomm,      'Oops, no comment with this ID. <a href="%s">Go back</a>!'
DEFSTR s_po_tr_nopost,      'Oops, no post with this ID. <a href="%s">Go back</a>!'
DEFSTR s_po_tr_noedc,       "You are not allowed to edit comments on this post."
DEFSTR s_po_tr_nodelc,      "You are not allowed to delete comments on this post."
DEFSTR s_po_tr_nodisapp,    "You are not allowed to edit comments on this post, so you cannot disapprove this comment."
DEFSTR s_po_tr_noapp,       "You are not allowed to edit comments on this post, so you cannot approve this comment."
DEFSTR s_po_tr_noedce,      "You are not allowed to edit comments on this post, so you cannot edit this comment."
DEFSTR s_po_tr_prevh2,      "Post Preview (updated when post is saved)"
DEFSTR s_po_tr_permlnk,     "Permanent Link: %s"
DEFSTR s_po_tr_filed,       "Filed under:"
DEFSTR s_po_tr_caution,     "<strong>Caution:</strong> You are about to delete the following comment:"
DEFSTR s_po_tr_AuthC,       "Author:"
DEFSTR s_po_tr_EmailC,      "E-mail:"
DEFSTR s_po_tr_URLC,        "URL:"
DEFSTR s_po_tr_CommC,       "Comment:"
DEFSTR s_po_tr_Sure,        "Are you sure you want to do that?"
DEFSTR s_po_tr_Yes,         "Yes"
DEFSTR s_po_tr_No,          "No"
DEFSTR s_po_tr_PostSaved,   'Post saved. <a href="%s">View site &raquo;</a>'
DEFSTR s_po_tr_YourDrafts,  "Your Drafts:"
DEFSTR s_po_tr_PostNumSp,   "Post # %s"
DEFSTR s_po_tr_EditDraft,   "Edit this draft"
DEFSTR s_po_tr_BmIntro,     "<h3>WPASM bookmarklet</h3>", 10, `<p>You can drag the following link to your links bar or add it to your bookmarks and when you "Press it" it will open up a popup window with information and a link to the site you&#8217;re currently browsing so you can make a quick post about it. Try it out:</p>`
DEFSTR s_po_tr_WPBm,        "WPASM bookmarklet"
DEFSTR s_po_tr_PressIt,     "Press It - %s"
DEFSTR s_po_tr_Newcomer,    "Since you&#8217;re a newcomer, you&#8217;ll have to wait for an admin to raise your level to 1, in order to be authorized to post.<br />", 10, `You can also <a href="mailto:%s?subject=Promotion?">e-mail the admin</a> to ask for a promotion.<br />`, 10, "When you&#8217;re promoted, just reload this page and you&#8217;ll be able to blog. :)"
DEFSTR s_po_tr_WritePost,   "Write Post"
DEFSTR s_po_tr_HelpTit,     "Help on titles"
DEFSTR s_po_tr_Title,       "Title"
DEFSTR s_po_tr_HelpCat,     "Help on categories"
DEFSTR s_po_tr_Categories,  "Categories"
DEFSTR s_po_tr_HelpPost,    "Help with post field"
DEFSTR s_po_tr_Post,        "Post"
DEFSTR s_po_tr_TBHelp,      '<a href="%s" title="Help on trackbacks"><strong>TrackBack</strong> a <abbr title="Universal Resource Identifier">URI</abbr></a>:</label> (Separate multiple <abbr title="Universal Resource Identifier">URI</abbr>s with spaces.)<br />'
DEFSTR s_po_url_tbhelp,     "http://wordpress.org/docs/reference/post/#trackback"
DEFSTR s_po_tr_SaveDraft,   "Save as Draft"
DEFSTR s_po_tr_SavePriv,    "Save as Private"
DEFSTR s_po_tr_Publish,     "Publish"
DEFSTR s_po_tr_AdvEdBtn,    "Advanced Editing &raquo;"
DEFSTR s_po_tr_m1,          "Post updated"
DEFSTR s_po_tr_m2,          "Custom field updated"
DEFSTR s_po_tr_m3,          "Custom field deleted."
DEFSTR s_po_tr_SaveCont,    "Save and Continue Editing"
DEFSTR s_po_tr_HelpComm,    "Help on comment status"
DEFSTR s_po_tr_Discuss,     "Discussion"
DEFSTR s_po_tr_AllowC,      "Allow Comments"
DEFSTR s_po_tr_AllowP,      "Allow Pings"
DEFSTR s_po_tr_HelpPass,    "Help on post password"
DEFSTR s_po_tr_PostPass,    "Post Password"
DEFSTR s_po_tr_HelpExc,     "Help with excerpts"
DEFSTR s_po_tr_Excerpt,     "Excerpt"
DEFSTR s_po_tr_Save,        "Save"
DEFSTR s_po_tr_Advanced,    "Advanced"
DEFSTR s_po_tr_PostStatus,  "Post Status"
DEFSTR s_po_tr_Published,   "Published"
DEFSTR s_po_tr_Draft,       "Draft"
DEFSTR s_po_tr_Private,     "Private"
DEFSTR s_po_tr_SendTB,      "Send trackbacks to"
DEFSTR s_po_tr_SepURI,      "Separate multiple URIs with spaces"
DEFSTR s_po_tr_PostSlug,    "Post slug"
DEFSTR s_po_tr_PostAuth,    "Post author"
DEFSTR s_po_tr_EditTime,    "Edit time"
DEFSTR s_po_tr_Delete,      "Delete"
DEFSTR s_po_tr_DelPostBtn,  "Delete this post"
DEFSTR s_po_tr_DelPostConf, "You are about to delete this post \'%s\'\n  \'Cancel\' to stop, \'OK\' to delete."
DEFSTR s_po_tr_CustFields,  "Custom Fields"
DEFSTR s_po_tr_AlrPinged,   "Already pinged:"
DEFSTR s_po_tr_WritePage,   "Write Page"
DEFSTR s_po_tr_PageTitle,   "Page Title"
DEFSTR s_po_tr_PagePass,    "Page Password"
DEFSTR s_po_tr_PageParent,  "Page Parent"
DEFSTR s_po_tr_MainPage,    "Main Page (no parent)"
DEFSTR s_po_tr_PageCont,    "Page Content"
DEFSTR s_po_tr_EditPage,    "Edit Page"
DEFSTR s_po_tr_CreatePage,  "Create New Page"
DEFSTR s_po_tr_PageOpts,    "Page Options"
DEFSTR s_po_tr_PageTpl,     "Page Template:"
DEFSTR s_po_tr_DefTpl,      "Default Template"
DEFSTR s_po_tr_PageSlug,    "Page slug"
DEFSTR s_po_tr_PageOwner,   "Page owner"
DEFSTR s_po_tr_PageOrder,   "Page Order"
DEFSTR s_po_tr_DelPageBtn,  "Delete this page"
DEFSTR s_po_tr_DelPageConf, "You are about to delete this page \'%s\'\n  \'Cancel\' to stop, \'OK\' to delete."
DEFSTR s_po_tr_PageSaved,   "Page saved."
DEFSTR s_po_tr_ManagePages, "Manage pages"
DEFSTR s_po_tr_EdCommBtn,   "Edit Comment &raquo;"
DEFSTR s_po_tr_NameC,       "Name:"
DEFSTR s_po_tr_URIC,        "URI:"
DEFSTR s_po_tr_Comment,     "Comment"
DEFSTR s_po_tr_CommStatus,  "Comment Status"
DEFSTR s_po_tr_Approved,    "Approved"
DEFSTR s_po_tr_Moderated,   "Moderated"
DEFSTR s_po_tr_Spam,        "Spam"
DEFSTR s_po_tr_DelCommLnk,  "Delete comment"
DEFSTR s_po_cheat_bm,       "Cheatin' uh?"
DEFSTR s_po_cheat_sb,       "Cheatin' uh ?"

; SQL fragments
DEFSTR s_po_sql_stat1,      "SHOW TABLE STATUS LIKE '"
DEFSTR s_po_sql_sq,         "'"
DEFSTR s_po_sql_chksl1,     "SELECT post_name FROM "
DEFSTR s_po_sql_chksl2,     " WHERE post_name = '"
DEFSTR s_po_sql_chksl3,     "' AND post_status = 'publish' AND ID != '"
DEFSTR s_po_sql_chksl4,     "' LIMIT 1"
DEFSTR s_po_sql_ins1,       "INSERT INTO "
DEFSTR s_po_sql_ins2,       " (ID, post_author, post_date, post_date_gmt, post_content, post_title, post_excerpt,  post_status, comment_status, ping_status, post_password, post_name, to_ping, post_modified, post_modified_gmt, post_parent, menu_order) VALUES ('"
DEFSTR s_po_sql_sep,        "', '"
DEFSTR s_po_sql_ins3,       "')"
DEFSTR s_po_sql_p2c_chk1,   "SELECT * FROM "
DEFSTR s_po_sql_p2c_chk2,   " WHERE post_id = "
DEFSTR s_po_sql_p2c_chk3,   " AND category_id = "
DEFSTR s_po_sql_p2c_ins1,   "INSERT INTO "
DEFSTR s_po_sql_p2c_ins2,   " (post_id, category_id) VALUES ("
DEFSTR s_po_sql_p2c_ins3,   ", "
DEFSTR s_po_sql_p2c_ins4,   ")"
DEFSTR s_po_sql_p2c_col1,   "SELECT category_id FROM "
DEFSTR s_po_sql_p2c_del1,   "DELETE FROM "
DEFSTR s_po_sql_p2c_del2,   " WHERE category_id = "
DEFSTR s_po_sql_p2c_del3,   " AND post_id = "
DEFSTR s_po_sql_p2c_del4,   " LIMIT 1"
DEFSTR s_po_sql_guid1,      "UPDATE "
DEFSTR s_po_sql_guid2,      " SET guid = '"
DEFSTR s_po_sql_guid3,      "' WHERE ID = '"
DEFSTR s_po_sql_upd1,       "UPDATE "
DEFSTR s_po_sql_upd2,       " SET post_content = '"
DEFSTR s_po_sql_upd3,       "', post_excerpt = '"
DEFSTR s_po_sql_upd4,       "', post_title = '"
DEFSTR s_po_sql_upd_dg,     "', post_date_gmt = '"
DEFSTR s_po_sql_upd_d,      "', post_date = '"
DEFSTR s_po_sql_upd5,       "', post_status = '"
DEFSTR s_po_sql_upd6,       "', comment_status = '"
DEFSTR s_po_sql_upd7,       "', ping_status = '"
DEFSTR s_po_sql_upd8,       "', post_author = '"
DEFSTR s_po_sql_upd9,       "', post_password = '"
DEFSTR s_po_sql_upd10,      "', post_name = '"
DEFSTR s_po_sql_upd11,      "', to_ping = '"
DEFSTR s_po_sql_upd12,      "', post_modified = '"
DEFSTR s_po_sql_upd13,      "', post_modified_gmt = '"
DEFSTR s_po_sql_upd14,      "', menu_order = '"
DEFSTR s_po_sql_upd15,      "', post_parent = '"
DEFSTR s_po_sql_upd16,      "' WHERE ID = "
DEFSTR s_po_sql_updc1,      "UPDATE "
DEFSTR s_po_sql_updc2,      " SET comment_content = '"
DEFSTR s_po_sql_updc3,      "', comment_author = '"
DEFSTR s_po_sql_updc4,      "', comment_author_email = '"
DEFSTR s_po_sql_updc5,      "', comment_approved = '"
DEFSTR s_po_sql_updc6,      "', comment_author_url = '"
DEFSTR s_po_sql_updc_d,     "', comment_date = '"
DEFSTR s_po_sql_updc7,      "' WHERE comment_ID = "
DEFSTR s_po_sql_dr1,        "SELECT ID, post_title FROM "
DEFSTR s_po_sql_dr2,        " WHERE post_status = 'draft' AND post_author = "
DEFSTR s_po_sql_auths1,     "SELECT ID, user_login, user_firstname, user_lastname FROM "
DEFSTR s_po_sql_auths2,     " WHERE user_level <= "
DEFSTR s_po_sql_auths3,     " AND user_level > 0"

; HTML fragments — post.php preview & confirm delete & default
DEFSTR s_po_pr_1,           9, "<div id='preview' class='wrap'>", 10, 9, "<h2>"
DEFSTR s_po_pr_2,           "</h2>", 10, 9, '<h3 class="storytitle" id="post-'
DEFSTR s_po_pr_3,           '"><a href="'
DEFSTR s_po_pr_4,           '" rel="bookmark" title="'
DEFSTR s_po_pr_5,           '">'
DEFSTR s_po_pr_6,           "</a></h3>", 10, 9, '<div class="meta">'
DEFSTR s_po_pr_7,           " &#8212; "
DEFSTR s_po_pr_8,           " @ "
DEFSTR s_po_pr_9,           "</div>", 10, 10, 9, '<div class="storycontent">', 10, 9
DEFSTR s_po_pr_10,          9, "</div>", 10, 9, "</div>", 10, 9
DEFSTR s_po_nl2,            10, 10
DEFSTR s_po_loc_hdr,        "Location: "
DEFSTR s_po_sql_pm_chk1,    "SELECT meta_id FROM "
DEFSTR s_po_sql_pm_chk2,    " WHERE post_id = "
DEFSTR s_po_sql_pm_chk3,    " AND meta_key = '"
DEFSTR s_po_sql_pm_ins1,    "INSERT INTO "
DEFSTR s_po_sql_pm_ins2,    " (post_id, meta_key, meta_value) VALUES ("
DEFSTR s_po_sql_pm_ins3,    ", '"
DEFSTR s_po_sql_pm_ins4,    "', '"
DEFSTR s_po_sql_pm_ins5,    "')"
DEFSTR s_po_cd_1,           '<div class="wrap">', 10, "<p>"
DEFSTR s_po_cd_2,           "</p>", 10, '<table border="0">', 10, "<tr><td>"
DEFSTR s_po_cd_m,           "</td><td>"
DEFSTR s_po_cd_r,           "</td></tr>", 10, "<tr><td>"
DEFSTR s_po_cd_3,           "</td></tr>", 10, "</table>", 10, "<p>"
DEFSTR s_po_cd_4,           "</p>", 10, "<form action='"
DEFSTR s_po_cd_5,           "/wp-admin/post.php' method='get'>", 10, '<input type="hidden" name="action" value="deletecomment" />', 10, '<input type="hidden" name="p" value="'
DEFSTR s_po_cd_6,           '" />', 10, '<input type="hidden" name="comment" value="'
DEFSTR s_po_cd_7,           '" />', 10, '<input type="hidden" name="noredir" value="1" />', 10, '<input type="submit" value="'
DEFSTR s_po_cd_8,           '" />&nbsp;&nbsp;<input type="button" value="'
DEFSTR s_po_cd_9,           `" onclick="self.location='`
DEFSTR s_po_cd_10,          "/wp-admin/edit.php?p="
DEFSTR s_po_cd_11,          `&amp;c=1#comments';" />`, 10, "</form>", 10, "</div>", 10
DEFSTR s_po_upd_o,          '<div class="updated"><p>'
DEFSTR s_po_upd_c,          "</p></div>", 10
DEFSTR s_po_dr_o,           9, 9, 9, '<div class="wrap">', 10, 9, 9, 9, "<p><strong>"
DEFSTR s_po_dr_m,           "</strong>", 10, 9, 9, 9
DEFSTR s_po_dr_a1,          "<a href='post.php?action=edit&amp;post="
DEFSTR s_po_dr_a2,          "' title='"
DEFSTR s_po_dr_a3,          "'>"
DEFSTR s_po_dr_a4,          "</a>"
DEFSTR s_po_dr_c,           ".</p>", 10, 9, 9, 9, "</div>", 10, 9, 9, 9
DEFSTR s_po_bm_o,           '<div class="wrap">', 10
DEFSTR s_po_bm_p,           "<p>", 10, 10
DEFSTR s_po_bm_gecko1,      `<a href="javascript:if(navigator.userAgent.indexOf('Safari') >= 0){Q=getSelection();}else{Q=document.selection?document.selection.createRange().text:document.getSelection();}void(window.open('`
DEFSTR s_po_bm_gecko2,      `/wp-admin/bookmarklet.php?text='+encodeURIComponent(Q)+'&amp;popupurl='+encodeURIComponent(location.href)+'&amp;popuptitle='+encodeURIComponent(document.title),'`
DEFSTR s_po_bm_gecko3,      `','scrollbars=yes,width=600,height=460,left=100,top=150,status=yes'));">`
DEFSTR s_po_bm_gecko4,      "</a> ", 10
DEFSTR s_po_bm_c,           "</p>", 10, "</div>", 10
DEFSTR s_po_newc1,          '<div class="wrap">', 10, "<p>"
DEFSTR s_po_newc2,          10, "</p>", 10, "</div>", 10

; HTML fragments — edit-form.php
DEFSTR s_ef_1,              10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_ef_2,              "</h2>", 10, '<form name="post" action="post.php" method="post" id="simple">', 10, 10
DEFSTR s_ef_bm_inp,         '<input type="hidden" name="mode" value="bookmarklet" />', 10
DEFSTR s_ef_3,              '<input type="hidden" name="user_ID" value="'
DEFSTR s_ef_4,              '" />', 10, `<input type="hidden" name="action" value='post' />`, 10, 10, '<script type="text/javascript">', 10, "<!--", 10, "function focusit() {", 10, 9, "// focus on first input field", 10, 9, "document.getElementById('title').focus();", 10, "}", 10, "window.onload = focusit;", 10, "//-->", 10, "</script>", 10, 10, '<div id="poststuff">', 10, '    <fieldset id="titlediv">', 10, '      <legend><a href="http://wordpress.org/docs/reference/post/#title" title="'
DEFSTR s_ef_5,              '">'
DEFSTR s_ef_6,              "</a></legend> ", 10, 9, '  <div><input type="text" name="post_title" size="30" tabindex="1" value="'
DEFSTR s_ef_7,              '" id="title" /></div>', 10, "    </fieldset>", 10, 10, '    <fieldset id="categorydiv">', 10, '      <legend><a href="http://wordpress.org/docs/reference/post/#category" title="'
DEFSTR s_ef_8,              "</a></legend> ", 10, 9, "  <div>"
DEFSTR s_ef_9,              "</div>", 10, "    </fieldset>", 10, 10, "<br />", 10, '<fieldset id="postdiv">', 10, '    <legend><a href="http://wordpress.org/docs/reference/post/#post" title="'
DEFSTR s_ef_10,             "</a></legend>", 10
DEFSTR s_ef_ta1,            '<div><textarea rows="'
DEFSTR s_ef_ta2,            '" cols="40" name="content" tabindex="4" id="content">'
DEFSTR s_ef_ta3,            "</textarea></div>", 10, "</fieldset>", 10, 10, 10, '<script type="text/javascript">', 10, "<!--", 10, "edCanvas = document.getElementById('content');", 10, "//-->", 10, "</script>", 10, 10, '<input type="hidden" name="post_pingback" value="'
DEFSTR s_ef_11,             '" id="post_pingback" />', 10, 10, '<p><label for="trackback"> '
DEFSTR s_ef_12,             9, '<input type="text" name="trackback_url" style="width: 360px" id="trackback" tabindex="7" /></p>', 10, 10, '<p class="submit"><input name="saveasdraft" type="submit" id="saveasdraft" tabindex="9" value="'
DEFSTR s_ef_13,             '" /> ', 10, '  <input name="saveasprivate" type="submit" id="saveasprivate" tabindex="10" value="'
DEFSTR s_ef_14,             '" />', 10, 10
DEFSTR s_ef_nopub_ws,       9, ' ', 10
DEFSTR s_ef_pub1,           9, '   <input name="publish" type="submit" id="publish" tabindex="6" style="font-weight: bold;" value="'
DEFSTR s_ef_pub2,           '" /> ', 10, 10
DEFSTR s_ef_adv1,           '<input name="advanced" type="submit" id="advancededit" tabindex="7" value="'
DEFSTR s_ef_adv2,           '" />'
DEFSTR s_ef_ref1,           '  <input name="referredby" type="hidden" id="referredby" value="'
DEFSTR s_ef_ref2,           '" />', 10, "</p>", 10, 10
DEFSTR s_ef_end,            10, "</div>", 10, "</form>", 10, 10, "</div>", 10

; HTML fragments — edit-form-advanced.php
DEFSTR s_efa_1,             10, '<form name="post" action="post.php" method="post" id="post">', 10, 10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_efa_2,             "</h2>", 10, 10, '<input type="hidden" name="user_ID" value="'
DEFSTR s_efa_3,             '" />', 10, '<input type="hidden" name="action" value="'
DEFSTR s_efa_4,             '" />', 10, '<input type="hidden" name="post_author" value="'
DEFSTR s_efa_5,             '" />', 10, 10
DEFSTR s_efa_pid1,          "<input type='hidden' name='post_ID' value='"
DEFSTR s_efa_pid2,          "' />"
DEFSTR s_efa_foc,           '<script type="text/javascript">', 10, "<!--", 10, "function focusit() {", 10, 9, "// focus on first input field", 10, 9, "document.post.title.focus();", 10, "}", 10, "window.onload = focusit;", 10, "//-->", 10, "</script>", 10
DEFSTR s_efa_tdiv,          '<div id="poststuff">', 10, '    <fieldset id="titlediv">', 10, '      <legend><a href="http://wordpress.org/docs/reference/post/#title" title="'
DEFSTR s_efa_ta3,           "</textarea></div>", 10, "</fieldset>", 10, '<script type="text/javascript">', 10, "<!--", 10, "edCanvas = document.getElementById('content');", 10, "//-->", 10, "</script>", 10, 10, '<input type="hidden" name="post_pingback" value="'
DEFSTR s_efa_cs1,           "</div>", 10, "    </fieldset>", 10, 10, '    <fieldset id="commentstatusdiv">', 10, '      <legend><a href="http://wordpress.org/docs/reference/post/#comments" title="'
DEFSTR s_efa_cs2,           "</a></legend> ", 10, 9, "  <div>", 10, 9, '  <input name="advanced_view" type="hidden" value="1" />', 10, 9, '  <label for="comment_status" class="selectit">', 10, 9, '      <input name="comment_status" type="checkbox" id="comment_status" value="open" '
DEFSTR s_efa_cs3,           " />", 10, "         "
DEFSTR s_efa_cs4,           "</label> ", 10, 9, 9, ' <label for="ping_status" class="selectit"><input name="ping_status" type="checkbox" id="ping_status" value="open" '
DEFSTR s_efa_cs5,           " /> "
DEFSTR s_efa_cs6,           "</label>", 10, "</div>", 10, "</fieldset>", 10, '    <fieldset id="postpassworddiv">', 10, '      <legend><a href="http://wordpress.org/docs/reference/post/#post_password" title="'
DEFSTR s_efa_pw1,           "</a></legend> ", 10, 9, '  <div><input name="post_password" type="text" size="13" id="post_password" value="'
DEFSTR s_efa_pw2,           '" /></div>', 10, "    </fieldset>", 10, 10, "<br />", 10, '<fieldset id="postexcerpt">', 10, '<legend><a href="http://wordpress.org/docs/reference/post/#excerpt" title="'
DEFSTR s_efa_ex1,           "</a></legend>", 10, '<div><textarea rows="1" cols="40" name="excerpt" tabindex="4" id="excerpt">'
DEFSTR s_efa_ex2,           "</textarea></div>", 10, "</fieldset>", 10, '<fieldset id="postdiv">', 10, '       <legend><a href="http://wordpress.org/docs/reference/post/#post" title="'
DEFSTR s_efa_ta2,           '" cols="40" name="content" tabindex="5" id="content">'
DEFSTR s_efa_prev1,         '" id="post_pingback" /><input type="hidden" name="prev_status" value="'
DEFSTR s_efa_prev2,         '" />', 10, 10, '<p class="submit"><input name="save" type="submit" id="save" tabindex="6" value="'
DEFSTR s_efa_sub1,          '" /> <input type="submit" name="submit" value="'
DEFSTR s_efa_sub2,          '" style="font-weight: bold;" tabindex="6" /> ', 10
DEFSTR s_efa_pub1,          9, '<input name="publish" type="submit" id="publish" tabindex="10" value="'
DEFSTR s_efa_pub2,          '" /> ', 10
DEFSTR s_efa_ref1,          9, '<input name="referredby" type="hidden" id="referredby" value="'
DEFSTR s_efa_adv1,          "</div>", 10, 10, "</div>", 10, 10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_efa_adv2,          "</h2>", 10, 10, '<table width="100%" cellspacing="2" cellpadding="5" class="editform">', 10, 9, "<tr>", 10, 9, 9, '<th scope="row" valign="top">'
DEFSTR s_efa_st1,           ":</th>", 10, 9, 9, "<td>"
DEFSTR s_efa_st_p1,         '<label for="post_status_publish" class="selectit"><input id="post_status_publish" name="post_status" type="radio" value="publish" '
DEFSTR s_efa_st_p2,         " /> "
DEFSTR s_efa_st_p3,         "</label><br />", 10
DEFSTR s_efa_st_d1,         9, '  <label for="post_status_draft" class="selectit"><input id="post_status_draft" name="post_status" type="radio" value="draft" '
DEFSTR s_efa_st_r1,         9, '  <label for="post_status_private" class="selectit"><input id="post_status_private" name="post_status" type="radio" value="private" '
DEFSTR s_efa_st_end,        "</label></td>", 10, 9, "</tr>", 10, 9, "<tr>", 10, 9, 9, '<th scope="row" valign="top">'
DEFSTR s_efa_tb1,           ':</th>', 10, 9, 9, '<td><input type="text" name="trackback_url" style="width: 415px" id="trackback" tabindex="7" value="'
DEFSTR s_efa_tb2,           '" /> <br />', 10, 9, 9
DEFSTR s_efa_sl1,           "</td>", 10, 9, "</tr>", 10, 9, '<tr valign="top">', 10, 9, 9, '<th scope="row" width="25%">'
DEFSTR s_efa_sl2,           ':</th>', 10, 9, 9, '<td><input name="post_name" type="text" size="25" id="post_name" value="'
DEFSTR s_efa_sl3,           '" /></td>', 10, 9, "</tr>", 10
DEFSTR s_efa_au1,           9, "<tr>", 10, 9, 9, '<th scope="row">'
DEFSTR s_efa_au2,           ":</th>", 10, 9, 9, "<td>", 10, 9, 9, '<select name="post_author_override" id="post_author_override">', 10, 9, 9
DEFSTR s_efa_au_opt1,       "<option value='"
DEFSTR s_efa_au_opt2,       "' "
DEFSTR s_efa_sel_eq,        'selected="selected"'
DEFSTR s_efa_au_opt3,       ">"
DEFSTR s_efa_au_opt4,       " ("
DEFSTR s_efa_au_opt5,       ")</option>"
DEFSTR s_efa_au_c,          9, 9, "</select>", 10, 9, 9, "</td>", 10, 9, "</tr>", 10
DEFSTR s_efa_tt1,           9, "<tr>", 10, 9, 9, '<th scope="row">'
DEFSTR s_efa_tt2,           ":</th>", 10, 9, 9, "<td>"
DEFSTR s_efa_tt3,           "</td>", 10, 9, "</tr>", 10
DEFSTR s_efa_del1,          9, "<tr>", 10, 9, 9, '<th scope="row">'
DEFSTR s_efa_del2,          ":</th>", 10, 9, 9, "<td>", 10, 9, 9, '<input name="deletepost" class="button" type="submit" id="deletepost" tabindex="10" value="'
DEFSTR s_efa_del3,          `" onclick="return confirm('`
DEFSTR s_efa_del4,          `')" />`, 10, "</td>", 10
DEFSTR s_efa_cf1,           9, "</tr>", 10, "</table>", 10, 10, '<fieldset id="postcustom">', 10, "<legend>"
DEFSTR s_efa_cf2,           "</legend>", 10, '<div id="postcustomstuff">', 10
DEFSTR s_efa_cf3,           "</div>", 10, "</fieldset>", 10
DEFSTR s_efa_pg1,           "<p>"
DEFSTR s_efa_pg2,           "</p><ul>"
DEFSTR s_efa_pg_li1,        10, 9, "<li>"
DEFSTR s_efa_pg_li2,        "</li>"
DEFSTR s_efa_pg3,           "</ul>"
DEFSTR s_efa_end,           "</div>", 10, 10, "</form>"

; HTML fragments — edit-page-form.php
DEFSTR s_epf_1,             10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_epf_2,             "</h2>", 10, 10, '<form name="post" action="post.php" method="post" id="post">', 10, 10, '<input type="hidden" name="user_ID" value="'
DEFSTR s_epf_3,             '" />', 10, "<input type=", '"hidden" name="action" value=', "'"
DEFSTR s_epf_4,             "' />", 10
DEFSTR s_epf_5,             '<input type="hidden" name="post_status" value="static" />', 10, 10, '<script type="text/javascript">', 10, "<!--", 10, "function focusit() {", 10, 9, "// focus on first input field", 10, 9, "document.post.title.focus();", 10, "}", 10, "window.onload = focusit;", 10, "//-->", 10, "</script>", 10, '    <fieldset id="titlediv">', 10, "      <legend>"
DEFSTR s_epf_6,             "</legend> ", 10, ' 	  <div><input type="text" name="post_title" size="30" tabindex="1" value="'
DEFSTR s_epf_7,             '" id="title" /></div>', 10, "    </fieldset>", 10, '<fieldset id="commentstatusdiv">', 10, "      <legend>"
DEFSTR s_epf_8,             "</legend> ", 10, 9, "  <div>", 10, 9, '  <input name="advanced_view" type="hidden" value="1" />', 10, 9, '  <label for="comment_status" class="selectit">', 10, 9, '      <input name="comment_status" type="checkbox" id="comment_status" value="open" '
DEFSTR s_epf_9,             "</label>", 10, 9, "</div>", 10, "</fieldset>", 10, '    <fieldset id="postpassworddiv">', 10, "      <legend>"
DEFSTR s_epf_10,            "</legend> ", 10, 9, '  <div><input name="post_password" type="text" size="13" id="post_password" value="'
DEFSTR s_epf_11,            '" /></div>', 10, "    </fieldset>", 10, '    <fieldset id="pageparent">', 10, "      <legend>"
DEFSTR s_epf_12,            "</legend> ", 10, 9, '  <div><select name="parent_id">', 10, 9, "  <option value='0'>"
DEFSTR s_epf_13,            "</option>", 10, 9, 9, 9
DEFSTR s_epf_14,            "        </select>", 10, 9, "  </div>", 10, "    </fieldset>", 10, '<fieldset id="postdiv">', 10, "    <legend>"
DEFSTR s_epf_15,            "</legend>", 10
DEFSTR s_epf_ta3,           "</textarea></div>", 10, "</fieldset>", 10, 10, 10, '<script type="text/javascript">', 10, "<!--", 10, "edCanvas = document.getElementById('content');", 10, "//-->", 10, "</script>", 10, 10, '<p class="submit">', 10
DEFSTR s_epf_sv1,           '<input name="save" type="submit" id="save" tabindex="5" value=" '
DEFSTR s_epf_sv2,           ' "/> ', 10
DEFSTR s_epf_sp1,           '<input name="savepage" type="submit" id="savepage" tabindex="6" value="'
DEFSTR s_epf_sp2,           ' &raquo;" /> ', 10
DEFSTR s_epf_ref1,          '<input name="referredby" type="hidden" id="referredby" value="'
DEFSTR s_epf_ref2,          '" />', 10, "</p>", 10, 10, '<fieldset id="pageoptions">', 10, 9, " <legend>"
DEFSTR s_epf_opt1,          "</legend>", 10, '<table width="100%" cellspacing="2" cellpadding="5" class="editform">', 10
DEFSTR s_epf_tpl1,          9, '<tr valign="top">', 10, 9, 9, '<th scope="row" width="30%">'
DEFSTR s_epf_tpl2,          "</th>", 10, 9, 9, '<td><div><select name="page_template">', 10, 9, 9, "<option value='default'>"
DEFSTR s_epf_tpl3,          "</option>", 10, 9, 9
DEFSTR s_epf_tpl4,          9, 9, "</select>", 10, 9, 9, 10, 9, 9, "</div>", 10, 9, 9, "</td>", 10, 9, "</tr>", 10
DEFSTR s_epf_sl1,           9, '<tr valign="top">', 10, 9, 9, '<th scope="row" width="30%">'
DEFSTR s_epf_au1,           9, "<tr>", 10, 9, 9, '<th scope="row" width="30%">'
DEFSTR s_epf_au2,           ":</th>", 10, 9, 9, "<td>", 10, 9, 9, '<select name="post_author" id="post_author">', 10, 9, 9
DEFSTR s_epf_ord1,          9, "<tr>", 10, 9, 9, '<th scope="row" width="25%">'
DEFSTR s_epf_ord2,          ':</th>', 10, 9, 9, '<td><input name="menu_order" type="text" size="4" id="menu_order" value="'
DEFSTR s_epf_ord3,          '" /></td>', 10, 9, "</tr>", 10, 9, "<tr>", 10, 9, 9, '<th scope="row">'
DEFSTR s_epf_del1,          ":</th>", 10, 9, 9, "<td>"
DEFSTR s_epf_del2,          9, 9, '<input name="deletepost" class="delete" type="submit" id="deletepost" tabindex="10" value="'
DEFSTR s_epf_del4,          `')" />`, 10
DEFSTR s_epf_delc,          "</td>", 10, 9, "</tr>", 10, "</table>", 10, "</fieldset>", 10, 10, '<fieldset id="postcustom">', 10, "<legend>"
DEFSTR s_epf_cf2,           ' <script type="text/javascript">customToggleLink();</script></legend>', 10, '<div id="postcustomstuff">', 10
DEFSTR s_epf_end,           "</div>", 10, "</fieldset>", 10, 10, "</form>", 10, 10, "</div>", 10

; HTML fragments — page-new.php banner
DEFSTR s_pn_upd1,           10, '<div class="updated"><p><strong>'
DEFSTR s_pn_upd2,           ' <a href="edit-pages.php">'
DEFSTR s_pn_upd3,           " &raquo;</a></strong></p></div>", 10, 10

; HTML fragments — edit-form-comment.php
DEFSTR s_efc_1,             10, '<form name="post" action="post.php" method="post" id="post">', 10, '<div class="wrap">', 10, '<input type="hidden" name="user_ID" value="'
DEFSTR s_efc_2,             '" />', 10, "<input type=", '"hidden" name="action" value=', "'editedcomment' />", 10, "<input type='hidden' name='comment_ID' value='"
DEFSTR s_efc_3,             "' />", 10, "<input type='hidden' name='comment_post_ID' value='"
DEFSTR s_efc_4,             "' />", 10, 10, '<script type="text/javascript">', 10, "function focusit() {", 10, 9, "// focus on first input field", 10, 9, "document.post.name.focus();", 10, "}", 10, "window.onload = focusit;", 10, "</script>", 10, '<fieldset id="namediv">', 10, "    <legend>"
DEFSTR s_efc_5,             "</legend>", 10, 9, "<div>", 10, 9, '  <input type="text" name="newcomment_author" size="22" value="'
DEFSTR s_efc_6,             '" tabindex="1" id="name" />', 10, "    </div>", 10, "</fieldset>", 10, '<fieldset id="emaildiv">', 10, "        <legend>"
DEFSTR s_efc_7,             "</legend>", 10, 9, 9, "<div>", 10, 9, 9, '  <input type="text" name="newcomment_author_email" size="30" value="'
DEFSTR s_efc_8,             '" tabindex="2" id="email" />', 10, "    </div>", 10, "</fieldset>", 10, '<fieldset id="uridiv">', 10, "        <legend>"
DEFSTR s_efc_9,             "</legend>", 10, 9, 9, "<div>", 10, 9, 9, '  <input type="text" name="newcomment_author_url" size="35" value="'
DEFSTR s_efc_10,            '" tabindex="3" id="URL" />', 10, "    </div>", 10, "</fieldset>", 10, 10, '<fieldset style="clear: both;">', 10, "        <legend>"
DEFSTR s_efc_11,            "</legend>", 10
DEFSTR s_efc_ta2,           '" cols="40" name="content" tabindex="4" id="content" style="width: 99%">'
DEFSTR s_efc_sub1,          "</textarea></div>", 10, "</fieldset>", 10, 10, '<script type="text/javascript">', 10, "<!--", 10, "edCanvas = document.getElementById('content');", 10, "//-->", 10, "</script>", 10, 10, '<p class="submit"><input type="submit" name="editcomment" id="editcomment" value="'
DEFSTR s_efc_sub2,          '" style="font-weight: bold;" tabindex="6" />', 10, '  <input name="referredby" type="hidden" id="referredby" value="'
DEFSTR s_efc_sub3,          '" />', 10, "</p>", 10, 10, "</div>", 10, 10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_efc_cs1,           "</h2>", 10, 10, '<table width="100%" cellspacing="2" cellpadding="5" class="editform">', 10, 9, "<tr>", 10, 9, 9, '<th scope="row" valign="top">'
DEFSTR s_efc_cs2,           ':</th>', 10, 9, 9, '<td><label for="comment_status_approved" class="selectit"><input id="comment_status_approved" name="comment_status" type="radio" value="1" '
DEFSTR s_efc_cs3,           9, '  <label for="comment_status_moderated" class="selectit"><input id="comment_status_moderated" name="comment_status" type="radio" value="0" '
DEFSTR s_efc_cs4,           9, '  <label for="comment_status_spam" class="selectit"><input id="comment_status_spam" name="comment_status" type="radio" value="spam" '
DEFSTR s_efc_cs5,           "</label></td>", 10, 9, "</tr>", 10, 10
DEFSTR s_efc_del1,          10, 9, "<tr>", 10, 9, 9, '<th scope="row">'
DEFSTR s_efc_del2,          ':</th>', 10, 9, 9, '<td><p><a class="delete" href="post.php?action=confirmdeletecomment&amp;noredir=true&amp;comment='
DEFSTR s_efc_del3,          "&amp;p="
DEFSTR s_efc_del4,          '">'
DEFSTR s_efc_del5,          "</a></p></td>", 10, 9, "</tr>", 10, "</table>", 10, 10, "</div>", 10, 10, "</form>", 10

; HTML fragments — bookmarklet.php & sidebar.php
DEFSTR s_bm_close,          '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, "<head>", 10, '<script type="text/javascript">', 10, "<!--", 10, "window.close()", 10, "-->", 10, "</script>", 10, "</head>", 10, "<body></body>", 10, "</html>", 10
DEFSTR s_bm_h1,             '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, "<head>", 10, "<title>"
DEFSTR s_bm_h2,             " &rsaquo; Bookmarklet &#8212; WPASM</title>", 10, '<meta http-equiv="Content-Type" content="'
DEFSTR s_bm_h3,             "; charset="
DEFSTR s_bm_h4,             '" />', 10, '<link rel="stylesheet" href="wp-admin.css" type="text/css" />', 10, 10, '<style type="text/css">', 10, "<!--", 10, 10, "#wpbookmarklet textarea,input,select {", 10, 9, "border-width: 1px;", 10, 9, "border-color: #cccccc;", 10, 9, "border-style: solid;", 10, 9, "padding: 2px;", 10, 9, "margin: 1px;", 10, "}", 10, 10, "#wpbookmarklet .checkbox {", 10, 9, "background-color: #ffffff;", 10, 9, "border-width: 0px;", 10, 9, "padding: 0px;", 10, 9, "margin: 0px;", 10, "}", 10, 10, "#wpbookmarklet textarea {", 10, 9, "font-family: Verdana, Geneva, Arial, Helvetica;", 10, 9, "font-size: 0.9em;", 10, "}", 10, 10, "#wpbookmarklet .wrap {", 10, "    border: 0px;", 10, "}", 10, 10, "#wpbookmarklet #postdiv {", 10, "    margin-bottom: 0.5em;", 10, "}", 10, 10, "#wpbookmarklet #titlediv {", 10, "    margin-bottom: 1em;", 10, "}", 10, 10, "-->", 10, "</style>", 10, "</head>", 10, '<body id="wpbookmarklet">', 10, '<div id="wphead">', 10, "<h1>"
DEFSTR s_bm_h5,             "</h1>", 10, "</div>", 10, 10
DEFSTR s_bm_ft,             10, "</body>", 10, "</html>"
DEFSTR s_bm_a1,             '<a href="'
DEFSTR s_bm_a2,             '">'
DEFSTR s_bm_a3,             "</a>", 10

DEFSTR s_sb_done1,          '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, "<head>", 10, "<title>WPASM &#8250; Posted</title>", 10, '<meta http-equiv="Content-Type" content="'
DEFSTR s_sb_done2,          '; charset=UTF-8" />', 10, '<link rel="stylesheet" href="wp-admin.css" type="text/css" />', 10, "</head>", 10, "<body>", 10, 9, "<p>Posted !</p>", 10, 9, '<p><a href="sidebar.php">Click here</a> to post again.</p>', 10, "</body>", 10, "</html>"
DEFSTR s_sb_f1,             '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, "<head>", 10, "<title>WPASM &#8250; Sidebar</title>", 10, '<meta http-equiv="Content-Type" content="'
DEFSTR s_sb_f2,             "; charset="
DEFSTR s_sb_f3,             '" />', 10, '<link rel="stylesheet" href="wp-admin.css" type="text/css" />', 10, '<style type="text/css" media="screen">', 10, "form {", 10, 9, "padding: 3px;", 10, "}", 10, ".sidebar-categories {", 10, "    display: block;", 10, "    height: 6.6em;", 10, "    overflow: auto;", 10, "    background-color: #f4f4f4;", 10, "}", 10, ".sidebar-categories label {", 10, 9, "font-size: 10px;", 10, "    display: block;", 10, "    width: 90%;", 10, "}", 10, "</style>", 10, "</head>", 10, '<body id="sidebar">', 10, '<h1 id="wphead"><a href="http://wordpress.org" rel="external">WPASM</a></h1>', 10, '<form name="post" action="post.php" method="POST">', 10, '<div><input type="hidden" name="action" value="post" />', 10, '<input type="hidden" name="user_ID" value="'
DEFSTR s_sb_f4,             '" />', 10, '<input type="hidden" name="mode" value="sidebar" />', 10, '<p>Title:', 10, '<input type="text" name="post_title" size="20" tabindex="1" style="width: 100%;" />', 10, "</p>", 10, "<p>Categories:", 10, '<span class="sidebar-categories">', 10
DEFSTR s_sb_f5,             "</span>", 10, "</p>", 10, "<p>", 10, "Post:", 10, '<textarea rows="8" cols="12" style="width: 100%" name="content" tabindex="2"></textarea>', 10, "</p>", 10, "<p>", 10, '    <input name="saveasdraft" type="submit" id="saveasdraft" tabindex="9" value="Save as Draft" /> ', 10, '    <input name="publish" type="submit" id="publish" tabindex="6" style="font-weight: bold;" value="Publish" /> ', 10, "  ", 10, "</p>", 10, "</div>", 10, "</form>", 10, 10, "</body>", 10, "</html>", 10

section .text

; Internal helper: reset post_state_start..end
_po_reset:
    lea rdi, [post_state_start]
    xor esi, esi
    mov rdx, post_state_end - post_state_start
    jmp rt_memset

; Internal helper: apply single-arg string filter: apply_filters(tag, str) -> Str*
_po_filter_str:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret

; Internal helper: build clamped MySQL date string from POST aa/mm/jj/hh/mn/ss -> Str*
_po_build_post_date:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    lea rdi, [s_po_k_aa_bytes]
    call adm_post_int
    mov r12, rax
    lea rdi, [s_po_k_mm_bytes]
    call adm_post_int
    mov r13, rax
    lea rdi, [s_po_k_jj_bytes]
    call adm_post_int
    cmp rax, 31
    jle .jj_ok
    mov rax, 31
.jj_ok:
    mov r14, rax
    lea rdi, [s_po_k_hh_bytes]
    call adm_post_int
    cmp rax, 23
    jle .hh_ok
    sub rax, 24
.hh_ok:
    mov r15, rax
    lea rdi, [s_po_k_mn_bytes]
    call adm_post_int
    cmp rax, 59
    jle .mn_ok
    sub rax, 60
.mn_ok:
    mov [rsp + 0], rax
    lea rdi, [s_po_k_ss_bytes]
    call adm_post_int
    cmp rax, 59
    jle .ss_ok
    sub rax, 60
.ss_ok:
    mov [rsp + 8], rax

    mov rdi, 32
    call adm_new_buf
    mov rbx, rax
    BUF_I64 rbx, r12
    BUF_LIT rbx, s_po_dash
    BUF_I64 rbx, r13
    BUF_LIT rbx, s_po_dash
    BUF_I64 rbx, r14
    BUF_LIT rbx, s_po_sp
    BUF_I64 rbx, r15
    BUF_LIT rbx, s_po_colon
    BUF_I64 rbx, [rsp + 0]
    BUF_LIT rbx, s_po_colon
    BUF_I64 rbx, [rsp + 8]
    mov rdi, rbx
    call buf_to_str
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: ensure unique published slug -> Str*
; rdi = post_name Str*, rsi = post_ID int64
_po_unique_slug:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi                ; base slug
    mov r12, rsi                ; post_ID
    mov r13, rbx                ; current candidate
    mov r14, 1                  ; suffix counter (starts at 2 on collision)
.loop:
    mov rdi, 192
    call adm_new_buf
    push rax
    BUF_LIT rax, s_po_sql_chksl1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_chksl2
    mov rax, [rsp]
    BUF_ESC rax, r13
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_chksl3
    mov rax, [rsp]
    BUF_I64 rax, r12
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_chksl4
    pop rdi
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .done
    inc r14
    mov rdi, r14
    call str_from_i64
    mov rdi, rbx
    lea rsi, [s_po_dash]
    mov rdx, rax
    call adm_str_cat3
    mov r13, rax
    jmp .loop
.done:
    mov rax, r13
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal helper: get clamped textarea rows (3..100, default 10)
_po_get_rows:
    sub rsp, 8
    lea rdi, [s_po_k_def_rows_bytes]
    call adm_opt_int
    cmp rax, 3
    jl .def10
    cmp rax, 100
    jle .ok
.def10:
    mov rax, 10
.ok:
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/edit-form.php:1
; void wp_admin_edit_form(void)
; ============================================================================
global wp_admin_edit_form
wp_admin_edit_form:
    push rbx
    ECHO_LIT s_ef_1
    ECHO_E s_po_tr_WritePost
    ECHO_LIT s_ef_2

    mov rdi, [g_adm_mode]
    test rdi, rdi
    jz .no_bm
    lea rsi, [s_po_bookmarklet]
    call str_eq
    test rax, rax
    jz .no_bm
    ECHO_LIT s_ef_bm_inp
.no_bm:
    ECHO_LIT s_ef_3
    mov rdi, [g_user_ID]
    call adm_echo_int
    ECHO_LIT s_ef_4
    ECHO_E s_po_tr_HelpTit
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Title
    ECHO_LIT s_ef_6
    mov rdi, [g_p_edited_title]
    call adm_echo_s
    ECHO_LIT s_ef_7
    ECHO_E s_po_tr_HelpCat
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Categories
    ECHO_LIT s_ef_8
    mov rdi, [g_p_default_cat]
    call dropdown_categories
    ECHO_LIT s_ef_9
    ECHO_E s_po_tr_HelpPost
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Post
    ECHO_LIT s_ef_10
    call the_quicktags
    ECHO_LIT s_ef_ta1
    call _po_get_rows
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_ef_ta2
    mov rdi, [g_p_content]
    call adm_echo_s
    ECHO_LIT s_ef_ta3
    lea rdi, [s_po_k_def_pbflag_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ef_11
    lea rdi, [s_po_tr_TBHelp]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_url_tbhelp]
    call adm_echo_sprintf1
    ECHO_LIT s_ef_12
    ECHO_E s_po_tr_SaveDraft
    ECHO_LIT s_ef_13
    ECHO_E s_po_tr_SavePriv
    ECHO_LIT s_ef_14

    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jz .no_pub_btn
    ECHO_LIT s_ef_pub1
    ECHO_E s_po_tr_Publish
    ECHO_LIT s_ef_pub2
    jmp .chk_adv
.no_pub_btn:
    ECHO_LIT s_ef_nopub_ws
.chk_adv:
    mov rdi, [g_adm_mode]
    test rdi, rdi
    jz .emit_adv
    lea rsi, [s_po_bookmarklet]
    call str_eq
    test rax, rax
    jnz .emit_ref
.emit_adv:
    ECHO_LIT s_ef_adv1
    ECHO_E s_po_tr_AdvEdBtn
    ECHO_LIT s_ef_adv2
.emit_ref:
    ECHO_LIT s_ef_ref1
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    cmp qword [rax + STR_LEN], 0
    je .ref_c
    mov rdi, rax
    call urlencode
    mov rdi, rax
    call adm_echo_s
.ref_c:
    ECHO_LIT s_ef_ref2
    lea rdi, [s_po_hk_simp_form]
    xor esi, esi
    xor edx, edx
    call do_action
    ECHO_LIT s_ef_end
    pop rbx
    ret

; ============================================================================
; source: wp-admin/edit-form-advanced.php:1
; void wp_admin_edit_form_advanced(void)
; ============================================================================
global wp_admin_edit_form_advanced
wp_admin_edit_form_advanced:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    mov rdi, [g_GET]
    lea rsi, [s_po_k_message_bytes]
    call adm_arr_isset
    test rax, rax
    jz .no_msg
    lea rdi, [s_po_k_message_bytes]
    call adm_get_int
    mov rbx, rax
    ECHO_LIT s_po_upd_o
    cmp rbx, 1
    je .m1
    cmp rbx, 2
    je .m2
    cmp rbx, 3
    je .m3
    jmp .m_end
.m1:
    ECHO_E s_po_tr_m1
    jmp .m_end
.m2:
    ECHO_E s_po_tr_m2
    jmp .m_end
.m3:
    ECHO_E s_po_tr_m3
.m_end:
    ECHO_LIT s_po_upd_c
.no_msg:
    ECHO_LIT s_efa_1
    ECHO_E s_po_tr_WritePost
    ECHO_LIT s_efa_2
    mov rdi, [g_user_ID]
    call adm_echo_int
    ECHO_LIT s_efa_3
    cmp qword [g_adm_post_ID], 0
    je .act_post
    lea rdi, [s_po_editpost]
    jmp .act_echo
.act_post:
    lea rdi, [s_po_post]
.act_echo:
    call adm_echo_s
    ECHO_LIT s_efa_4
    mov rdi, [g_p_post_author]
    test rdi, rdi
    jz .efa_no_pa
    call adm_echo_int
.efa_no_pa:
    ECHO_LIT s_efa_5

    cmp qword [g_adm_post_ID], 0
    je .chk_foc
    ECHO_LIT s_efa_pid1
    mov rdi, [g_adm_post_ID]
    call adm_echo_int
    ECHO_LIT s_efa_pid2
.chk_foc:
    mov rdi, [g_GET]
    lea rsi, [s_po_k_message_bytes]
    call adm_arr_isset
    test rax, rax
    jz .fields
    lea rdi, [s_po_k_message_bytes]
    call adm_get_int
    cmp rax, 2
    jge .fields
    ECHO_LIT s_efa_foc

.fields:
    mov rax, [g_p_post_status]
    mov r14, rax
    test rax, rax
    jz .def_st
    cmp qword [rax + STR_LEN], 0
    jne .have_st
.def_st:
    lea rax, [s_po_draft]
    mov [g_p_post_status], rax
.have_st:
    ; titlediv & categorydiv fragments (edit-form-advanced.php:60-69)
    ECHO_LIT s_efa_tdiv
    ECHO_E s_po_tr_HelpTit
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Title
    ECHO_LIT s_ef_6
    mov rdi, [g_p_edited_title]
    call adm_echo_s
    ECHO_LIT s_ef_7
    ECHO_E s_po_tr_HelpCat
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Categories
    ECHO_LIT s_ef_8
    lea rdi, [s_po_k_def_cat_bytes]
    call adm_opt_int
    mov rdi, rax
    call dropdown_categories

    ; Discussion fieldset
    ECHO_LIT s_efa_cs1
    ECHO_E s_po_tr_HelpComm
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Discuss
    ECHO_LIT s_efa_cs2
    mov rdi, [g_p_comment_status]
    lea rsi, [s_po_open]
    call checked
    ECHO_LIT s_efa_cs3
    ECHO_E s_po_tr_AllowC
    ECHO_LIT s_efa_cs4
    mov rdi, [g_p_ping_status]
    lea rsi, [s_po_open]
    call checked
    ECHO_LIT s_efa_cs5
    ECHO_E s_po_tr_AllowP
    ECHO_LIT s_efa_cs6

    ; Post password
    ECHO_E s_po_tr_HelpPass
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_PostPass
    ECHO_LIT s_efa_pw1
    mov rdi, [g_p_post_password]
    call adm_echo_esc
    ECHO_LIT s_efa_pw2

    ; Excerpt
    ECHO_E s_po_tr_HelpExc
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Excerpt
    ECHO_LIT s_efa_ex1
    mov rdi, [g_p_excerpt]
    call adm_echo_s
    ECHO_LIT s_efa_ex2

    ; Content
    ECHO_E s_po_tr_HelpPost
    ECHO_LIT s_ef_5
    ECHO_E s_po_tr_Post
    ECHO_LIT s_ef_10
    call the_quicktags
    ECHO_LIT s_ef_ta1
    call _po_get_rows
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_efa_ta2
    mov rdi, [g_p_content]
    call adm_echo_s
    ECHO_LIT s_efa_ta3
    lea rdi, [s_po_k_def_pbflag_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efa_prev1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_efa_prev2

    ; Submit buttons
    ECHO_E s_po_tr_SaveCont
    ECHO_LIT s_efa_sub1
    ECHO_E s_po_tr_Save
    ECHO_LIT s_efa_sub2

    cmp qword [g_adm_post_ID], 0
    je .chk_pub_btn
    mov rdi, [g_p_post_status]
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jnz .after_pub_btn
.chk_pub_btn:
    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jz .after_pub_btn
    ECHO_LIT s_efa_pub1
    ECHO_E s_po_tr_Publish
    ECHO_LIT s_efa_pub2
.after_pub_btn:
    ECHO_LIT s_efa_ref1
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_ef_ref2
    lea rdi, [s_po_hk_adv_form]
    xor esi, esi
    xor edx, edx
    call do_action

    ; Advanced box
    ECHO_LIT s_efa_adv1
    ECHO_E s_po_tr_Advanced
    ECHO_LIT s_efa_adv2
    ECHO_E s_po_tr_PostStatus
    ECHO_LIT s_efa_st1

    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jz .st_draft
    ECHO_LIT s_efa_st_p1
    mov rdi, [g_p_post_status]
    lea rsi, [s_po_publish]
    call checked
    ECHO_LIT s_efa_st_p2
    ECHO_E s_po_tr_Published
    ECHO_LIT s_efa_st_p3
.st_draft:
    ECHO_LIT s_efa_st_d1
    mov rdi, [g_p_post_status]
    lea rsi, [s_po_draft]
    call checked
    ECHO_LIT s_efa_st_p2
    ECHO_E s_po_tr_Draft
    ECHO_LIT s_efa_st_p3
    ECHO_LIT s_efa_st_r1
    mov rdi, [g_p_post_status]
    lea rsi, [s_po_private]
    call checked
    ECHO_LIT s_efa_st_p2
    ECHO_E s_po_tr_Private
    ECHO_LIT s_efa_st_end

    ; Send trackbacks to
    ECHO_E s_po_tr_SendTB
    ECHO_LIT s_efa_tb1
    mov rdx, [g_p_to_ping]
    test rdx, rdx
    jz .tb_end
    lea rdi, [s_po_nl]
    lea rsi, [s_po_sp]
    call str_replace
    mov rdi, rax
    call adm_echo_esc
.tb_end:
    ECHO_LIT s_efa_tb2
    ECHO_E s_po_tr_SepURI
    ECHO_LIT s_efa_sl1

    ; Post slug
    ECHO_E s_po_tr_PostSlug
    ECHO_LIT s_efa_sl2
    mov rdi, [g_p_post_name]
    call adm_echo_esc
    ECHO_LIT s_efa_sl3

    ; Post author override (user_level > 7)
    cmp qword [g_user_level], 7
    jle .chk_tt
    mov rdi, 160
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_po_sql_auths1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_po_sql_auths2
    BUF_I64 rbx, [g_user_level]
    BUF_LIT rbx, s_po_sql_auths3
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .chk_tt
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .chk_tt

    ECHO_LIT s_efa_au1
    ECHO_E s_po_tr_PostAuth
    ECHO_LIT s_efa_au2
    mov rdi, rbx
    call arr_iter_reset
.au_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .au_done
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_po_k_ID_bytes]
    call adm_arr_int
    mov r13, rax
    ECHO_LIT s_efa_au_opt1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_efa_au_opt2
    cmp r13, [g_p_post_author]
    je .au_sel
    cmp qword [g_adm_post_ID], 0
    jne .au_gt
    cmp r13, [g_user_ID]
    jne .au_gt
.au_sel:
    ECHO_LIT s_efa_sel_eq
.au_gt:
    ECHO_LIT s_efa_au_opt3
    mov rdi, r12
    lea rsi, [s_po_k_user_login_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efa_au_opt4
    mov rdi, r12
    lea rsi, [s_po_k_user_fn_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_po_sp
    mov rdi, r12
    lea rsi, [s_po_k_user_ln_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efa_au_opt5
    jmp .au_loop
.au_done:
    ECHO_LIT s_efa_au_c

.chk_tt:
    cmp qword [g_user_level], 4
    jle .chk_del
    ECHO_LIT s_efa_tt1
    ECHO_E s_po_tr_EditTime
    ECHO_LIT s_efa_tt2
    xor edi, edi
    mov rax, [g_adm_action]
    test rax, rax
    jz .tt_call
    mov rdi, rax
    lea rsi, [s_po_edit]
    call str_eq
    mov rdi, rax
.tt_call:
    mov rsi, 1
    call touch_time
    ECHO_LIT s_efa_tt3

.chk_del:
    mov rdi, [g_adm_action]
    test rdi, rdi
    jz .custom_fields
    lea rsi, [s_po_edit]
    call str_eq
    test rax, rax
    jz .custom_fields
    ECHO_LIT s_efa_del1
    ECHO_E s_po_tr_Delete
    ECHO_LIT s_efa_del2
    ECHO_E s_po_tr_DelPostBtn
    ECHO_LIT s_efa_del3
    mov rdi, [g_p_edited_title]
    test rdi, rdi
    jnz .has_et
    lea rdi, [s_po_empty]
.has_et:
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_po_tr_DelPostConf]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_efa_del4

.custom_fields:
    ECHO_LIT s_efa_cf1
    ECHO_E s_po_tr_CustFields
    ECHO_LIT s_efa_cf2
    mov rdi, [g_adm_post_ID]
    call has_meta
    test rax, rax
    jz .mf
    mov rdi, rax
    call list_meta
.mf:
    call meta_form
    ECHO_LIT s_efa_cf3

    ; Already pinged list
    mov rax, [g_p_pinged]
    test rax, rax
    jz .done
    cmp qword [rax + STR_LEN], 0
    je .done
    ECHO_LIT s_efa_pg1
    ECHO_E s_po_tr_AlrPinged
    ECHO_LIT s_efa_pg2
    mov rdi, [g_p_pinged]
    xor esi, esi
    call str_trim
    lea rdi, [s_po_nl]
    mov rsi, rax
    xor edx, edx
    call str_explode
    mov rbx, rax
    mov rdi, rbx
    call arr_iter_reset
.pg_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .pg_end
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    push rax
    ECHO_LIT s_efa_pg_li1
    pop rdi
    call adm_echo_s
    ECHO_LIT s_efa_pg_li2
    jmp .pg_loop
.pg_end:
    ECHO_LIT s_efa_pg3

.done:
    ECHO_LIT s_efa_end
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/edit-page-form.php:1
; void wp_admin_edit_page_form(void)
; ============================================================================
global wp_admin_edit_page_form
wp_admin_edit_page_form:
    push rbx
    push r12
    push r13
    ; Compute $sendto
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    mov rsi, 1
    call wp_specialchars
    mov rbx, rax
    cmp qword [g_adm_post_ID], 0
    je .sendto_ok
    mov rdi, [g_adm_post_ID]
    call get_permalink
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .sendto_ok
    lea rbx, [s_po_redo]
.sendto_ok:
    ECHO_LIT s_epf_1
    ECHO_E s_po_tr_WritePage
    ECHO_LIT s_epf_2
    mov rdi, [g_user_ID]
    call adm_echo_int
    ECHO_LIT s_epf_3
    cmp qword [g_adm_post_ID], 0
    je .pa_post
    lea rdi, [s_po_editpost]
    jmp .pa_out
.pa_post:
    lea rdi, [s_po_post]
.pa_out:
    call adm_echo_s
    ECHO_LIT s_epf_4
    cmp qword [g_adm_post_ID], 0
    je .no_pid
    ECHO_LIT s_efa_pid1
    mov rdi, [g_adm_post_ID]
    call adm_echo_int
    ECHO_LIT s_efa_pid2
.no_pid:
    ECHO_LIT s_epf_5
    ECHO_E s_po_tr_PageTitle
    ECHO_LIT s_epf_6
    mov rdi, [g_p_edited_title]
    call adm_echo_s
    ECHO_LIT s_epf_7
    ECHO_E s_po_tr_Discuss
    ECHO_LIT s_epf_8
    mov rdi, [g_p_comment_status]
    lea rsi, [s_po_open]
    call checked
    ECHO_LIT s_efa_cs3
    ECHO_E s_po_tr_AllowC
    ECHO_LIT s_efa_cs4
    mov rdi, [g_p_ping_status]
    lea rsi, [s_po_open]
    call checked
    ECHO_LIT s_efa_cs5
    ECHO_E s_po_tr_AllowP
    ECHO_LIT s_epf_9
    ECHO_E s_po_tr_PagePass
    ECHO_LIT s_epf_10
    mov rdi, [g_p_post_password]
    call adm_echo_esc
    ECHO_LIT s_epf_11
    ECHO_E s_po_tr_PageParent
    ECHO_LIT s_epf_12
    ECHO_E s_po_tr_MainPage
    ECHO_LIT s_epf_13
    mov rdi, [g_p_post_parent]
    xor esi, esi
    xor edx, edx
    call parent_dropdown
    ECHO_LIT s_epf_14
    ECHO_E s_po_tr_PageCont
    ECHO_LIT s_epf_15
    call the_quicktags
    ECHO_LIT s_ef_ta1
    call _po_get_rows
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_ef_ta2
    mov rdi, [g_p_content]
    call adm_echo_s
    ECHO_LIT s_epf_ta3

    cmp qword [g_adm_post_ID], 0
    je .new_btn
    ECHO_LIT s_epf_sv1
    ECHO_E s_po_tr_SaveCont
    ECHO_LIT s_epf_sv2
    ECHO_LIT s_epf_sp1
    ECHO_E s_po_tr_EditPage
    ECHO_LIT s_epf_sp2
    jmp .ref_inp
.new_btn:
    ECHO_LIT s_epf_sp1
    ECHO_E s_po_tr_CreatePage
    ECHO_LIT s_epf_sp2
.ref_inp:
    ECHO_LIT s_epf_ref1
    mov rdi, rbx
    call adm_echo_s
    ECHO_LIT s_epf_ref2
    ECHO_E s_po_tr_PageOpts
    ECHO_LIT s_epf_opt1

    ; Page Templates dropdown if any exist
    call get_page_templates
    mov rdi, rax
    call arr_count
    test rax, rax
    jz .pg_slug
    ECHO_LIT s_epf_tpl1
    ECHO_E s_po_tr_PageTpl
    ECHO_LIT s_epf_tpl2
    ECHO_E s_po_tr_DefTpl
    ECHO_LIT s_epf_tpl3
    mov rdi, [g_p_page_template]
    call page_template_dropdown
    ECHO_LIT s_epf_tpl4

.pg_slug:
    ECHO_LIT s_epf_sl1
    ECHO_E s_po_tr_PageSlug
    ECHO_LIT s_efa_sl2
    mov rdi, [g_p_post_name]
    call adm_echo_esc
    ECHO_LIT s_efa_sl3

    ; Page owner (user_level > 7)
    cmp qword [g_user_level], 7
    jle .pg_ord
    mov rdi, 160
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_po_sql_auths1
    BUF_STR rbx, [g_wpdb + WPDB_USERS]
    BUF_LIT rbx, s_po_sql_auths2
    BUF_I64 rbx, [g_user_level]
    BUF_LIT rbx, s_po_sql_auths3
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .pg_ord
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .pg_ord

    ECHO_LIT s_epf_au1
    ECHO_E s_po_tr_PageOwner
    ECHO_LIT s_epf_au2
    mov rdi, rbx
    call arr_iter_reset
.pau_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .pau_done
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    lea rsi, [s_po_k_ID_bytes]
    call adm_arr_int
    mov r13, rax
    ECHO_LIT s_efa_au_opt1
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_efa_au_opt2
    cmp r13, [g_p_post_author]
    jne .pau_gt
    ECHO_LIT s_efa_sel_eq
.pau_gt:
    ECHO_LIT s_efa_au_opt3
    mov rdi, r12
    lea rsi, [s_po_k_user_login_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efa_au_opt4
    mov rdi, r12
    lea rsi, [s_po_k_user_fn_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_po_sp
    mov rdi, r12
    lea rsi, [s_po_k_user_ln_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efa_au_opt5
    jmp .pau_loop
.pau_done:
    ECHO_LIT s_efa_au_c

.pg_ord:
    ECHO_LIT s_epf_ord1
    ECHO_E s_po_tr_PageOrder
    ECHO_LIT s_epf_ord2
    cmp qword [g_adm_post_ID], 0
    je .pg_ord_skip
    mov rdi, [g_p_menu_order]
    call adm_echo_int
.pg_ord_skip:
    ECHO_LIT s_epf_ord3
    ECHO_E s_po_tr_Delete
    ECHO_LIT s_epf_del1
    mov rdi, [g_adm_action]
    test rdi, rdi
    jz .pg_cf
    lea rsi, [s_po_edit]
    call str_eq
    test rax, rax
    jz .pg_cf
    ECHO_LIT s_epf_del2
    ECHO_E s_po_tr_DelPageBtn
    ECHO_LIT s_efa_del3
    mov rdi, [g_p_edited_title]
    test rdi, rdi
    jnz .pg_et
    lea rdi, [s_po_empty]
.pg_et:
    mov rsi, 1
    call wp_specialchars
    mov rdi, rax
    call str_addslashes
    push rax
    lea rdi, [s_po_tr_DelPageConf]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_epf_del4

.pg_cf:
    ECHO_LIT s_epf_delc
    ECHO_E s_po_tr_CustFields
    ECHO_LIT s_epf_cf2
    mov rdi, [g_adm_post_ID]
    call has_meta
    test rax, rax
    jz .pg_mf
    mov rdi, rax
    call list_meta
.pg_mf:
    call meta_form
    lea rdi, [s_po_hk_page_form]
    xor esi, esi
    xor edx, edx
    call do_action
    ECHO_LIT s_epf_end
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/edit-form-comment.php:1
; void wp_admin_edit_form_comment(void)
; ============================================================================
global wp_admin_edit_form_comment
wp_admin_edit_form_comment:
    push rbx
    mov rbx, [g_adm_commentdata]

    ECHO_LIT s_efc_1
    mov rdi, [g_user_ID]
    call adm_echo_int
    ECHO_LIT s_efc_2
    mov rdi, [g_p_comment_id]
    call adm_echo_int
    ECHO_LIT s_efc_3
    mov rdi, rbx
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efc_4
    ECHO_E s_po_tr_NameC
    ECHO_LIT s_efc_5
    mov rdi, rbx
    lea rsi, [s_po_k_c_author_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efc_6
    ECHO_E s_po_tr_EmailC
    ECHO_LIT s_efc_7
    mov rdi, rbx
    lea rsi, [s_po_k_c_email_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efc_8
    ECHO_E s_po_tr_URIC
    ECHO_LIT s_efc_9
    mov rdi, rbx
    lea rsi, [s_po_k_c_url_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efc_10
    ECHO_E s_po_tr_Comment
    ECHO_LIT s_efc_11
    call the_quicktags
    ECHO_LIT s_ef_ta1
    call _po_get_rows
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_efc_ta2
    mov rdi, [g_p_content]
    call adm_echo_s
    ECHO_LIT s_efc_sub1
    ECHO_E s_po_tr_EdCommBtn
    ECHO_LIT s_efc_sub2
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_efc_sub3
    ECHO_E s_po_tr_Advanced
    ECHO_LIT s_efc_cs1
    ECHO_E s_po_tr_CommStatus
    ECHO_LIT s_efc_cs2
    mov rdi, [g_p_comment_status]
    lea rsi, [s_po_1]
    call checked
    ECHO_LIT s_efa_st_p2
    ECHO_E s_po_tr_Approved
    ECHO_LIT s_efa_st_p3
    ECHO_LIT s_efc_cs3
    mov rdi, [g_p_comment_status]
    lea rsi, [s_po_0]
    call checked
    ECHO_LIT s_efa_st_p2
    ECHO_E s_po_tr_Moderated
    ECHO_LIT s_efa_st_p3
    ECHO_LIT s_efc_cs4
    mov rdi, [g_p_comment_status]
    lea rsi, [s_po_spam]
    call checked
    ECHO_LIT s_efa_st_p2
    ECHO_E s_po_tr_Spam
    ECHO_LIT s_efc_cs5

    cmp qword [g_user_level], 4
    jle .c_del
    ECHO_LIT s_efa_tt1
    ECHO_E s_po_tr_EditTime
    ECHO_LIT s_efa_tt2
    mov rdi, 1
    xor esi, esi                ; for_post = 0
    call touch_time
    ECHO_LIT s_efa_tt3
.c_del:
    ECHO_LIT s_efc_del1
    ECHO_E s_po_tr_Delete
    ECHO_LIT s_efc_del2
    mov rdi, rbx
    lea rsi, [s_po_k_c_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efc_del3
    mov rdi, rbx
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_efc_del4
    ECHO_E s_po_tr_DelCommLnk
    ECHO_LIT s_efc_del5
    pop rbx
    ret

; ============================================================================
; source: wp-admin/post.php:1
; void wp_admin_post_handler(void) — FULL PATCHED CRUD + COMMENTS + META
; ============================================================================
global wp_admin_post_handler
wp_admin_post_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88

    call _po_reset
    call wp_admin_boot

    lea rdi, [s_po_k_action_bytes]
    call adm_req_str
    mov [g_adm_action], rax

    ; if (isset($_POST['deletepost'])) $action = 'delete';
    mov rdi, [g_POST]
    lea rsi, [s_po_k_deletepost_bytes]
    call adm_arr_isset
    test rax, rax
    jz .chk_ref_sub
    lea rax, [s_po_delete]
    mov [g_adm_action], rax
.chk_ref_sub:
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    mov rdi, rax
    lea rsi, [s_po_edit_pages_php]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .set_editing
    lea rax, [s_po_page_new_php]
    mov [g_submenu_file], rax
.set_editing:
    mov qword [g_adm_editing], 1

    mov rbx, [g_adm_action]
    ; switch($action)
    mov rdi, rbx
    lea rsi, [s_po_post]
    call str_eq
    test rax, rax
    jnz .case_post

    mov rdi, rbx
    lea rsi, [s_po_edit]
    call str_eq
    test rax, rax
    jnz .case_edit

    mov rdi, rbx
    lea rsi, [s_po_editpost]
    call str_eq
    test rax, rax
    jnz .case_editpost

    mov rdi, rbx
    lea rsi, [s_po_delete]
    call str_eq
    test rax, rax
    jnz .case_delete

    mov rdi, rbx
    lea rsi, [s_po_editcomment]
    call str_eq
    test rax, rax
    jnz .case_editcomment

    mov rdi, rbx
    lea rsi, [s_po_confdelcomm]
    call str_eq
    test rax, rax
    jnz .case_confdelcomm

    mov rdi, rbx
    lea rsi, [s_po_delcomm]
    call str_eq
    test rax, rax
    jnz .case_delcomm

    mov rdi, rbx
    lea rsi, [s_po_unappcomm]
    call str_eq
    test rax, rax
    jnz .case_unappcomm

    mov rdi, rbx
    lea rsi, [s_po_mailappcomm]
    call str_eq
    test rax, rax
    jnz .case_mailappcomm

    mov rdi, rbx
    lea rsi, [s_po_appcomm]
    call str_eq
    test rax, rax
    jnz .case_appcomm

    mov rdi, rbx
    lea rsi, [s_po_editedcomm]
    call str_eq
    test rax, rax
    jnz .case_editedcomm

    jmp .case_default

; ============================================================================
; case 'post': create new post/page (post.php:31-217)
; ============================================================================
.case_post:
    call check_admin_referer
    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_draft
    test rax, rax
    jnz .cp_can_dr
    lea rdi, [s_po_tr_nodraft]
    call adm_die_tr
.cp_can_dr:
    lea rdi, [s_po_k_post_pb_bytes]
    call adm_post_int
    mov [rsp + 0], rax          ; post_pingback

    lea rdi, [s_po_k_content_bytes]
    call adm_post_str
    lea rdi, [s_po_f_content_sp]
    mov rsi, rax
    call _po_filter_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 8], rax          ; content (unslashed; BUF_ESC re-escapes for SQL)

    lea rdi, [s_po_k_excerpt_bytes]
    call adm_post_str
    lea rdi, [s_po_f_excerpt_sp]
    mov rsi, rax
    call _po_filter_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 16], rax         ; excerpt

    lea rdi, [s_po_k_post_title_bytes]
    call adm_post_str
    lea rdi, [s_po_f_title_sp]
    mov rsi, rax
    call _po_filter_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 24], rax         ; post_title

    lea rdi, [s_po_k_post_status_bytes]
    call adm_post_str
    lea rdi, [s_po_f_status_sp]
    mov rsi, rax
    call _po_filter_str
    mov r12, rax                ; post_status

    lea rdi, [s_po_k_post_name_bytes]
    call adm_post_str
    lea rdi, [s_po_f_name_sp]
    mov rsi, rax
    call _po_filter_str
    mov [rsp + 32], rax         ; post_name

    lea rdi, [s_po_k_parent_id_bytes]
    call adm_post_int
    mov [rsp + 40], rax         ; post_parent

    lea rdi, [s_po_k_menu_order_bytes]
    call adm_post_int
    mov [rsp + 48], rax         ; menu_order

    ; post_author resolution
    lea rdi, [s_po_k_pauth_ov_bytes]
    call adm_post_int
    test rax, rax
    jnz .cp_auth_ok
    lea rdi, [s_po_k_post_author_bytes]
    call adm_post_int
    test rax, rax
    jnz .cp_auth_ok
    lea rdi, [s_po_k_user_ID_bytes]
    call adm_post_int
    test rax, rax
    jnz .cp_auth_ok
    mov rax, [g_user_ID]
.cp_auth_ok:
    mov r13, rax                ; post_author
    mov rdi, [g_user_ID]
    mov rsi, r13
    call user_can_edit_user
    test rax, rax
    jnz .cp_auth_perm
    lea rdi, [s_po_tr_noasuser]
    call adm_die_tr
.cp_auth_perm:
    cmp qword [r12 + STR_LEN], 0
    jne .cp_st_btn
    lea r12, [s_po_draft]
.cp_st_btn:
    ; Button overrides
    lea rdi, [s_po_k_saveasdraft_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_b2
    lea r12, [s_po_draft]
.cp_b2:
    lea rdi, [s_po_k_saveaspriv_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_b3
    lea r12, [s_po_private]
.cp_b3:
    lea rdi, [s_po_k_publish_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_b4
    lea r12, [s_po_publish]
.cp_b4:
    lea rdi, [s_po_k_advanced_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_b5
    lea r12, [s_po_draft]
.cp_b5:
    lea rdi, [s_po_k_savepage_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_chk_pub_perm
    lea r12, [s_po_static]

.cp_chk_pub_perm:
    ; PATCHED: re-check user_can_create_post AFTER publish/savepage overrides!
    mov rdi, r12
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jnz .cp_need_pub
    mov rdi, r12
    lea rsi, [s_po_static]
    call str_eq
    test rax, rax
    jz .cp_cs
.cp_need_pub:
    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jnz .cp_cs
    lea r12, [s_po_draft]

.cp_cs:
    ; comment_status & ping_status
    lea rdi, [s_po_k_comm_status_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .cp_cs_ok
    mov rdi, [g_POST]
    lea rsi, [s_po_k_adv_view_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .cp_cs_cl
    lea rdi, [s_po_k_def_cstat_bytes]
    call adm_opt_str
    jmp .cp_cs_ok
.cp_cs_cl:
    lea rax, [s_po_closed]
.cp_cs_ok:
    mov [rsp + 56], rax         ; comment_status

    lea rdi, [s_po_k_ping_status_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .cp_ps_ok
    mov rdi, [g_POST]
    lea rsi, [s_po_k_adv_view_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .cp_ps_cl
    lea rdi, [s_po_k_def_pstat_bytes]
    call adm_opt_str
    jmp .cp_ps_ok
.cp_ps_cl:
    lea rax, [s_po_closed]
.cp_ps_ok:
    mov [rsp + 64], rax         ; ping_status

    ; Date
    lea rdi, [s_po_k_edit_date_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_now
    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_set_post_date
    test rax, rax
    jz .cp_now
    call _po_build_post_date
    mov r14, rax                ; now
    mov rdi, r14
    call get_gmt_from_date
    mov r15, rax                ; now_gmt
    jmp .cp_get_id
.cp_now:
    lea rdi, [s_po_mysql]
    xor esi, esi
    call current_time
    mov r14, rax
    lea rdi, [s_po_mysql]
    mov rsi, 1
    call current_time
    mov r15, rax

.cp_get_id:
    ; Auto_increment ID
    mov rdi, 128
    call adm_new_buf
    push rax
    BUF_LIT rax, s_po_sql_stat1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sq
    pop rdi
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    mov rdi, rax
    lea rsi, [s_po_k_autoinc_bytes]
    call adm_arr_int
    mov [rsp + 72], rax         ; post_ID

    ; Slug sanitization & uniqueness
    mov rdi, [rsp + 72]
    call str_from_i64
    mov rbx, rax                ; fallback_title = str(post_ID)
    mov rax, [rsp + 32]
    cmp qword [rax + STR_LEN], 0
    jne .cp_san_name
    mov rdi, r12
    lea rsi, [s_po_draft]
    call str_eq
    test rax, rax
    jnz .cp_slug_done
    mov rdi, [rsp + 24]
    mov rsi, rbx
    call sanitize_title
    mov [rsp + 32], rax
    jmp .cp_chk_uniq
.cp_san_name:
    mov rdi, rax
    mov rsi, rbx
    call sanitize_title
    mov [rsp + 32], rax
.cp_chk_uniq:
    mov rdi, r12
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jz .cp_slug_done
    mov rdi, [rsp + 32]
    mov rsi, [rsp + 72]
    call _po_unique_slug
    mov [rsp + 32], rax
.cp_slug_done:
    ; trackback_url
    lea rdi, [s_po_k_tb_url_bytes]
    call adm_post_str
    mov rbx, rax
    lea rdi, [s_po_re_ws]
    call regex_compile
    test rax, rax
    jz .cp_ins
    mov rdi, rax
    lea rsi, [s_po_nl]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax                ; trackback

.cp_ins:
    mov rdi, 512
    call adm_new_buf
    push rax
    BUF_LIT rax, s_po_sql_ins1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_ins2
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 72 + 8] ; post_ID
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_I64 rax, r13            ; post_author
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r14            ; now
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r15            ; now_gmt
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rdx, [rsp + 8 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; content
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rdx, [rsp + 24 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; post_title
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rdx, [rsp + 16 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; excerpt
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r12            ; post_status
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rdx, [rsp + 56 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; comment_status
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rdx, [rsp + 64 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; ping_status
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    lea rdi, [s_po_k_post_pass_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; post_password
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rdx, [rsp + 32 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx            ; post_name
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, rbx            ; trackback
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r14            ; post_modified
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_ESC rax, r15            ; post_modified_gmt
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 40 + 8] ; post_parent
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_sep
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 48 + 8] ; menu_order
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_ins3
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Use actual insert_id if non-zero
    mov rax, [g_wpdb + WPDB_INSERT_ID]
    test rax, rax
    jz .cp_cats
    mov [rsp + 72], rax

.cp_cats:
    ; Insert categories into post2cat
    mov rdi, [g_POST]
    lea rsi, [s_po_k_post_cat_bytes]
    call arr_get_cstr
    test rax, rax
    jz .cp_defcat
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .cp_defcat
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jnz .cp_cat_loop_init
.cp_defcat:
    call arr_new
    mov rbx, rax
    lea rdi, [s_po_k_def_cat_bytes]
    call adm_opt_int
    mov rdi, rax
    call zval_int
    mov rdi, rbx
    mov rsi, rax
    call arr_push
.cp_cat_loop_init:
    mov rdi, rbx
    call arr_iter_reset
.cp_cat_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .cp_meta
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_int
    mov r14, rax                ; (int) post_category
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_po_sql_p2c_chk1
    BUF_STR r15, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT r15, s_po_sql_p2c_chk2
    BUF_I64 r15, [rsp + 72]
    BUF_LIT r15, s_po_sql_p2c_chk3
    BUF_I64 r15, r14
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jnz .cp_cat_loop
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_po_sql_p2c_ins1
    BUF_STR r15, [g_wpdb + WPDB_POST2CAT]
    BUF_LIT r15, s_po_sql_p2c_ins2
    BUF_I64 r15, [rsp + 72]
    BUF_LIT r15, s_po_sql_p2c_ins3
    BUF_I64 r15, r14
    BUF_LIT r15, s_po_sql_p2c_ins4
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .cp_cat_loop

.cp_meta:
    mov rdi, [rsp + 72]
    call add_meta

    ; UPDATE guid = get_permalink(post_ID)
    mov rdi, [rsp + 72]
    call get_permalink
    mov rbx, rax
    mov rdi, 192
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_po_sql_guid1
    BUF_STR r14, [g_wpdb + WPDB_POSTS]
    BUF_LIT r14, s_po_sql_guid2
    BUF_ESC r14, rbx
    BUF_LIT r14, s_po_sql_guid3
    BUF_I64 r14, [rsp + 72]
    BUF_LIT r14, s_po_sql_sq
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, [rsp + 72]
    call zval_int
    push rax
    lea rdi, [s_po_hk_save]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    mov rdi, r12
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jz .cp_chk_static
    mov rdi, [rsp + 72]
    call zval_int
    push rax
    lea rdi, [s_po_hk_pub]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax
    jmp .cp_redir

.cp_chk_static:
    mov rdi, r12
    lea rsi, [s_po_static]
    call str_eq
    test rax, rax
    jz .cp_redir
    call generate_page_rewrite_rules
    lea rdi, [s_po_k_page_tpl_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rbx, rax
    mov rdi, rbx
    xor esi, esi
    call validate_file
    test rax, rax
    jnz .cp_redir
    mov rdi, rbx
    lea rsi, [s_po_slash]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .cp_redir
    ; Direct unique postmeta insert for _wp_page_template (avoids add_post_meta rdx clobber)
    mov rdi, 256
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_po_sql_pm_chk1
    BUF_STR r14, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT r14, s_po_sql_pm_chk2
    BUF_I64 r14, [rsp + 72]
    BUF_LIT r14, s_po_sql_pm_chk3
    BUF_LIT r14, s_po_tpl_meta
    BUF_LIT r14, s_po_sql_sq
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .cp_redir
    mov rdi, 256
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_po_sql_pm_ins1
    BUF_STR r14, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT r14, s_po_sql_pm_ins2
    BUF_I64 r14, [rsp + 72]
    BUF_LIT r14, s_po_sql_pm_ins3
    BUF_LIT r14, s_po_tpl_meta
    BUF_LIT r14, s_po_sql_pm_ins4
    BUF_ESC r14, rbx
    BUF_LIT r14, s_po_sql_pm_ins5
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.cp_redir:
    ; Compute redirect location
    lea r14, [s_po_loc_posted]
    lea rdi, [s_po_k_mode_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .cp_r_st
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_po_bookmarklet]
    call str_eq
    test rax, rax
    jz .cp_r_sb
    lea r14, [s_po_loc_bm]
    jmp .cp_r_st
.cp_r_sb:
    mov rdi, rbx
    lea rsi, [s_po_sidebar]
    call str_eq
    test rax, rax
    jz .cp_r_def
    lea r14, [s_po_loc_sb]
    jmp .cp_r_st
.cp_r_def:
    lea r14, [s_po_post_php]
.cp_r_st:
    lea rdi, [s_po_k_post_status_bytes]
    call adm_post_str
    mov rdi, rax
    lea rsi, [s_po_static]
    call str_eq
    test rax, rax
    jz .cp_r_adv
    lea r14, [s_po_loc_pgsaved]
.cp_r_adv:
    lea rdi, [s_po_k_advanced_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .cp_r_ed
    mov rdi, [g_POST]
    lea rsi, [s_po_k_save_bytes]
    call adm_arr_isset
    test rax, rax
    jz .cp_go_loc
.cp_r_ed:
    mov rdi, [rsp + 72]
    call str_from_i64
    lea rdi, [s_po_loc_edit1]
    mov rsi, rax
    call str_concat
    mov r14, rax
.cp_go_loc:
    ; post.php:173 + post.php:214: header("Location: $location"); ... require_once('admin-header.php'); exit();
    lea rdi, [s_po_loc_hdr]
    mov rsi, r14
    call str_concat
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header
    call wp_admin_header
    jmp .ret

; ============================================================================
; case 'edit': display post/page edit form + preview (post.php:219-274)
; ============================================================================
.case_edit:
    lea rdi, [s_po_tr_Edit]
    xor esi, esi
    call __
    mov [g_title], rax
    call wp_admin_header

    lea rdi, [s_po_k_post_bytes]
    call adm_get_int
    mov [g_adm_post_ID], rax
    mov [g_id], rax
    mov r12, rax

    mov rdi, [g_user_ID]
    mov rsi, r12
    mov rdx, [g_blog_id]
    call user_can_edit_post
    test rax, rax
    jnz .ce_perm
    lea rdi, [s_po_tr_noedit]
    call adm_die_tr
.ce_perm:
    mov rdi, r12
    call get_post
    mov [g_adm_postdata], rax
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_po_k_post_status_bytes]
    call adm_arr_str
    mov [g_p_post_status], rax
    mov r13, rax

    mov rdi, rbx
    lea rsi, [s_po_k_post_author_bytes]
    call adm_arr_int
    mov [g_p_post_author], rax
    mov r14, rax

    ; Private post ownership check
    mov rdi, r13
    lea rsi, [s_po_private]
    call str_eq
    test rax, rax
    jz .ce_load
    cmp r14, [g_user_ID]
    je .ce_load
    lea rdi, [s_po_tr_nopriv]
    call adm_die_tr

.ce_load:
    mov rdi, rbx
    lea rsi, [s_po_k_post_content_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    lea rdi, [s_po_f_content_ep]
    mov rsi, rax
    call _po_filter_str
    mov [g_p_content], rax

    mov rdi, rbx
    lea rsi, [s_po_k_post_excerpt_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    lea rdi, [s_po_f_excerpt_ep]
    mov rsi, rax
    call _po_filter_str
    mov [g_p_excerpt], rax

    mov rdi, rbx
    lea rsi, [s_po_k_post_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    lea rdi, [s_po_f_title_ep]
    mov rsi, rax
    call _po_filter_str
    mov [g_p_edited_title], rax

    mov rdi, rbx
    lea rsi, [s_po_k_comm_status_bytes]
    call adm_arr_str
    mov [g_p_comment_status], rax
    mov rdi, rbx
    lea rsi, [s_po_k_ping_status_bytes]
    call adm_arr_str
    mov [g_p_ping_status], rax
    mov rdi, rbx
    lea rsi, [s_po_k_post_pass_bytes]
    call adm_arr_str
    mov [g_p_post_password], rax
    mov rdi, rbx
    lea rsi, [s_po_k_to_ping_bytes]
    call adm_arr_str
    mov [g_p_to_ping], rax
    mov rdi, rbx
    lea rsi, [s_po_k_pinged_bytes]
    call adm_arr_str
    mov [g_p_pinged], rax
    mov rdi, rbx
    lea rsi, [s_po_k_post_name_bytes]
    call adm_arr_str
    mov [g_p_post_name], rax
    mov rdi, rbx
    lea rsi, [s_po_k_post_parent_bytes]
    call adm_arr_int
    mov [g_p_post_parent], rax
    mov rdi, rbx
    lea rsi, [s_po_k_menu_order_bytes]
    call adm_arr_int
    mov [g_p_menu_order], rax

    mov rdi, r13
    lea rsi, [s_po_static]
    call str_eq
    test rax, rax
    jz .ce_adv
    mov rdi, r12
    lea rsi, [s_po_tpl_meta]
    mov rdx, 1
    call get_post_meta
    test rax, rax
    jz .ce_pg_form
    mov rdi, rax
    call zval_to_str
    mov [g_p_page_template], rax
.ce_pg_form:
    call wp_admin_edit_page_form
    jmp .ce_preview
.ce_adv:
    call wp_admin_edit_form_advanced

.ce_preview:
    ; post.php:259 sets $post = &$postdata WITHOUT setup_postdata(), so $id and $authordata are unset
    mov [g_post], rbx

    ECHO_LIT s_po_pr_1
    ECHO_E s_po_tr_prevh2
    ECHO_LIT s_po_pr_2
    ECHO_LIT s_po_pr_3
    call the_permalink
    ECHO_LIT s_po_pr_4
    xor edi, edi
    call get_the_title
    push rax
    lea rdi, [s_po_tr_permlnk]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_po_pr_5
    xor edi, edi
    xor esi, esi
    mov rdx, 1
    call the_title
    ECHO_LIT s_po_pr_6
    ECHO_E s_po_tr_filed
    ECHO_LIT s_po_sp
    lea rdi, [s_po_comma]
    xor esi, esi
    call the_category
    ECHO_LIT s_po_pr_7
    ECHO_LIT s_po_pr_8
    xor edi, edi
    call the_time
    ECHO_LIT s_po_pr_9
    mov rdi, rbx
    lea rsi, [s_po_k_post_content_bytes]
    call adm_arr_str
    lea rdi, [s_po_f_the_cont]
    mov rsi, rax
    call _po_filter_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_po_pr_10
    jmp .footer

; ============================================================================
; case 'editpost': update existing post/page (post.php:276-463)
; ============================================================================
.case_editpost:
    call check_admin_referer
    lea rdi, [s_po_k_post_ID_bytes]
    call adm_post_int
    mov [rsp + 72], rax         ; post_ID

    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_edit_post
    test rax, rax
    jnz .ep_perm
    lea rdi, [s_po_tr_noedit]
    call adm_die_tr
.ep_perm:
    lea rdi, [s_po_k_content_bytes]
    call adm_post_str
    lea rdi, [s_po_f_content_sp]
    mov rsi, rax
    call _po_filter_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 8], rax

    lea rdi, [s_po_k_excerpt_bytes]
    call adm_post_str
    lea rdi, [s_po_f_excerpt_sp]
    mov rsi, rax
    call _po_filter_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 16], rax

    lea rdi, [s_po_k_post_title_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 24], rax

    lea rdi, [s_po_k_prev_status_bytes]
    call adm_post_str
    mov [rsp + 80], rax         ; prev_status

    lea rdi, [s_po_k_post_status_bytes]
    call adm_post_str
    mov r12, rax                ; post_status

    mov rdi, [g_POST]
    lea rsi, [s_po_k_publish_bytes]
    call adm_arr_isset
    test rax, rax
    jz .ep_chk_pub
    lea r12, [s_po_publish]
.ep_chk_pub:
    mov rdi, r12
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jnz .ep_need_pub
    mov rdi, r12
    lea rsi, [s_po_static]
    call str_eq
    test rax, rax
    jz .ep_auth
.ep_need_pub:
    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jnz .ep_auth
    lea r12, [s_po_draft]

.ep_auth:
    lea rdi, [s_po_k_pauth_ov_bytes]
    call adm_post_int
    test rax, rax
    jnz .ep_auth_ok
    lea rdi, [s_po_k_post_author_bytes]
    call adm_post_int
    test rax, rax
    jnz .ep_auth_ok
    lea rdi, [s_po_k_user_ID_bytes]
    call adm_post_int
    test rax, rax
    jnz .ep_auth_ok
    mov rax, [g_user_ID]
.ep_auth_ok:
    mov r13, rax
    mov rdi, [g_user_ID]
    mov rsi, r13
    call user_can_edit_user
    test rax, rax
    jnz .ep_fields
    lea rdi, [s_po_tr_noasuser]
    call adm_die_tr

.ep_fields:
    lea rdi, [s_po_k_comm_status_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .ep_cs_ok
    lea rax, [s_po_closed]
.ep_cs_ok:
    mov [rsp + 56], rax

    lea rdi, [s_po_k_ping_status_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .ep_ps_ok
    lea rax, [s_po_closed]
.ep_ps_ok:
    mov [rsp + 64], rax

    lea rdi, [s_po_k_parent_id_bytes]
    call adm_post_int
    mov [rsp + 40], rax
    lea rdi, [s_po_k_menu_order_bytes]
    call adm_post_int
    mov [rsp + 48], rax

    ; Slug
    mov rdi, [rsp + 72]
    call str_from_i64
    mov rbx, rax
    lea rdi, [s_po_k_post_name_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .ep_san
    mov rdi, r12
    lea rsi, [s_po_draft]
    call str_eq
    test rax, rax
    jnz .ep_sl_empty
    mov rdi, [rsp + 24]
    mov rsi, rbx
    call sanitize_title
    jmp .ep_sl_uniq
.ep_sl_empty:
    lea rax, [s_po_empty]
    jmp .ep_sl_done
.ep_san:
    mov rdi, rax
    mov rsi, rbx
    call sanitize_title
.ep_sl_uniq:
    mov [rsp + 32], rax
    mov rdi, r12
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jz .ep_sl_done
    mov rdi, [rsp + 32]
    mov rsi, [rsp + 72]
    call _po_unique_slug
.ep_sl_done:
    mov [rsp + 32], rax

    ; Build UPDATE query
    lea rdi, [s_po_mysql]
    xor esi, esi
    call current_time
    mov r14, rax                ; now
    lea rdi, [s_po_mysql]
    mov rsi, 1
    call current_time
    mov r15, rax                ; now_gmt

    mov rdi, 512
    call adm_new_buf
    push rax
    BUF_LIT rax, s_po_sql_upd1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_POSTS]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd2
    mov rdx, [rsp + 8 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd3
    mov rdx, [rsp + 16 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd4
    mov rdx, [rsp + 24 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx

    ; Optional date edit
    lea rdi, [s_po_k_edit_date_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .ep_no_dt
    mov rdi, [g_user_ID]
    mov rsi, [rsp + 72 + 8]
    mov rdx, [g_blog_id]
    call user_can_edit_post_date
    test rax, rax
    jz .ep_no_dt
    call _po_build_post_date
    mov rbx, rax
    mov rdi, rbx
    call get_gmt_from_date
    push rax
    mov rax, [rsp + 8]
    BUF_LIT rax, s_po_sql_upd_dg
    pop rdx
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd_d
    mov rax, [rsp]
    BUF_ESC rax, rbx
.ep_no_dt:
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd5
    mov rax, [rsp]
    BUF_ESC rax, r12
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd6
    mov rdx, [rsp + 56 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd7
    mov rdx, [rsp + 64 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd8
    mov rax, [rsp]
    BUF_I64 rax, r13
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd9
    lea rdi, [s_po_k_post_pass_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd10
    mov rdx, [rsp + 32 + 8]
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd11
    lea rdi, [s_po_k_tb_url_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd12
    mov rax, [rsp]
    BUF_ESC rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd13
    mov rax, [rsp]
    BUF_ESC rax, r15
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd14
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 48 + 8]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd15
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 40 + 8]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_upd16
    mov rax, [rsp]
    BUF_I64 rax, [rsp + 72 + 8]
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; Meta updates (PATCHED: scoped to post_ID)
    mov rdi, [g_POST]
    lea rsi, [s_po_k_meta_bytes]
    call arr_get_cstr
    test rax, rax
    jz .ep_delmeta
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ep_delmeta
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_iter_reset
.ep_um_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .ep_delmeta
    mov r14, rax
    mov rax, [r14 + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ep_um_loop
    mov r15, [rax + ZVAL_VAL]
    cmp qword [r14 + ENTRY_KEY_IS_INT], 0
    jne .um_ki
    mov rdi, [r14 + ENTRY_KEY_STR]
    mov rsi, 10
    call str_intval
    mov r14, rax
    jmp .um_do
.um_ki:
    mov r14, [r14 + ENTRY_KEY_INT]
.um_do:
    mov rdi, r15
    lea rsi, [s_po_k_key_bytes]
    call adm_arr_str
    push rax
    mov rdi, r15
    lea rsi, [s_po_k_value_bytes]
    call adm_arr_str
    pop rsi
    mov rdi, r14
    mov rdx, rax
    mov rcx, [rsp + 72]
    call update_meta
    jmp .ep_um_loop

.ep_delmeta:
    mov rdi, [g_POST]
    lea rsi, [s_po_k_deletemeta_bytes]
    call arr_get_cstr
    test rax, rax
    jz .ep_addmeta
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ep_addmeta
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_iter_reset
.ep_dm_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .ep_addmeta
    cmp qword [rax + ENTRY_KEY_IS_INT], 0
    jne .dm_ki
    mov rdi, [rax + ENTRY_KEY_STR]
    mov rsi, 10
    call str_intval
    mov rdi, rax
    jmp .dm_do
.dm_ki:
    mov rdi, [rax + ENTRY_KEY_INT]
.dm_do:
    mov rsi, [rsp + 72]
    call delete_meta
    jmp .ep_dm_loop

.ep_addmeta:
    mov rdi, [rsp + 72]
    call add_meta

    ; Update post2cat categories via wp_set_post_cats
    mov rdi, [g_POST]
    lea rsi, [s_po_k_post_cat_bytes]
    call arr_get_cstr
    test rax, rax
    jz .ep_cdef
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .ep_cdef
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_count
    test rax, rax
    jnz .ep_setcats
.ep_cdef:
    call arr_new
    mov rbx, rax
    mov rdi, 1
    call zval_int
    mov rdi, rbx
    mov rsi, rax
    call arr_push
.ep_setcats:
    mov rdi, [g_blog_id]
    mov rsi, [rsp + 72]
    mov rdx, rbx
    call wp_set_post_cats

    ; Hooks
    mov rdi, [rsp + 72]
    call zval_int
    push rax
    lea rdi, [s_po_hk_edit]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    mov rdi, r12
    lea rsi, [s_po_publish]
    call str_eq
    test rax, rax
    jz .ep_chk_st
    mov rdi, [rsp + 72]
    call zval_int
    push rax
    lea rdi, [s_po_hk_pub]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax
    jmp .ep_redir

.ep_chk_st:
    mov rdi, r12
    lea rsi, [s_po_static]
    call str_eq
    test rax, rax
    jz .ep_redir
    call generate_page_rewrite_rules
    lea rdi, [s_po_k_page_tpl_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rbx, rax
    mov rdi, rbx
    xor esi, esi
    call validate_file
    test rax, rax
    jnz .ep_redir
    mov rdi, rbx
    lea rsi, [s_po_slash]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jge .ep_redir
    mov rdi, [rsp + 72]
    lea rsi, [s_po_tpl_meta]
    mov rdx, rbx
    xor ecx, ecx
    call update_post_meta
    test rax, rax
    jnz .ep_redir
    mov rdi, [rsp + 72]
    lea rsi, [s_po_tpl_meta]
    mov rdx, rbx
    mov rcx, 1
    call add_post_meta

.ep_redir:
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    mov r14, rax                ; referer
    lea rdi, [s_po_k_save_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    jne .ep_go_ref
    lea rdi, [s_po_k_updatemeta_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .ep_r_dm
    mov rdi, r14
    lea rsi, [s_po_loc_m2]
    call str_concat
    mov r14, rax
    jmp .ep_go_ref
.ep_r_dm:
    mov rdi, [g_POST]
    lea rsi, [s_po_k_deletemeta_bytes]
    call adm_arr_isset
    test rax, rax
    jz .ep_r_rb
    mov rdi, r14
    lea rsi, [s_po_loc_m3]
    call str_concat
    mov r14, rax
    jmp .ep_go_ref
.ep_r_rb:
    lea rdi, [s_po_k_referredby_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .ep_r_post
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r14
    call str_eq
    test rax, rax
    jnz .ep_r_post
    mov rdi, rbx
    lea rsi, [s_po_redo]
    call str_eq
    test rax, rax
    jz .ep_use_rb
    mov rdi, [rsp + 72]
    call get_permalink
    mov r14, rax
    jmp .ep_go_ref
.ep_use_rb:
    mov r14, rbx
    jmp .ep_go_ref
.ep_r_post:
    lea r14, [s_po_post_php]
.ep_go_ref:
    mov rdi, r14
    call str_stripslashes
    mov rdi, rax
    call adm_redirect

; ============================================================================
; case 'delete': delete post/page (post.php:465-484)
; ============================================================================
.case_delete:
    call check_admin_referer
    mov rdi, [g_GET]
    lea rsi, [s_po_k_post_bytes]
    call adm_arr_isset
    test rax, rax
    jz .del_from_post
    lea rdi, [s_po_k_post_bytes]
    call adm_get_int
    jmp .del_got_id
.del_from_post:
    lea rdi, [s_po_k_post_ID_bytes]
    call adm_post_int
.del_got_id:
    mov r12, rax
    mov rdi, [g_user_ID]
    mov rsi, r12
    mov rdx, [g_blog_id]
    call user_can_delete_post
    test rax, rax
    jnz .del_exec
    lea rdi, [s_po_tr_nodel]
    call adm_die_tr
.del_exec:
    mov rdi, r12
    call wp_delete_post
    test rax, rax
    jnz .del_done
    lea rdi, [s_po_tr_errdel]
    call adm_die_tr
.del_done:
    call generate_page_rewrite_rules
    mov rdi, r12
    call zval_int
    push rax
    lea rdi, [s_po_hk_del]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_po_post_php]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .del_san
    lea rdi, [s_po_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    lea rsi, [s_po_loc_adpost]
    call str_concat
    mov rbx, rax
.del_san:
    lea rdi, [s_po_re_url]
    call regex_compile
    test rax, rax
    jz .del_go
    mov rdi, rax
    lea rsi, [s_po_empty]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax
.del_go:
    mov rdi, rbx
    call adm_redirect

; ============================================================================
; case 'editcomment': render comment edit form (post.php:486-508)
; ============================================================================
.case_editcomment:
    lea rdi, [s_po_tr_EditComm]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_po_edit_php]
    mov [g_parent_file], rax
    call wp_admin_header
    call get_currentuserinfo

    lea rdi, [s_po_k_comment_bytes]
    call adm_get_int
    mov [g_p_comment_id], rax
    mov rdi, rax
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .ec_found
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_js_back]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.ec_found:
    mov [g_adm_commentdata], rax
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jnz .ec_ok
    lea rdi, [s_po_tr_noedc]
    call adm_die_tr
.ec_ok:
    mov rdi, rbx
    lea rsi, [s_po_k_c_content_bytes]
    call adm_arr_str
    mov rdi, rax
    call format_to_edit
    lea rdi, [s_po_f_comm_ep]
    mov rsi, rax
    call _po_filter_str
    mov [g_p_content], rax
    mov rdi, rbx
    lea rsi, [s_po_k_c_approved_bytes]
    call adm_arr_str
    mov [g_p_comment_status], rax
    call wp_admin_edit_form_comment
    jmp .footer

; ============================================================================
; case 'confirmdeletecomment' (post.php:510-543) — PATCHED XSS escaping
; ============================================================================
.case_confdelcomm:
    call wp_admin_header
    lea rdi, [s_po_k_comment_bytes]
    call adm_get_int
    mov r12, rax
    lea rdi, [s_po_k_p_bytes]
    call adm_get_int
    mov r13, rax

    mov rdi, r12
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .cdc_ok
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_edit_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.cdc_ok:
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_delete_post_comments
    test rax, rax
    jnz .cdc_render
    lea rdi, [s_po_tr_nodelc]
    call adm_die_tr
.cdc_render:
    ECHO_LIT s_po_cd_1
    ECHO_E s_po_tr_caution
    ECHO_LIT s_po_cd_2
    ECHO_E s_po_tr_AuthC
    ECHO_LIT s_po_cd_m
    mov rdi, rbx
    lea rsi, [s_po_k_c_author_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_po_cd_r
    ECHO_E s_po_tr_EmailC
    ECHO_LIT s_po_cd_m
    mov rdi, rbx
    lea rsi, [s_po_k_c_email_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_po_cd_r
    ECHO_E s_po_tr_URLC
    ECHO_LIT s_po_cd_m
    mov rdi, rbx
    lea rsi, [s_po_k_c_url_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_po_cd_r
    ECHO_E s_po_tr_CommC
    ECHO_LIT s_po_cd_m
    mov rdi, rbx
    lea rsi, [s_po_k_c_content_bytes]
    call adm_arr_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_po_cd_3
    ECHO_E s_po_tr_Sure
    ECHO_LIT s_po_cd_4
    lea rdi, [s_po_k_siteurl_bytes]
    call adm_opt_str
    mov r14, rax
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_po_cd_5
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_po_cd_6
    mov rdi, r12
    call adm_echo_int
    ECHO_LIT s_po_cd_7
    ECHO_E s_po_tr_Yes
    ECHO_LIT s_po_cd_8
    ECHO_E s_po_tr_No
    ECHO_LIT s_po_cd_9
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_po_cd_10
    mov rdi, r13
    call adm_echo_int
    ECHO_LIT s_po_cd_11
    jmp .footer

; ============================================================================
; case 'deletecomment' (post.php:545-574) — PATCHED CSRF + exit
; ============================================================================
.case_delcomm:
    call check_admin_referer
    lea rdi, [s_po_k_comment_bytes]
    call adm_get_int
    mov r12, rax
    lea rdi, [s_po_k_p_bytes]
    call adm_get_int
    mov r13, rax

    mov rdi, r13
    call get_post
    test rax, rax
    jnz .dc_hasp
    lea rdi, [s_po_tr_nopost]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_edit_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.dc_hasp:
    mov rdi, r12
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .dc_hasc
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_post_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.dc_hasc:
    mov rdi, rax
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_delete_post_comments
    test rax, rax
    jnz .dc_do
    lea rdi, [s_po_tr_noedc]
    call adm_die_tr
.dc_do:
    mov rdi, r12
    lea rsi, [s_po_delete]
    call wp_set_comment_status
    mov rdi, r12
    call zval_int
    push rax
    lea rdi, [s_po_hk_delc]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax
    jmp .comm_redir_back

; ============================================================================
; case 'unapprovecomment' (post.php:576-605)
; ============================================================================
.case_unappcomm:
    call wp_admin_header
    call check_admin_referer
    lea rdi, [s_po_k_comment_bytes]
    call adm_get_int
    mov r12, rax
    lea rdi, [s_po_k_p_bytes]
    call adm_get_int
    mov r13, rax
    mov rdi, r12
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .ua_hasc
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_edit_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.ua_hasc:
    mov rdi, rax
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jnz .ua_do
    lea rdi, [s_po_tr_nodisapp]
    call adm_die_tr
.ua_do:
    mov rdi, r12
    lea rsi, [s_po_hold]
    call wp_set_comment_status
    ; post.php:578 already emitted admin-header.php, so wp_redirect() is a no-op (200 OK)
    jmp .ret

; ============================================================================
; case 'mailapprovecomment' (post.php:607-627) — PATCHED CSRF
; ============================================================================
.case_mailappcomm:
    call check_admin_referer
    lea rdi, [s_po_k_comment_bytes]
    call adm_get_int
    mov r12, rax
    mov rdi, r12
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .ma_hasc
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_edit_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.ma_hasc:
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jnz .ma_do
    lea rdi, [s_po_tr_noapp]
    call adm_die_tr
.ma_do:
    mov rdi, rbx
    lea rsi, [s_po_k_c_approved_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_po_1]
    call str_eq
    test rax, rax
    jnz .ma_redir
    mov rdi, r12
    lea rsi, [s_po_approve]
    call wp_set_comment_status
    lea rdi, [s_po_k_comm_notify_bytes]
    call adm_opt_int
    test rax, rax
    jz .ma_redir
    mov rdi, r12
    xor esi, esi
    call wp_notify_postauthor
.ma_redir:
    lea rdi, [s_po_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    lea rsi, [s_po_loc_admod]
    call str_concat
    mov rdi, rax
    call adm_redirect

; ============================================================================
; case 'approvecomment' (post.php:629-658) — PATCHED CSRF
; ============================================================================
.case_appcomm:
    call check_admin_referer
    lea rdi, [s_po_k_comment_bytes]
    call adm_get_int
    mov r12, rax
    lea rdi, [s_po_k_p_bytes]
    call adm_get_int
    mov r13, rax
    mov rdi, r12
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .ac_hasc
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_edit_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.ac_hasc:
    mov rdi, rax
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov rdi, [g_user_ID]
    mov rsi, rax
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jnz .ac_do
    lea rdi, [s_po_tr_noapp]
    call adm_die_tr
.ac_do:
    mov rdi, r12
    lea rsi, [s_po_approve]
    call wp_set_comment_status
    lea rdi, [s_po_k_comm_notify_bytes]
    call adm_opt_int
    test rax, rax
    jz .comm_redir_back
    mov rdi, r12
    xor esi, esi
    call wp_notify_postauthor

.comm_redir_back:
    mov rdi, [g_GET]
    lea rsi, [s_po_k_noredir_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .cr_fallback
    lea rdi, [s_po_k_HTTP_REF_bytes]
    call adm_server_str
    cmp qword [rax + STR_LEN], 0
    je .cr_fallback
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call adm_redirect
.cr_fallback:
    lea rdi, [s_po_k_siteurl_bytes]
    call adm_opt_str
    push rax
    mov rdi, r13
    call str_from_i64
    mov rdx, rax
    pop rdi
    lea rsi, [s_po_loc_aded1]
    lea rcx, [s_po_loc_aded2]
    call adm_str_cat4
    mov rdi, rax
    call adm_redirect

; ============================================================================
; case 'editedcomment' (post.php:660-710) — PATCHED CSRF + DB comment_post_ID
; ============================================================================
.case_editedcomm:
    call check_admin_referer
    lea rdi, [s_po_k_c_ID_bytes]
    call adm_post_int
    mov r12, rax
    mov rdi, r12
    mov rsi, 1
    mov rdx, 1
    call get_commentdata
    test rax, rax
    jnz .edc_hasc
    lea rdi, [s_po_tr_nocomm]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_po_edit_php]
    call adm_sprintf1
    mov rdi, rax
    call adm_die
.edc_hasc:
    mov rdi, rax
    lea rsi, [s_po_k_c_post_ID_bytes]
    call adm_arr_int
    mov r13, rax                ; verified comment_post_ID from DB!

    mov rdi, [g_user_ID]
    mov rsi, r13
    mov rdx, [g_blog_id]
    call user_can_edit_post_comments
    test rax, rax
    jnz .edc_ok
    lea rdi, [s_po_tr_noedce]
    call adm_die_tr
.edc_ok:
    lea rdi, [s_po_k_content_bytes]
    call adm_post_str
    lea rdi, [s_po_f_comm_sp]
    mov rsi, rax
    call _po_filter_str
    mov r14, rax

    mov rdi, 384
    call adm_new_buf
    push rax
    BUF_LIT rax, s_po_sql_updc1
    mov rax, [rsp]
    BUF_STR rax, [g_wpdb + WPDB_COMMENTS]
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc2
    mov rax, [rsp]
    BUF_ESC rax, r14
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc3
    lea rdi, [s_po_k_nc_author_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc4
    lea rdi, [s_po_k_nc_email_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc5
    lea rdi, [s_po_k_comm_status_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc6
    lea rdi, [s_po_k_nc_url_bytes]
    call adm_post_str
    mov rdx, rax
    mov rax, [rsp]
    BUF_ESC rax, rdx

    lea rdi, [s_po_k_edit_date_bytes]
    call adm_post_str
    cmp qword [rax + STR_LEN], 0
    je .edc_no_dt
    mov rdi, [g_user_ID]
    mov rsi, r13
    mov rdx, [g_blog_id]
    call user_can_edit_post_date
    test rax, rax
    jz .edc_no_dt
    call _po_build_post_date
    mov rdx, rax
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc_d
    mov rax, [rsp]
    BUF_ESC rax, rdx
.edc_no_dt:
    mov rax, [rsp]
    BUF_LIT rax, s_po_sql_updc7
    mov rax, [rsp]
    BUF_I64 rax, r12
    pop rdi
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, r12
    call zval_int
    push rax
    lea rdi, [s_po_hk_editc]
    mov rsi, rsp
    mov rdx, 1
    call do_action
    pop rax

    lea rdi, [s_po_k_referredby_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    cmp qword [rax + STR_LEN], 0
    je .edc_def_r
    mov rdi, rax
    call adm_redirect
.edc_def_r:
    mov rdi, r13
    call str_from_i64
    lea rdi, [s_po_loc_ed1]
    mov rsi, rax
    lea rdx, [s_po_loc_aded2]
    call adm_str_cat3
    mov rdi, rax
    call adm_redirect

; ============================================================================
; default: Create New Post form + bookmarklet (post.php:712-812)
; ============================================================================
.case_default:
    lea rdi, [s_po_tr_NewPost]
    xor esi, esi
    call __
    mov [g_title], rax
    call wp_admin_header

    mov rdi, [g_GET]
    lea rsi, [s_po_k_posted_bytes]
    call adm_arr_isset
    test rax, rax
    jz .def_perm
    ECHO_LIT s_po_upd_o
    lea rdi, [s_po_home]
    call get_bloginfo
    push rax
    lea rdi, [s_po_tr_PostSaved]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_po_upd_c

.def_perm:
    mov rdi, [g_user_ID]
    mov rsi, [g_blog_id]
    xor edx, edx
    call user_can_create_draft
    test rax, rax
    jz .def_newcomer

    lea rax, [s_po_post]
    mov [g_adm_action], rax
    call get_currentuserinfo

    ; Your Drafts
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_po_sql_dr1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_po_sql_dr2
    BUF_I64 r12, [g_user_ID]
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov rbx, rax
    test rbx, rbx
    jz .def_form
    mov rdi, rbx
    call arr_count
    test rax, rax
    jz .def_form

    ECHO_LIT s_po_dr_o
    ECHO_E s_po_tr_YourDrafts
    ECHO_LIT s_po_dr_m
    xor r13d, r13d
    mov rdi, rbx
    call arr_iter_reset
.dr_loop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .dr_end
    mov rax, [rax + ENTRY_VAL]
    mov r12, [rax + ZVAL_VAL]
    test r13d, r13d
    jz .dr_nc
    ECHO_LIT s_po_comma_sp
.dr_nc:
    inc r13d
    mov rdi, r12
    lea rsi, [s_po_k_ID_bytes]
    call adm_arr_str
    mov r14, rax
    mov rdi, r12
    lea rsi, [s_po_k_post_title_bytes]
    call adm_arr_str
    mov rdi, rax
    call str_stripslashes
    cmp qword [rax + STR_LEN], 0
    jne .dr_emit
    lea rdi, [s_po_tr_PostNumSp]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r14
    call adm_sprintf1
.dr_emit:
    push rax
    ECHO_LIT s_po_dr_a1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_po_dr_a2
    ECHO_E s_po_tr_EditDraft
    ECHO_LIT s_po_dr_a3
    pop rdi
    call adm_echo_esc0
    ECHO_LIT s_po_dr_a4
    jmp .dr_loop
.dr_end:
    ECHO_LIT s_po_dr_c

.def_form:
    lea rax, [s_po_draft]
    mov [g_p_post_status], rax
    lea rdi, [s_po_k_def_cstat_bytes]
    call adm_opt_str
    mov [g_p_comment_status], rax
    lea rdi, [s_po_k_def_pstat_bytes]
    call adm_opt_str
    mov [g_p_ping_status], rax
    lea rdi, [s_po_k_def_cat_bytes]
    call adm_opt_int
    mov [g_p_default_cat], rax

    lea rdi, [s_po_k_content_bytes]
    call adm_req_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    lea rdi, [s_po_f_def_cont]
    mov rsi, rax
    call _po_filter_str
    mov [g_p_content], rax

    lea rdi, [s_po_f_def_tit]
    lea rsi, [s_po_empty]
    call _po_filter_str
    mov [g_p_edited_title], rax

    lea rdi, [s_po_f_def_exc]
    lea rsi, [s_po_empty]
    call _po_filter_str
    mov [g_p_excerpt], rax

    lea rdi, [s_po_k_adv_edit_bytes]
    call adm_opt_int
    test rax, rax
    jz .def_simple
    call wp_admin_edit_form_advanced
    jmp .def_bm
.def_simple:
    call wp_admin_edit_form

.def_bm:
    ECHO_LIT s_po_bm_o
    ECHO_E s_po_tr_BmIntro
    ECHO_LIT s_po_bm_p
    mov rax, [g_is_NS4]
    or rax, [g_is_gecko]
    test rax, rax
    jz .def_bm_c
    ECHO_LIT s_po_bm_gecko1
    lea rdi, [s_po_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_po_bm_gecko2
    ECHO_E s_po_tr_WPBm
    ECHO_LIT s_po_bm_gecko3
    lea rdi, [s_po_k_blogname_bytes]
    call adm_opt_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    push rax
    lea rdi, [s_po_tr_PressIt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_po_bm_gecko4
.def_bm_c:
    ECHO_LIT s_po_bm_c
    jmp .footer

.def_newcomer:
    ECHO_LIT s_po_newc1
    lea rdi, [s_po_k_admin_email_bytes]
    call adm_opt_str
    push rax
    lea rdi, [s_po_tr_Newcomer]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_po_newc2

.footer:
    call wp_admin_footer
.ret:
    add rsp, 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/page-new.php:1
; void wp_admin_page_new_handler(void)
; ============================================================================
global wp_admin_page_new_handler
wp_admin_page_new_handler:
    sub rsp, 8
    call _po_reset
    call wp_admin_boot
    lea rdi, [s_po_tr_NewPage]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_po_post_php]
    mov [g_parent_file], rax
    call wp_admin_header
    call get_currentuserinfo

    mov rdi, [g_GET]
    lea rsi, [s_po_k_saved_bytes]
    call adm_arr_isset
    test rax, rax
    jz .no_saved_msg
    ECHO_LIT s_pn_upd1
    ECHO_E s_po_tr_PageSaved
    ECHO_LIT s_pn_upd2
    ECHO_E s_po_tr_ManagePages
    ECHO_LIT s_pn_upd3
    jmp .chk_lvl
.no_saved_msg:
    ECHO_LIT s_po_nl2
.chk_lvl:
    cmp qword [g_user_level], 0
    jle .foot
    lea rax, [s_po_post]
    mov [g_adm_action], rax
    lea rax, [s_po_static]
    mov [g_p_post_status], rax
    lea rdi, [s_po_k_def_cstat_bytes]
    call adm_opt_str
    mov [g_p_comment_status], rax
    lea rdi, [s_po_k_def_pstat_bytes]
    call adm_opt_str
    mov [g_p_ping_status], rax
    mov qword [g_p_post_parent], 0
    lea rax, [s_po_default]
    mov [g_p_page_template], rax
    call wp_admin_edit_page_form
    ECHO_LIT s_po_nl
.foot:
    call wp_admin_footer
    ECHO_LIT s_po_sp
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/bookmarklet.php:1
; void wp_admin_bookmarklet_handler(void)
; ============================================================================
global wp_admin_bookmarklet_handler
wp_admin_bookmarklet_handler:
    push rbx
    push r12
    push r13
    call _po_reset
    lea rax, [s_po_bookmarklet]
    mov [g_adm_mode], rax
    call wp_admin_boot
    cmp qword [g_user_level], 0
    jne .ok
    lea rdi, [s_po_cheat_bm]
    call adm_die
.ok:
    mov rdi, [g_adm_a]
    test rdi, rdi
    jz .show_form
    lea rsi, [s_po_b]
    call str_eq
    test rax, rax
    jz .show_form
    ECHO_LIT s_bm_close
    jmp .done

.show_form:
    mov rdi, [g_adm_popuptitle]
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call funky_javascript_fix
    mov r12, rax                ; popuptitle

    mov rdi, [g_adm_text]
    call urldecode
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call funky_javascript_fix
    mov r13, rax                ; text

    lea rdi, [s_po_k_post_title_bytes]
    call adm_req_str
    cmp qword [rax + STR_LEN], 0
    je .use_pt
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov [g_p_edited_title], rax
    jmp .bm_cont
.use_pt:
    mov [g_p_edited_title], r12

.bm_cont:
    lea rdi, [s_po_k_content_bytes]
    call adm_req_str
    cmp qword [rax + STR_LEN], 0
    je .build_c
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov [g_p_content], rax
    jmp .bm_html
.build_c:
    mov rdi, 256
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_bm_a1
    lea rdi, [s_po_k_popupurl_bytes]
    call adm_req_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_STR rbx, rax
    BUF_LIT rbx, s_bm_a2
    BUF_STR rbx, r12
    BUF_LIT rbx, s_bm_a3
    BUF_STR rbx, r13
    mov rdi, rbx
    call buf_to_str
    mov [g_p_content], rax

.bm_html:
    mov qword [g_p_default_cat], 0

    ECHO_LIT s_bm_h1
    lea rdi, [s_po_name]
    call bloginfo
    ECHO_LIT s_bm_h2
    lea rdi, [s_po_html_type]
    call bloginfo
    ECHO_LIT s_bm_h3
    lea rdi, [s_po_blog_charset_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_bm_h4
    lea rdi, [s_po_name]
    call bloginfo
    ECHO_LIT s_bm_h5
    call wp_admin_edit_form
    ECHO_LIT s_po_nl
    lea rdi, [s_po_hk_footer]
    xor esi, esi
    xor edx, edx
    call do_action
    ECHO_LIT s_bm_ft
.done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/sidebar.php:1
; void wp_admin_sidebar_handler(void)
; ============================================================================
global wp_admin_sidebar_handler
wp_admin_sidebar_handler:
    sub rsp, 8
    call _po_reset
    lea rax, [s_po_sidebar]
    mov [g_adm_mode], rax
    call wp_admin_boot
    call get_currentuserinfo
    cmp qword [g_user_level], 0
    jne .ok
    lea rdi, [s_po_cheat_sb]
    call adm_die
.ok:
    lea rdi, [s_po_k_a_bytes]
    call adm_get_str
    mov rdi, rax
    lea rsi, [s_po_b]
    call str_eq
    test rax, rax
    jz .show_form
    ECHO_LIT s_sb_done1
    lea rdi, [s_po_html_type]
    call bloginfo
    ECHO_LIT s_sb_done2
    add rsp, 8
    ret

.show_form:
    ECHO_LIT s_sb_f1
    lea rdi, [s_po_html_type]
    call bloginfo
    ECHO_LIT s_sb_f2
    lea rdi, [s_po_blog_charset]
    call bloginfo
    ECHO_LIT s_sb_f3
    mov rdi, [g_user_ID]
    call adm_echo_int
    ECHO_LIT s_sb_f4
    xor edi, edi
    call dropdown_categories
    ECHO_LIT s_sb_f5
    add rsp, 8
    ret
