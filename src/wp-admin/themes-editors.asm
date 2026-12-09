; ============================================================================
; src/wp-admin/themes-editors.asm — WPASM 1.5.2 Themes, Editors, Plugins, Upload
; Ports (PATCHED):
;   - wp-admin/themes.php
;   - wp-admin/theme-editor.php
;   - wp-admin/templates.php
;   - wp-admin/plugins.php
;   - wp-admin/plugin-editor.php
;   - wp-admin/upload.php
; ============================================================================
default rel
%define WP_IMPL_A5_THEMES_EDITORS
%include "admin_internal.inc"

section .rodata

; --- Keys & constants ---
DEFSTR s_te_k_action,           "action"
DEFSTR s_te_k_activate,         "activate"
DEFSTR s_te_k_deactivate,       "deactivate"
DEFSTR s_te_k_activated,        "activated"
DEFSTR s_te_k_template,         "template"
DEFSTR s_te_k_stylesheet,       "stylesheet"
DEFSTR s_te_k_Template,         "Template"
DEFSTR s_te_k_Stylesheet,       "Stylesheet"
DEFSTR s_te_k_Title,            "Title"
DEFSTR s_te_k_Name,             "Name"
DEFSTR s_te_k_Version,          "Version"
DEFSTR s_te_k_Author,           "Author"
DEFSTR s_te_k_Description,      "Description"
DEFSTR s_te_k_ParentTheme,      "Parent Theme"
DEFSTR s_te_k_TplDir,           "Template Dir"
DEFSTR s_te_k_CssDir,           "Stylesheet Dir"
DEFSTR s_te_k_CssFiles,         "Stylesheet Files"
DEFSTR s_te_k_TplFiles,         "Template Files"
DEFSTR s_te_k_switch_theme,     "switch_theme"
DEFSTR s_te_k_file,             "file"
DEFSTR s_te_k_theme,            "theme"
DEFSTR s_te_k_a,                "a"
DEFSTR s_te_k_update,           "update"
DEFSTR s_te_k_newcontent,       "newcontent"
DEFSTR s_te_k_rec_edited,       "recently_edited"
DEFSTR s_te_k_plugin,           "plugin"
DEFSTR s_te_k_active_plugins,   "active_plugins"
DEFSTR s_te_k_submit,           "submit"
DEFSTR s_te_k_use_fu,           "use_fileupload"
DEFSTR s_te_k_fu_minlvl,        "fileupload_minlevel"
DEFSTR s_te_k_fu_types,         "fileupload_allowedtypes"
DEFSTR s_te_k_fu_path,          "fileupload_realpath"
DEFSTR s_te_k_fu_url,           "fileupload_url"
DEFSTR s_te_k_fu_maxk,          "fileupload_maxk"
DEFSTR s_te_k_img1,             "img1"
DEFSTR s_te_k_imgalt,           "imgalt"
DEFSTR s_te_k_img1_size,        "img1_size"
DEFSTR s_te_k_img1_type,        "img1_type"
DEFSTR s_te_k_imgdesc,          "imgdesc"
DEFSTR s_te_k_thumbsize,        "thumbsize"
DEFSTR s_te_k_thumbcust,        "imgthumbsizecustom"
DEFSTR s_te_k_name,             "name"
DEFSTR s_te_k_type,             "type"
DEFSTR s_te_k_tmp_name,         "tmp_name"
DEFSTR s_te_k_size,             "size"
DEFSTR s_te_k_none,             "none"
DEFSTR s_te_k_small,            "small"
DEFSTR s_te_k_large,            "large"
DEFSTR s_te_k_custom,           "custom"
DEFSTR s_te_k_image_sl,         "image/"
DEFSTR s_te_k_wpconfig,         "wp-config.php"
DEFSTR s_te_k_tmp_up_pfx,       "/tmp/wp_up_"

DEFSTR s_te_themes_php,         "themes.php"
DEFSTR s_te_edit_php,           "edit.php"
DEFSTR s_te_plugins_php,        "plugins.php"
DEFSTR s_te_index_php,          "index.php"
DEFSTR s_te_htaccess,           ".htaccess"
DEFSTR s_te_myhacks,            "my-hacks.php"
DEFSTR s_te_wplayout,           "wp-layout.css"
DEFSTR s_te_wpcomm,             "wp-comments.php"
DEFSTR s_te_wpcommpop,          "wp-comments-popup.php"
DEFSTR s_te_plugins_dir,        "wp-content/plugins/"
DEFSTR s_te_themes_dir,         "wp-content/themes/"
DEFSTR s_te_dot_css,            ".css"
DEFSTR s_te_dot_php,            ".php"
DEFSTR s_te_opt_misc,           "options-misc.php"
DEFSTR s_te_loc_th_act,         "themes.php?activated=true"
DEFSTR s_te_loc_pl_act,         "plugins.php?activate=true"
DEFSTR s_te_loc_pl_deact,       "plugins.php?deactivate=true"
DEFSTR s_te_loc_te_pfx,         "theme-editor.php?file="
DEFSTR s_te_loc_te_th,          "&theme="
DEFSTR s_te_loc_te_a,           "&a=te"
DEFSTR s_te_loc_tpl_pfx,        "templates.php?file="
DEFSTR s_te_loc_pe_pfx,         "plugin-editor.php?file="
DEFSTR s_te_space,              " "
DEFSTR s_te_slash,              "/"
DEFSTR s_te_dot,                "."
DEFSTR s_te_underscore,         "_"
DEFSTR s_te_comma_sp,           ", "
DEFSTR s_te_empty,              ""
DEFSTR s_te_sel_attr,           " selected='selected'"
DEFSTR s_te_cls_alt,            'class="alternate"'
DEFSTR s_te_cls_alt_act,        'class="alternate active"'
DEFSTR s_te_cls_act,            'class="active"'

; KSES tag names for plugin description
DEFSTR s_te_tag_a,              "a"
DEFSTR s_te_tag_href,           "href"
DEFSTR s_te_tag_title,          "title"
DEFSTR s_te_tag_abbr,           "abbr"
DEFSTR s_te_tag_acronym,        "acronym"
DEFSTR s_te_tag_code,           "code"
DEFSTR s_te_tag_em,             "em"
DEFSTR s_te_tag_strong,         "strong"

; --- Translatable strings ---
DEFSTR s_te_tr_NoPermSwitch,    "You do not have sufficient permissions to switch themes."
DEFSTR s_te_tr_InvalidTheme,    "Invalid theme."
DEFSTR s_te_tr_ManageThemes,    "Manage Themes"
DEFSTR s_te_tr_BrokenRevert,    "The active theme is broken.  Reverting to the default theme."
DEFSTR s_te_tr_NewThemeAct,     "New theme activated"
DEFSTR s_te_tr_CurrTheme,       "Current Theme"
DEFSTR s_te_tr_ThemeByFmt,      "%1$s %2$s by %3$s"
DEFSTR s_te_tr_ChildDescFmt,    "The active theme is <strong>%1$s</strong>.  The template files are located in <code>%2$s</code>.  The stylesheet files are located in <code>%3$s</code>.  <strong>%4$s</strong> uses templates from <strong>%5$s</strong>.  Changes made to the templates will affect both themes."
DEFSTR s_te_tr_ThemeDescFmt,    "The active theme is <strong>%1$s</strong>.  The template files are located in <code>%2$s</code>.  The stylesheet files are located in <code>%3$s</code>."
DEFSTR s_te_tr_ThemesAvail,     "Themes Available"
DEFSTR s_te_tr_Name,            "Name"
DEFSTR s_te_tr_Author,          "Author"
DEFSTR s_te_tr_Description,     "Description"
DEFSTR s_te_tr_ActiveTheme,     "Active Theme"
DEFSTR s_te_tr_SelectTitle,     "Select this theme"
DEFSTR s_te_tr_Select,          "Select"
DEFSTR s_te_tr_BrokenThemes,    "Broken Themes"
DEFSTR s_te_tr_BrokenDesc,      "The following themes are installed but incomplete.  Themes must have a stylesheet and a template."
DEFSTR s_te_tr_GetMoreTh,       "Get More Themes"
DEFSTR s_te_tr_GetMoreThP,      'You can find additional themes for your site in the <a href="http://wordpress.org/extend/themes/">WPASM theme directory</a>. To install a theme you generally just need to upload the theme folder into your <code>wp-content/themes</code> directory. Once a theme is uploaded, you may activate it here.'

DEFSTR s_te_tr_EditThemes,      "Edit Themes"
DEFSTR s_te_tr_ThemeNoExist,    "The requested theme does not exist."
DEFSTR s_te_tr_NoPermEditTpl,   "<p>You have do not have sufficient permissions to edit templates for this blog.</p>"
DEFSTR s_te_tr_NoPermEditTh,    "<p>You have do not have sufficient permissions to edit themes for this blog.</p>"
DEFSTR s_te_tr_NoPermEditPl,    "<p>You have do not have sufficient permissions to edit plugins for this blog.</p>"
DEFSTR s_te_tr_FileEdited,      "File edited successfully."
DEFSTR s_te_tr_SelThemeEdit,    "Select theme to edit:"
DEFSTR s_te_tr_EditingCode,     "Editing <code>%s</code>"
DEFSTR s_te_tr_BrowsingCode,    "Browsing <code>%s</code>"
DEFSTR s_te_tr_EditingStrong,   "Editing <strong>%s</strong>"
DEFSTR s_te_tr_BrowsingStrong,  "Browsing <strong>%s</strong>"
DEFSTR s_te_tr_ThemeFilesFmt,   "<strong>'%s'</strong> theme files"
DEFSTR s_te_tr_UpdateFile,      "Update File"
DEFSTR s_te_tr_IfWritable,      "If this file was writable you could edit it."
DEFSTR s_te_tr_NoSuchFile,      "Oops, no such file exists! Double check the name and try again, merci."

DEFSTR s_te_tr_TplEditing,      "Template &amp; File Editing"
DEFSTR s_te_tr_NoConfig,        "<p>The config file cannot be edited or viewed through the web interface. Sorry!</p>"
DEFSTR s_te_tr_Recent,          "Recent"
DEFSTR s_te_tr_Common,          "Common"
DEFSTR s_te_tr_OtherFiles,      "Other Files"
DEFSTR s_te_tr_OtherFilesP,     'To edit a file, type its name here. You can edit any file <a href="http://codex.wordpress.org/Changing_File_Permissions" title="Read more about making files writable">writable by the server</a>, e.g. CHMOD 666.'
DEFSTR s_te_tr_EditFileBtn,     "Edit file &raquo;"
DEFSTR s_te_tr_EditorNote,      "Note: of course, you can also edit the files/templates in your text editor of choice and upload them. This online editor is only meant to be used when you don&#8217;t have access to a text editor or FTP client."

DEFSTR s_te_tr_NoPermPlugins,   "You do not have sufficient permissions to manage plugins."
DEFSTR s_te_tr_InvalidPlugin,   "Invalid plugin."
DEFSTR s_te_tr_ManagePlugins,   "Manage Plugins"
DEFSTR s_te_tr_PlActivated,     "Plugin <strong>activated</strong>."
DEFSTR s_te_tr_PlDeactivated,   "Plugin <strong>deactivated</strong>."
DEFSTR s_te_tr_PlMgmt,          "Plugin Management"
DEFSTR s_te_tr_PlMgmtP,         "Plugins are files you usually download separately from WPASM that add functionality. To install a plugin you generally just need to put the plugin file into your <code>wp-content/plugins</code> directory. Once a plugin is installed, you may activate it or deactivate it here. If something goes wrong with a plugin and you can&#8217;t use WPASM, delete that plugin from the <code>wp-content/plugins</code> directory and it will be automatically deactivated."
DEFSTR s_te_tr_NoPlugins,       "<p>Couldn't open plugins directory or there are no plugins available.</p>"
DEFSTR s_te_tr_Plugin,          "Plugin"
DEFSTR s_te_tr_Version,         "Version"
DEFSTR s_te_tr_Action,          "Action"
DEFSTR s_te_tr_DeactTitle,      "Deactivate this plugin"
DEFSTR s_te_tr_Deactivate,      "Deactivate"
DEFSTR s_te_tr_ActTitle,        "Activate this plugin"
DEFSTR s_te_tr_Activate,        "Activate"
DEFSTR s_te_tr_GetMorePl,       "Get More Plugins"
DEFSTR s_te_tr_GetMorePlP,      'You can find additional plugins for your site in the <a href="http://wordpress.org/extend/plugins/">WPASM plugin directory</a>. To install a plugin you generally just need to upload the plugin file into your <code>wp-content/plugins</code> directory. Once a plugin is uploaded, you may activate it here.'
DEFSTR s_te_tr_EditPlugins,     "Edit Plugins"
DEFSTR s_te_tr_PluginFiles,     "Plugin files"

DEFSTR s_te_tr_UploadTitle,     "Upload Image or File"
DEFSTR s_te_tr_CheatUp,         "Cheatin' uh ?"
DEFSTR s_te_tr_AdminDisabled,   "The admin disabled this function"
DEFSTR s_te_tr_NotAllowedUp,    "You are not allowed to upload files"
DEFSTR s_te_tr_NotWritableFmt,  "It doesn't look like you can use the file upload feature at this time because the directory you have specified (<code>%s</code>) doesn't appear to be writable by WPASM. Check the permissions on the directory and for typos."
DEFSTR s_te_tr_CanUploadFmt,    'You can upload files with the extension %1$s as long as they are no larger than %2$s <abbr title="Kilobytes">KB</abbr>. If you&#8217;re an admin you can configure these values under <a href="%3$s">options</a>.'
DEFSTR s_te_tr_FileColon,       "File:"
DEFSTR s_te_tr_DescColon,       "Description:"
DEFSTR s_te_tr_CreateThumb,     "Create a thumbnail?"
DEFSTR s_te_tr_NoThanks,        "No thanks"
DEFSTR s_te_tr_SmallThumb,      "Small (200px largest side)"
DEFSTR s_te_tr_LargeThumb,      "Large (400px largest side)"
DEFSTR s_te_tr_CustomSize,      "Custom size"
DEFSTR s_te_tr_PxSide,          "px (largest side)"
DEFSTR s_te_tr_UploadBtn,       "Upload File"
DEFSTR s_te_tr_ExceedsMax,      "File exceeds maximum allowed upload size."
DEFSTR s_te_tr_TypeNotAllowFmt, "File %1$s of type %2$s is not allowed."
DEFSTR s_te_tr_DirNoExist,      "Upload directory does not exist."
DEFSTR s_te_tr_InvalidSrc,      "Invalid source file."
DEFSTR s_te_tr_InvalidUp,       "Invalid uploaded file."
DEFSTR s_te_tr_CouldNotUpFmt,   "Couldn't upload your file to %s."
DEFSTR s_te_tr_DupExistsFmt,    "The filename '%s' already exists!"
DEFSTR s_te_tr_DupMovedFmt,     "Filename '%1$s' moved to '%2$s'"
DEFSTR s_te_tr_ConfirmRename,   "Confirm or rename:"
DEFSTR s_te_tr_AltName,         "Alternate name:"
DEFSTR s_te_tr_Rename,          "Rename"
DEFSTR s_te_tr_FileUploaded,    "File uploaded!"
DEFSTR s_te_tr_UpSuccessFmt,    "Your file <code>%s</code> was uploaded successfully!"
DEFSTR s_te_tr_CodeDisplay,     "Here&#8217;s the code to display it:"
DEFSTR s_te_tr_ImgDetails,      "Image Details"
DEFSTR s_te_tr_NameColon,       "Name:"
DEFSTR s_te_tr_SizeColon,       "Size:"
DEFSTR s_te_tr_KBAbbr,          '<abbr title="Kilobyte">KB</abbr>'
DEFSTR s_te_tr_TypeColon,       "Type:"
DEFSTR s_te_tr_UpAnother,       "Upload another"

; --- HTML fragments: themes.php ---
DEFSTR s_th_upd1,               '<div class="updated"><p>'
DEFSTR s_th_upd2,               '</p></div>', 10
DEFSTR s_th_wrap1,              10, 10, '<div class="wrap">', 10, '<h2>'
DEFSTR s_th_cur1,               '</h2>', 10, '<div id="currenttheme">', 10, '<h3>'
DEFSTR s_th_cur2,               '</h3>', 10, '<p>'
DEFSTR s_th_cur3,               '</p>', 10
DEFSTR s_th_p_open,             9, '<p>'
DEFSTR s_th_p_close,            '</p>', 10
DEFSTR s_th_cur_end,            '</div>', 10, 10, '<h2>'
DEFSTR s_th_tbl1,               '</h2>', 10, '<table width="100%" cellpadding="3" cellspacing="3">', 10, 9, '<tr>', 10, 9, 9, '<th>'
DEFSTR s_th_th_mid,             '</th>', 10, 9, 9, '<th>'
DEFSTR s_th_tbl2,               '</th>', 10, 9, 9, '<th></th>', 10, 9, '</tr>', 10
DEFSTR s_th_tr_open,            10, '	  <tr '
DEFSTR s_th_tr_gt,              '>'
DEFSTR s_th_td_st1,             '<td><strong>'
DEFSTR s_th_td_st2,             '</strong></td>'
DEFSTR s_th_td1,                '<td>'
DEFSTR s_th_td2,                '</td>'
DEFSTR s_th_row_mid1,           10, '	     <td class="auth">'
DEFSTR s_th_row_mid2,           '</td>', 10, '	     <td class="desc">'
DEFSTR s_th_row_mid3,           '</td>', 10, '	     <td class="togl">'
DEFSTR s_th_row_end,            '</td>', 10, '	  </tr>'
DEFSTR s_th_act_st1,            '<strong>'
DEFSTR s_th_act_st2,            '</strong>'
DEFSTR s_th_act_a1,             "<a href='themes.php?action=activate&amp;template="
DEFSTR s_th_act_a2,             "&amp;stylesheet="
DEFSTR s_th_act_a3,             "' title='"
DEFSTR s_th_act_a4,             "' class='edit'>"
DEFSTR s_th_act_a5,             '</a>'
DEFSTR s_th_tbl_end,            10, '</table>', 10, 10
DEFSTR s_pl_tbl_end,            10, '</table>', 10
DEFSTR s_te_space_nl,           ' ', 10
DEFSTR s_th_h2_end,             '</h2>', 10
DEFSTR s_th_brk1,               10, '<h2>'
DEFSTR s_th_brk2,               '</h2>', 10, '<p>'
DEFSTR s_th_brk3,               '</p>', 10, 10, '<table width="100%" cellpadding="3" cellspacing="3">', 10, 9, '<tr>', 10, 9, 9, '<th>'
DEFSTR s_th_brk4,               '</th>', 10, 9, '</tr>', 10
DEFSTR s_th_brk_r1,             10, '	     <td>'
DEFSTR s_th_brk_r2,             '</td>', 10, '	     <td>'
DEFSTR s_th_brk_r3,             '</td>', 10, '	  </tr>'
DEFSTR s_th_more1,              10, '<h2>'
DEFSTR s_th_more2,              '</h2>', 10, '<p>'
DEFSTR s_th_more3,              '</p>', 10, 10, '</div>', 10, 10

; --- HTML fragments: theme-editor.php / templates.php / plugin-editor.php ---
DEFSTR s_ed_upd1,               ' <div class="updated"><p>'
DEFSTR s_ed_upd2,               '</p></div>', 10
DEFSTR s_ed_sel1,               ' <div class="wrap">', 10, '  <form name="theme" action="theme-editor.php" method="post"> ', 10, 9, 9
DEFSTR s_ed_sel2,               9, 9, '<select name="theme" id="theme">', 10, 9
DEFSTR s_ed_opt1,               10, 9, '<option value="'
DEFSTR s_ed_opt2,               '" '
DEFSTR s_ed_opt3,               '>'
DEFSTR s_ed_opt4,               '</option>'
DEFSTR s_ed_sel3,               ' </select>', 10, ' <input type="submit" name="Submit" value="'
DEFSTR s_ed_sel4,               ' &raquo;" />', 10, ' </form>', 10, ' </div>', 10, 10
DEFSTR s_ed_wrap1,              ' <div class="wrap"> ', 10, '  <h2>'
DEFSTR s_ed_tpl_wrap1,          ' <div class="wrap"> ', 10, '<h2>'
DEFSTR s_ed_h2_c,               '</h2>', 9, '<div id="templateside">', 10, '  <h3>'
DEFSTR s_ed_pe_h2_c,            '</h2>', 9, '<div id="templateside">', 10, '<h3>'
DEFSTR s_ed_tpl_h2_c,           '</h2><div id="templateside">', 10
DEFSTR s_ed_h3_c,               '</h3>', 10, 10
DEFSTR s_ed_tpl_h3_c,           '</h3>', 10
DEFSTR s_ed_ul_o,               '  <ul>', 10
DEFSTR s_ed_tpl_ul_o,           9, '  <ul>', 10
DEFSTR s_ed_ul_c,               '  </ul>', 10
DEFSTR s_ed_tpl_ul_c,           9, '   </ul>', 10, '</div>', 10
DEFSTR s_ed_ol_o,               '<ol>'
DEFSTR s_ed_ol_c,               '</ol>'
DEFSTR s_ed_te_li1,             9, 9, ' <li><a href="theme-editor.php?file='
DEFSTR s_ed_te_li2,             '&amp;theme='
DEFSTR s_ed_te_li3,             '">'
DEFSTR s_ed_te_li4,             '</a></li>', 10
DEFSTR s_ed_tpl_rec1,           "<li><a href='templates.php?file="
DEFSTR s_ed_tpl_rec2,           "'>"
DEFSTR s_ed_tpl_rec3,           '</a></li>'
DEFSTR s_ed_tpl_com1,           9, ' ', 9, '  <li><a href="templates.php?file='
DEFSTR s_ed_tpl_com2,           '">'
DEFSTR s_ed_tpl_com3,           '</a></li>', 10
DEFSTR s_ed_pe_li1,             9, 9, ' <li><a href="plugin-editor.php?file='
DEFSTR s_ed_side_c,             '</div> ', 10, 9, ' ', 10
DEFSTR s_ed_pe_side_c,          '</div>', 10, 9, ' ', 10
DEFSTR s_ed_f_te1,              '  <form name="template" id="template" action="theme-editor.php" method="post">', 10, 9, 9, ' <div><textarea cols="70" rows="25" name="newcontent" id="newcontent" tabindex="1">'
DEFSTR s_ed_f_tpl1,             '  <form name="template" id="template" action="templates.php" method="post"> ', 10, '     <div><textarea cols="70" rows="25" name="newcontent" id=', 39, 'newcontent', 39, ' tabindex="1">'
DEFSTR s_ed_f_pe1,              '  <form name="template" id="template" action="plugin-editor.php" method="post">', 10, 9, 9, ' <div><textarea cols="70" rows="25" name="newcontent" id="newcontent" tabindex="1">'
DEFSTR s_ed_f_mid1,             '</textarea> ', 10, '     <input type="hidden" name="action" value="update" /> ', 10, '     <input type="hidden" name="file" value="'
DEFSTR s_ed_f_mid_th,           '" /> ', 10, '     <input type="hidden" name="theme" value="'
DEFSTR s_ed_f_mid2,             '" />', 10, 9, 9, ' </div>', 10
DEFSTR s_ed_pe_mid2,            '" /> ', 10, 9, 9, '</div>', 10
DEFSTR s_ed_tpl_mid2,           '" /> ', 10, '</div>', 10
DEFSTR s_ed_sub1,               '     <p class="submit">', 10, "<input type='submit' name='submit' value='", 9
DEFSTR s_ed_sub2,               " &raquo;' tabindex='2' /></p>", 10
DEFSTR s_ed_nowr1,              '<p><em>'
DEFSTR s_ed_nowr2,              '</em></p>', 10
DEFSTR s_ed_f_end,              '   </form> ', 10
DEFSTR s_ed_err1,               '<div class="error"><p>'
DEFSTR s_ed_err2,               '</p></div>'
DEFSTR s_ed_wrap_c,             '   ', 10, '</div> ', 10
DEFSTR s_ed_tpl_wrap_c,         '  </div>', 10
DEFSTR s_ed_tpl_err_divc,       '</div>', 10
DEFSTR s_ed_tpl_other1,         '<div class="wrap">', 10, '<h2>'
DEFSTR s_ed_tpl_other2,         '</h2>', 10, 10, '  <p>'
DEFSTR s_ed_tpl_other3,         '</p> ', 10, '  <form name="file" action="templates.php" method="get"> ', 10, '    <input type="text" name="file" /> ', 10, '    <input type="submit" name="submit"  value="'
DEFSTR s_ed_tpl_other4,         '" /> ', 10, '  </form> ', 10, 10, '  <p>'
DEFSTR s_ed_tpl_other5,         '</p>', 10, '</div> ', 10
DEFSTR s_ed_h3_o,               '<h3>'

; --- HTML fragments: plugins.php ---
DEFSTR s_pl_upd1,               10, '<div class="updated"><p>'
DEFSTR s_pl_upd2,               '</p>', 10, '</div>'
DEFSTR s_pl_wrap1,              10, 10, '<div class="wrap">', 10, '<h2>'
DEFSTR s_pl_wrap2,              '</h2>', 10, '<p>'
DEFSTR s_pl_wrap3,              '</p>', 10
DEFSTR s_pl_tbl1,               '<table width="100%" cellpadding="3" cellspacing="3">', 10, 9, '<tr>', 10, 9, 9, '<th>'
DEFSTR s_pl_tbl2,               '</th>', 10, 9, '</tr>', 10
DEFSTR s_pl_r1,                 10, 9, '<tr '
DEFSTR s_pl_r2,                 '>', 10, 9, 9, '<td class="name">'
DEFSTR s_pl_r3,                 '</td>', 10, 9, 9, '<td class="vers">'
DEFSTR s_pl_r4,                 '</td>', 10, 9, 9, '<td class="auth">'
DEFSTR s_pl_r5,                 '</td>', 10, 9, 9, '<td class="desc">'
DEFSTR s_pl_r6,                 '</td>', 10, 9, 9, '<td class="togl">'
DEFSTR s_pl_r7,                 '</td>', 10, 9, '</tr>'
DEFSTR s_pl_deact1,             "<a href='plugins.php?action=deactivate&amp;plugin="
DEFSTR s_pl_deact2,             "' title='"
DEFSTR s_pl_deact3,             "' class='delete'>"
DEFSTR s_pl_act1,               "<a href='plugins.php?action=activate&amp;plugin="
DEFSTR s_pl_act3,               "' class='edit'>"

; --- HTML fragments: upload.php ---
DEFSTR s_up_wrap1,              10, '<div class="wrap">', 10, 10
DEFSTR s_up_p1,                 '<p>'
DEFSTR s_up_p2,                 '</p>', 10
DEFSTR s_up_code1,              '<code>'
DEFSTR s_up_code2,              '</code>'
DEFSTR s_up_f1,                 '    <form action="upload.php" method="post" enctype="multipart/form-data">', 10, '    <p>', 10, '      <label for="img1">'
DEFSTR s_up_f2,                 '</label>', 10, '      <br />', 10, 9, '<input type="hidden" name="MAX_FILE_SIZE" value="'
DEFSTR s_up_f3,                 '" />', 10, '    <input type="file" name="img1" id="img1" size="35" class="uploadform" /></p>', 10, '    <p>', 10, '    <label for="imgdesc">'
DEFSTR s_up_f4,                 '</label><br />', 10, '    <input type="text" name="imgdesc" id="imgdesc" size="30" class="uploadform" />', 10, '    </p>', 10, 9, 10, '    <p>'
DEFSTR s_up_f5,                 '</p>', 10, '    <p>', 10, '    <label for="thumbsize_no">', 10, '    <input type="radio" name="thumbsize" value="none" checked="checked" id="thumbsize_no" />', 10, '    '
DEFSTR s_up_f6,                 '</label>', 10, '    <br />', 10, '        <label for="thumbsize_small">', 10, '<input type="radio" name="thumbsize" value="small" id="thumbsize_small" />', 10
DEFSTR s_up_f7,                 '</label>', 10, '        <br />', 10, '        <label for="thumbsize_large">', 10, '<input type="radio" name="thumbsize" value="large" id="thumbsize_large" />', 10
DEFSTR s_up_f8,                 '</label>', 10, '        <br />', 10, '        <label for="thumbsize_custom">', 10, '        <input type="radio" name="thumbsize" value="custom" id="thumbsize_custom" />', 10
DEFSTR s_up_f9,                 '</label>', 10, '      : ', 10, '      <input type="text" name="imgthumbsizecustom" size="4" />', 10, '    '
DEFSTR s_up_f10,                '    </p>', 10, 9, '<p><input type="submit" name="submit" value="'
DEFSTR s_up_f11,                '" /></p>', 10, '    </form>', 10, '</div>'
DEFSTR s_up_dup1,               '    <p><strong></strong></p>', 10, '    <p><b><em>'
DEFSTR s_up_dup2,               '</em></b></p>', 10, '    <p> '
DEFSTR s_up_dup3,               '</p>', 10, '    <p>'
DEFSTR s_up_dup4,               '</p>', 10, '    <form action="upload.php" method="post" enctype="multipart/form-data">', 10, '    <input type="hidden" name="MAX_FILE_SIZE" value="'
DEFSTR s_up_dup5,               '" />', 10, '    <input type="hidden" name="img1_type" value="'
DEFSTR s_up_dup6,               '" />', 10, '    <input type="hidden" name="img1_name" value="'
DEFSTR s_up_dup7,               '" />', 10, '    <input type="hidden" name="img1_size" value="'
DEFSTR s_up_dup8,               '" />', 10, '    <input type="hidden" name="img1" value="'
DEFSTR s_up_dup9,               '" />', 10, '    <input type="hidden" name="thumbsize" value="'
DEFSTR s_up_dup10,              '" />', 10, '    <input type="hidden" name="imgthumbsizecustom" value="'
DEFSTR s_up_dup11,              '" />', 10, '    '
DEFSTR s_up_dup12,              '<br /><input type="text" name="imgalt" size="30" class="uploadform" value="'
DEFSTR s_up_dup13,              '" /><br />', 10, '    <br />', 10, '    '
DEFSTR s_up_dup14,              '<br /><input type="text" name="imgdesc" size="30" class="uploadform" value="'
DEFSTR s_up_dup15,              '" />', 10, '    <br />', 10, '    <input type="submit" name="submit" value="'
DEFSTR s_up_dup16,              '" class="search" />', 10, '    </form>', 10, '</div>', 10
DEFSTR s_up_img1,               "<img src='"
DEFSTR s_up_img2,               "' alt='"
DEFSTR s_up_img3,               "' />"
DEFSTR s_up_lnk1,               "<a href='"
DEFSTR s_up_lnk2,               "' title='"
DEFSTR s_up_lnk3,               "'>"
DEFSTR s_up_lnk4,               "</a>"
DEFSTR s_up_ok1,                10, '<h3>'
DEFSTR s_up_ok2,                '</h3>', 10, '<p>'
DEFSTR s_up_ok3,                '</p>', 10, '<p>'
DEFSTR s_up_ok4,                '</p>', 10, '<p><code>'
DEFSTR s_up_ok5,                '</code>', 10, '</p>', 10, '<p><strong>'
DEFSTR s_up_ok6,                '</strong>: <br />', 10
DEFSTR s_up_ok7,                10, '<br />', 10
DEFSTR s_up_ok8,                ' '
DEFSTR s_up_ok9,                '<br />', 10
DEFSTR s_up_ok10,               10, '</p>', 10, '</div>', 10, '<p><a href="upload.php">'
DEFSTR s_up_ok11,               '</a></p>', 10

section .text

; ============================================================================
; Internal helper: _te_is_regular_file(Str* path) -> int64_t (1 if regular file)
; ============================================================================
_te_is_regular_file:
    push rbx
    sub rsp, 160                ; 144-byte stat buf + alignment
    test rdi, rdi
    jz .not_file
    cmp qword [rdi + STR_LEN], 0
    je .not_file
    mov rdi, [rdi + STR_PTR]
    lea rsi, [rsp]
    call sys_stat
    test rax, rax
    jnz .not_file
    mov eax, [rsp + STAT_ST_MODE]
    and eax, S_IFMT
    cmp eax, S_IFREG
    jne .not_file
    mov eax, 1
    add rsp, 160
    pop rbx
    ret
.not_file:
    xor eax, eax
    add rsp, 160
    pop rbx
    ret

; ============================================================================
; Internal helper: _te_sanitize_filename(Str* name) -> Str*
; Mirrors: preg_replace('/[^a-z0-9_.]/i', '', basename($name))
; ============================================================================
_te_sanitize_filename:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8

    test rdi, rdi
    jz .sf_empty
    call str_basename
    mov rbx, rax
    test rbx, rbx
    jz .sf_empty
    mov r12, [rbx + STR_LEN]
    test r12, r12
    jz .sf_empty

    mov rdi, r12
    add rdi, 16
    call adm_new_buf
    mov r13, rax
    mov r14, [rbx + STR_PTR]
    xor ecx, ecx
.sf_loop:
    cmp rcx, r12
    jge .sf_done
    movzx eax, byte [r14 + rcx]
    cmp al, 'a'
    jb .c_AZ
    cmp al, 'z'
    jbe .sf_keep
.c_AZ:
    cmp al, 'A'
    jb .c_09
    cmp al, 'Z'
    jbe .sf_keep
.c_09:
    cmp al, '0'
    jb .c_sym
    cmp al, '9'
    jbe .sf_keep
.c_sym:
    cmp al, '_'
    je .sf_keep
    cmp al, '.'
    je .sf_keep
    jmp .sf_next
.sf_keep:
    push rcx
    mov rdi, r13
    movzx esi, al
    call buf_append_byte
    pop rcx
.sf_next:
    inc rcx
    jmp .sf_loop
.sf_done:
    mov rdi, r13
    call buf_to_str
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.sf_empty:
    call str_empty
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper: _te_file_ext(Str* filename) -> Str* (lowercase ext without dot)
; ============================================================================
_te_file_ext:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    test rbx, rbx
    jz .fe_empty
    mov rdi, rbx
    lea rsi, [s_te_dot]
    call str_rpos
    cmp rax, 0
    jl .fe_empty
    inc rax
    mov r12, [rbx + STR_LEN]
    sub r12, rax
    jle .fe_empty
    mov rdi, rbx
    mov rsi, rax
    mov rdx, r12
    mov ecx, 1
    call str_substr
    mov rdi, rax
    call str_tolower
    add rsp, 8
    pop r12
    pop rbx
    ret
.fe_empty:
    call str_empty
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper: _te_move_uploaded(Str* src, Str* dst) -> int64_t (1 ok, 0 err)
; Tries sys_rename; falls back to read+write+unlink; chmod 0644
; ============================================================================
_te_move_uploaded:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; src Str*
    mov r12, rsi                ; dst Str*

    mov rdi, [rbx + STR_PTR]
    mov rsi, [r12 + STR_PTR]
    call sys_rename
    test rax, rax
    jz .mu_chmod

    ; Cross-device fallback: read + write + unlink
    mov rdi, [rbx + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .mu_fail
    mov r13, rax
    mov rdi, [r12 + STR_PTR]
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    call sys_write_file_all
    test rax, rax
    jnz .mu_fail
    mov rdi, [rbx + STR_PTR]
    call sys_unlink

.mu_chmod:
    mov rdi, [r12 + STR_PTR]
    mov esi, 0o644
    call sys_chmod
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret
.mu_fail:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper: _te_echo_kb2(int64_t bytes) — prints round(bytes/1024, 2)
; ============================================================================
_te_echo_kb2:
    push rbx
    push r12
    sub rsp, 8
    ; scaled = (bytes * 100 + 512) / 1024
    mov rax, rdi
    imul rax, 100
    add rax, 512
    shr rax, 10
    mov rbx, rax
    ; whole = scaled / 100, frac = scaled % 100
    xor edx, edx
    mov rcx, 100
    div rcx
    mov r12, rdx                ; frac (0..99)
    mov rdi, rax
    call adm_echo_int
    test r12, r12
    jz .kb_done
    ECHO_LIT s_te_dot
    ; Trim trailing 0 if frac % 10 == 0
    mov rax, r12
    xor edx, edx
    mov rcx, 10
    div rcx
    test rdx, rdx
    jz .kb_one_digit
    cmp r12, 10
    jge .kb_two
    mov rdi, 0
    call adm_echo_int
.kb_two:
    mov rdi, r12
    call adm_echo_int
    jmp .kb_done
.kb_one_digit:
    mov rdi, rax
    call adm_echo_int
.kb_done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helper: _te_build_plugin_kses_tags(void) -> PhpArray*
; Builds allowed tags for plugin description: a(href,title), abbr(title),
; acronym(title), code, em, strong
; ============================================================================
_te_build_plugin_kses_tags:
    push rbx
    push r12
    push r13
    call arr_new
    mov rbx, rax

    ; a => array('href'=>array(), 'title'=>array())
    call arr_new
    mov r12, rax
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, r12
    lea rsi, [s_te_tag_href]
    mov rdx, rax
    call arr_set_str
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, r12
    lea rsi, [s_te_tag_title]
    mov rdx, rax
    call arr_set_str
    mov rdi, r12
    call zval_array
    mov rdi, rbx
    lea rsi, [s_te_tag_a]
    mov rdx, rax
    call arr_set_str

    ; abbr => array('title'=>array())
    call arr_new
    mov r12, rax
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, r12
    lea rsi, [s_te_tag_title]
    mov rdx, rax
    call arr_set_str
    mov rdi, r12
    call zval_array
    mov rdi, rbx
    lea rsi, [s_te_tag_abbr]
    mov rdx, rax
    call arr_set_str

    ; acronym => array('title'=>array())
    call arr_new
    mov r12, rax
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, r12
    lea rsi, [s_te_tag_title]
    mov rdx, rax
    call arr_set_str
    mov rdi, r12
    call zval_array
    mov rdi, rbx
    lea rsi, [s_te_tag_acronym]
    mov rdx, rax
    call arr_set_str

    ; code, em, strong => array()
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_te_tag_code]
    mov rdx, rax
    call arr_set_str

    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_te_tag_em]
    mov rdx, rax
    call arr_set_str

    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, rbx
    lea rsi, [s_te_tag_strong]
    mov rdx, rax
    call arr_set_str

    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/themes.php:1
; void wp_admin_themes_handler(void) — PATCHED level>=8 + CSRF + theme validation
; ============================================================================
global wp_admin_themes_handler
wp_admin_themes_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104
    ; [rsp+0]  = themes PhpArray*
    ; [rsp+8]  = current_theme Str*
    ; [rsp+16] = current_template Str*
    ; [rsp+24] = current_stylesheet Str*
    ; [rsp+32] = iter
    ; [rsp+40] = key zval
    ; [rsp+48] = val zval
    ; [rsp+56] = style flag (0=none, 1=alternate)
    ; [rsp+64] = req_template
    ; [rsp+72] = req_stylesheet
    ; [rsp+80] = cur_theme_arr

    call wp_admin_boot

    ; Check isset($_GET['action'])
    mov rdi, [g_GET]
    lea rsi, [s_te_k_action_bytes]
    call adm_arr_isset
    test rax, rax
    jz .render_page

    call check_admin_referer
    cmp qword [g_user_level], 8
    jge .act_lvl_ok
    lea rdi, [s_te_tr_NoPermSwitch]
    call adm_die_tr

.act_lvl_ok:
    lea rdi, [s_te_k_action_bytes]
    call adm_get_str
    mov rdi, rax
    lea rsi, [s_te_k_activate]
    call str_eq
    test rax, rax
    jz .render_page

    lea rdi, [s_te_k_template_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 64], rax

    lea rdi, [s_te_k_stylesheet_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov [rsp + 72], rax

    call get_themes
    mov r12, rax
    xor r13d, r13d              ; valid_theme = 0
    test r12, r12
    jz .chk_valid_th

    mov rdi, r12
    call arr_iter_reset
.val_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .chk_valid_th

    mov r14, [rax + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_te_k_Template_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, [rsp + 64]
    call str_eq
    test rax, rax
    jz .val_loop

    mov rdi, r14
    lea rsi, [s_te_k_Stylesheet_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, [rsp + 72]
    call str_eq
    test rax, rax
    jz .val_loop
    mov r13d, 1

.chk_valid_th:
    test r13, r13
    jnz .do_activate
    lea rdi, [s_te_tr_InvalidTheme]
    call adm_die_tr

.do_activate:
    lea rdi, [s_te_k_template]
    mov rsi, [rsp + 64]
    call update_option_str
    lea rdi, [s_te_k_stylesheet]
    mov rsi, [rsp + 72]
    call update_option_str

    call get_current_theme
    mov rdi, rax
    call zval_str
    mov rsi, rax
    lea rdi, [s_te_k_switch_theme]
    xor edx, edx
    call do_action

    lea rdi, [s_te_loc_th_act]
    call adm_header_loc
    jmp .ret

.render_page:
    lea rdi, [s_te_tr_ManageThemes]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_te_themes_php]
    mov [g_parent_file], rax
    call wp_admin_header

    call validate_current_theme
    test rax, rax
    jnz .chk_act_banner
    ECHO_LIT s_th_upd1
    ECHO_E   s_te_tr_BrokenRevert
    ECHO_LIT s_th_upd2
    jmp .after_banner
.chk_act_banner:
    ; reference/wp-patched/wp-admin/themes.php:39 checks isset($activated) (not $_GET['activated']),
    ; which is always false under register_globals=Off.
    jmp .after_banner

.after_banner:
    call get_themes
    mov [rsp + 0], rax
    call get_current_theme
    mov [rsp + 8], rax

    ; Lookup $themes[$current_theme]
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    call arr_get_str
    xor r14d, r14d
    test rax, rax
    jz .got_cur_arr
    mov r14, [rax + ZVAL_VAL]
.got_cur_arr:
    mov [rsp + 80], r14

    mov rdi, r14
    lea rsi, [s_te_k_Template_bytes]
    call adm_arr_str
    mov [rsp + 16], rax
    mov rdi, r14
    lea rsi, [s_te_k_Stylesheet_bytes]
    call adm_arr_str
    mov [rsp + 24], rax

    ECHO_LIT s_th_wrap1
    ECHO_E   s_te_tr_CurrTheme
    ECHO_LIT s_th_cur1

    ; <h3>$current_title $current_version by $author</h3>
    mov rdi, r14
    lea rsi, [s_te_k_Title_bytes]
    call adm_arr_str
    mov r12, rax
    mov rdi, r14
    lea rsi, [s_te_k_Version_bytes]
    call adm_arr_str
    mov r13, rax
    mov rdi, r14
    lea rsi, [s_te_k_Author_bytes]
    call adm_arr_str
    mov r15, rax
    lea rdi, [s_te_tr_ThemeByFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    mov rcx, r15
    call adm_echo_sprintf3

    ECHO_LIT s_th_cur2
    mov rdi, r14
    lea rsi, [s_te_k_Description_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_th_cur3

    ; Active theme path details
    mov rdi, r14
    lea rsi, [s_te_k_ParentTheme_bytes]
    call adm_arr_str
    mov rbx, rax                ; parent_theme
    mov rdi, r14
    lea rsi, [s_te_k_TplDir_bytes]
    call adm_arr_str
    mov r12, rax
    mov rdi, r14
    lea rsi, [s_te_k_CssDir_bytes]
    call adm_arr_str
    mov r13, rax

    ECHO_LIT s_th_p_open
    test rbx, rbx
    jz .no_parent_th
    cmp qword [rbx + STR_LEN], 0
    je .no_parent_th
    ; Child theme description (5 args via rt_sprintf)
    lea rdi, [s_te_tr_ChildDescFmt]
    xor esi, esi
    call __
    mov r15, rax
    call arr_new
    mov r14, rax
    mov rdi, [rsp + 8]
    call zval_str
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rdi, r12
    call zval_str
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rdi, r13
    call zval_str
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rdi, [rsp + 8]
    call zval_str
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rdi, rbx
    call zval_str
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rdi, r15
    mov rsi, r14
    call rt_sprintf
    mov rdi, rax
    call adm_echo_s
    jmp .end_cur_p
.no_parent_th:
    lea rdi, [s_te_tr_ThemeDescFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, [rsp + 8]
    mov rdx, r12
    mov rcx, r13
    call adm_echo_sprintf3
.end_cur_p:
    ECHO_LIT s_th_p_close
    ECHO_LIT s_th_cur_end
    ECHO_E   s_te_tr_ThemesAvail

    ; if (1 < count($themes))
    mov rdi, [rsp + 0]
    call arr_count
    cmp rax, 1
    jle .no_avail_tbl

    ECHO_LIT s_th_tbl1
    ECHO_E   s_te_tr_Name
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Author
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Description
    ECHO_LIT s_th_tbl2

    mov rdi, [rsp + 0]
    call arr_keys
    mov r12, rax
    mov rdi, r12
    call arr_natcasesort

    mov qword [rsp + 56], 0     ; prev_was_alt = 0
    mov rdi, r12
    call arr_iter_reset
.th_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .th_loop_done

    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rsi, rax
    mov rdi, [rsp + 0]
    call arr_get_str
    test rax, rax
    jz .th_loop
    mov r14, [rax + ZVAL_VAL]   ; PhpArray* theme info

    ; Check if active
    mov rdi, r14
    lea rsi, [s_te_k_Template_bytes]
    call adm_arr_str
    mov r13, rax                ; template
    mov rdi, r14
    lea rsi, [s_te_k_Stylesheet_bytes]
    call adm_arr_str
    mov r15, rax                ; stylesheet

    xor ebx, ebx                ; current = 0
    mov rdi, r13
    mov rsi, [rsp + 16]
    call str_eq
    test rax, rax
    jz .th_not_cur
    mov rdi, r15
    mov rsi, [rsp + 24]
    call str_eq
    test rax, rax
    jz .th_not_cur
    mov ebx, 1
.th_not_cur:
    ; Toggle alternate: new_alt = 1 - prev_was_alt
    mov rax, [rsp + 56]
    xor rax, 1
    mov [rsp + 56], rax

    ECHO_LIT s_th_tr_open
    mov rax, [rsp + 56]
    test rax, rax
    jz .th_no_alt
    test rbx, rbx
    jz .th_only_alt
    ECHO_LIT s_te_cls_alt_act
    jmp .th_tr_end
.th_only_alt:
    ECHO_LIT s_te_cls_alt
    jmp .th_tr_end
.th_no_alt:
    test rbx, rbx
    jz .th_tr_end
    ECHO_LIT s_te_cls_act
.th_tr_end:
    ECHO_LIT s_th_tr_gt

    test rbx, rbx
    jz .th_td_norm
    ECHO_LIT s_th_td_st1
    jmp .th_td_tv
.th_td_norm:
    ECHO_LIT s_th_td1
.th_td_tv:
    mov rdi, r14
    lea rsi, [s_te_k_Title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_te_space
    mov rdi, r14
    lea rsi, [s_te_k_Version_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    test rbx, rbx
    jz .th_td_c1
    ECHO_LIT s_th_td_st2
    jmp .th_td_rest
.th_td_c1:
    ECHO_LIT s_th_td2

.th_td_rest:
    ECHO_LIT s_th_row_mid1
    mov rdi, r14
    lea rsi, [s_te_k_Author_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_th_row_mid2
    mov rdi, r14
    lea rsi, [s_te_k_Description_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_th_row_mid3
    test rbx, rbx
    jz .th_act_link
    ECHO_LIT s_th_act_st1
    ECHO_E   s_te_tr_ActiveTheme
    ECHO_LIT s_th_act_st2
    jmp .th_row_c
.th_act_link:
    ECHO_LIT s_th_act_a1
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_th_act_a2
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_th_act_a3
    ECHO_E   s_te_tr_SelectTitle
    ECHO_LIT s_th_act_a4
    ECHO_E   s_te_tr_Select
    ECHO_LIT s_th_act_a5
.th_row_c:
    ECHO_LIT s_th_row_end
    jmp .th_loop

.th_loop_done:
    ECHO_LIT s_th_tbl_end
    jmp .chk_broken

.no_avail_tbl:
    ECHO_LIT s_th_h2_end

.chk_broken:
    call get_broken_themes
    mov r12, rax
    test r12, r12
    jz .get_more_th
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .get_more_th

    ECHO_LIT s_th_brk1
    ECHO_E   s_te_tr_BrokenThemes
    ECHO_LIT s_th_brk2
    ECHO_E   s_te_tr_BrokenDesc
    ECHO_LIT s_th_brk3
    ECHO_E   s_te_tr_Name
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Description
    ECHO_LIT s_th_brk4

    mov rdi, r12
    call arr_keys
    mov r13, rax
    mov rdi, r13
    call arr_natcasesort
    mov qword [rsp + 56], 0
    mov rdi, r13
    call arr_iter_reset
.brk_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .brk_done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rsi, rax
    mov rdi, r12
    call arr_get_str
    test rax, rax
    jz .brk_loop
    mov r14, [rax + ZVAL_VAL]
    mov rax, [rsp + 56]
    xor rax, 1
    mov [rsp + 56], rax
    ECHO_LIT s_th_tr_open
    mov rax, [rsp + 56]
    test rax, rax
    jz .brk_na
    ECHO_LIT s_te_cls_alt
.brk_na:
    ECHO_LIT s_th_tr_gt
    ECHO_LIT s_th_brk_r1
    mov rdi, r14
    lea rsi, [s_te_k_Title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_th_brk_r2
    mov rdi, r14
    lea rsi, [s_te_k_Description_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_th_brk_r3
    jmp .brk_loop
.brk_done:
    ECHO_LIT s_th_tbl_end

.get_more_th:
    ECHO_LIT s_th_more1
    ECHO_E   s_te_tr_GetMoreTh
    ECHO_LIT s_th_more2
    ECHO_E   s_te_tr_GetMoreThP
    ECHO_LIT s_th_more3
    call wp_admin_footer

.ret:
    add rsp, 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: scan ABSPATH/wp-content/themes/<subdir> via adm_readdir_list (raw getdents64 order)
; and append "wp-content/themes/<subdir>/<name>" entries ending with ext (Str*) into dst PhpArray*.
; rdi = PhpArray* dst, rsi = Str* subdir, rdx = Str* ext (".css" or ".php")
_te_scan_theme_dir:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov rbx, rdi                ; dst PhpArray*
    mov r12, rsi                ; subdir Str*
    mov r13, rdx                ; ext Str*
    test r12, r12
    jz .ret
    cmp qword [r12 + STR_LEN], 0
    je .ret
    ; rel_pfx = "wp-content/themes/" . subdir . "/"
    lea rdi, [s_te_themes_dir]
    mov rsi, r12
    lea rdx, [s_te_slash]
    call adm_str_cat3
    mov [rsp + 0], rax          ; rel_pfx
    ; abs_dir = g_abspath . "wp-content/themes/" . subdir
    mov rdi, [g_abspath]
    lea rsi, [s_te_themes_dir]
    mov rdx, r12
    call adm_str_cat3
    mov rdi, rax
    call adm_readdir_list
    mov r14, rax
    test r14, r14
    jz .ret
    mov rdi, r14
    call arr_iter_reset
.loop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .ret
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r15, rax                ; filename Str*
    ; Skip "." and ".." (or any all-dots / empty)
    mov rcx, [r15 + STR_LEN]
    mov rdx, [r13 + STR_LEN]
    cmp rcx, rdx
    jle .loop
    mov rsi, [r15 + STR_PTR]
    cmp byte [rsi], '.'
    je .loop
    ; Check suffix == ext (case-sensitive match to preg_match('|\.css$|') / '|\.php$|')
    sub rcx, rdx
    add rsi, rcx
    mov rdi, [r13 + STR_PTR]
    xor eax, eax
.cmp_ext:
    cmp rax, rdx
    jae .ext_ok
    mov cl, [rsi + rax]
    cmp cl, [rdi + rax]
    jne .loop
    inc rax
    jmp .cmp_ext
.ext_ok:
    mov rdi, [rsp + 0]
    mov rsi, r15
    call adm_str_cat2
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    jmp .loop
.ret:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/theme-editor.php:1
; void wp_admin_theme_editor_handler(void) — PATCHED level>=8 + CSRF + validate_file
; ============================================================================
global wp_admin_theme_editor_handler
wp_admin_theme_editor_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104
    ; [rsp+0]  = themes
    ; [rsp+8]  = theme Str*
    ; [rsp+16] = allowed_files PhpArray*
    ; [rsp+24] = file Str*
    ; [rsp+32] = real_file Str*
    ; [rsp+40] = error (0/1)
    ; [rsp+48] = content Str*
    ; [rsp+56] = iter
    ; [rsp+64] = key zval
    ; [rsp+72] = val zval

    call wp_admin_boot
    lea rdi, [s_te_tr_EditThemes]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_te_themes_php]
    mov [g_parent_file], rax

    call get_themes
    mov [rsp + 0], rax

    lea rdi, [s_te_k_theme_bytes]
    call adm_req_str
    mov rbx, rax
    test rbx, rbx
    jz .def_theme
    cmp qword [rbx + STR_LEN], 0
    je .def_theme
    mov rdi, rbx
    call str_stripslashes
    mov [rsp + 8], rax
    jmp .chk_theme
.def_theme:
    call get_current_theme
    mov [rsp + 8], rax

.chk_theme:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    call arr_get_str
    test rax, rax
    jnz .theme_exists
    lea rdi, [s_te_tr_ThemeNoExist]
    call adm_die_tr

.theme_exists:
    mov r14, [rax + ZVAL_VAL]
    ; Build $allowed_files in raw readdir()/getdents64 order matching PHP get_themes():
    ; Stylesheet *.css first, then Template *.php.
    call arr_new
    mov r12, rax
    mov rdi, r14
    lea rsi, [s_te_k_Stylesheet_bytes]
    call adm_arr_str
    mov rdi, r12
    mov rsi, rax
    lea rdx, [s_te_dot_css]
    call _te_scan_theme_dir
    mov rdi, r14
    lea rsi, [s_te_k_Template_bytes]
    call adm_arr_str
    mov rdi, r12
    mov rsi, rax
    lea rdx, [s_te_dot_php]
    call _te_scan_theme_dir
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .fallback_static_files
    mov [rsp + 16], r12
    jmp .have_allowed_files

.fallback_static_files:
    mov rdi, r14
    lea rsi, [s_te_k_CssFiles]
    call arr_get_str
    xor r12d, r12d
    test rax, rax
    jz .got_cf
    mov r12, [rax + ZVAL_VAL]
.got_cf:
    mov rdi, r14
    lea rsi, [s_te_k_TplFiles]
    call arr_get_str
    xor r13d, r13d
    test rax, rax
    jz .got_tf
    mov r13, [rax + ZVAL_VAL]
.got_tf:
    test r12, r12
    jnz .m1
    call arr_new
    mov r12, rax
.m1:
    test r13, r13
    jnz .m2
    call arr_new
    mov r13, rax
.m2:
    mov rdi, r12
    mov rsi, r13
    call arr_merge
    mov [rsp + 16], rax

.have_allowed_files:

    lea rdi, [s_te_k_file_bytes]
    call adm_req_str
    mov rbx, rax
    test rbx, rbx
    jz .def_file
    cmp qword [rbx + STR_LEN], 0
    jne .val_file
.def_file:
    mov rdi, [rsp + 16]
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .empty_f
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    jmp .val_file
.empty_f:
    lea rbx, [s_te_empty]

.val_file:
    mov rdi, rbx
    mov rsi, [rsp + 16]
    call validate_file_to_edit
    mov [rsp + 24], rax
    mov rdi, rax
    call get_real_file_to_edit
    mov [rsp + 32], rax

    lea rdi, [s_te_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_te_k_update]
    call str_eq
    test rax, rax
    jz .te_default

    ; --- case 'update': ---
    call check_admin_referer
    cmp qword [g_user_level], 8
    jge .te_upd_ok
    lea rdi, [s_te_tr_NoPermEditTpl]
    call adm_die_tr

.te_upd_ok:
    lea rdi, [s_te_k_newcontent_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov r12, rax                ; newcontent

    mov rdi, [rsp + 8]
    call urlencode
    mov r13, rax                ; urlencoded theme
    mov rdi, [rsp + 24]
    call urlencode
    mov r14, rax                ; urlencoded file

    mov rdi, [rsp + 32]
    call adm_is_writable
    test rax, rax
    jz .te_upd_ro

    mov rdi, [rsp + 32]
    mov rdi, [rdi + STR_PTR]
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call sys_write_file_all

    ; Location: theme-editor.php?file=...&theme=...&a=te
    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_te_loc_te_pfx
    BUF_STR r15, r14
    BUF_LIT r15, s_te_loc_te_th
    BUF_STR r15, r13
    BUF_LIT r15, s_te_loc_te_a
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call adm_header_loc
    jmp .ret

.te_upd_ro:
    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_te_loc_te_pfx
    BUF_STR r15, r14
    BUF_LIT r15, s_te_loc_te_th
    BUF_STR r15, r13
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call adm_header_loc
    jmp .ret

.te_default:
    call wp_admin_header
    cmp qword [g_user_level], 8
    jge .te_def_ok
    lea rdi, [s_te_tr_NoPermEditTh]
    call adm_die_tr

.te_def_ok:
    mov rdi, [rsp + 24]
    call update_recently_edited

    mov qword [rsp + 40], 0
    lea rax, [s_te_empty]
    mov [rsp + 48], rax

    mov rdi, [rsp + 32]
    call _te_is_regular_file
    test rax, rax
    jnz .te_read_f
    mov qword [rsp + 40], 1
    jmp .te_show
.te_read_f:
    mov rdi, [rsp + 32]
    mov rdi, [rdi + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .te_show
    mov rdi, rax
    mov esi, ENT_COMPAT
    call htmlspecialchars
    mov [rsp + 48], rax

.te_show:
    mov rdi, [g_GET]
    lea rsi, [s_te_k_a_bytes]
    call adm_arr_isset
    test rax, rax
    jz .te_sel_form
    ECHO_LIT s_ed_upd1
    ECHO_E   s_te_tr_FileEdited
    ECHO_LIT s_ed_upd2

.te_sel_form:
    ECHO_LIT s_ed_sel1
    ECHO_E   s_te_tr_SelThemeEdit
    ECHO_LIT s_ed_sel2

    mov r12, [rsp + 0]
    mov rdi, r12
    call arr_iter_reset
.te_th_opt:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .te_th_opt_done
    mov r14, [rax + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]
    mov rdi, r14
    lea rsi, [s_te_k_Name_bytes]
    call adm_arr_str
    mov r13, rax
    mov rdi, r13
    mov rsi, [rsp + 8]
    call str_eq
    mov r15, rax                ; is_sel
    mov rdi, r13
    mov esi, 1
    call wp_specialchars
    mov r13, rax

    ECHO_LIT s_ed_opt1
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_ed_opt2
    test r15, r15
    jz .te_opt_ns
    ECHO_LIT s_te_sel_attr
.te_opt_ns:
    ECHO_LIT s_ed_opt3
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_ed_opt4
    jmp .te_th_opt

.te_th_opt_done:
    ECHO_LIT s_ed_sel3
    ECHO_E   s_te_tr_Select
    ECHO_LIT s_ed_sel4

    ECHO_LIT s_ed_wrap1
    mov rdi, [rsp + 24]
    xor esi, esi
    call wp_specialchars
    mov r12, rax
    mov rdi, [rsp + 32]
    call adm_is_writable
    test rax, rax
    jz .te_browsing
    lea rdi, [s_te_tr_EditingCode]
    jmp .te_h2
.te_browsing:
    lea rdi, [s_te_tr_BrowsingCode]
.te_h2:
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_echo_sprintf1

    ECHO_LIT s_ed_h2_c
    mov rdi, [rsp + 8]
    xor esi, esi
    call wp_specialchars
    mov r12, rax
    lea rdi, [s_te_tr_ThemeFilesFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_echo_sprintf1
    ECHO_LIT s_ed_h3_c

    mov r12, [rsp + 16]
    test r12, r12
    jz .te_side_end
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .te_side_end

    ECHO_LIT s_ed_ul_o
    mov rdi, [rsp + 8]
    call urlencode
    mov r13, rax
    mov rdi, r12
    call arr_iter_reset
.te_af_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .te_af_done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r14, rax
    ECHO_LIT s_ed_te_li1
    mov rdi, r14
    call urlencode
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ed_te_li2
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_ed_te_li3
    mov rdi, r14
    call get_file_description
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ed_te_li4
    jmp .te_af_loop
.te_af_done:
    ECHO_LIT s_ed_ul_c

.te_side_end:
    ECHO_LIT s_ed_side_c

    cmp qword [rsp + 40], 0
    jne .te_err_box

    ECHO_LIT s_ed_f_te1
    mov rdi, [rsp + 48]
    call adm_echo_s
    ECHO_LIT s_ed_f_mid1
    mov rdi, [rsp + 24]
    call adm_echo_esc
    ECHO_LIT s_ed_f_mid_th
    mov rdi, [rsp + 8]
    call adm_echo_esc
    ECHO_LIT s_ed_f_mid2

    mov rdi, [rsp + 32]
    call adm_is_writable
    test rax, rax
    jz .te_not_wr
    ECHO_LIT s_ed_sub1
    ECHO_E   s_te_tr_UpdateFile
    ECHO_LIT s_ed_sub2
    jmp .te_f_close
.te_not_wr:
    ECHO_LIT s_ed_nowr1
    ECHO_E   s_te_tr_IfWritable
    ECHO_LIT s_ed_nowr2
.te_f_close:
    ECHO_LIT s_ed_f_end
    jmp .te_wrap_end

.te_err_box:
    ECHO_LIT s_ed_err1
    ECHO_E   s_te_tr_NoSuchFile
    ECHO_LIT s_ed_err2

.te_wrap_end:
    ECHO_LIT s_ed_wrap_c
    call wp_admin_footer
    ECHO_LIT s_te_space_nl

.ret:
    add rsp, 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/templates.php:1
; void wp_admin_templates_handler(void) — PATCHED wp-config.php block + CSRF + level>=8
; ============================================================================
global wp_admin_templates_handler
wp_admin_templates_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 96
    ; [rsp+0]  = recents PhpArray*
    ; [rsp+8]  = file Str*
    ; [rsp+16] = real_file Str*
    ; [rsp+24] = error
    ; [rsp+32] = content Str*
    ; [rsp+40] = iter
    ; [rsp+48] = key zval
    ; [rsp+56] = val zval

    call wp_admin_boot
    lea rdi, [s_te_tr_TplEditing]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_te_edit_php]
    mov [g_parent_file], rax

    lea rdi, [s_te_k_rec_edited]
    call get_option_zval
    xor r12d, r12d
    test rax, rax
    jz .got_rec
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .got_rec
    mov r12, [rax + ZVAL_VAL]
.got_rec:
    mov [rsp + 0], r12

    lea rdi, [s_te_k_file_bytes]
    call adm_req_str
    mov rbx, rax
    test rbx, rbx
    jz .def_tpl_f
    cmp qword [rbx + STR_LEN], 0
    jne .val_tpl_f
.def_tpl_f:
    test r12, r12
    jz .use_idx
    mov rdi, r12
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .use_idx
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    jmp .val_tpl_f
.use_idx:
    lea rbx, [s_te_index_php]

.val_tpl_f:
    mov rdi, rbx
    xor esi, esi
    call validate_file_to_edit
    mov [rsp + 8], rax

    ; SECURITY PATCH: Block wp-config.php case-insensitively BEFORE switch($action)
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    lea rsi, [s_te_k_wpconfig]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .not_wpconfig
    lea rdi, [s_te_tr_NoConfig]
    call adm_die_tr

.not_wpconfig:
    mov rdi, [rsp + 8]
    call get_real_file_to_edit
    mov [rsp + 16], rax

    lea rdi, [s_te_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_te_k_update]
    call str_eq
    test rax, rax
    jz .tpl_default

    ; --- case 'update': ---
    call check_admin_referer
    cmp qword [g_user_level], 8
    jge .tpl_upd_ok
    lea rdi, [s_te_tr_NoPermEditTpl]
    call adm_die_tr

.tpl_upd_ok:
    lea rdi, [s_te_k_newcontent_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov r12, rax

    mov rdi, [rsp + 8]
    call urlencode
    mov r13, rax

    mov rdi, [rsp + 16]
    call adm_is_writable
    test rax, rax
    jz .tpl_upd_ro

    mov rdi, [rsp + 16]
    mov rdi, [rdi + STR_PTR]
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    call sys_write_file_all

    lea rdi, [s_te_loc_tpl_pfx]
    mov rsi, r13
    lea rdx, [s_te_loc_te_a]
    call adm_str_cat3
    mov rdi, rax
    call adm_header_loc
    jmp .ret

.tpl_upd_ro:
    lea rdi, [s_te_loc_tpl_pfx]
    mov rsi, r13
    call adm_str_cat2
    mov rdi, rax
    call adm_header_loc
    jmp .ret

.tpl_default:
    call wp_admin_header
    cmp qword [g_user_level], 8
    jge .tpl_def_ok
    lea rdi, [s_te_tr_NoPermEditTpl]
    call adm_die_tr

.tpl_def_ok:
    mov rdi, [rsp + 8]
    call update_recently_edited

    mov qword [rsp + 24], 0
    lea rax, [s_te_empty]
    mov [rsp + 32], rax
    mov rdi, [rsp + 16]
    call _te_is_regular_file
    test rax, rax
    jnz .tpl_read
    mov qword [rsp + 24], 1
    jmp .tpl_show
.tpl_read:
    mov rdi, [rsp + 16]
    mov rdi, [rdi + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .tpl_show
    mov rdi, rax
    mov esi, ENT_COMPAT
    call htmlspecialchars
    mov [rsp + 32], rax

.tpl_show:
    mov rdi, [g_GET]
    lea rsi, [s_te_k_a_bytes]
    call adm_arr_isset
    test rax, rax
    jz .tpl_main
    ECHO_LIT s_ed_upd1
    ECHO_E   s_te_tr_FileEdited
    ECHO_LIT s_ed_upd2

.tpl_main:
    ECHO_LIT s_ed_tpl_wrap1
    mov rdi, [rsp + 8]
    xor esi, esi
    call wp_specialchars
    mov r12, rax
    mov rdi, [rsp + 16]
    call adm_is_writable
    test rax, rax
    jz .tpl_br
    lea rdi, [s_te_tr_EditingStrong]
    jmp .tpl_h2
.tpl_br:
    lea rdi, [s_te_tr_BrowsingStrong]
.tpl_h2:
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_echo_sprintf1
    ECHO_LIT s_ed_tpl_h2_c

    ; <div id="templateside">
    ECHO_LIT s_ed_h3_o
    mov r12, [rsp + 0]
    test r12, r12
    jz .tpl_common
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .tpl_common

    ECHO_E   s_te_tr_Recent
    ECHO_LIT s_ed_tpl_h3_c
    ECHO_LIT s_ed_ol_o
    mov rdi, r12
    call arr_iter_reset
.rec_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .rec_done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r14, rax
    ECHO_LIT s_ed_tpl_rec1
    mov rdi, r14
    call urlencode
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ed_tpl_rec2
    mov rdi, r14
    call str_basename
    mov rdi, rax
    call get_file_description
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ed_tpl_rec3
    jmp .rec_loop
.rec_done:
    ECHO_LIT s_ed_ol_c
    ECHO_LIT s_ed_h3_o

.tpl_common:
    ECHO_E   s_te_tr_Common
    ECHO_LIT s_ed_tpl_h3_c
    ECHO_LIT s_ed_tpl_ul_o

    ; Common files: index.php, .htaccess, my-hacks.php + existing old files
    call arr_new
    mov r12, rax
    lea rdi, [s_te_index_php]
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    lea rdi, [s_te_htaccess]
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
    lea rdi, [s_te_myhacks]
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push

    ; Check wp-layout.css, wp-comments.php, wp-comments-popup.php
    mov rdi, [g_abspath]
    lea rsi, [s_te_wplayout]
    call adm_str_cat2
    mov rdi, rax
    call adm_file_exists
    test rax, rax
    jz .chk_old2
    lea rdi, [s_te_wplayout]
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
.chk_old2:
    mov rdi, [g_abspath]
    lea rsi, [s_te_wpcomm]
    call adm_str_cat2
    mov rdi, rax
    call adm_file_exists
    test rax, rax
    jz .chk_old3
    lea rdi, [s_te_wpcomm]
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push
.chk_old3:
    mov rdi, [g_abspath]
    lea rsi, [s_te_wpcommpop]
    call adm_str_cat2
    mov rdi, rax
    call adm_file_exists
    test rax, rax
    jz .com_iter
    lea rdi, [s_te_wpcommpop]
    call zval_str
    mov rdi, r12
    mov rsi, rax
    call arr_push

.com_iter:
    mov rdi, r12
    call arr_iter_reset
.com_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .com_done
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r14, rax
    ECHO_LIT s_ed_tpl_com1
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_ed_tpl_com2
    mov rdi, r14
    call get_file_description
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ed_tpl_com3
    jmp .com_loop
.com_done:
    ECHO_LIT s_ed_tpl_ul_c

    cmp qword [rsp + 24], 0
    jne .tpl_err
    ECHO_LIT s_ed_f_tpl1
    mov rdi, [rsp + 32]
    call adm_echo_s
    ECHO_LIT s_ed_f_mid1
    mov rdi, [rsp + 8]
    call adm_echo_esc
    ECHO_LIT s_ed_tpl_mid2
    mov rdi, [rsp + 16]
    call adm_is_writable
    test rax, rax
    jz .tpl_nowr
    ECHO_LIT s_ed_sub1
    ECHO_E   s_te_tr_UpdateFile
    ECHO_LIT s_ed_sub2
    jmp .tpl_fc
.tpl_nowr:
    ECHO_LIT s_ed_nowr1
    ECHO_E   s_te_tr_IfWritable
    ECHO_LIT s_ed_nowr2
.tpl_fc:
    ECHO_LIT s_ed_f_end
    ECHO_LIT s_ed_tpl_wrap_c
    jmp .tpl_other
.tpl_err:
    ECHO_LIT s_ed_err1
    ECHO_E   s_te_tr_NoSuchFile
    ECHO_LIT s_ed_err2
    ECHO_LIT s_ed_tpl_err_divc

.tpl_other:
    ECHO_LIT s_ed_tpl_other1
    ECHO_E   s_te_tr_OtherFiles
    ECHO_LIT s_ed_tpl_other2
    ECHO_E   s_te_tr_OtherFilesP
    ECHO_LIT s_ed_tpl_other3
    ECHO_E   s_te_tr_EditFileBtn
    ECHO_LIT s_ed_tpl_other4
    ECHO_E   s_te_tr_EditorNote
    ECHO_LIT s_ed_tpl_other5

    call wp_admin_footer

.ret:
    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/plugins.php:1
; void wp_admin_plugins_handler(void) — PATCHED level>=8 + CSRF + validate_file
; ============================================================================
global wp_admin_plugins_handler
wp_admin_plugins_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 96
    ; [rsp+0]  = current_plugins PhpArray*
    ; [rsp+8]  = plugins PhpArray*
    ; [rsp+16] = kses_tags PhpArray*
    ; [rsp+24] = style flag
    ; [rsp+32] = iter
    ; [rsp+40] = key zval
    ; [rsp+48] = val zval

    call wp_admin_boot

    ; Check isset($_GET['action'])
    mov rdi, [g_GET]
    lea rsi, [s_te_k_action_bytes]
    call adm_arr_isset
    test rax, rax
    jz .pl_view

    call check_admin_referer
    cmp qword [g_user_level], 8
    jge .pl_lvl_ok
    lea rdi, [s_te_tr_NoPermPlugins]
    call adm_die_tr

.pl_lvl_ok:
    lea rdi, [s_te_k_plugin_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r12, rax                ; $plugin

    lea rdi, [s_te_k_action_bytes]
    call adm_get_str
    mov rbx, rax

    mov rdi, rbx
    lea rsi, [s_te_k_activate]
    call str_eq
    test rax, rax
    jz .chk_deact

    ; Activate plugin
    call get_plugins
    mov r13, rax
    mov rdi, r12
    xor esi, esi
    call validate_file
    test rax, rax
    jnz .inv_pl
    mov rdi, r13
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jnz .pl_valid
.inv_pl:
    lea rdi, [s_te_tr_InvalidPlugin]
    call adm_die_tr

.pl_valid:
    lea rdi, [s_te_k_active_plugins]
    call get_option_zval
    xor r14d, r14d
    test rax, rax
    jz .mk_cur
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .mk_cur
    mov r14, [rax + ZVAL_VAL]
    jmp .chk_in_cur
.mk_cur:
    call arr_new
    mov r14, rax
.chk_in_cur:
    mov rdi, r12
    call zval_str
    mov r15, rax
    mov rdi, r15
    mov rsi, r14
    xor edx, edx
    call arr_in_array
    test rax, rax
    jnz .pl_sort
    mov rdi, r14
    mov rsi, r15
    call arr_push
.pl_sort:
    mov rdi, r14
    call arr_sort
    mov rdi, r14
    call zval_array
    mov rsi, rax
    lea rdi, [s_te_k_active_plugins]
    call update_option
    lea rdi, [s_te_loc_pl_act]
    call adm_header_loc
    jmp .ret

.chk_deact:
    mov rdi, rbx
    lea rsi, [s_te_k_deactivate]
    call str_eq
    test rax, rax
    jz .pl_view

    lea rdi, [s_te_k_active_plugins]
    call get_option_zval
    test rax, rax
    jz .deact_done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .deact_done
    mov r13, [rax + ZVAL_VAL]
    call arr_new
    mov r14, rax
    mov rdi, r13
    call arr_iter_reset
.da_loop:
    mov rdi, r13
    call arr_iter_next
    test rax, rax
    jz .da_save
    mov rdi, [rax + ENTRY_VAL]
    mov [rsp + 48], rdi
    call zval_to_str
    mov rdi, rax
    mov rsi, r12
    call str_eq
    test rax, rax
    jnz .da_loop
    mov rdi, r14
    mov rsi, [rsp + 48]
    call arr_push
    jmp .da_loop
.da_save:
    mov rdi, r14
    call zval_array
    mov rsi, rax
    lea rdi, [s_te_k_active_plugins]
    call update_option
.deact_done:
    lea rdi, [s_te_loc_pl_deact]
    call adm_header_loc
    jmp .ret

.pl_view:
    lea rdi, [s_te_tr_ManagePlugins]
    xor esi, esi
    call __
    mov [g_title], rax
    call wp_admin_header

    ; Clean up active_plugins if not array
    lea rdi, [s_te_k_active_plugins]
    call get_option_zval
    test rax, rax
    jz .reset_ap
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    je .have_ap
.reset_ap:
    call arr_new
    mov r12, rax
    mov rdi, r12
    call zval_array
    mov rsi, rax
    lea rdi, [s_te_k_active_plugins]
    call update_option
    jmp .got_ap
.have_ap:
    mov r12, [rax + ZVAL_VAL]
.got_ap:
    mov [rsp + 0], r12

    mov rdi, [g_GET]
    lea rsi, [s_te_k_activate_bytes]
    call adm_arr_isset
    test rax, rax
    jz .chk_deact_bn
    ECHO_LIT s_pl_upd1
    ECHO_E   s_te_tr_PlActivated
    ECHO_LIT s_pl_upd2
.chk_deact_bn:
    mov rdi, [g_GET]
    lea rsi, [s_te_k_deactivate_bytes]
    call adm_arr_isset
    test rax, rax
    jz .pl_body
    ECHO_LIT s_pl_upd1
    ECHO_E   s_te_tr_PlDeactivated
    ECHO_LIT s_pl_upd2

.pl_body:
    ECHO_LIT s_pl_wrap1
    ECHO_E   s_te_tr_PlMgmt
    ECHO_LIT s_pl_wrap2
    ECHO_E   s_te_tr_PlMgmtP
    ECHO_LIT s_pl_wrap3

    call get_plugins
    mov [rsp + 8], rax
    test rax, rax
    jz .no_plugins
    mov rdi, rax
    call arr_count
    test rax, rax
    jnz .have_plugins
.no_plugins:
    ECHO_E   s_te_tr_NoPlugins
    jmp .pl_more

.have_plugins:
    call _te_build_plugin_kses_tags
    mov [rsp + 16], rax

    ECHO_LIT s_pl_tbl1
    ECHO_E   s_te_tr_Plugin
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Version
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Author
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Description
    ECHO_LIT s_th_th_mid
    ECHO_E   s_te_tr_Action
    ECHO_LIT s_pl_tbl2

    mov qword [rsp + 24], 0
    mov r12, [rsp + 8]
    mov rdi, r12
    call arr_iter_reset
.pl_loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .pl_tbl_end

    mov r14, [rax + ENTRY_VAL]
    mov r14, [r14 + ZVAL_VAL]   ; plugin_data
    cmp qword [rax + ENTRY_KEY_IS_INT], 0
    jne .pl_kint
    mov r13, [rax + ENTRY_KEY_STR]
    jmp .pl_kdone
.pl_kint:
    mov rdi, [rax + ENTRY_KEY_INT]
    call str_from_i64
    mov r13, rax
.pl_kdone:

    ; Check if in current_plugins
    xor ebx, ebx
    mov rdi, [rsp + 0]
    test rdi, rdi
    jz .pl_not_act
    mov rdi, r13
    call zval_str
    mov rdi, rax
    mov rsi, [rsp + 0]
    xor edx, edx
    call arr_in_array
    mov rbx, rax
.pl_not_act:
    mov rax, [rsp + 24]
    xor rax, 1
    mov [rsp + 24], rax

    ECHO_LIT s_pl_r1
    mov rax, [rsp + 24]
    test rax, rax
    jz .pl_no_alt
    test rbx, rbx
    jz .pl_only_alt
    ECHO_LIT s_te_cls_alt_act
    jmp .pl_r_mid
.pl_only_alt:
    ECHO_LIT s_te_cls_alt
    jmp .pl_r_mid
.pl_no_alt:
    test rbx, rbx
    jz .pl_r_mid
    ECHO_LIT s_te_cls_act
.pl_r_mid:
    ECHO_LIT s_pl_r2
    test rbx, rbx
    jz .pl_t_plain
    ECHO_LIT s_th_act_st1
.pl_t_plain:
    mov rdi, r14
    lea rsi, [s_te_k_Title_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    test rbx, rbx
    jz .pl_t_end
    ECHO_LIT s_th_act_st2
.pl_t_end:
    ECHO_LIT s_pl_r3
    mov rdi, r14
    lea rsi, [s_te_k_Version_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pl_r4
    mov rdi, r14
    lea rsi, [s_te_k_Author_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pl_r5
    mov rdi, r14
    lea rsi, [s_te_k_Description_bytes]
    call adm_arr_str
    mov rdi, rax
    mov rsi, [rsp + 16]
    xor edx, edx
    call wp_kses
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_pl_r6

    test rbx, rbx
    jz .pl_act_lnk
    ECHO_LIT s_pl_deact1
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_pl_deact2
    ECHO_E   s_te_tr_DeactTitle
    ECHO_LIT s_pl_deact3
    ECHO_E   s_te_tr_Deactivate
    ECHO_LIT s_th_act_a5
    jmp .pl_row_c
.pl_act_lnk:
    ECHO_LIT s_pl_act1
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_pl_deact2
    ECHO_E   s_te_tr_ActTitle
    ECHO_LIT s_pl_act3
    ECHO_E   s_te_tr_Activate
    ECHO_LIT s_th_act_a5
.pl_row_c:
    ECHO_LIT s_pl_r7
    jmp .pl_loop

.pl_tbl_end:
    ECHO_LIT s_pl_tbl_end

.pl_more:
    ECHO_LIT s_th_more1
    ECHO_E   s_te_tr_GetMorePl
    ECHO_LIT s_th_more2
    ECHO_E   s_te_tr_GetMorePlP
    ECHO_LIT s_th_more3
    call wp_admin_footer

.ret:
    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/plugin-editor.php:1
; void wp_admin_plugin_editor_handler(void) — PATCHED level>=8 + CSRF + validate_file
; ============================================================================
global wp_admin_plugin_editor_handler
wp_admin_plugin_editor_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 96
    ; [rsp+0]  = plugins PhpArray*
    ; [rsp+8]  = plugin_files PhpArray*
    ; [rsp+16] = file Str*
    ; [rsp+24] = real_file Str*
    ; [rsp+32] = error
    ; [rsp+40] = content Str*
    ; [rsp+48] = iter
    ; [rsp+56] = key zval
    ; [rsp+64] = val zval

    call wp_admin_boot
    lea rdi, [s_te_tr_EditPlugins]
    xor esi, esi
    call __
    mov [g_title], rax
    lea rax, [s_te_plugins_php]
    mov [g_parent_file], rax

    call get_plugins
    mov [rsp + 0], rax
    mov rdi, rax
    call arr_keys
    mov [rsp + 8], rax

    lea rdi, [s_te_k_file_bytes]
    call adm_req_str
    mov rbx, rax
    test rbx, rbx
    jz .pe_def
    cmp qword [rbx + STR_LEN], 0
    jne .pe_val
.pe_def:
    mov rdi, [rsp + 8]
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .pe_empty
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    jmp .pe_val
.pe_empty:
    lea rbx, [s_te_empty]

.pe_val:
    mov rdi, rbx
    mov rsi, [rsp + 8]
    call validate_file_to_edit
    mov [rsp + 16], rax

    lea rdi, [s_te_plugins_dir]
    mov rsi, rax
    call adm_str_cat2
    mov r12, rax                ; "wp-content/plugins/$file"
    mov rdi, r12
    call get_real_file_to_edit
    mov [rsp + 24], rax

    lea rdi, [s_te_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_te_k_update]
    call str_eq
    test rax, rax
    jz .pe_default

    call check_admin_referer
    cmp qword [g_user_level], 8
    jge .pe_upd_ok
    lea rdi, [s_te_tr_NoPermEditTpl]
    call adm_die_tr

.pe_upd_ok:
    lea rdi, [s_te_k_newcontent_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov r13, rax

    mov rdi, [rsp + 16]
    call urlencode
    mov r14, rax

    mov rdi, [rsp + 24]
    call adm_is_writable
    test rax, rax
    jz .pe_ro

    mov rdi, [rsp + 24]
    mov rdi, [rdi + STR_PTR]
    mov rsi, [r13 + STR_PTR]
    mov rdx, [r13 + STR_LEN]
    call sys_write_file_all

    lea rdi, [s_te_loc_pe_pfx]
    mov rsi, r14
    lea rdx, [s_te_loc_te_a]
    call adm_str_cat3
    mov rdi, rax
    call adm_header_loc
    jmp .ret

.pe_ro:
    lea rdi, [s_te_loc_pe_pfx]
    mov rsi, r14
    call adm_str_cat2
    mov rdi, rax
    call adm_header_loc
    jmp .ret

.pe_default:
    call wp_admin_header
    cmp qword [g_user_level], 8
    jge .pe_def_ok
    lea rdi, [s_te_tr_NoPermEditPl]
    call adm_die_tr

.pe_def_ok:
    mov rdi, r12
    call update_recently_edited

    mov qword [rsp + 32], 0
    lea rax, [s_te_empty]
    mov [rsp + 40], rax
    mov rdi, [rsp + 24]
    call _te_is_regular_file
    test rax, rax
    jnz .pe_read
    mov qword [rsp + 32], 1
    jmp .pe_show
.pe_read:
    mov rdi, [rsp + 24]
    mov rdi, [rdi + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .pe_show
    mov rdi, rax
    mov esi, ENT_COMPAT
    call htmlspecialchars
    mov [rsp + 40], rax

.pe_show:
    mov rdi, [g_GET]
    lea rsi, [s_te_k_a_bytes]
    call adm_arr_isset
    test rax, rax
    jz .pe_main
    ECHO_LIT s_ed_upd1
    ECHO_E   s_te_tr_FileEdited
    ECHO_LIT s_ed_upd2

.pe_main:
    ECHO_LIT s_ed_wrap1
    mov rdi, [rsp + 16]
    xor esi, esi
    call wp_specialchars
    mov r12, rax
    mov rdi, [rsp + 24]
    call adm_is_writable
    test rax, rax
    jz .pe_br
    lea rdi, [s_te_tr_EditingStrong]
    jmp .pe_h2
.pe_br:
    lea rdi, [s_te_tr_BrowsingStrong]
.pe_h2:
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_echo_sprintf1

    ECHO_LIT s_ed_pe_h2_c
    ECHO_E   s_te_tr_PluginFiles
    ECHO_LIT s_ed_h3_c

    mov r12, [rsp + 8]
    test r12, r12
    jz .pe_side_c
    mov rdi, r12
    call arr_count
    test rax, rax
    jz .pe_side_c

    ECHO_LIT s_ed_ul_o
    mov rdi, r12
    call arr_iter_reset
.pe_floop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .pe_fdone
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov r13, rax
    ECHO_LIT s_ed_pe_li1
    mov rdi, r13
    call urlencode
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ed_te_li3
    mov rdi, [rsp + 0]
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jz .pe_fn_fb
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [s_te_k_Name_bytes]
    call adm_arr_str
    jmp .pe_fn_e
.pe_fn_fb:
    mov rax, r13
.pe_fn_e:
    mov rdi, rax
    call adm_echo_esc0
    ECHO_LIT s_ed_te_li4
    jmp .pe_floop
.pe_fdone:
    ECHO_LIT s_ed_ul_c

.pe_side_c:
    ECHO_LIT s_ed_pe_side_c

    cmp qword [rsp + 32], 0
    jne .pe_err
    ECHO_LIT s_ed_f_pe1
    mov rdi, [rsp + 40]
    call adm_echo_s
    ECHO_LIT s_ed_f_mid1
    mov rdi, [rsp + 16]
    call adm_echo_esc
    ECHO_LIT s_ed_pe_mid2
    mov rdi, [rsp + 24]
    call adm_is_writable
    test rax, rax
    jz .pe_nowr
    ECHO_LIT s_ed_sub1
    ECHO_E   s_te_tr_UpdateFile
    ECHO_LIT s_ed_sub2
    jmp .pe_fc
.pe_nowr:
    ECHO_LIT s_ed_nowr1
    ECHO_E   s_te_tr_IfWritable
    ECHO_LIT s_ed_nowr2
.pe_fc:
    ECHO_LIT s_ed_f_end
    jmp .pe_end
.pe_err:
    ECHO_LIT s_ed_err1
    ECHO_E   s_te_tr_NoSuchFile
    ECHO_LIT s_ed_err2

.pe_end:
    ECHO_LIT s_ed_wrap_c
    call wp_admin_footer
    ECHO_LIT s_te_space_nl

.ret:
    add rsp, 96
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/upload.php:1
; void wp_admin_upload_handler(void) — PATCHED minlevel + CSRF + maxk + basename + chmod
; ============================================================================
global wp_admin_upload_handler
wp_admin_upload_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 136
    ; [rsp+0]   = allowed_types PhpArray*
    ; [rsp+8]   = upload_dir Str*
    ; [rsp+16]  = imgalt Str*
    ; [rsp+24]  = img1_name Str*
    ; [rsp+32]  = img1_size int64_t
    ; [rsp+40]  = img1_type Str*
    ; [rsp+48]  = imgdesc Str*
    ; [rsp+56]  = imgtype Str* (extension)
    ; [rsp+64]  = pathtofile Str*
    ; [rsp+72]  = img1 (src path) Str*
    ; [rsp+80]  = pathtofile2 Str*
    ; [rsp+88]  = img2_name Str*
    ; [rsp+96]  = iter
    ; [rsp+104] = key zval
    ; [rsp+112] = val zval
    ; [rsp+120] = files_img1 PhpArray*

    call wp_admin_boot
    lea rax, [s_te_tr_UploadTitle]
    mov [g_title], rax
    call wp_admin_header

    cmp qword [g_user_level], 0
    jne .u_lvl0_ok
    lea rdi, [s_te_tr_CheatUp]
    call adm_die_tr
.u_lvl0_ok:
    lea rdi, [s_te_k_use_fu_bytes]
    call adm_opt_int
    test rax, rax
    jnz .u_en_ok
    lea rdi, [s_te_tr_AdminDisabled]
    call adm_die_tr
.u_en_ok:
    ; SECURITY PATCH: $user_level < get_settings('fileupload_minlevel')
    lea rdi, [s_te_k_fu_minlvl_bytes]
    call adm_opt_int
    cmp [g_user_level], rax
    jge .u_min_ok
    lea rdi, [s_te_tr_NotAllowedUp]
    call adm_die_tr

.u_min_ok:
    lea rdi, [s_te_k_fu_types_bytes]
    call adm_opt_str
    mov rdi, rax
    call str_tolower
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rsi, rax
    lea rdi, [s_te_space]
    call str_explode
    mov [rsp + 0], rax

    lea rdi, [s_te_k_fu_path_bytes]
    call adm_opt_str
    mov [rsp + 8], rax

    ECHO_LIT s_up_wrap1

    ; Check writable first
    mov rdi, [rsp + 8]
    call adm_is_writable
    test rax, rax
    jnz .u_chk_act

    ; case 'not-writable':
    ECHO_LIT s_up_p1
    lea rdi, [s_te_tr_NotWritableFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, [rsp + 8]
    call adm_echo_sprintf1
    ECHO_LIT s_up_p2
    jmp .u_footer

.u_chk_act:
    lea rdi, [s_te_k_submit_bytes]
    call adm_post_str
    test rax, rax
    jz .u_form
    cmp qword [rax + STR_LEN], 0
    jne .u_upload

.u_form:
    ; Build "<code>jpg</code>, <code>jpeg</code>, ..."
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    xor r13d, r13d
    mov r14, [rsp + 0]
    test r14, r14
    jz .uf_tags_done
    mov rdi, r14
    call arr_iter_reset
.uf_tloop:
    mov rdi, r14
    call arr_iter_next
    test rax, rax
    jz .uf_tags_done
    mov rax, [rax + ENTRY_VAL]
    mov [rsp + 112], rax
    test r13, r13
    jz .uf_nc
    BUF_LIT r12, s_te_comma_sp
.uf_nc:
    BUF_LIT r12, s_up_code1
    mov rdi, [rsp + 112]
    call zval_to_str
    BUF_STR r12, rax
    BUF_LIT r12, s_up_code2
    inc r13
    jmp .uf_tloop
.uf_tags_done:
    mov rdi, r12
    call buf_to_str
    mov r12, rax

    ECHO_LIT s_up_p1
    lea rdi, [s_te_k_fu_maxk_bytes]
    call adm_opt_str
    mov r13, rax
    lea rdi, [s_te_tr_CanUploadFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    lea rcx, [s_te_opt_misc]
    call adm_echo_sprintf3
    ECHO_LIT s_up_p2

    ECHO_LIT s_up_f1
    ECHO_E   s_te_tr_FileColon
    ECHO_LIT s_up_f2
    lea rdi, [s_te_k_fu_maxk_bytes]
    call adm_opt_int
    shl rax, 10
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_up_f3
    ECHO_E   s_te_tr_DescColon
    ECHO_LIT s_up_f4
    ECHO_E   s_te_tr_CreateThumb
    ECHO_LIT s_up_f5
    ECHO_E   s_te_tr_NoThanks
    ECHO_LIT s_up_f6
    ECHO_E   s_te_tr_SmallThumb
    ECHO_LIT s_up_f7
    ECHO_E   s_te_tr_LargeThumb
    ECHO_LIT s_up_f8
    ECHO_E   s_te_tr_CustomSize
    ECHO_LIT s_up_f9
    ECHO_E   s_te_tr_PxSide
    ECHO_LIT s_up_f10
    ECHO_E   s_te_tr_UploadBtn
    ECHO_LIT s_up_f11
    jmp .u_footer

.u_upload:
    call check_admin_referer

    ; Fetch $_FILES['img1'] PhpArray* if present
    xor eax, eax
    mov [rsp + 120], rax
    mov rdi, [g_FILES]
    test rdi, rdi
    jz .u_got_files
    lea rsi, [s_te_k_img1]
    call arr_get_str
    test rax, rax
    jz .u_got_files
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .u_got_files
    mov rax, [rax + ZVAL_VAL]
    mov [rsp + 120], rax
.u_got_files:
    ; $imgalt
    lea rdi, [s_te_k_imgalt_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call _te_sanitize_filename
    mov [rsp + 16], rax

    ; $img1_name
    cmp qword [rax + STR_LEN], 0
    jne .u_name_alt
    mov rdi, [rsp + 120]
    lea rsi, [s_te_k_name_bytes]
    call adm_arr_str
    mov rdi, rax
    call _te_sanitize_filename
.u_name_alt:
    mov [rsp + 24], rax

    ; $img1_size
    lea rdi, [s_te_k_img1_size_bytes]
    call adm_post_int
    test rax, rax
    jnz .u_got_sz
    mov rdi, [rsp + 120]
    lea rsi, [s_te_k_size_bytes]
    call adm_arr_int
.u_got_sz:
    mov [rsp + 32], rax

    ; Enforce fileupload_maxk
    lea rdi, [s_te_k_fu_maxk_bytes]
    call adm_opt_int
    test rax, rax
    jle .u_sz_ok
    shl rax, 10
    cmp [rsp + 32], rax
    jle .u_sz_ok
    lea rdi, [s_te_tr_ExceedsMax]
    call adm_die_tr

.u_sz_ok:
    ; $img1_type
    mov rax, [rsp + 16]
    cmp qword [rax + STR_LEN], 0
    je .u_type_f
    lea rdi, [s_te_k_img1_type_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    jmp .u_got_type
.u_type_f:
    mov rdi, [rsp + 120]
    lea rsi, [s_te_k_type_bytes]
    call adm_arr_str
.u_got_type:
    mov [rsp + 40], rax

    ; $imgdesc = wp_specialchars(stripslashes($_POST['imgdesc']), 0)
    lea rdi, [s_te_k_imgdesc_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov [rsp + 48], rax

    ; Extension check
    mov rdi, [rsp + 24]
    call _te_file_ext
    mov [rsp + 56], rax
    cmp qword [rax + STR_LEN], 0
    je .u_bad_ext
    mov rdi, rax
    call zval_str
    mov rdi, rax
    mov rsi, [rsp + 0]
    xor edx, edx
    call arr_in_array
    test rax, rax
    jnz .u_ext_ok
.u_bad_ext:
    mov rdi, [rsp + 24]
    mov esi, 1
    call wp_specialchars
    mov r12, rax
    mov rdi, [rsp + 56]
    mov esi, 1
    call wp_specialchars
    mov r13, rax
    lea rdi, [s_te_tr_TypeNotAllowFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call adm_sprintf2
    mov rdi, rax
    call adm_die

.u_ext_ok:
    ; Verify upload_dir exists and is_dir
    mov rdi, [rsp + 8]
    call adm_is_dir
    test rax, rax
    jnz .u_dir_ok
    lea rdi, [s_te_tr_DirNoExist]
    call adm_die_tr

.u_dir_ok:
    mov rax, [rsp + 16]
    cmp qword [rax + STR_LEN], 0
    je .u_new_file

    ; Rename mode: src_base sanitized inside upload_dir
    mov rdi, [rsp + 8]
    lea rsi, [s_te_slash]
    mov rdx, rax
    call adm_str_cat3
    mov [rsp + 64], rax

    lea rdi, [s_te_k_img1_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call _te_sanitize_filename
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    je .u_inv_src
    mov rdi, [rsp + 8]
    lea rsi, [s_te_slash]
    mov rdx, r12
    call adm_str_cat3
    mov [rsp + 72], rax
    mov rdi, rax
    call adm_file_exists
    test rax, rax
    jnz .u_dup_check
.u_inv_src:
    lea rdi, [s_te_tr_InvalidSrc]
    call adm_die_tr

.u_new_file:
    mov rdi, [rsp + 8]
    lea rsi, [s_te_slash]
    mov rdx, [rsp + 24]
    call adm_str_cat3
    mov [rsp + 64], rax

    mov rdi, [rsp + 120]
    lea rsi, [s_te_k_tmp_name_bytes]
    call adm_arr_str
    mov [rsp + 72], rax
    ; Verify is_uploaded_file: starts with /tmp/wp_up_ and exists
    mov rdi, rax
    lea rsi, [s_te_k_tmp_up_pfx]
    xor edx, edx
    call str_pos
    test rax, rax
    jnz .u_inv_up
    mov rdi, [rsp + 72]
    call adm_file_exists
    test rax, rax
    jnz .u_dup_check
.u_inv_up:
    lea rdi, [s_te_tr_InvalidUp]
    call adm_die_tr

.u_dup_check:
    mov rax, [rsp + 64]
    mov [rsp + 80], rax         ; pathtofile2
    mov rax, [rsp + 24]
    mov [rsp + 88], rax         ; img2_name
    mov r12d, 1                 ; $i = 1
.u_dup_loop:
    mov rdi, [rsp + 80]
    call adm_file_exists
    test rax, rax
    jz .u_dup_done

    ; Build pathtofile_start + '_' + zeroise(i++, 2) + '.' + ext
    mov rdi, [rsp + 64]
    lea rsi, [s_te_dot]
    call str_rpos
    cmp rax, 0
    jl .u_dup_done
    mov rdi, [rsp + 64]
    xor esi, esi
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov r13, rax                ; start
    mov rdi, r12
    mov esi, 2
    call zeroise
    mov r14, rax
    inc r12
    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_STR r15, r13
    BUF_LIT r15, s_te_underscore
    BUF_STR r15, r14
    BUF_LIT r15, s_te_dot
    BUF_STR r15, [rsp + 56]
    mov rdi, r15
    call buf_to_str
    mov [rsp + 80], rax
    mov rdi, rax
    call str_basename
    mov [rsp + 88], rax
    jmp .u_dup_loop

.u_dup_done:
    ; If file_exists(pathtofile) && !strlen(imgalt) -> duplicate prompt
    mov rax, [rsp + 16]
    cmp qword [rax + STR_LEN], 0
    jne .u_do_rename
    mov rdi, [rsp + 64]
    call adm_file_exists
    test rax, rax
    jz .u_do_move

    ; Move to pathtofile2 and show duplicate-rename form
    mov rdi, [rsp + 72]
    mov rsi, [rsp + 80]
    call _te_move_uploaded
    test rax, rax
    jnz .u_dup_form
    mov rdi, [rsp + 88]
    mov esi, 1
    call wp_specialchars
    mov r12, rax
    lea rdi, [s_te_tr_CouldNotUpFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_sprintf1
    mov rdi, rax
    call adm_die

.u_dup_form:
    ECHO_LIT s_up_dup1
    mov rdi, [rsp + 24]
    mov esi, 1
    call wp_specialchars
    mov r12, rax
    lea rdi, [s_te_tr_DupExistsFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_echo_sprintf1
    ECHO_LIT s_up_dup2
    mov rdi, [rsp + 88]
    mov esi, 1
    call wp_specialchars
    mov r13, rax
    lea rdi, [s_te_tr_DupMovedFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    mov rdx, r13
    call adm_echo_sprintf2
    ECHO_LIT s_up_dup3
    ECHO_E   s_te_tr_ConfirmRename
    ECHO_LIT s_up_dup4
    lea rdi, [s_te_k_fu_maxk_bytes]
    call adm_opt_int
    shl rax, 10
    mov rdi, rax
    call adm_echo_int
    ECHO_LIT s_up_dup5
    mov rdi, [rsp + 40]
    call adm_echo_esc
    ECHO_LIT s_up_dup6
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_up_dup7
    mov rdi, [rsp + 32]
    call adm_echo_int
    ECHO_LIT s_up_dup8
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_up_dup9
    lea rdi, [s_te_k_thumbsize_bytes]
    call adm_req_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_up_dup10
    lea rdi, [s_te_k_thumbcust_bytes]
    call adm_req_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call adm_echo_esc
    ECHO_LIT s_up_dup11
    ECHO_E   s_te_tr_AltName
    ECHO_LIT s_up_dup12
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_up_dup13
    ECHO_E   s_te_tr_DescColon
    ECHO_LIT s_up_dup14
    mov rdi, [rsp + 48]
    call adm_echo_esc
    ECHO_LIT s_up_dup15
    ECHO_E   s_te_tr_Rename
    ECHO_LIT s_up_dup16
    call wp_admin_footer
    jmp .ret

.u_do_move:
    mov rdi, [rsp + 72]
    mov rsi, [rsp + 64]
    call _te_move_uploaded
    test rax, rax
    jnz .u_thumb
    jmp .u_move_err

.u_do_rename:
    mov rdi, [rsp + 72]
    mov rdi, [rdi + STR_PTR]
    mov rsi, [rsp + 64]
    mov rsi, [rsi + STR_PTR]
    call sys_rename
    test rax, rax
    jz .u_thumb

.u_move_err:
    mov rdi, [rsp + 24]
    mov esi, 1
    call wp_specialchars
    mov r12, rax
    lea rdi, [s_te_tr_CouldNotUpFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r12
    call adm_sprintf1
    mov rdi, rax
    call adm_die

.u_thumb:
    lea rdi, [s_te_k_thumbsize_bytes]
    call adm_post_str
    mov r12, rax
    test r12, r12
    jz .u_code
    cmp qword [r12 + STR_LEN], 0
    je .u_code
    mov rdi, r12
    lea rsi, [s_te_k_none]
    call str_eq
    test rax, rax
    jnz .u_code

    xor r13d, r13d
    mov rdi, r12
    lea rsi, [s_te_k_small]
    call str_eq
    test rax, rax
    jz .u_t_lg
    mov r13d, 200
    jmp .u_t_run
.u_t_lg:
    mov rdi, r12
    lea rsi, [s_te_k_large]
    call str_eq
    test rax, rax
    jz .u_t_cu
    mov r13d, 400
    jmp .u_t_run
.u_t_cu:
    mov rdi, r12
    lea rsi, [s_te_k_custom]
    call str_eq
    test rax, rax
    jz .u_t_run
    lea rdi, [s_te_k_thumbcust_bytes]
    call adm_post_int
    mov r13, rax
.u_t_run:
    mov rdi, [rsp + 64]
    mov rsi, r13
    xor edx, edx
    call wp_create_thumbnail
    test rax, rax
    jz .u_code
    cmp qword [rax + ZVAL_TYPE], Z_STR
    jne .u_code
    mov rdi, [rax + ZVAL_VAL]
    call adm_echo_s

.u_code:
    lea rdi, [s_te_k_fu_url_bytes]
    call adm_opt_str
    mov r12, rax
    mov rdi, 256
    call adm_new_buf
    mov r13, rax

    mov rdi, [rsp + 40]
    lea rsi, [s_te_k_image_sl]
    xor edx, edx
    call str_pos
    cmp rax, 0
    jl .u_is_link
    BUF_LIT r13, s_up_img1
    BUF_STR r13, r12
    BUF_LIT r13, s_te_slash
    BUF_STR r13, [rsp + 24]
    BUF_LIT r13, s_up_img2
    BUF_STR r13, [rsp + 48]
    BUF_LIT r13, s_up_img3
    jmp .u_esc_code
.u_is_link:
    BUF_LIT r13, s_up_lnk1
    BUF_STR r13, r12
    BUF_LIT r13, s_te_slash
    BUF_STR r13, [rsp + 24]
    BUF_LIT r13, s_up_lnk2
    BUF_STR r13, [rsp + 48]
    BUF_LIT r13, s_up_lnk3
    BUF_STR r13, [rsp + 48]
    BUF_LIT r13, s_up_lnk4

.u_esc_code:
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov esi, ENT_COMPAT
    call htmlspecialchars
    mov r14, rax

    ECHO_LIT s_up_ok1
    ECHO_E   s_te_tr_FileUploaded
    ECHO_LIT s_up_ok2
    lea rdi, [s_te_tr_UpSuccessFmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, [rsp + 24]
    call adm_echo_sprintf1
    ECHO_LIT s_up_ok3
    ECHO_E   s_te_tr_CodeDisplay
    ECHO_LIT s_up_ok4
    mov rdi, r14
    call adm_echo_s
    ECHO_LIT s_up_ok5
    ECHO_E   s_te_tr_ImgDetails
    ECHO_LIT s_up_ok6
    ECHO_E   s_te_tr_NameColon
    mov rdi, [rsp + 24]
    call adm_echo_s
    ECHO_LIT s_up_ok7
    ECHO_E   s_te_tr_SizeColon
    mov rdi, [rsp + 32]
    call _te_echo_kb2
    ECHO_LIT s_up_ok8
    ECHO_E   s_te_tr_KBAbbr
    ECHO_LIT s_up_ok9
    ECHO_E   s_te_tr_TypeColon
    mov rdi, [rsp + 40]
    call adm_echo_esc
    ECHO_LIT s_up_ok10
    ECHO_E   s_te_tr_UpAnother
    ECHO_LIT s_up_ok11

.u_footer:
    call wp_admin_footer

.ret:
    add rsp, 136
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
