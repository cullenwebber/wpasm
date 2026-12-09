; ============================================================================
; src/wp-admin/options-admin.asm — WPASM 1.5.2 Options Admin Screens
; Ports (PATCHED):
;   - wp-admin/options.php
;   - wp-admin/options-general.php
;   - wp-admin/options-writing.php
;   - wp-admin/options-reading.php
;   - wp-admin/options-discussion.php
;   - wp-admin/options-misc.php
;   - wp-admin/options-permalink.php
; ============================================================================
default rel
%define WP_IMPL_A5_OPTIONS
%include "admin_internal.inc"

section .rodata

; --- Keys & constants ---
DEFSTR s_op_k_action,           "action"
DEFSTR s_op_k_update,           "update"
DEFSTR s_op_k_page_options,     "page_options"
DEFSTR s_op_k_siteurl,          "siteurl"
DEFSTR s_op_k_home,             "home"
DEFSTR s_op_k_def_ping,         "default_ping_status"
DEFSTR s_op_k_def_comm,         "default_comment_status"
DEFSTR s_op_k_closed,           "closed"
DEFSTR s_op_k_zero,             "0"
DEFSTR s_op_k_one,              "1"
DEFSTR s_op_k_two,              "2"
DEFSTR s_op_k_open,             "open"
DEFSTR s_op_k_days,             "days"
DEFSTR s_op_k_posts,            "posts"
DEFSTR s_op_k_http_ref,         "HTTP_REFERER"
DEFSTR s_op_k_opt_id,           "option_id"
DEFSTR s_op_k_opt_name,         "option_name"
DEFSTR s_op_k_opt_val,          "option_value"
DEFSTR s_op_k_opt_desc,         "option_description"
DEFSTR s_op_k_opt_lvl,          "option_admin_level"
DEFSTR s_op_k_cat_ID,           "cat_ID"
DEFSTR s_op_k_cat_name,         "cat_name"
DEFSTR s_op_k_retrospam,        "retrospam"
DEFSTR s_op_k_move,             "move"
DEFSTR s_op_k_true,             "true"
DEFSTR s_op_k_ids,              "ids"
DEFSTR s_op_k_ID,               "ID"
DEFSTR s_op_k_text,             "text"
DEFSTR s_op_k_approved,         "approved"
DEFSTR s_op_k_url,              "url"
DEFSTR s_op_k_ip,               "ip"
DEFSTR s_op_k_email,            "email"
DEFSTR s_op_k_perm_struct,      "permalink_structure"
DEFSTR s_op_k_cat_base,         "category_base"
DEFSTR s_op_k_submit,           "submit"
DEFSTR s_op_k_mysql,            "mysql"
DEFSTR s_op_k_timestamp,        "timestamp"
DEFSTR s_op_k_blogname,         "blogname"
DEFSTR s_op_k_blogdesc,         "blogdescription"
DEFSTR s_op_k_admin_email,      "admin_email"
DEFSTR s_op_k_users_can_reg,    "users_can_register"
DEFSTR s_op_k_comm_reg,         "comment_registration"
DEFSTR s_op_k_gmt_offset,       "gmt_offset"
DEFSTR s_op_k_date_fmt,         "date_format"
DEFSTR s_op_k_time_fmt,         "time_format"
DEFSTR s_op_k_start_week,       "start_of_week"
DEFSTR s_op_k_adv_edit,         "advanced_edit"
DEFSTR s_op_k_edit_rows,        "default_post_edit_rows"
DEFSTR s_op_k_smilies,          "use_smilies"
DEFSTR s_op_k_balance,          "use_balanceTags"
DEFSTR s_op_k_def_cat,          "default_category"
DEFSTR s_op_k_new_blog,         "new_users_can_blog"
DEFSTR s_op_k_mail_url,         "mailserver_url"
DEFSTR s_op_k_mail_port,        "mailserver_port"
DEFSTR s_op_k_mail_login,       "mailserver_login"
DEFSTR s_op_k_mail_pass,        "mailserver_pass"
DEFSTR s_op_k_def_ecat,         "default_email_category"
DEFSTR s_op_k_ping_sites,       "ping_sites"
DEFSTR s_op_k_ppp,              "posts_per_page"
DEFSTR s_op_k_wts,              "what_to_show"
DEFSTR s_op_k_ppr,              "posts_per_rss"
DEFSTR s_op_k_rss_exc,          "rss_use_excerpt"
DEFSTR s_op_k_charset,          "blog_charset"
DEFSTR s_op_k_gzip,             "gzipcompression"
DEFSTR s_op_k_def_pb,           "default_pingback_flag"
DEFSTR s_op_k_comm_not,         "comments_notify"
DEFSTR s_op_k_mod_not,          "moderation_notify"
DEFSTR s_op_k_comm_mod,         "comment_moderation"
DEFSTR s_op_k_req_ne,           "require_name_email"
DEFSTR s_op_k_comm_wl,          "comment_whitelist"
DEFSTR s_op_k_max_links,        "comment_max_links"
DEFSTR s_op_k_mod_keys,         "moderation_keys"
DEFSTR s_op_k_bl_keys,          "blacklist_keys"
DEFSTR s_op_k_proxy_chk,        "open_proxy_check"
DEFSTR s_op_k_use_fu,           "use_fileupload"
DEFSTR s_op_k_fu_path,          "fileupload_realpath"
DEFSTR s_op_k_fu_url,           "fileupload_url"
DEFSTR s_op_k_fu_maxk,          "fileupload_maxk"
DEFSTR s_op_k_fu_types,         "fileupload_allowedtypes"
DEFSTR s_op_k_fu_minlvl,        "fileupload_minlevel"
DEFSTR s_op_k_links_upd,        "use_linksupdate"
DEFSTR s_op_k_hack_file,        "hack_file"

DEFSTR s_op_parent_gen,         "options-general.php"
DEFSTR s_op_this_opts,          "options.php"
DEFSTR s_op_comma,              ","
DEFSTR s_op_nl,                 10
DEFSTR s_op_space,              " "
DEFSTR s_op_slash,              "/"
DEFSTR s_op_htaccess,           ".htaccess"
DEFSTR s_op_wp_content,         "wp-content"
DEFSTR s_op_sl_wp_content,      "/wp-content"
DEFSTR s_op_trim_chars,         " ", 9, 10, 13, 0, 11, "'", '"'
DEFSTR s_op_utc_fmt,            "Y-m-d g:i:s a"
DEFSTR s_op_fmt_Y,              "Y"
DEFSTR s_op_fmt_m,              "m"
DEFSTR s_op_fmt_d,              "d"
DEFSTR s_op_sel_attr,           " selected='selected'"
DEFSTR s_op_empty,              ""
DEFSTR s_op_upd_q,              "?updated=true"
DEFSTR s_op_upd_a,              "&updated=true"
DEFSTR s_op_re_slashes,         "#/+#"

; Default English weekdays fallback
DEFSTR s_op_wd0, "Sunday"
DEFSTR s_op_wd1, "Monday"
DEFSTR s_op_wd2, "Tuesday"
DEFSTR s_op_wd3, "Wednesday"
DEFSTR s_op_wd4, "Thursday"
DEFSTR s_op_wd5, "Friday"
DEFSTR s_op_wd6, "Saturday"

align 8
op_weekday_fallback:
    dq s_op_wd0, s_op_wd1, s_op_wd2, s_op_wd3, s_op_wd4, s_op_wd5, s_op_wd6

; --- SQL fragments ---
DEFSTR s_op_sql_sel1,           "SELECT "
DEFSTR s_op_sql_sel2,           ".option_id, option_name, option_type, option_value, option_admin_level FROM "
DEFSTR s_op_sql_sel3,           " WHERE option_name IN ("
DEFSTR s_op_sql_sel4,           ")"
DEFSTR s_op_sql_empty_in,       "''"
DEFSTR s_op_sql_upd1,           "UPDATE "
DEFSTR s_op_sql_upd2,           " SET option_value = '"
DEFSTR s_op_sql_upd3,           "' WHERE option_name = '"
DEFSTR s_op_sql_upd4,           "'"
DEFSTR s_op_sql_all1,           "SELECT * FROM "
DEFSTR s_op_sql_all2,           " ORDER BY option_name"
DEFSTR s_op_sql_cats2,          " ORDER BY cat_name"
DEFSTR s_op_sql_retro1,         "SELECT comment_ID AS ID, comment_content AS text, comment_approved AS approved, comment_author_url AS url, comment_author_ip AS ip, comment_author_email AS email FROM "
DEFSTR s_op_sql_retro2,         " ORDER BY comment_ID ASC"

; --- Translatable strings ---
DEFSTR s_op_tr_Options,         "Options"
DEFSTR s_op_tr_Cheatin,         "Cheatin&#8217; uh?"
DEFSTR s_op_tr_AllOpts,         "All options"
DEFSTR s_op_tr_UpdSet,          "Update Settings &raquo;"
DEFSTR s_op_tr_UpdOpts,         "Update Options"
DEFSTR s_op_tr_GenOpts,         "General Options"
DEFSTR s_op_tr_BlogTitle,       "Weblog title:"
DEFSTR s_op_tr_Tagline,         "Tagline:"
DEFSTR s_op_tr_TagHint,         "In a few words, explain what this weblog is about."
DEFSTR s_op_tr_WpAddr,          "WPASM address (URI):"
DEFSTR s_op_tr_BlogAddr,        "Blog address (URI):"
DEFSTR s_op_tr_BlogAddrHint,    "If you want your blog homepage to be different than the directory you installed WPASM in, enter that address here. "
DEFSTR s_op_tr_EmailAddr,       "E-mail address:"
DEFSTR s_op_tr_EmailHint,       "This address is used only for admin purposes."
DEFSTR s_op_tr_Membership,      "Membership:"
DEFSTR s_op_tr_AnyoneReg,       "Anyone can register"
DEFSTR s_op_tr_CommReg,         "Users must be registered and logged in to comment"
DEFSTR s_op_tr_DateTime,        "Date and Time"
DEFSTR s_op_tr_UtcIs,           '<abbr title="Coordinated Universal Time">UTC</abbr> time is:'
DEFSTR s_op_tr_TimesDiff,       "Times in the weblog should differ by:"
DEFSTR s_op_tr_hours,           "hours"
DEFSTR s_op_tr_DateSyntax,      'The following use the same syntax as the <a href="http://php.net/date">PHP <code>date()</code> function</a>. Save option to update sample output.'
DEFSTR s_op_tr_DefDateFmt,      "Default date format:"
DEFSTR s_op_tr_DefTimeFmt,      "Default time format:"
DEFSTR s_op_tr_Output,          "Output:"
DEFSTR s_op_tr_WeekStart,       "Weeks in the calendar should start on:"

DEFSTR s_op_tr_WritOpts,        "Writing Options"
DEFSTR s_op_tr_WhenStart,       "When starting a post, show:"
DEFSTR s_op_tr_SimpleCtrl,      "Simple controls"
DEFSTR s_op_tr_AdvCtrl,         "Advanced controls"
DEFSTR s_op_tr_BoxSize,         "Size of the writing box:"
DEFSTR s_op_tr_lines,           "lines"
DEFSTR s_op_tr_Formatting,      "Formatting:"
DEFSTR s_op_tr_Smilies,         "Convert emoticons like <code>:-)</code> and <code>:-P</code> to graphics on display"
DEFSTR s_op_tr_Balance,         "WPASM should correct invalidly nested XHTML automatically"
DEFSTR s_op_tr_DefCat,          "Default post category:"
DEFSTR s_op_tr_NewMembers,      "Newly registered members:"
DEFSTR s_op_tr_NoWrite,         "Cannot write articles"
DEFSTR s_op_tr_Drafts,          "May submit drafts for review"
DEFSTR s_op_tr_Publish,         "May publish articles"
DEFSTR s_op_tr_WriteEmail,      "Writing by e-mail"
DEFSTR s_op_tr_EmailDesc,       "To post to WPASM by e-mail you must set up a secret e-mail account with POP3 access. Any mail received at this address will be posted, so it&#8217;s a good idea to keep this address very secret. Here are three random strings you could use: <code>%s</code>, <code>%s</code>, <code>%s</code>."
DEFSTR s_op_tr_MailSrv,         "Mail server:"
DEFSTR s_op_tr_Port,            "Port:"
DEFSTR s_op_tr_LoginName,       "Login name:"
DEFSTR s_op_tr_Password,        "Password:"
DEFSTR s_op_tr_DefMailCat,      "Default post by mail category:"
DEFSTR s_op_tr_UpdServices,     "Update Services"
DEFSTR s_op_tr_PingDesc,        'When you publish a new post, WPASM automatically notifies the following site update services. For more about this, see <a href="http://codex.wordpress.org/Update_Services">Update Services</a> on the Codex. Separate multiple service URIs with line breaks.'

DEFSTR s_op_tr_ReadOpts,        "Reading Options"
DEFSTR s_op_tr_BlogPages,       "Blog Pages"
DEFSTR s_op_tr_ShowAtMost,      "Show at most:"
DEFSTR s_op_tr_days,            "days"
DEFSTR s_op_tr_posts,           "posts"
DEFSTR s_op_tr_SyndFeeds,       "Syndication Feeds"
DEFSTR s_op_tr_ShowRecent,      "Show the most recent:"
DEFSTR s_op_tr_ForEachArt,      "For each article, show:"
DEFSTR s_op_tr_FullText,        "Full text"
DEFSTR s_op_tr_Summary,         "Summary"
DEFSTR s_op_tr_Encoding,        "Encoding for pages and feeds:"
DEFSTR s_op_tr_EncHint,         'The character encoding you write your blog in (UTF-8 is <a href="http://developer.apple.com/documentation/macos8/TextIntlSvcs/TextEncodingConversionManager/TEC1.5/TEC.b0.html">recommended</a>)'
DEFSTR s_op_tr_Gzip,            "WPASM should compress articles (gzip) if browsers ask for them"

DEFSTR s_op_tr_DiscOpts,        "Discussion Options"
DEFSTR s_op_tr_UsualSet,        "Usual settings for an article: <em>(These settings may be overridden for individual articles.)</em>"
DEFSTR s_op_tr_AttemptNotify,   "Attempt to notify any Weblogs linked to from the article (slows down posting.)"
DEFSTR s_op_tr_AllowPings,      "Allow link notifications from other Weblogs (pingbacks and trackbacks.)"
DEFSTR s_op_tr_AllowComms,      "Allow people to post comments on the article"
DEFSTR s_op_tr_EmailMe,         "E-mail me whenever:"
DEFSTR s_op_tr_AnyoneComm,      "Anyone posts a comment"
DEFSTR s_op_tr_HeldMod,         "A comment is held for moderation"
DEFSTR s_op_tr_BeforeComm,      "Before a comment appears:"
DEFSTR s_op_tr_AdminAppr,       "An administrator must approve the comment (regardless of any matches below)"
DEFSTR s_op_tr_MustNameEmail,   "Comment author must fill out name and e-mail"
DEFSTR s_op_tr_PrevAppr,        "Comment author must have a previously approved comment"
DEFSTR s_op_tr_CommMod,         "Comment Moderation"
DEFSTR s_op_tr_MaxLinksFmt,     "Hold a comment in the queue if it contains more than %s links. (A common characteristic of comment spam is a large number of hyperlinks.)"
DEFSTR s_op_tr_ModKeysHint,     'When a comment contains any of these words in its content, name, URI, e-mail, or IP, hold it in the moderation queue: (Separate multiple words with new lines.) <a href="http://codex.wordpress.org/Spam_Words">Common spam words</a>.'
DEFSTR s_op_tr_CheckPast,       "Check past comments against moderation list"
DEFSTR s_op_tr_CommBL,          "Comment Blacklist"
DEFSTR s_op_tr_BLHint,          "This is a list of words that you want completely blacklisted from your blog. Be very careful what you add here, because if a comment matches something here it will be completely nuked and there will be no notification. Remember that partial words can match, so if there is any chance something here might match it would be better to put it in the moderation box above."
DEFSTR s_op_tr_ProxyChk,        "Blacklist comments from open and insecure proxies."
DEFSTR s_op_tr_RetroHead,       "Check Comments Results:"
DEFSTR s_op_tr_RetroSuspect,    "Suspected spam comments: <strong>%s</strong>"
DEFSTR s_op_tr_RetroMove,       "Move suspect comments to moderation queue &raquo;"
DEFSTR s_op_tr_RetroRet,        "&laquo; Return to Discussion Options page."

DEFSTR s_op_tr_MiscOpts,        "Miscellaneous Options"
DEFSTR s_op_tr_AllowUpload,     "Allow File Uploads"
DEFSTR s_op_tr_DestDir,         "Destination directory:"
DEFSTR s_op_tr_RecFmt,          "Recommended: <code>%s</code>"
DEFSTR s_op_tr_UriDir,          "URI of this directory:"
DEFSTR s_op_tr_MaxSize,         "Maximum size:"
DEFSTR s_op_tr_Kilobytes,       "Kilobytes (KB)"
DEFSTR s_op_tr_AllowedExt,      "Allowed file extensions:"
DEFSTR s_op_tr_RecExt,          "Recommended: <code>jpg jpeg png gif</code>"
DEFSTR s_op_tr_MinLvlUp,        "Minimum level to upload:"
DEFSTR s_op_tr_TrackLinks,      "Track Links&#8217; Update Times"
DEFSTR s_op_tr_LegacyHacks,     "Use legacy <code>my-hacks.php</code> file support"

DEFSTR s_op_tr_PermOpts,        "Permalink Options"
DEFSTR s_op_tr_PermUpdated,     "Permalink structure updated."
DEFSTR s_op_tr_UpdHtaccess,     "You should update your .htaccess now."
DEFSTR s_op_tr_EditPerm,        "Edit Permalink Structure"
DEFSTR s_op_tr_PermIntro,       'By default WPASM uses web URIs which have question marks and lots of numbers in them, however WPASM offers you the ability to create a custom URI structure for your permalinks and archives. This can improve the aesthetics, usability, and longevity of your links. A <a href="http://codex.wordpress.org/Using_Permalinks">number of tags are available</a>, and here are some examples to get you started.'
DEFSTR s_op_tr_Structure,       "Structure"
DEFSTR s_op_tr_Result,          "Result"
DEFSTR s_op_tr_ApacheNote,      "For the above to work you must have something called <code>mod_rewrite</code> installed on your server. (Ask your host.) If that isn&#8217;t available, you can prefix the structure with <code>/index.php/</code> . This is the recommend method if you are on any web server but Apache."
DEFSTR s_op_tr_UseTags,         "Use the template tags above to create a virtual site structure:"
DEFSTR s_op_tr_CatBaseAp,       "If you like, you may enter a custom prefix for your category URIs here. For example, <code>/taxonomy/categorias</code> would make your category links like <code>http://example.org/taxonomy/categorias/uncategorized/</code>. If you leave this blank the default will be used."
DEFSTR s_op_tr_CatBaseNoAp,     "If you like, you may enter a custom prefix for your category URIs here. For example, <code>/index.php/taxonomy/categorias</code> would make your category links like <code>http://example.org/index.php/taxonomy/categorias/uncategorized/</code>. If you leave this blank the default will be used."
DEFSTR s_op_tr_CatBase,         "Category base"
DEFSTR s_op_tr_UpdPermBtn,      "Update Permalink Structure &raquo;"
DEFSTR s_op_tr_HtNotWritable,   'If your <code>.htaccess</code> was <a href="http://codex.wordpress.org/Make_a_Directory_Writable">writable</a> we could do this automatically, but it isn&#8217;t so these are the mod_rewrite rules you should have in your <code>.htaccess</code> file. Click in the field and press <kbd>CTRL + a</kbd> to select all.'

; --- HTML fragments: options.php ---
DEFSTR s_op_all_h1,             10, '<div class="wrap">', 10, '  <h2>'
DEFSTR s_op_all_h2,             '</h2>', 10, '  <form name="form" action="options.php" method="post">', 10, '  <input type="hidden" name="action" value="update" />', 10, '  <table width="98%">', 10
DEFSTR s_op_all_r1,             10, '<tr>', 10, 9, "<th scope='row'><label for='"
DEFSTR s_op_all_r2,             "'>"
DEFSTR s_op_all_r3,             '</label></th>', 10, 9, "<td><input type='text' name='"
DEFSTR s_op_all_r4,             "' id='"
DEFSTR s_op_all_r5,             "' size='30' value='"
DEFSTR s_op_all_r6,             "' /></td>", 10, 9, '<td>'
DEFSTR s_op_all_r7,             '</td>', 10, '</tr>'
DEFSTR s_op_all_end1,           '  </table>', 10, '<p class="submit"><input type="submit" name="Update" value="'
DEFSTR s_op_all_end2,           '" /></p>', 10, '  </form>', 10, '</div>', 10, 10, 10

; --- HTML fragments: options-general.php ---
DEFSTR s_op_gen_h1,             ' ', 10, '<div class="wrap"> ', 10, '  <h2>'
DEFSTR s_op_gen_h2,             '</h2> ', 10, '  <form name="form1" method="post" action="options.php"> ', 10, '    <input type="hidden" name="action" value="update" /> ', 10, 9, '<input type="hidden" name="action" value="update" /> <input type="hidden" name="page_options" value="', 39, 'blogname', 39, ',', 39, 'blogdescription', 39, ',', 39, 'siteurl', 39, ',', 39, 'admin_email', 39, ',', 39, 'users_can_register', 39, ',', 39, 'gmt_offset', 39, ',', 39, 'date_format', 39, ',', 39, 'time_format', 39, ',', 39, 'home', 39, ',', 39, 'start_of_week', 39, ',', 39, 'comment_registration', 39, '" /> ', 10, '    <table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, '      <tr valign="top"> ', 10, '        <th width="33%" scope="row">'
DEFSTR s_op_gen_h3,             '</th> ', 10, '        <td><input name="blogname" type="text" id="blogname" value="'
DEFSTR s_op_gen_h4,             '" size="40" /></td> ', 10, '      </tr> ', 10, '      <tr valign="top"> ', 10, '        <th scope="row">'
DEFSTR s_op_gen_h5,             '</th> ', 10, '        <td><input name="blogdescription" type="text" id="blogdescription" style="width: 95%" value="'
DEFSTR s_op_gen_h6,             '" size="45" />', 10, '        <br />', 10
DEFSTR s_op_gen_h7,             '</td> ', 10, '      </tr> ', 10, '      <tr valign="top"> ', 10, '        <th scope="row">'
DEFSTR s_op_gen_h8,             '</th> ', 10, '        <td><input name="siteurl" type="text" id="siteurl" value="'
DEFSTR s_op_gen_h9,             '" size="40" class="code" /></td> ', 10, '      </tr> ', 10, '      <tr valign="top">', 10, '      ', 9, '<th scope="row">'
DEFSTR s_op_gen_h10,            '</th>', 10, '      ', 9, '<td><input name="home" type="text" id="home" value="'
DEFSTR s_op_gen_h11,            '" size="40" class="code" /><br />'
DEFSTR s_op_gen_h12,            '</td>', 10, '      ', 9, '</tr>', 10, '      <tr valign="top"> ', 10, '        <th scope="row">'
DEFSTR s_op_gen_h13,            ' </th> ', 10, '        <td><input name="admin_email" type="text" id="admin_email" value="'
DEFSTR s_op_gen_h14,            '" size="40" class="code" />', 10, '        <br />', 10
DEFSTR s_op_gen_h15,            '</td> ', 10, '      </tr>', 10, '      <tr valign="top"> ', 10, '        <th scope="row">'
DEFSTR s_op_gen_h16,            '</th> ', 10, '        <td> <label for="users_can_register"> ', 10, '          <input name="users_can_register" type="checkbox" id="users_can_register" value="1" '
DEFSTR s_op_gen_h17,            ' /> ', 10, '          '
DEFSTR s_op_gen_h18,            '</label><br />', 10, 9, 9, '  <label for="comment_registration">', 10, 9, 9, 9, '<input name="comment_registration" type="checkbox" id="comment_registration" value="1" '
DEFSTR s_op_gen_h19,            ' /> ', 10, 9, 9, 9, 9
DEFSTR s_op_gen_h20,            9, 9, 9, '</label>', 10, '</td> ', 10, '      </tr> ', 10, '    </table> ', 10, '    <fieldset class="options"> ', 10, '    <legend>'
DEFSTR s_op_gen_h21,            '</legend> ', 10, 9, '    <table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, '      <tr> ', 10, '          <th scope="row" width="33%">'
DEFSTR s_op_gen_h22,            ' </th> ', 10, '        <td><code>'
DEFSTR s_op_gen_h23,            '</code></td> ', 10, '      </tr>', 10, '      <tr>', 10, '        <th scope="row">'
DEFSTR s_op_gen_h24,            ' </th>', 10, '        <td><input name="gmt_offset" type="text" id="gmt_offset" size="2" value="'
DEFSTR s_op_gen_h25,            '" /> ', 10, '        '
DEFSTR s_op_gen_h26,            ' </td>', 10, '      </tr>', 10, '      <tr>', 10, '      ', 9, '<th scope="row">&nbsp;</th>', 10, '      ', 9, '<td>'
DEFSTR s_op_gen_h27,            ' </td>', 10, '      ', 9, '</tr>', 10, '      <tr>', 10, '      ', 9, '<th scope="row">'
DEFSTR s_op_gen_h28,            '</th>', 10, '      ', 9, '<td><input name="date_format" type="text" id="date_format" size="30" value="'
DEFSTR s_op_gen_h29,            '" /><br />', 10
DEFSTR s_op_gen_h30,            ' <strong>'
DEFSTR s_op_gen_h31,            '</strong></td>', 10, '      ', 9, '</tr>', 10, '      <tr>', 10, '        <th scope="row">'
DEFSTR s_op_gen_h32,            '</th>', 10, '      ', 9, '<td><input name="time_format" type="text" id="time_format" size="30" value="'
DEFSTR s_op_gen_h33,            '</strong></td>', 10, '      ', 9, '</tr> ', 10, '      <tr>', 10, '        <th scope="row">'
DEFSTR s_op_gen_h34,            '</th>', 10, '        <td><select name="start_of_week" id="start_of_week">', 10, 9
DEFSTR s_op_opt_open,           10, 9, "<option value='"
DEFSTR s_op_opt_mid,            "' "
DEFSTR s_op_opt_gt,             ">"
DEFSTR s_op_opt_close,          "</option>"
DEFSTR s_op_gen_end1,           '</select></td>', 10, '       ', 9, 9, '</tr>', 10, 10, '</table>', 10, 10, '    </fieldset> ', 10, '    <p class="submit">', 10, '      <input type="submit" name="Submit" value="'
DEFSTR s_op_gen_end2,           ' &raquo;" />', 10, '    </p>', 10, '  </form> ', 10, '</div> ', 10

; --- HTML fragments: options-writing.php ---
DEFSTR s_op_wr_h1,              10, '<div class="wrap"> ', 10, '  <h2>'
DEFSTR s_op_wr_h2,              '</h2> ', 10, '  <form name="form1" method="post" action="options.php"> ', 10, '    <input type="hidden" name="action" value="update" /> ', 10, '    <input type="hidden" name="page_options" value="', 39, 'default_post_edit_rows', 39, ',', 39, 'use_smilies', 39, ',', 39, 'use_balanceTags', 39, ',', 39, 'advanced_edit', 39, ',', 39, 'ping_sites', 39, ',', 39, 'mailserver_url', 39, ', ', 39, 'mailserver_port', 39, ',', 39, 'mailserver_login', 39, ',', 39, 'mailserver_pass', 39, ',', 39, 'default_category', 39, ',', 39, 'default_email_category', 39, ',', 39, 'new_users_can_blog', 39, '" /> ', 10, '    <table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, '      <tr valign="top">', 10, '        <th scope="row"> '
DEFSTR s_op_wr_h3,              ' </th>', 10, '        <td><label>', 10, '          <input name="advanced_edit" type="radio" value="0" '
DEFSTR s_op_wr_h4,              ' />', 10
DEFSTR s_op_wr_h5,              '</label>', 10, '          <br />', 10, '          <label for="advanced_edit">', 10, '          <input name="advanced_edit" id="advanced_edit" type="radio" value="1" '
DEFSTR s_op_wr_h6,              '</label>', 10, 9, 9, '</td>', 10, '      </tr>', 10, '      <tr valign="top"> ', 10, '        <th width="33%" scope="row"> '
DEFSTR s_op_wr_h7,              '</th> ', 10, '        <td><input name="default_post_edit_rows" type="text" id="default_post_edit_rows" value="'
DEFSTR s_op_wr_h8,              '" size="2" style="width: 1.5em; " /> ', 10, '         '
DEFSTR s_op_wr_h9,              '</td> ', 10, '      </tr> ', 10, '      <tr valign="top">', 10, '        <th scope="row">'
DEFSTR s_op_wr_h10,             '</th>', 10, '        <td>          <label for="label">', 10, '          <input name="use_smilies" type="checkbox" id="label" value="1" '
DEFSTR s_op_wr_h11,             ' />', 10, '          '
DEFSTR s_op_wr_h12,             '</label> <br />          <label for="label2">', 10, '  <input name="use_balanceTags" type="checkbox" id="label2" value="1" '
DEFSTR s_op_wr_h13,             '</label></td>', 10, '      </tr>', 10, '        ', 9, '<tr valign="top">', 10, '                <th scope="row">'
DEFSTR s_op_wr_h14,             '</th>', 10, '        ', 9, 9, '<td><select name="default_category" id="default_category">', 10
DEFSTR s_op_wr_h15,             '       ', 9, 9, 9, '</select></td>', 10, 9, '</tr>', 10, 9, '<tr>', 10, '        <th scope="row">'
DEFSTR s_op_wr_h16,             '</th> ', 10, '        <td> <label for="new_users_can_blog0"><input name="new_users_can_blog" id="new_users_can_blog0" type="radio" value="0" '
DEFSTR s_op_wr_h17,             ' /> '
DEFSTR s_op_wr_h18,             '</label><br />', 10, '<label for="new_users_can_blog1"><input name="new_users_can_blog" id="new_users_can_blog1" type="radio" value="1" '
DEFSTR s_op_wr_h19,             '</label><br />', 10, '<label for="new_users_can_blog2"><input name="new_users_can_blog" id="new_users_can_blog2" type="radio" value="2" '
DEFSTR s_op_wr_h20,             '</label><br /></td> ', 10, 9, '</tr> ', 10, '</table>', 10, 10, '<fieldset class="options">', 10, 9, '<legend>'
DEFSTR s_op_wr_h21,             '</legend>', 10, 9, '<p>'
DEFSTR s_op_wr_h22,             '</p>', 10, 9, 10, 9, '<table width="100%" cellspacing="2" cellpadding="5" class="editform">', 10, 9, 9, '<tr valign="top">', 10, 9, 9, 9, '<th scope="row">'
DEFSTR s_op_wr_h23,             '</th>', 10, 9, 9, 9, '<td><input name="mailserver_url" type="text" id="mailserver_url" value="'
DEFSTR s_op_wr_h24,             '" size="40" />', 10, 9, 9, 9, '<label for="mailserver_port">'
DEFSTR s_op_wr_h25,             '</label> ', 10, 9, 9, 9, '<input name="mailserver_port" type="text" id="mailserver_port" value="'
DEFSTR s_op_wr_h26,             '" size="6" />', 10, 9, 9, 9, '</td>', 10, 9, 9, '</tr>', 10, 9, 9, '<tr valign="top">', 10, 9, 9, 9, '<th width="33%" scope="row">'
DEFSTR s_op_wr_h27,             '</th>', 10, 9, 9, 9, '<td><input name="mailserver_login" type="text" id="mailserver_login" value="'
DEFSTR s_op_wr_h28,             '" size="40" /></td>', 10, 9, 9, '</tr>', 10, 9, 9, '<tr valign="top">', 10, 9, 9, 9, '<th scope="row">'
DEFSTR s_op_wr_h29,             '</th>', 10, 9, 9, 9, '<td>', 10, 9, 9, 9, 9, '<input name="mailserver_pass" type="text" id="mailserver_pass" value="'
DEFSTR s_op_wr_h30,             '" size="40" />', 10, 9, 9, 9, '</td>', 10, 9, 9, '</tr>', 10, 9, 9, '<tr valign="top">', 10, 9, 9, 9, '<th scope="row">'
DEFSTR s_op_wr_h31,             '</th>', 10, 9, 9, 9, '<td><select name="default_email_category" id="default_email_category">', 10
DEFSTR s_op_wr_h32,             9, 9, 9, '</select></td>', 10, 9, 9, '</tr>', 10, 9, '</table>', 10, '</fieldset>', 10, 10, '<fieldset class="options">', 10, 9, '<legend>'
DEFSTR s_op_wr_h33,             '</legend>', 10, '          <p>'
DEFSTR s_op_wr_h34,             '</p>', 10, 9, 10, 9, '<textarea name="ping_sites" id="ping_sites" style="width: 98%;" rows="3" cols="50">'
DEFSTR s_op_wr_h35,             '</textarea>', 10, '</fieldset>', 10, 10, '<p class="submit"> ', 10, 9, '<input type="submit" name="Submit" value="'
DEFSTR s_op_wr_h36,             ' &raquo;" /> ', 10, '</p>', 10, '</form> ', 10, '</div> ', 10, 10

; --- HTML fragments: options-reading.php ---
DEFSTR s_op_rd_h1,              10, '<div class="wrap"> ', 10, '<h2>'
DEFSTR s_op_rd_h2,              '</h2> ', 10, '<form name="form1" method="post" action="options.php"> ', 10, 9, '<input type="hidden" name="action" value="update" /> ', 10, 9, '<input type="hidden" name="page_options" value="', 39, 'posts_per_page', 39, ',', 39, 'what_to_show', 39, ',', 39, 'posts_per_rss', 39, ',', 39, 'rss_use_excerpt', 39, ',', 39, 'blog_charset', 39, ',', 39, 'gzipcompression', 39, ' " /> ', 10, 9, '<fieldset class="options"> ', 10, 9, '<legend>'
DEFSTR s_op_rd_h3,              '</legend> ', 10, 9, '<table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, 9, 9, '<tr valign="top"> ', 10, 9, 9, '<th width="33%" scope="row">'
DEFSTR s_op_rd_h4,              '</th> ', 10, 9, 9, '<td>', 10, 9, 9, '<input name="posts_per_page" type="text" id="posts_per_page" value="'
DEFSTR s_op_rd_h5,              '" size="3" /> ', 10, 9, 9, '<select name="what_to_show" id="what_to_show" > ', 10, 9, 9, 9, '<option value="days" '
DEFSTR s_op_rd_h6,              '</option> ', 10, 9, 9, 9, '<option value="posts" '
DEFSTR s_op_rd_h7,              '</option> ', 10, 9, 9, '</select>', 10, 9, 9, '</td> ', 10, 9, 9, '</tr> ', 10, 9, '</table> ', 10, 9, '</fieldset> ', 10, 10, 9, '<fieldset class="options"> ', 10, 9, '<legend>'
DEFSTR s_op_rd_h8,              '</legend> ', 10, 9, '<table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, 9, 9, '<tr valign="top"> ', 10, 9, 9, '<th width="33%" scope="row">'
DEFSTR s_op_rd_h9,              '</th> ', 10, 9, 9, '<td><input name="posts_per_rss" type="text" id="posts_per_rss" value="'
DEFSTR s_op_rd_h10,             '" size="3" /> '
DEFSTR s_op_rd_h11,             '</td> ', 10, 9, 9, '</tr>', 10, 9, 9, '<tr valign="top">', 10, 9, 9, '<th scope="row">'
DEFSTR s_op_rd_h12,             ' </th>', 10, 9, 9, '<td>', 10, 9, 9, '<label><input name="rss_use_excerpt"  type="radio" value="0" '
DEFSTR s_op_rd_h13,             '  /> '
DEFSTR s_op_rd_h14,             '</label><br />', 10, 9, 9, '<label><input name="rss_use_excerpt" type="radio" value="1" '
DEFSTR s_op_rd_h15,             ' /> '
DEFSTR s_op_rd_h16,             '</label>', 10, 9, 9, '</td>', 10, 9, 9, '</tr> ', 10, 9, '</table> ', 10, 9, '</fieldset> ', 10, 9, '<table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, 9, 9, '<tr valign="top"> ', 10, 9, 9, '<th width="33%" scope="row">'
DEFSTR s_op_rd_h17,             '</th> ', 10, 9, 9, '<td><input name="blog_charset" type="text" id="blog_charset" value="'
DEFSTR s_op_rd_h18,             '" size="20" class="code" /><br />', 10, 9, 9
DEFSTR s_op_rd_h19,             '</td> ', 10, 9, 9, '</tr>', 10, 9, '</table> ', 10, 9, '<p>', 10, 9, 9, '<label><input type="checkbox" name="gzipcompression" value="1" '
DEFSTR s_op_rd_h20,             ' /> ', 10, 9, 9, ' '
DEFSTR s_op_rd_h21,             '</label>', 10, 9, '</p>', 10, 9, '<p class="submit"> ', 10, 9, 9, '<input type="submit" name="Submit" value="'
DEFSTR s_op_rd_h22,             ' &raquo;" /> ', 10, 9, '</p> ', 10, '</form> ', 10, '</div> ', 10

; --- HTML fragments: options-discussion.php ---
DEFSTR s_op_di_h1,              10, '<div class="wrap"> ', 10, 9, '<h2>'
DEFSTR s_op_di_h2,              '</h2> ', 10, 9, '<form name="form1" method="post" action="options.php"> ', 10, 9, 9, '<input type="hidden" name="action" value="update" /> ', 10, 9, 9, '<input type="hidden" name="page_options" value="', 39, 'default_pingback_flag', 39, ',', 39, 'default_ping_status', 39, ',', 39, 'default_comment_status', 39, ',', 39, 'comments_notify', 39, ',', 39, 'moderation_notify', 39, ',', 39, 'comment_moderation', 39, ',', 39, 'require_name_email', 39, ',', 39, 'comment_whitelist', 39, ',', 39, 'comment_max_links', 39, ',', 39, 'moderation_keys', 39, ',', 39, 'blacklist_keys', 39, ',', 39, 'open_proxy_check', 39, '" /> ', 10, '<fieldset class="options">', 10, '        <legend>'
DEFSTR s_op_di_h3,              '</legend> ', 10, 9, 9, '<ul> ', 10, 9, 9, 9, '<li> ', 10, 9, 9, 9, 9, '<label for="default_pingback_flag"> ', 10, 9, 9, 9, 9, '<input name="default_pingback_flag" type="checkbox" id="default_pingback_flag" value="1" '
DEFSTR s_op_di_h4,              ' /> ', 10, '            '
DEFSTR s_op_di_h5,              '</label> ', 10, 9, 9, 9, '</li> ', 10, 9, 9, 9, '<li> ', 10, 9, 9, 9, 9, '<label for="default_ping_status"> ', 10, 9, 9, 9, 9, '<input name="default_ping_status" type="checkbox" id="default_ping_status" value="open" '
DEFSTR s_op_di_h6,              '</label> ', 10, 9, 9, 9, '</li> ', 10, 9, 9, 9, '<li> ', 10, 9, 9, 9, 9, '<label for="default_comment_status"> ', 10, 9, 9, 9, 9, '<input name="default_comment_status" type="checkbox" id="default_comment_status" value="open" '
DEFSTR s_op_di_h7,              '</label> ', 10, 9, 9, 9, '</li> ', 10, 9, 9, '</ul> ', 10, '</fieldset>', 10, '<fieldset class="options">', 10, '        <legend>'
DEFSTR s_op_di_h8,              '</legend> ', 10, 9, 9, '<ul> ', 10, 9, 9, 9, '<li> ', 10, 9, 9, 9, 9, '<label for="comments_notify"> ', 10, 9, 9, 9, 9, '<input name="comments_notify" type="checkbox" id="comments_notify" value="1" '
DEFSTR s_op_di_h9,              ' /> ', 10, '                '
DEFSTR s_op_di_h10,             ' </label> ', 10, 9, 9, 9, '</li> ', 10, 9, 9, 9, '<li> ', 10, 9, 9, 9, 9, '<label for="moderation_notify"> ', 10, 9, 9, 9, 9, '<input name="moderation_notify" type="checkbox" id="moderation_notify" value="1" '
DEFSTR s_op_di_h11,             ' /> ', 10, 9, 9, 9, 9
DEFSTR s_op_di_h12,             ' </label> ', 10, 9, 9, 9, '</li> ', 10, 9, 9, '</ul> ', 10, '</fieldset>', 10, '<fieldset class="options">', 10, '        <legend>'
DEFSTR s_op_di_h13,             '</legend> ', 10, 9, 9, '<ul>', 10, 9, 9, 9, '<li>', 10, 9, 9, 9, 9, '<label for="comment_moderation"> ', 10, 9, 9, 9, 9, '<input name="comment_moderation" type="checkbox" id="comment_moderation" value="1" '
DEFSTR s_op_di_h14,             ' </label> ', 10, 9, 9, 9, '</li> ', 10, 9, 9, 9, '<li><label for="require_name_email"><input type="checkbox" name="require_name_email" id="require_name_email" value="1" '
DEFSTR s_op_di_h15,             '</label></li> ', 10, 9, 9, 9, '<li><label for="comment_whitelist"><input type="checkbox" name="comment_whitelist" id="comment_whitelist" value="1" '
DEFSTR s_op_di_h16,             '</label></li> ', 10, 9, 9, '</ul> ', 10, '</fieldset>', 10, '<fieldset class="options">', 10, '    <legend>'
DEFSTR s_op_di_h17,             '</legend>', 10, '    <p>'
DEFSTR s_op_di_max_in1,         '<input name="comment_max_links" type="text" id="comment_max_links" size="3" value="'
DEFSTR s_op_di_max_in2,         '" />'
DEFSTR s_op_di_h18,             '</p>', 10, 10, '    <p>'
DEFSTR s_op_di_h19,             '</p>', 10, 9, 9, '<p> ', 10, 9, 9, 9, '<textarea name="moderation_keys" cols="60" rows="4" id="moderation_keys" style="width: 98%; font-size: 12px;" class="code">'
DEFSTR s_op_di_h20,             '</textarea> ', 10, 9, 9, '</p> ', 10, 9, 9, '<p>', 10, 9, 9, 9, '<a id="retrospambutton" href="options-discussion.php?action=retrospam">'
DEFSTR s_op_di_h21,             '</a>', 10, ' ', 9, 9, '</p> ', 10, '</fieldset>', 10, '<fieldset class="options">', 10, '    <legend>'
DEFSTR s_op_di_h22,             '</p>', 10, 9, 9, '<p> ', 10, 9, 9, 9, '<textarea name="blacklist_keys" cols="60" rows="4" id="blacklist_keys" style="width: 98%; font-size: 12px;" class="code">'
DEFSTR s_op_di_h23,             '</textarea> ', 10, 9, 9, '</p>', 10, 9, 9, '<p><label for="open_proxy_check"> ', 10, 9, 9, 9, 9, '<input name="open_proxy_check" type="checkbox" id="open_proxy_check" value="1" '
DEFSTR s_op_di_h24,             '</label></p>', 10, '</fieldset>', 10, 9, 9, '<p class="submit"> ', 10, '    ', 9, '<input type="submit" name="Submit" value="'
DEFSTR s_op_di_h25,             '" /> ', 10, 9, 9, '</p> ', 10, 9, '</form> ', 10, '</div>', 10

; Retrospam HTML
DEFSTR s_op_ret_h1,             '<div class="wrap"><h2>'
DEFSTR s_op_ret_h2,             '</h2><p>'
DEFSTR s_op_ret_p_end,          '</p>'
DEFSTR s_op_ret_mv1,            '<p><a href="options-discussion.php?action=retrospam&amp;move=true&amp;ids='
DEFSTR s_op_ret_mv2,            '">'
DEFSTR s_op_ret_mv3,            '</a></p>'
DEFSTR s_op_ret_ft1,            '<p><a href="options-discussion.php">'
DEFSTR s_op_ret_ft2,            '</a></p></div>'

; --- HTML fragments: options-misc.php ---
DEFSTR s_op_mi_h1,              ' ', 10, '<div class="wrap"> ', 10, '<h2>'
DEFSTR s_op_mi_h2,              '</h2> ', 10, '<form name="miscoptions" method="post" action="options.php"> ', 10, 9, '<input type="hidden" name="action" value="update" />', 10, 9, '<input type="hidden" name="page_options" value="', 39, 'hack_file', 39, ',', 39, 'use_fileupload', 39, ',', 39, 'fileupload_realpath', 39, ',', 39, 'fileupload_url', 39, ',', 39, 'fileupload_allowedtypes', 39, ',', 39, 'fileupload_maxk', 39, ',', 39, 'fileupload_maxk', 39, ',', 39, 'fileupload_minlevel', 39, ',', 39, 'use_geo_positions', 39, ',', 39, 'use_linksupdate', 39, '" /> ', 10, 9, '<fieldset class="options">', 10, 9, '<legend>', 10, 9, '<input name="use_fileupload" type="checkbox" id="use_fileupload" value="1" '
DEFSTR s_op_mi_h3,              ' />', 10, 9, '<label for="use_fileupload">'
DEFSTR s_op_mi_h4,              '</label></legend>', 10, 9, '<table width="100%" cellspacing="2" cellpadding="5" class="editform"> ', 10, 9, '<tr> ', 10, 9, '<th width="33%" valign="top" scope="row">'
DEFSTR s_op_mi_h5,              ' </th> ', 10, 9, '<td>', 10, 9, '<input name="fileupload_realpath" type="text" id="fileupload_realpath" value="'
DEFSTR s_op_mi_h6,              '" size="50" /><br />', 10, 9
DEFSTR s_op_mi_h7,              9, 10, 9, '</td> ', 10, 9, '</tr> ', 10, 9, '<tr>', 10, 9, '<th valign="top" scope="row">'
DEFSTR s_op_mi_h8,              ' </th>', 10, 9, '<td>          ', 10, 9, '<input name="fileupload_url" type="text" id="fileupload_url" value="'
DEFSTR s_op_mi_h9,              9, '</td>', 10, 9, '</tr>', 10, 9, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_op_mi_h10,             ' </th>', 10, 9, '<td><input name="fileupload_maxk" type="text" id="fileupload_maxk" value="'
DEFSTR s_op_mi_h11,             '" size="4" /> ', 10, 9
DEFSTR s_op_mi_h12,             '</td>', 10, 9, '</tr>', 10, 9, '<tr>', 10, 9, '<th valign="top" scope="row">'
DEFSTR s_op_mi_h13,             '</th>', 10, 9, '<td><input name="fileupload_allowedtypes" type="text" id="fileupload_allowedtypes" value="'
DEFSTR s_op_mi_h14,             '" size="40" />', 10, 9, '<br />', 10, 9
DEFSTR s_op_mi_h15,             '</td>', 10, 9, '</tr>', 10, 9, '<tr>', 10, 9, '<th scope="row">'
DEFSTR s_op_mi_h16,             '</th>', 10, 9, '<td><select name="fileupload_minlevel" id="fileupload_minlevel">', 10, 9
DEFSTR s_op_mi_h17,             9, '</select></td>', 10, 9, '</tr>', 10, 9, '</table> ', 10, 9, '</fieldset>', 10, 9, '<p><input name="use_linksupdate" type="checkbox" id="use_linksupdate" value="1" '
DEFSTR s_op_mi_h18,             ' />', 10, 9, '<label for="use_linksupdate">'
DEFSTR s_op_mi_h19,             '</label></p>', 10, 9, '<p>', 10, 9, '<label><input type="checkbox" name="hack_file" value="1" '
DEFSTR s_op_mi_h20,             '</label>', 10, 9, '</p>', 10, 9, '<p class="submit">', 10, 9, 9, '<input type="submit" name="Submit" value="'
DEFSTR s_op_mi_h21,             ' &raquo;" />', 10, 9, '</p>', 10, '</form> ', 10, '</div>', 10, 10

; --- HTML fragments: options-permalink.php ---
DEFSTR s_op_pm_upd1,            10, '<div class="updated"><p>'
DEFSTR s_op_pm_upd2,            '</p></div>'
DEFSTR s_op_pm_h1,              10, 10, '<div class="wrap"> ', 10, '  <h2>'
DEFSTR s_op_pm_h2,              '</h2> ', 10, '  <p>'
DEFSTR s_op_pm_h3,              '</p>', 10, 10
DEFSTR s_op_pm_dl1,             '<dl>', 10, '<dt>'
DEFSTR s_op_pm_ap_s1,           ': <code>/%year%/%monthnum%/%day%/%postname%/</code></dt>', 10, 9, '<strong>', 10, 9, '<dd>'
DEFSTR s_op_pm_noap_s1,         ': <code>/index.php/%year%/%monthnum%/%day%/%postname%/</code></dt>', 10, 9, '<strong>', 10, 9, '<dd>'
DEFSTR s_op_pm_res1,            ': <code>'
DEFSTR s_op_pm_idx_sl,          '/index.php/'
DEFSTR s_op_pm_sample,          '/sample-post/</code></dd>', 10, 9, '</strong>', 10, 9, '<dt>'
DEFSTR s_op_pm_ap_s2,           ': <code>/archives/%post_id%</code></dt>', 10, 9, '<strong>', 10, 9, '<dd>'
DEFSTR s_op_pm_noap_s2,         ': <code>/index.php/archives/%post_id%</code></dt>', 10, 9, '<strong>', 10, 9, '<dd>'
DEFSTR s_op_pm_ap_r2,           '/archives/123</code></dd>', 10, 9, '</strong>', 10, 9, '<dt></dt>', 10, '</dl>', 10
DEFSTR s_op_pm_noap_r2,         '/index.php/archives/123</code></dd>', 10, 9, '</strong>', 10, 9, '<dt></dt>', 10, '</dl>', 10
DEFSTR s_op_pm_ap_note1,        10, '<p>'
DEFSTR s_op_pm_ap_note2,        '</p>', 10, 10
DEFSTR s_op_pm_f1,              10, '  <form name="form" action="options-permalink.php" method="post"> ', 10, '    <p>'
DEFSTR s_op_pm_f2,              '</p>', 10, '    <p> ', 10, '      '
DEFSTR s_op_pm_f3,              ': <input name="permalink_structure" type="text" class="code" style="width: 60%;" value="'
DEFSTR s_op_pm_f4,              '" size="50" /> ', 10, '    </p> ', 10, 9, '<p>'
DEFSTR s_op_pm_f5,              '</p>', 10, 9, '<p> ', 10, '  '
DEFSTR s_op_pm_f6,              ': <input name="category_base" type="text" class="code"  value="'
DEFSTR s_op_pm_f7,              '" size="30" /> ', 10, '     </p> ', 10, '    <p class="submit"> ', 10, '      <input type="submit" name="submit" value="'
DEFSTR s_op_pm_f8,              '" /> ', 10, '    </p> ', 10, '  </form> ', 10
DEFSTR s_op_pm_ht1,             '  <p>'
DEFSTR s_op_pm_ht2,             '</p>', 10, '<form action="options-permalink.php" method="post">', 10, '   <p>', 10, '<textarea rows="5" style="width: 98%;" name="rules">'
DEFSTR s_op_pm_ht3,             10, '</textarea>', 10, '    </p>', 10, '</form>', 10
DEFSTR s_op_pm_end,             10, '</div>', 10, 10

section .text

; ============================================================================
; Internal helper: _op_sanitize_redirect(Str* url) -> Str*
; Implements: preg_replace('|[^a-z0-9-~+_.?#=&;,/:]|i', '', $url)
; ============================================================================
_op_sanitize_redirect:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    mov rbx, rdi
    test rbx, rbx
    jz .sr_empty
    mov r12, [rbx + STR_LEN]
    test r12, r12
    jz .sr_empty

    mov rdi, r12
    add rdi, 16
    call adm_new_buf
    mov r13, rax                ; StrBuf*
    mov r14, [rbx + STR_PTR]
    xor ecx, ecx
.sr_loop:
    cmp rcx, r12
    jge .sr_done
    movzx eax, byte [r14 + rcx]
    ; Allow a-z, A-Z, 0-9, -~+_.?#=&;,/:
    cmp al, 'a'
    jb .chk_AZ
    cmp al, 'z'
    jbe .sr_keep
.chk_AZ:
    cmp al, 'A'
    jb .chk_09
    cmp al, 'Z'
    jbe .sr_keep
.chk_09:
    cmp al, '0'
    jb .chk_sym
    cmp al, '9'
    jbe .sr_keep
.chk_sym:
    cmp al, '-'
    je .sr_keep
    cmp al, '~'
    je .sr_keep
    cmp al, '+'
    je .sr_keep
    cmp al, '_'
    je .sr_keep
    cmp al, '.'
    je .sr_keep
    cmp al, '?'
    je .sr_keep
    cmp al, '#'
    je .sr_keep
    cmp al, '='
    je .sr_keep
    cmp al, '&'
    je .sr_keep
    cmp al, ';'
    je .sr_keep
    cmp al, ','
    je .sr_keep
    cmp al, '/'
    je .sr_keep
    cmp al, ':'
    je .sr_keep
    jmp .sr_next
.sr_keep:
    push rcx
    mov rdi, r13
    movzx esi, al
    call buf_append_byte
    pop rcx
.sr_next:
    inc rcx
    jmp .sr_loop

.sr_done:
    mov rdi, r13
    call buf_to_str
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.sr_empty:
    call str_empty
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper: _op_add_updated_arg(Str* url) -> Str*
; Appends ?updated=true or &updated=true (avoiding duplicate updated=true)
; ============================================================================
_op_add_updated_arg:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jz .au_empty

    ; Check if '?' already in url
    mov rdi, rbx
    lea rsi, [s_op_upd_q]
    ; Look for '?' byte
    mov rcx, [rbx + STR_LEN]
    mov rdx, [rbx + STR_PTR]
    xor eax, eax
.au_qloop:
    cmp rax, rcx
    jge .au_noq
    cmp byte [rdx + rax], '?'
    je .au_hasq
    inc rax
    jmp .au_qloop
.au_hasq:
    mov rdi, rbx
    lea rsi, [s_op_upd_a]
    call str_concat
    jmp .au_ret
.au_noq:
    mov rdi, rbx
    lea rsi, [s_op_upd_q]
    call str_concat
.au_ret:
    add rsp, 8
    pop r12
    pop rbx
    ret
.au_empty:
    lea rax, [s_op_upd_q]
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper: _op_rand5(int64_t salt) -> Str* (5 hex chars)
; Mirrors substr(md5(uniqid(microtime())), 0, 5)
; ============================================================================
_op_rand5:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call rt_microtime
    mov r12, rax
    mov rdi, rbx
    call str_from_i64
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov rdi, rax
    xor esi, esi
    call rt_uniqid
    mov rsi, [rax + STR_LEN]
    mov rdi, [rax + STR_PTR]
    call md5_hex
    mov rdi, rax
    xor esi, esi
    mov edx, 5
    mov ecx, 1
    call str_substr
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options.php:1
; void wp_admin_options_handler(void) — PATCHED CSRF + SQLi + XSS
; ============================================================================
global wp_admin_options_handler
wp_admin_options_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88
    ; [rsp+0]  = old_siteurl
    ; [rsp+8]  = old_home
    ; [rsp+16] = any_changed
    ; [rsp+24] = iter ptr / count
    ; [rsp+32] = key zval/str
    ; [rsp+40] = val zval
    ; [rsp+48] = temp StrBuf*

    call wp_admin_boot

    lea rdi, [s_op_tr_Options]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax

    ; Check user_level >= 6
    cmp qword [g_user_level], 6
    jge .lvl_ok
    lea rdi, [s_op_tr_Cheatin]
    call adm_die_tr

.lvl_ok:
    lea rdi, [s_op_k_action_bytes]
    call adm_req_str
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_op_k_update]
    call str_eq
    test rax, rax
    jz .default_view

    ; --- case 'update': ---
    call check_admin_referer
    mov qword [rsp + 16], 0     ; any_changed = 0

    ; Build $option_names_sql safely
    mov rdi, 256
    call adm_new_buf
    mov r12, rax                ; option_names_sql buf
    xor r13d, r13d              ; count of added names

    lea rdi, [s_op_k_page_options_bytes]
    call adm_post_str
    mov r14, rax
    test r14, r14
    jz .from_post_keys
    cmp qword [r14 + STR_LEN], 0
    je .from_post_keys

    ; Explode stripslashes($_POST['page_options']) on ','
    mov rdi, r14
    call str_stripslashes
    mov rsi, rax
    lea rdi, [s_op_comma]
    call str_explode
    mov r14, rax                ; PhpArray* raw_opts
    test r14, r14
    jz .names_done

    mov rdi, r14
    call arr_iter_reset
.po_loop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .names_done

    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    lea rsi, [s_op_trim_chars]
    call str_trim
    mov r15, rax
    test r15, r15
    jz .po_loop
    cmp qword [r15 + STR_LEN], 0
    je .po_loop

    test r13, r13
    jz .po_nocomma
    mov rdi, r12
    mov esi, ','
    call buf_append_byte
.po_nocomma:
    mov rdi, r12
    mov esi, 39
    call buf_append_byte
    BUF_ESC r12, r15
    mov rdi, r12
    mov esi, 39
    call buf_append_byte
    inc r13
    jmp .po_loop

.from_post_keys:
    mov r14, [g_POST]
    test r14, r14
    jz .names_done
    mov rdi, r14
    call arr_iter_reset
.pk_loop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .names_done

    cmp qword [rax + ENTRY_KEY_IS_INT], 0
    jne .pk_kint
    mov rdi, [rax + ENTRY_KEY_STR]
    jmp .pk_kstr
.pk_kint:
    mov rdi, [rax + ENTRY_KEY_INT]
    call str_from_i64
    mov rdi, rax
.pk_kstr:
    call str_stripslashes
    mov r15, rax

    test r13, r13
    jz .pk_nocomma
    mov rdi, r12
    mov esi, ','
    call buf_append_byte
.pk_nocomma:
    mov rdi, r12
    mov esi, 39
    call buf_append_byte
    BUF_ESC r12, r15
    mov rdi, r12
    mov esi, 39
    call buf_append_byte
    inc r13
    jmp .pk_loop

.names_done:
    test r13, r13
    jnz .have_names
    BUF_LIT r12, s_op_sql_empty_in
.have_names:
    mov rdi, r12
    call buf_to_str
    mov r12, rax                ; option_names_sql

    ; SELECT ... FROM $wpdb->options WHERE option_name IN (...)
    mov rdi, 512
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_op_sql_sel1
    mov rax, [g_wpdb + WPDB_OPTIONS]
    BUF_STR r13, rax
    BUF_LIT r13, s_op_sql_sel2
    mov rax, [g_wpdb + WPDB_OPTIONS]
    BUF_STR r13, rax
    BUF_LIT r13, s_op_sql_sel3
    BUF_STR r13, r12
    BUF_LIT r13, s_op_sql_sel4

    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax                ; PhpArray* options

    ; Save old_siteurl and old_home
    lea rdi, [s_op_k_siteurl_bytes]
    call adm_opt_str
    mov [rsp + 0], rax
    lea rdi, [s_op_k_home_bytes]
    call adm_opt_str
    mov [rsp + 8], rax

    test r12, r12
    jz .after_opts

    mov rdi, r12
    call arr_iter_reset
.opt_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .opt_loop_done

    mov r14, [rax + ENTRY_VAL]
    test r14, r14
    jz .opt_loop
    cmp qword [r14 + ZVAL_TYPE], Z_ARRAY
    je .opt_is_arr
    cmp qword [r14 + ZVAL_TYPE], Z_OBJ
    jne .opt_loop
.opt_is_arr:
    mov r14, [r14 + ZVAL_VAL]   ; PhpArray* row

    ; Check $user_level >= $option->option_admin_level
    mov rdi, r14
    lea rsi, [s_op_k_opt_lvl_bytes]
    call adm_arr_int
    cmp [g_user_level], rax
    jl .opt_loop

    mov rdi, r14
    lea rsi, [s_op_k_opt_name_bytes]
    call adm_arr_str
    mov r15, rax                ; option_name

    mov rdi, r14
    lea rsi, [s_op_k_opt_val_bytes]
    call adm_arr_str
    mov rbx, rax                ; old_val

    ; $new_val = trim($_POST[$option->option_name])
    mov rdi, [g_POST]
    mov rsi, r15
    call arr_get_str
    test rax, rax
    jz .new_empty
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    jmp .got_new
.new_empty:
    lea rax, [s_op_empty]
.got_new:
    mov r13, rax                ; new_val

    ; HACK: nonbools (default_ping_status, default_comment_status): '0' or '' => 'closed'
    mov rdi, r15
    lea rsi, [s_op_k_def_ping]
    call str_eq
    test rax, rax
    jnz .chk_nonbool
    mov rdi, r15
    lea rsi, [s_op_k_def_comm]
    call str_eq
    test rax, rax
    jz .cmp_old
.chk_nonbool:
    cmp qword [r13 + STR_LEN], 0
    je .set_closed
    mov rdi, r13
    lea rsi, [s_op_k_zero]
    call str_eq
    test rax, rax
    jz .cmp_old
.set_closed:
    lea r13, [s_op_k_closed]

.cmp_old:
    mov rdi, r13
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .opt_loop

    ; Changed! UPDATE $wpdb->options SET option_value = '$new_val_sql' WHERE option_name = '$opt_name_sql'
    mov rdi, r13
    call str_stripslashes
    mov r13, rax

    mov rdi, 256
    call adm_new_buf
    mov [rsp + 48], rax
    BUF_LIT rax, s_op_sql_upd1
    mov rcx, [g_wpdb + WPDB_OPTIONS]
    mov rdi, [rsp + 48]
    BUF_STR rdi, rcx
    mov rdi, [rsp + 48]
    BUF_LIT rdi, s_op_sql_upd2
    mov rdi, [rsp + 48]
    BUF_ESC rdi, r13
    mov rdi, [rsp + 48]
    BUF_LIT rdi, s_op_sql_upd3
    mov rdi, [rsp + 48]
    BUF_ESC rdi, r15
    mov rdi, [rsp + 48]
    BUF_LIT rdi, s_op_sql_upd4

    mov rdi, [rsp + 48]
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    inc qword [rsp + 16]
    jmp .opt_loop

.opt_loop_done:
    mov qword [g_cache_settings], 0
    lea rdi, [s_op_k_siteurl]
    call get_settings

.after_opts:
    cmp qword [rsp + 16], 0
    je .do_goback

    ; If siteurl or home changed, rewrite rules & reset cookies
    lea rdi, [s_op_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    mov rsi, [rsp + 0]
    call str_eq
    test rax, rax
    jz .url_changed

    lea rdi, [s_op_k_home_bytes]
    call adm_opt_str
    mov rdi, rax
    mov rsi, [rsp + 8]
    call str_eq
    test rax, rax
    jnz .do_goback

.url_changed:
    call save_mod_rewrite_rules
    call get_currentuserinfo
    call wp_clearcookie
    lea rdi, [s_op_k_home_bytes]
    call adm_opt_str
    mov r12, rax
    lea rdi, [s_op_k_siteurl_bytes]
    call adm_opt_str
    mov r8, rax
    mov rcx, r12
    mov rdx, 1
    mov rsi, [g_user_pass_md5]
    mov rdi, [g_user_login]
    call wp_setcookie

.do_goback:
    lea rdi, [s_op_k_http_ref_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call _op_add_updated_arg
    mov rdi, rax
    call _op_sanitize_redirect
    mov rdi, rax
    call adm_redirect
    jmp .ret

.default_view:
    call wp_admin_header
    ECHO_LIT s_op_all_h1
    ECHO_E   s_op_tr_AllOpts
    ECHO_LIT s_op_all_h2

    ; SELECT * FROM $wpdb->options ORDER BY option_name
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_op_sql_all1
    mov rax, [g_wpdb + WPDB_OPTIONS]
    BUF_STR r12, rax
    BUF_LIT r12, s_op_sql_all2
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax
    test r12, r12
    jz .all_end

    mov rdi, r12
    call arr_iter_reset
.all_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .all_end

    mov r14, [rax + ENTRY_VAL]
    test r14, r14
    jz .all_loop
    mov r14, [r14 + ZVAL_VAL]

    mov rdi, r14
    lea rsi, [s_op_k_opt_name_bytes]
    call adm_arr_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov r15, rax

    mov rdi, r14
    lea rsi, [s_op_k_opt_val_bytes]
    call adm_arr_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rbx, rax

    mov rdi, r14
    lea rsi, [s_op_k_opt_desc_bytes]
    call adm_arr_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov r13, rax

    ECHO_LIT s_op_all_r1
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_op_all_r2
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_op_all_r3
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_op_all_r4
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_op_all_r5
    mov rdi, rbx
    call adm_echo_s
    ECHO_LIT s_op_all_r6
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_op_all_r7
    jmp .all_loop

.all_end:
    ECHO_LIT s_op_all_end1
    ECHO_E   s_op_tr_UpdSet
    ECHO_LIT s_op_all_end2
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
; source: wp-admin/options-general.php:1
; void wp_admin_opt_general_handler(void)
; ============================================================================
global wp_admin_opt_general_handler
wp_admin_opt_general_handler:
    push rbx
    push r12
    push r13
    sub rsp, 16

    call wp_admin_boot
    lea rdi, [s_op_tr_GenOpts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax
    call wp_admin_header

    ECHO_LIT s_op_gen_h1
    ECHO_E   s_op_tr_GenOpts
    ECHO_LIT s_op_gen_h2
    ECHO_E   s_op_tr_BlogTitle
    ECHO_LIT s_op_gen_h3
    lea rdi, [s_op_k_blogname]
    call form_option
    ECHO_LIT s_op_gen_h4
    ECHO_E   s_op_tr_Tagline
    ECHO_LIT s_op_gen_h5
    lea rdi, [s_op_k_blogdesc]
    call form_option
    ECHO_LIT s_op_gen_h6
    ECHO_E   s_op_tr_TagHint
    ECHO_LIT s_op_gen_h7
    ECHO_E   s_op_tr_WpAddr
    ECHO_LIT s_op_gen_h8
    lea rdi, [s_op_k_siteurl]
    call form_option
    ECHO_LIT s_op_gen_h9
    ECHO_E   s_op_tr_BlogAddr
    ECHO_LIT s_op_gen_h10
    lea rdi, [s_op_k_home]
    call form_option
    ECHO_LIT s_op_gen_h11
    ECHO_E   s_op_tr_BlogAddrHint
    ECHO_LIT s_op_gen_h12
    ECHO_E   s_op_tr_EmailAddr
    ECHO_LIT s_op_gen_h13
    lea rdi, [s_op_k_admin_email]
    call form_option
    ECHO_LIT s_op_gen_h14
    ECHO_E   s_op_tr_EmailHint
    ECHO_LIT s_op_gen_h15
    ECHO_E   s_op_tr_Membership
    ECHO_LIT s_op_gen_h16

    lea rdi, [s_op_k_users_can_reg_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_gen_h17
    ECHO_E   s_op_tr_AnyoneReg
    ECHO_LIT s_op_gen_h18

    lea rdi, [s_op_k_comm_reg_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_gen_h19
    ECHO_E   s_op_tr_CommReg
    ECHO_LIT s_op_gen_h20

    ECHO_E   s_op_tr_DateTime
    ECHO_LIT s_op_gen_h21
    ECHO_E   s_op_tr_UtcIs
    ECHO_LIT s_op_gen_h22
    call rt_time
    mov rsi, rax
    lea rdi, [s_op_utc_fmt]
    call rt_gmdate
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_gen_h23

    ECHO_E   s_op_tr_TimesDiff
    ECHO_LIT s_op_gen_h24
    lea rdi, [s_op_k_gmt_offset]
    call form_option
    ECHO_LIT s_op_gen_h25
    ECHO_E   s_op_tr_hours
    ECHO_LIT s_op_gen_h26
    ECHO_E   s_op_tr_DateSyntax
    ECHO_LIT s_op_gen_h27

    ECHO_E   s_op_tr_DefDateFmt
    ECHO_LIT s_op_gen_h28
    lea rdi, [s_op_k_date_fmt]
    call form_option
    ECHO_LIT s_op_gen_h29
    ECHO_E   s_op_tr_Output
    ECHO_LIT s_op_gen_h30
    lea rdi, [s_op_k_mysql]
    xor esi, esi
    call current_time
    mov rbx, rax
    lea rdi, [s_op_k_date_fmt_bytes]
    call adm_opt_str
    mov rdi, rax
    mov rsi, rbx
    mov edx, 1
    call mysql2date
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_gen_h31

    ECHO_E   s_op_tr_DefTimeFmt
    ECHO_LIT s_op_gen_h32
    lea rdi, [s_op_k_time_fmt]
    call form_option
    ECHO_LIT s_op_gen_h29
    ECHO_E   s_op_tr_Output
    ECHO_LIT s_op_gen_h30
    lea rdi, [s_op_k_timestamp]
    xor esi, esi
    call current_time
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rbx, rax
    lea rdi, [s_op_k_time_fmt_bytes]
    call adm_opt_str
    mov rdi, rax
    mov rsi, rbx
    call rt_gmdate
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_gen_h33

    ECHO_E   s_op_tr_WeekStart
    ECHO_LIT s_op_gen_h34

    lea rdi, [s_op_k_start_week_bytes]
    call adm_opt_int
    mov r12, rax                ; start_of_week
    xor ebx, ebx                ; day_index = 0..6
.wd_loop:
    cmp rbx, 6
    jg .wd_done
    ECHO_LIT s_op_opt_open
    mov rdi, rbx
    call adm_echo_int
    ECHO_LIT s_op_opt_mid
    cmp rbx, r12
    jne .wd_nosel
    ECHO_LIT s_op_sel_attr
.wd_nosel:
    ECHO_LIT s_op_opt_gt
    ; Get weekday name from g_weekday or fallback
    mov rdi, [g_weekday]
    test rdi, rdi
    jz .wd_fb
    mov rsi, rbx
    call arr_get_int
    test rax, rax
    jz .wd_fb
    mov rdi, rax
    call zval_to_str
    jmp .wd_echo
.wd_fb:
    lea rax, [op_weekday_fallback]
    mov rax, [rax + rbx*8]
.wd_echo:
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_opt_close
    inc rbx
    jmp .wd_loop

.wd_done:
    ECHO_LIT s_op_gen_end1
    ECHO_E   s_op_tr_UpdOpts
    ECHO_LIT s_op_gen_end2
    call wp_admin_footer

    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options-writing.php:1
; void wp_admin_opt_writing_handler(void)
; ============================================================================
global wp_admin_opt_writing_handler
wp_admin_opt_writing_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56

    call wp_admin_boot
    lea rdi, [s_op_tr_WritOpts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax
    call wp_admin_header

    ECHO_LIT s_op_wr_h1
    ECHO_E   s_op_tr_WritOpts
    ECHO_LIT s_op_wr_h2
    ECHO_E   s_op_tr_WhenStart
    ECHO_LIT s_op_wr_h3

    lea rdi, [s_op_k_adv_edit_bytes]
    call adm_opt_str
    mov r12, rax
    lea rdi, [s_op_k_zero]
    mov rsi, r12
    call checked
    ECHO_LIT s_op_wr_h4
    ECHO_E   s_op_tr_SimpleCtrl
    ECHO_LIT s_op_wr_h5
    lea rdi, [s_op_k_one]
    mov rsi, r12
    call checked
    ECHO_LIT s_op_wr_h4
    ECHO_E   s_op_tr_AdvCtrl
    ECHO_LIT s_op_wr_h6

    ECHO_E   s_op_tr_BoxSize
    ECHO_LIT s_op_wr_h7
    lea rdi, [s_op_k_edit_rows]
    call form_option
    ECHO_LIT s_op_wr_h8
    ECHO_E   s_op_tr_lines
    ECHO_LIT s_op_wr_h9

    ECHO_E   s_op_tr_Formatting
    ECHO_LIT s_op_wr_h10
    lea rdi, [s_op_k_smilies_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_wr_h11
    ECHO_E   s_op_tr_Smilies
    ECHO_LIT s_op_wr_h12
    lea rdi, [s_op_k_balance_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_wr_h11
    ECHO_E   s_op_tr_Balance
    ECHO_LIT s_op_wr_h13

    ECHO_E   s_op_tr_DefCat
    ECHO_LIT s_op_wr_h14

    ; Query categories once for both dropdowns
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_op_sql_all1
    mov rax, [g_wpdb + WPDB_CATEGORIES]
    BUF_STR r13, rax
    BUF_LIT r13, s_op_sql_cats2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    mov r12, rax                ; PhpArray* categories

    lea rdi, [s_op_k_def_cat_bytes]
    call adm_opt_int
    mov r13, rax                ; default_category

    test r12, r12
    jz .wr_cat1_done
    mov rdi, r12
    call arr_iter_reset
.wr_cat1_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .wr_cat1_done
    mov r14, [rax + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_op_k_cat_ID_bytes]
    call adm_arr_int
    mov r15, rax
    ECHO_LIT s_op_opt_open
    mov rdi, r15
    call adm_echo_int
    ECHO_LIT s_op_opt_mid
    cmp r15, r13
    jne .wr_c1_ns
    ECHO_LIT s_op_sel_attr
.wr_c1_ns:
    ECHO_LIT s_op_opt_gt
    mov rdi, r14
    lea rsi, [s_op_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_opt_close
    jmp .wr_cat1_loop
.wr_cat1_done:
    ECHO_LIT s_op_wr_h15

    ECHO_E   s_op_tr_NewMembers
    ECHO_LIT s_op_wr_h16
    lea rdi, [s_op_k_new_blog_bytes]
    call adm_opt_str
    mov r13, rax
    lea rdi, [s_op_k_zero]
    mov rsi, r13
    call checked
    ECHO_LIT s_op_wr_h17
    ECHO_E   s_op_tr_NoWrite
    ECHO_LIT s_op_wr_h18
    lea rdi, [s_op_k_one]
    mov rsi, r13
    call checked
    ECHO_LIT s_op_wr_h17
    ECHO_E   s_op_tr_Drafts
    ECHO_LIT s_op_wr_h19
    lea rdi, [s_op_k_two]
    mov rsi, r13
    call checked
    ECHO_LIT s_op_wr_h17
    ECHO_E   s_op_tr_Publish
    ECHO_LIT s_op_wr_h20

    ECHO_E   s_op_tr_WriteEmail
    ECHO_LIT s_op_wr_h21
    mov edi, 1
    call _op_rand5
    mov r13, rax
    mov edi, 2
    call _op_rand5
    mov r14, rax
    mov edi, 3
    call _op_rand5
    mov r15, rax
    lea rdi, [s_op_tr_EmailDesc]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    mov rdx, r14
    mov rcx, r15
    call adm_echo_sprintf3
    ECHO_LIT s_op_wr_h22

    ECHO_E   s_op_tr_MailSrv
    ECHO_LIT s_op_wr_h23
    lea rdi, [s_op_k_mail_url]
    call form_option
    ECHO_LIT s_op_wr_h24
    ECHO_E   s_op_tr_Port
    ECHO_LIT s_op_wr_h25
    lea rdi, [s_op_k_mail_port]
    call form_option
    ECHO_LIT s_op_wr_h26

    ECHO_E   s_op_tr_LoginName
    ECHO_LIT s_op_wr_h27
    lea rdi, [s_op_k_mail_login]
    call form_option
    ECHO_LIT s_op_wr_h28

    ECHO_E   s_op_tr_Password
    ECHO_LIT s_op_wr_h29
    lea rdi, [s_op_k_mail_pass]
    call form_option
    ECHO_LIT s_op_wr_h30

    ECHO_E   s_op_tr_DefMailCat
    ECHO_LIT s_op_wr_h31

    lea rdi, [s_op_k_def_ecat_bytes]
    call adm_opt_int
    mov r13, rax
    test r12, r12
    jz .wr_cat2_done
    mov rdi, r12
    call arr_iter_reset
.wr_cat2_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .wr_cat2_done
    mov r14, [rax + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_op_k_cat_ID_bytes]
    call adm_arr_int
    mov r15, rax
    ECHO_LIT s_op_opt_open
    mov rdi, r15
    call adm_echo_int
    ECHO_LIT s_op_opt_mid
    cmp r15, r13
    jne .wr_c2_ns
    ECHO_LIT s_op_sel_attr
.wr_c2_ns:
    ECHO_LIT s_op_opt_gt
    mov rdi, r14
    lea rsi, [s_op_k_cat_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_opt_close
    jmp .wr_cat2_loop
.wr_cat2_done:
    ECHO_LIT s_op_wr_h32

    ECHO_E   s_op_tr_UpdServices
    ECHO_LIT s_op_wr_h33
    ECHO_E   s_op_tr_PingDesc
    ECHO_LIT s_op_wr_h34
    lea rdi, [s_op_k_ping_sites]
    call form_option
    ECHO_LIT s_op_wr_h35
    ECHO_E   s_op_tr_UpdOpts
    ECHO_LIT s_op_wr_h36

    call wp_admin_footer
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options-reading.php:1
; void wp_admin_opt_reading_handler(void)
; ============================================================================
global wp_admin_opt_reading_handler
wp_admin_opt_reading_handler:
    push rbx
    push r12
    sub rsp, 8

    call wp_admin_boot
    lea rdi, [s_op_tr_ReadOpts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax
    call wp_admin_header

    ECHO_LIT s_op_rd_h1
    ECHO_E   s_op_tr_ReadOpts
    ECHO_LIT s_op_rd_h2
    ECHO_E   s_op_tr_BlogPages
    ECHO_LIT s_op_rd_h3
    ECHO_E   s_op_tr_ShowAtMost
    ECHO_LIT s_op_rd_h4
    lea rdi, [s_op_k_ppp]
    call form_option
    ECHO_LIT s_op_rd_h5

    lea rdi, [s_op_k_wts_bytes]
    call adm_opt_str
    mov r12, rax
    lea rdi, [s_op_k_days]
    mov rsi, r12
    call selected
    ECHO_LIT s_op_opt_gt
    ECHO_E   s_op_tr_days
    ECHO_LIT s_op_rd_h6
    lea rdi, [s_op_k_posts]
    mov rsi, r12
    call selected
    ECHO_LIT s_op_opt_gt
    ECHO_E   s_op_tr_posts
    ECHO_LIT s_op_rd_h7

    ECHO_E   s_op_tr_SyndFeeds
    ECHO_LIT s_op_rd_h8
    ECHO_E   s_op_tr_ShowRecent
    ECHO_LIT s_op_rd_h9
    lea rdi, [s_op_k_ppr]
    call form_option
    ECHO_LIT s_op_rd_h10
    ECHO_E   s_op_tr_posts
    ECHO_LIT s_op_rd_h11
    ECHO_E   s_op_tr_ForEachArt
    ECHO_LIT s_op_rd_h12

    lea rdi, [s_op_k_rss_exc_bytes]
    call adm_opt_int
    mov r12, rax
    xor edi, edi
    mov rsi, r12
    call checked_int
    ECHO_LIT s_op_rd_h13
    ECHO_E   s_op_tr_FullText
    ECHO_LIT s_op_rd_h14
    mov edi, 1
    mov rsi, r12
    call checked_int
    ECHO_LIT s_op_rd_h15
    ECHO_E   s_op_tr_Summary
    ECHO_LIT s_op_rd_h16

    ECHO_E   s_op_tr_Encoding
    ECHO_LIT s_op_rd_h17
    lea rdi, [s_op_k_charset]
    call form_option
    ECHO_LIT s_op_rd_h18
    ECHO_E   s_op_tr_EncHint
    ECHO_LIT s_op_rd_h19

    lea rdi, [s_op_k_gzip_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_rd_h20
    ECHO_E   s_op_tr_Gzip
    ECHO_LIT s_op_rd_h21
    ECHO_E   s_op_tr_UpdOpts
    ECHO_LIT s_op_rd_h22

    call wp_admin_footer
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options-discussion.php:1
; void wp_admin_opt_discuss_handler(void) — PATCHED CSRF on retrospam move
; ============================================================================
global wp_admin_opt_discuss_handler
wp_admin_opt_discuss_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 72

    call wp_admin_boot
    lea rdi, [s_op_tr_DiscOpts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax
    call wp_admin_header

    ; Check if $action == 'retrospam'
    lea rdi, [s_op_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_op_k_retrospam]
    call str_eq
    test rax, rax
    jz .normal_form

    ; --- Retrospam mode ---
    lea rdi, [s_op_k_move_bytes]
    call adm_get_str
    mov rdi, rax
    lea rsi, [s_op_k_true]
    call str_eq
    test rax, rax
    jz .retro_find

    call check_admin_referer
    lea rdi, [s_op_k_ids_bytes]
    call adm_get_str
    mov rdi, rax
    call retrospam_move_spam

.retro_find:
    ; Explode moderation_keys on '\n' and scan approved comments
    lea rdi, [s_op_k_mod_keys_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_nl]
    call str_explode
    mov rdi, rax
    call arr_unique
    mov r12, rax                ; PhpArray* spam_words

    mov rdi, 256
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_op_sql_retro1
    mov rax, [g_wpdb + WPDB_COMMENTS]
    BUF_STR r13, rax
    BUF_LIT r13, s_op_sql_retro2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    call wpdb_get_results
    mov r13, rax                ; PhpArray* comments

    mov rdi, 128
    call adm_new_buf
    mov [rsp + 48], rax         ; found ids CSV buf
    mov qword [rsp + 56], 0     ; numfound = 0

    test r13, r13
    jz .retro_display
    test r12, r12
    jz .retro_display

    mov rdi, r13
    call arr_iter_reset
.rc_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .retro_display

    mov r14, [rax + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_op_k_approved_bytes]
    call adm_arr_int
    cmp rax, 1
    jne .rc_loop

    ; Build lowercase fulltext = email + ' ' + url + ' ' + ip + ' ' + text
    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    mov rdi, r14
    lea rsi, [s_op_k_email_bytes]
    call adm_arr_str
    BUF_STR r15, rax
    mov rdi, r15
    mov esi, ' '
    call buf_append_byte
    mov rdi, r14
    lea rsi, [s_op_k_url_bytes]
    call adm_arr_str
    BUF_STR r15, rax
    mov rdi, r15
    mov esi, ' '
    call buf_append_byte
    mov rdi, r14
    lea rsi, [s_op_k_ip_bytes]
    call adm_arr_str
    BUF_STR r15, rax
    mov rdi, r15
    mov esi, ' '
    call buf_append_byte
    mov rdi, r14
    lea rsi, [s_op_k_text_bytes]
    call adm_arr_str
    BUF_STR r15, rax
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call str_tolower
    mov r15, rax                ; fulltext

    ; Check against each spam word
    mov rdi, r12
    call arr_iter_reset
.rw_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .rc_loop

    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    test rax, rax
    jz .rw_loop
    cmp qword [rax + STR_LEN], 0
    je .rw_loop
    mov rdi, rax
    call str_tolower
    mov rsi, rax
    mov rdi, r15
    xor edx, edx
    call str_pos
    cmp rax, 0
    jle .rw_loop                ; PHP: strpos(...) != FALSE (non-zero match)

    ; Matched! Record comment ID
    mov rbx, [rsp + 48]
    cmp qword [rsp + 56], 0
    je .r_nc
    mov rdi, rbx
    mov esi, ','
    call buf_append_byte
.r_nc:
    mov rdi, r14
    lea rsi, [s_op_k_ID_bytes]
    call adm_arr_int
    BUF_I64 rbx, rax
    inc qword [rsp + 56]
    jmp .rc_loop

.retro_display:
    ECHO_LIT s_op_ret_h1
    ECHO_E   s_op_tr_RetroHead
    ECHO_LIT s_op_ret_h2
    mov rdi, [rsp + 56]
    call str_from_i64
    mov rbx, rax
    lea rdi, [s_op_tr_RetroSuspect]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_echo_sprintf1
    ECHO_LIT s_op_ret_p_end

    cmp qword [rsp + 56], 0
    jle .retro_foot
    ECHO_LIT s_op_ret_mv1
    mov rdi, [rsp + 48]
    call buf_to_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_ret_mv2
    ECHO_E   s_op_tr_RetroMove
    ECHO_LIT s_op_ret_mv3

.retro_foot:
    ECHO_LIT s_op_ret_ft1
    ECHO_E   s_op_tr_RetroRet
    ECHO_LIT s_op_ret_ft2
    call wp_admin_footer
    jmp .ret

.normal_form:
    ECHO_LIT s_op_di_h1
    ECHO_E   s_op_tr_DiscOpts
    ECHO_LIT s_op_di_h2
    ECHO_E   s_op_tr_UsualSet
    ECHO_LIT s_op_di_h3

    lea rdi, [s_op_k_def_pb_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_di_h4
    ECHO_E   s_op_tr_AttemptNotify
    ECHO_LIT s_op_di_h5

    lea rdi, [s_op_k_def_ping_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_open]
    call checked
    ECHO_LIT s_op_di_h4
    ECHO_E   s_op_tr_AllowPings
    ECHO_LIT s_op_di_h6

    lea rdi, [s_op_k_def_comm_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_open]
    call checked
    ECHO_LIT s_op_di_h4
    ECHO_E   s_op_tr_AllowComms
    ECHO_LIT s_op_di_h7

    ECHO_E   s_op_tr_EmailMe
    ECHO_LIT s_op_di_h8
    lea rdi, [s_op_k_comm_not_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_di_h9
    ECHO_E   s_op_tr_AnyoneComm
    ECHO_LIT s_op_di_h10

    lea rdi, [s_op_k_mod_not_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_di_h11
    ECHO_E   s_op_tr_HeldMod
    ECHO_LIT s_op_di_h12

    ECHO_E   s_op_tr_BeforeComm
    ECHO_LIT s_op_di_h13
    lea rdi, [s_op_k_comm_mod_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_di_h11
    ECHO_E   s_op_tr_AdminAppr
    ECHO_LIT s_op_di_h14

    lea rdi, [s_op_k_req_ne_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_wr_h17
    ECHO_E   s_op_tr_MustNameEmail
    ECHO_LIT s_op_di_h15

    lea rdi, [s_op_k_comm_wl_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_wr_h17
    ECHO_E   s_op_tr_PrevAppr
    ECHO_LIT s_op_di_h16

    ECHO_E   s_op_tr_CommMod
    ECHO_LIT s_op_di_h17
    lea rdi, [s_op_k_max_links_bytes]
    call adm_opt_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rsi, rax
    lea rdi, [s_op_di_max_in1]
    lea rdx, [s_op_di_max_in2]
    call adm_str_cat3
    mov rbx, rax
    lea rdi, [s_op_tr_MaxLinksFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_echo_sprintf1
    ECHO_LIT s_op_di_h18
    ECHO_E   s_op_tr_ModKeysHint
    ECHO_LIT s_op_di_h19
    lea rdi, [s_op_k_mod_keys]
    call form_option
    ECHO_LIT s_op_di_h20
    ECHO_E   s_op_tr_CheckPast
    ECHO_LIT s_op_di_h21

    ECHO_E   s_op_tr_CommBL
    ECHO_LIT s_op_di_h17
    ECHO_E   s_op_tr_BLHint
    ECHO_LIT s_op_di_h22
    lea rdi, [s_op_k_bl_keys]
    call form_option
    ECHO_LIT s_op_di_h23
    lea rdi, [s_op_k_proxy_chk_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_di_h4
    ECHO_E   s_op_tr_ProxyChk
    ECHO_LIT s_op_di_h24

    ECHO_E   s_op_tr_UpdOpts
    ECHO_LIT s_op_di_h25
    call wp_admin_footer

.ret:
    add rsp, 72
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options-misc.php:1
; void wp_admin_opt_misc_handler(void)
; ============================================================================
global wp_admin_opt_misc_handler
wp_admin_opt_misc_handler:
    push rbx
    push r12
    sub rsp, 8

    call wp_admin_boot
    lea rdi, [s_op_tr_MiscOpts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax
    call wp_admin_header

    ECHO_LIT s_op_mi_h1
    ECHO_E   s_op_tr_MiscOpts
    ECHO_LIT s_op_mi_h2
    lea rdi, [s_op_k_use_fu_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_mi_h3
    ECHO_E   s_op_tr_AllowUpload
    ECHO_LIT s_op_mi_h4

    ECHO_E   s_op_tr_DestDir
    ECHO_LIT s_op_mi_h5
    lea rdi, [s_op_k_fu_path]
    call form_option
    ECHO_LIT s_op_mi_h6
    mov rdi, [g_abspath]
    lea rsi, [s_op_wp_content]
    call adm_str_cat2
    mov rbx, rax
    lea rdi, [s_op_tr_RecFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_echo_sprintf1
    ECHO_LIT s_op_mi_h7

    ECHO_E   s_op_tr_UriDir
    ECHO_LIT s_op_mi_h8
    lea rdi, [s_op_k_fu_url]
    call form_option
    ECHO_LIT s_op_mi_h6
    lea rdi, [s_op_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    lea rsi, [s_op_sl_wp_content]
    call adm_str_cat2
    mov rbx, rax
    lea rdi, [s_op_tr_RecFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_echo_sprintf1
    ECHO_LIT s_op_mi_h9

    ECHO_E   s_op_tr_MaxSize
    ECHO_LIT s_op_mi_h10
    lea rdi, [s_op_k_fu_maxk]
    call form_option
    ECHO_LIT s_op_mi_h11
    ECHO_E   s_op_tr_Kilobytes
    ECHO_LIT s_op_mi_h12

    ECHO_E   s_op_tr_AllowedExt
    ECHO_LIT s_op_mi_h13
    lea rdi, [s_op_k_fu_types]
    call form_option
    ECHO_LIT s_op_mi_h14
    ECHO_E   s_op_tr_RecExt
    ECHO_LIT s_op_mi_h15

    ECHO_E   s_op_tr_MinLvlUp
    ECHO_LIT s_op_mi_h16

    lea rdi, [s_op_k_fu_minlvl_bytes]
    call adm_opt_int
    mov r12, rax
    mov ebx, 1
.lvl_loop:
    cmp rbx, 11
    jge .lvl_done
    ECHO_LIT s_op_opt_open
    mov rdi, rbx
    call adm_echo_int
    ECHO_LIT s_op_opt_mid
    cmp rbx, r12
    jne .lvl_ns
    ECHO_LIT s_op_sel_attr
.lvl_ns:
    ECHO_LIT s_op_opt_gt
    mov rdi, rbx
    call adm_echo_int
    ECHO_LIT s_op_opt_close
    inc rbx
    jmp .lvl_loop
.lvl_done:
    ECHO_LIT s_op_mi_h17

    lea rdi, [s_op_k_links_upd_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_mi_h18
    ECHO_E   s_op_tr_TrackLinks
    ECHO_LIT s_op_mi_h19

    lea rdi, [s_op_k_hack_file_bytes]
    call adm_opt_str
    mov rsi, rax
    lea rdi, [s_op_k_one]
    call checked
    ECHO_LIT s_op_wr_h17
    ECHO_E   s_op_tr_LegacyHacks
    ECHO_LIT s_op_mi_h20

    ECHO_E   s_op_tr_UpdOpts
    ECHO_LIT s_op_mi_h21
    call wp_admin_footer

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options-permalink.php:1
; void wp_admin_opt_permalink_handler(void) — PATCHED CSRF + XSS
; ============================================================================
global wp_admin_opt_permalink_handler
wp_admin_opt_permalink_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40
    ; [rsp+0]  = home_path
    ; [rsp+8]  = writable (0/1)
    ; [rsp+16] = usingpi (0/1)
    ; [rsp+24] = permalink_structure
    ; [rsp+32] = category_base

    call wp_admin_boot
    lea rdi, [s_op_tr_PermOpts]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_op_parent_gen]
    mov [g_parent_file], rax
    call wp_admin_header

    call get_home_path
    mov [rsp + 0], rax

    ; Check isset($_POST['permalink_structure']) || isset($_POST['category_base'])
    mov rdi, [g_POST]
    lea rsi, [s_op_k_perm_struct_bytes]
    call adm_arr_isset
    mov r12, rax
    mov rdi, [g_POST]
    lea rsi, [s_op_k_cat_base_bytes]
    call adm_arr_isset
    mov r13, rax
    mov rax, r12
    or rax, r13
    jz .no_post_update

    call check_admin_referer

    test r12, r12
    jz .chk_cat_base
    lea rdi, [s_op_k_perm_struct_bytes]
    call adm_post_str
    mov rbx, rax
    test rbx, rbx
    jz .save_ps
    cmp qword [rbx + STR_LEN], 0
    je .save_ps
    lea rdi, [s_op_slash]
    mov rsi, rbx
    call adm_str_cat2
    mov r14, rax
    lea rdi, [s_op_re_slashes]
    call regex_compile
    mov rdi, rax
    lea rsi, [s_op_slash]
    mov rdx, r14
    mov rcx, -1
    call regex_replace
    mov rbx, rax
.save_ps:
    lea rdi, [s_op_k_perm_struct]
    mov rsi, rbx
    call update_option_str
    call wp_rewrite_init

.chk_cat_base:
    test r13, r13
    jz .no_post_update
    lea rdi, [s_op_k_cat_base_bytes]
    call adm_post_str
    mov rbx, rax
    test rbx, rbx
    jz .save_cb
    cmp qword [rbx + STR_LEN], 0
    je .save_cb
    lea rdi, [s_op_slash]
    mov rsi, rbx
    call adm_str_cat2
    mov r14, rax
    lea rdi, [s_op_re_slashes]
    call regex_compile
    mov rdi, rax
    lea rsi, [s_op_slash]
    mov rdx, r14
    mov rcx, -1
    call regex_replace
    mov rbx, rax
.save_cb:
    lea rdi, [s_op_k_cat_base]
    mov rsi, rbx
    call update_option_str
    call wp_rewrite_init

.no_post_update:
    lea rdi, [s_op_k_perm_struct_bytes]
    call adm_opt_str
    mov [rsp + 24], rax
    lea rdi, [s_op_k_cat_base_bytes]
    call adm_opt_str
    mov [rsp + 32], rax

    call generate_page_rewrite_rules

    ; Check writable: (!file_exists(home_path.'.htaccess') && is_writable(home_path)) || is_writable(home_path.'.htaccess')
    mov rdi, [rsp + 0]
    lea rsi, [s_op_htaccess]
    call adm_str_cat2
    mov r14, rax                ; htaccess path
    mov qword [rsp + 8], 0
    mov rdi, r14
    call adm_is_writable
    test rax, rax
    jnz .is_wr
    mov rdi, r14
    call adm_file_exists
    test rax, rax
    jnz .chk_pi
    mov rdi, [rsp + 0]
    call adm_is_writable
    test rax, rax
    jz .chk_pi
.is_wr:
    mov qword [rsp + 8], 1

.chk_pi:
    call wp_rewrite_using_index_permalinks
    mov [rsp + 16], rax
    call save_mod_rewrite_rules

    ; If isset($_POST['submit']), show updated banner
    mov rdi, [g_POST]
    lea rsi, [s_op_k_submit_bytes]
    call adm_arr_isset
    test rax, rax
    jz .no_banner
    ECHO_LIT s_op_pm_upd1
    cmp qword [rsp + 8], 0
    je .bn_notwr
    ECHO_E   s_op_tr_PermUpdated
    jmp .bn_end
.bn_notwr:
    ECHO_E   s_op_tr_UpdHtaccess
.bn_end:
    ECHO_LIT s_op_pm_upd2

.no_banner:
    ECHO_LIT s_op_pm_h1
    ECHO_E   s_op_tr_EditPerm
    ECHO_LIT s_op_pm_h2
    ECHO_E   s_op_tr_PermIntro
    ECHO_LIT s_op_pm_h3

    ; Fetch home & current Y/m/d for examples
    lea rdi, [s_op_k_home_bytes]
    call adm_opt_str
    mov r12, rax
    call rt_time
    mov rbx, rax
    lea rdi, [s_op_fmt_Y]
    mov rsi, rbx
    xor edx, edx
    call rt_date
    mov r13, rax
    lea rdi, [s_op_fmt_m]
    mov rsi, rbx
    xor edx, edx
    call rt_date
    mov r14, rax
    lea rdi, [s_op_fmt_d]
    mov rsi, rbx
    xor edx, edx
    call rt_date
    mov r15, rax

    ECHO_LIT s_op_pm_dl1
    ECHO_E   s_op_tr_Structure
    cmp qword [g_is_apache], 0
    je .ex_noap
    ECHO_LIT s_op_pm_ap_s1
    ECHO_E   s_op_tr_Result
    ECHO_LIT s_op_pm_res1
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_op_slash
    jmp .ex_date
.ex_noap:
    ECHO_LIT s_op_pm_noap_s1
    ECHO_E   s_op_tr_Result
    ECHO_LIT s_op_pm_res1
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_op_pm_idx_sl
.ex_date:
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_op_slash
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_op_slash
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_op_pm_sample
    ECHO_E   s_op_tr_Structure
    cmp qword [g_is_apache], 0
    je .ex_noap2
    ECHO_LIT s_op_pm_ap_s2
    ECHO_E   s_op_tr_Result
    ECHO_LIT s_op_pm_res1
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_op_pm_ap_r2
    ECHO_LIT s_op_pm_ap_note1
    ECHO_E   s_op_tr_ApacheNote
    ECHO_LIT s_op_pm_ap_note2
    jmp .pm_form
.ex_noap2:
    ECHO_LIT s_op_pm_noap_s2
    ECHO_E   s_op_tr_Result
    ECHO_LIT s_op_pm_res1
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_op_pm_noap_r2

.pm_form:
    ECHO_LIT s_op_pm_f1
    ECHO_E   s_op_tr_UseTags
    ECHO_LIT s_op_pm_f2
    ECHO_E   s_op_tr_Structure
    ECHO_LIT s_op_pm_f3
    mov rdi, [rsp + 24]
    call adm_echo_esc
    ECHO_LIT s_op_pm_f4
    cmp qword [g_is_apache], 0
    je .cb_noap
    ECHO_E   s_op_tr_CatBaseAp
    jmp .cb_cont
.cb_noap:
    ECHO_E   s_op_tr_CatBaseNoAp
.cb_cont:
    ECHO_LIT s_op_pm_f5
    ECHO_E   s_op_tr_CatBase
    ECHO_LIT s_op_pm_f6
    mov rdi, [rsp + 32]
    call adm_echo_esc
    ECHO_LIT s_op_pm_f7
    ECHO_E   s_op_tr_UpdPermBtn
    ECHO_LIT s_op_pm_f8

    ; if ( $permalink_structure && !$usingpi && !$writable )
    mov rax, [rsp + 24]
    test rax, rax
    jz .pm_end
    cmp qword [rax + STR_LEN], 0
    je .pm_end
    cmp qword [rsp + 16], 0
    jne .pm_end
    cmp qword [rsp + 8], 0
    jne .pm_end

    ECHO_LIT s_op_pm_ht1
    ECHO_E   s_op_tr_HtNotWritable
    ECHO_LIT s_op_pm_ht2
    call wp_rewrite_mod_rewrite_rules
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_op_pm_ht3

.pm_end:
    ECHO_LIT s_op_pm_end
    call wp_admin_footer
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
