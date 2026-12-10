; ============================================================================
; src/wp-admin/admin.asm — Core Admin Framework, Menu, Header, Footer, Dispatch
; Ported from reference/wp-patched/wp-admin/{admin,menu,menu-header,
;   admin-header,admin-footer,options-head}.php
; ============================================================================
bits 64
default rel

%define WP_IMPL_A5_ADMIN
%include "admin_internal.inc"
extern wpasm_sec_is_active
extern wpasm_sec_get_login_path
extern wp_admin_security_handler

section .bss
align 8
adm_globals_start:
global g_adm_post_ID, g_adm_postdata, g_adm_commentdata
global g_adm_plugin_page, g_adm_admin_page_hooks
global g_adm_wp_plugins, g_adm_wp_broken_themes
global g_adm_xfn, g_adm_class, g_adm_date_format, g_adm_time_format
global g_adm_header_sent, g_adm_admin_booted
global g_adm_mode, g_adm_editing, g_adm_standalone, g_adm_action
global g_adm_redirect, g_adm_redirect_url, g_adm_profile, g_adm_a
global g_adm_popuptitle, g_adm_popupurl, g_adm_text, g_adm_trackback, g_adm_pingback

g_adm_post_ID:          resq 1
g_adm_postdata:         resq 1
g_adm_commentdata:      resq 1
g_adm_plugin_page:      resq 1
g_adm_admin_page_hooks: resq 1
g_adm_wp_plugins:       resq 1
g_adm_wp_broken_themes: resq 1
g_adm_xfn:              resq 1
g_adm_class:            resq 1
g_adm_date_format:      resq 1
g_adm_time_format:      resq 1
g_adm_header_sent:      resq 1
g_adm_admin_booted:     resq 1
g_adm_mode:             resq 1
g_adm_editing:          resq 1
g_adm_standalone:       resq 1
g_adm_action:           resq 1
g_adm_redirect:         resq 1
g_adm_redirect_url:     resq 1
g_adm_profile:          resq 1
g_adm_a:                resq 1
g_adm_popuptitle:       resq 1
g_adm_popupurl:         resq 1
g_adm_text:             resq 1
g_adm_trackback:        resq 1
g_adm_pingback:         resq 1
adm_globals_end:

section .rodata
; HTTP headers in admin.php
DEFSTR s_ad_h_exp,      "Expires: Wed, 11 Jan 1984 05:00:00 GMT"
DEFSTR s_ad_h_lm1,      "Last-Modified: "
DEFSTR s_ad_h_lm_fmt,   "D, d M Y H:i:s"
DEFSTR s_ad_h_lm2,      " GMT"
DEFSTR s_ad_h_cc,       "Cache-Control: no-cache, must-revalidate, max-age=0"
DEFSTR s_ad_h_pr,       "Pragma: no-cache"
DEFSTR s_ad_h_ct1,      "Content-type: "
DEFSTR s_ad_h_ct2,      "; charset="

; Option / request keys
DEFSTR s_ad_k_ppp,      "posts_per_page"
DEFSTR s_ad_k_wts,      "what_to_show"
DEFSTR s_ad_k_df,       "date_format"
DEFSTR s_ad_k_tf,       "time_format"
DEFSTR s_ad_k_page,     "page"
DEFSTR s_ad_k_nohdr,    "noheader"
DEFSTR s_ad_k_updated,  "updated"
DEFSTR s_ad_k_htmltype, "html_type"
DEFSTR s_ad_k_charset,  "blog_charset"
DEFSTR s_ad_k_siteurl,  "siteurl"
DEFSTR s_ad_k_home,     "home"
DEFSTR s_ad_k_blogname, "blogname"
DEFSTR s_ad_k_name,     "name"
DEFSTR s_ad_k_version,  "version"
DEFSTR s_ad_k_use_fu,   "use_fileupload"
DEFSTR s_ad_k_fu_lvl,   "fileupload_minlevel"
DEFSTR s_ad_k_unick,    "user_nickname"
DEFSTR s_ad_k_phpself,  "PHP_SELF"
DEFSTR s_ad_k_profile,  "profile"
DEFSTR s_ad_k_redirect, "redirect"
DEFSTR s_ad_k_redirurl, "redirect_url"
DEFSTR s_ad_k_a,        "a"
DEFSTR s_ad_k_poptitle, "popuptitle"
DEFSTR s_ad_k_popurl,   "popupurl"
DEFSTR s_ad_k_text,     "text"
DEFSTR s_ad_k_tb,       "trackback"
DEFSTR s_ad_k_pb,       "pingback"
DEFSTR s_ad_k_action,   "action"
DEFSTR s_ad_k_standal,  "standalone"

; Hooks
DEFSTR s_ad_hk_menu,    "admin_menu"
DEFSTR s_ad_hk_head,    "admin_head"
DEFSTR s_ad_hk_footer,  "admin_footer"

; Errors
DEFSTR s_ad_err_perm,   "You do not have sufficient permissions to access this page."
DEFSTR s_ad_err_invpg,  "Invalid plugin page"
DEFSTR s_ad_err_cantld, "Cannot load %s."

; Menu labels & filenames
DEFSTR s_m_dash,        "Dashboard"
DEFSTR s_m_write,       "Write"
DEFSTR s_m_manage,      "Manage"
DEFSTR s_m_links,       "Links"
DEFSTR s_m_pres,        "Presentation"
DEFSTR s_m_plugins,     "Plugins"
DEFSTR s_m_users,       "Users"
DEFSTR s_m_options,     "Options"
DEFSTR s_m_security,    "Security"
DEFSTR s_m_upload,      "Upload"
DEFSTR s_m_wpost,       "Write Post"
DEFSTR s_m_wpage,       "Write Page"
DEFSTR s_m_posts,       "Posts"
DEFSTR s_m_pages,       "Pages"
DEFSTR s_m_cats,        "Categories"
DEFSTR s_m_comments,    "Comments"
DEFSTR s_m_mod_fmt,     "Awaiting Moderation (%s)"
DEFSTR s_m_files,       "Files"
DEFSTR s_m_mlinks,      "Manage Links"
DEFSTR s_m_addlink,     "Add Link"
DEFSTR s_m_linkcats,    "Link Categories"
DEFSTR s_m_implinks,    "Import Links"
DEFSTR s_m_yourprof,    "Your Profile"
DEFSTR s_m_authusers,   "Authors &amp; Users"
DEFSTR s_m_general,     "General"
DEFSTR s_m_writing,     "Writing"
DEFSTR s_m_reading,     "Reading"
DEFSTR s_m_discuss,     "Discussion"
DEFSTR s_m_perma,       "Permalinks"
DEFSTR s_m_misc,        "Miscellaneous"
DEFSTR s_m_pluged,      "Plugin Editor"
DEFSTR s_m_themes,      "Themes"
DEFSTR s_m_themeed,     "Theme Editor"

; Script names (used in menu + dispatch table)
DEFSTR s_fn_empty,          ""
DEFSTR s_fn_admin,          "admin.php"
DEFSTR s_fn_index,          "index.php"
DEFSTR s_fn_post,           "post.php"
DEFSTR s_fn_page_new,       "page-new.php"
DEFSTR s_fn_bookmarklet,    "bookmarklet.php"
DEFSTR s_fn_sidebar,        "sidebar.php"
DEFSTR s_fn_edit,           "edit.php"
DEFSTR s_fn_edit_pages,     "edit-pages.php"
DEFSTR s_fn_edit_comments,  "edit-comments.php"
DEFSTR s_fn_moderation,     "moderation.php"
DEFSTR s_fn_categories,     "categories.php"
DEFSTR s_fn_templates,      "templates.php"
DEFSTR s_fn_link_manager,   "link-manager.php"
DEFSTR s_fn_link_add,       "link-add.php"
DEFSTR s_fn_link_cats,      "link-categories.php"
DEFSTR s_fn_link_import,    "link-import.php"
DEFSTR s_fn_update_links,   "update-links.php"
DEFSTR s_fn_profile,        "profile.php"
DEFSTR s_fn_users,          "users.php"
DEFSTR s_fn_user_edit,      "user-edit.php"
DEFSTR s_fn_options,        "options.php"
DEFSTR s_fn_opt_general,    "options-general.php"
DEFSTR s_fn_opt_writing,    "options-writing.php"
DEFSTR s_fn_opt_reading,    "options-reading.php"
DEFSTR s_fn_opt_discuss,    "options-discussion.php"
DEFSTR s_fn_opt_permalink,  "options-permalink.php"
DEFSTR s_fn_opt_misc,       "options-misc.php"
DEFSTR s_fn_themes,         "themes.php"
DEFSTR s_fn_theme_editor,   "theme-editor.php"
DEFSTR s_fn_plugins,        "plugins.php"
DEFSTR s_fn_security,       "security.php"
DEFSTR s_fn_plugin_editor,  "plugin-editor.php"
DEFSTR s_fn_upload,         "upload.php"
DEFSTR s_fn_imp_mt,         "import-mt.php"
DEFSTR s_fn_imp_rss,        "import-rss.php"
DEFSTR s_fn_imp_lj,         "import-livejournal.php"
DEFSTR s_fn_imp_blogger,    "import-blogger.php"
DEFSTR s_fn_imp_b2,         "import-b2.php"
DEFSTR s_fn_imp_gm,         "import-greymatter.php"
DEFSTR s_fn_imp_txp,        "import-textpattern.php"
DEFSTR s_fn_install,        "install.php"
DEFSTR s_fn_upgrade,        "upgrade.php"
DEFSTR s_fn_setup_cfg,      "setup-config.php"

; SQL for awaiting moderation count
DEFSTR s_ad_sql_mod1,   "SELECT COUNT(*) FROM "
DEFSTR s_ad_sql_mod2,   " WHERE comment_approved = '0'"
DEFSTR s_ad_zero,       "0"
DEFSTR s_ad_plug_pfx,   "wp-content/plugins/"
DEFSTR s_ad_re_admin,   "|^.*/wp-admin/|i"
DEFSTR s_ad_re_plug,    "|^.*/plugins/|i"
DEFSTR s_ad_cur_cls,    ' class="current"'

; menu-header.php HTML (exact byte-for-byte WP 1.5.2)
DEFSTR s_mh_ul1_o,      '<ul id="adminmenu">', 10
DEFSTR s_mh_li_o,       10, 9, "<li><a href='"
DEFSTR s_mh_ad_pfx,     "/wp-admin/"
DEFSTR s_mh_ad_pg,      "/wp-admin/admin.php?page="
DEFSTR s_mh_q_pg,       "?page="
DEFSTR s_mh_sq,         "'"
DEFSTR s_mh_gt,         ">"
DEFSTR s_mh_li_c,       "</a></li>"
DEFSTR s_mh_last1,      9, '<li class="last"><a href="'
DEFSTR s_mh_last2,      '?action=logout" title="'
DEFSTR s_mh_last3,      '">'
DEFSTR s_mh_last4,      "</a></li>", 10, "</ul>", 10, 10
DEFSTR s_mh_tr_logout,  "Log out of this account"
DEFSTR s_mh_tr_loutfmt, "Logout (%s)"
DEFSTR s_mh_ul2_o,      '<ul id="adminmenu2">', 10
DEFSTR s_mh_ul2_c,      10, "</ul>", 10

; admin-header.php HTML (exact byte-for-byte WP 1.5.2)
DEFSTR s_ah_1,          '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, "<head>", 10, "<title>"
DEFSTR s_ah_2,          " &rsaquo; "
DEFSTR s_ah_3,          " &#8212; WPASM</title>", 10, '<link rel="stylesheet" href="'
DEFSTR s_ah_4,          "/wp-admin/wp-admin.css?version="
DEFSTR s_ah_5,          '" type="text/css" />', 10, '<meta http-equiv="Content-Type" content="'
DEFSTR s_ah_6,          "; charset="
DEFSTR s_ah_7,          '" />', 10, 10, '<script type="text/javascript">', 10, "//<![CDATA[", 10, 10, "function customToggleLink() {", 10, 9, "// TODO: Only show link if there's a hidden row", 10, 9, `document.write('<small>(<a href="javascript:;" id="customtoggle" onclick="toggleHidden()">`
DEFSTR s_ah_tr_showhid, "Show hidden"
DEFSTR s_ah_8,          `</a>)</small>');`, 10, 9, '// TODO: Rotate link to say "show" or "hide"', 10, 9, "// TODO: Use DOM", 10, "}", 10, 10, "function toggleHidden() {", 10, 9, "var allElements = document.getElementsByTagName('tr');", 10, 9, "for (i = 0; i < allElements.length; i++) {", 10, 9, 9, "if ( allElements[i].className.indexOf('hidden') != -1 ) {", 10, 9, 9, 9, " allElements[i].className = allElements[i].className.replace('hidden', '');", 10, 9, 9, "}", 10, 9, "}", 10, "}", 10, 10
DEFSTR s_ah_xfn_js,     10, "function GetElementsWithClassName(elementName, className) {", 10, 9, "var allElements = document.getElementsByTagName(elementName);", 10, 9, "var elemColl = new Array();", 10, 9, "for (i = 0; i < allElements.length; i++) {", 10, 9, 9, "if (allElements[i].className == className) {", 10, 9, 9, 9, "elemColl[elemColl.length] = allElements[i];", 10, 9, 9, "}", 10, 9, "}", 10, 9, "return elemColl;", 10, "}", 10, 10, "function meChecked() {", 10, "  var undefined;", 10, "  var eMe = document.getElementById('me');", 10, "  if (eMe == undefined) return false;", 10, "  else return eMe.checked;", 10, "}", 10, 10, "function upit() {", 10, 9, "var isMe = meChecked(); //document.getElementById('me').checked;", 10, 9, "var inputColl = GetElementsWithClassName('input', 'valinp');", 10, 9, "var results = document.getElementById('rel');", 10, 9, "var linkText, linkUrl, inputs = '';", 10, 9, "for (i = 0; i < inputColl.length; i++) {", 10, 9, 9, " inputColl[i].disabled = isMe;", 10, 9, 9, " inputColl[i].parentNode.className = isMe ? 'disabled' : '';", 10, 9, 9, " if (!isMe && inputColl[i].checked && inputColl[i].value != '') {", 10, 9, 9, 9, "inputs += inputColl[i].value + ' ';", 10, 9, 9, 9, 9, "}", 10, 9, 9, " }", 10, 9, "inputs = inputs.substr(0,inputs.length - 1);", 10, 9, "if (isMe) inputs='me';", 10, 9, "results.value = inputs;", 10, 9, "}", 10, 10, "function blurry() {", 10, 9, "if (!document.getElementById) return;", 10, 10, 9, "var aInputs = document.getElementsByTagName('input');", 10, 10, 9, "for (var i = 0; i < aInputs.length; i++) {", 9, 9, 10, 9, 9, " aInputs[i].onclick = aInputs[i].onkeyup = upit;", 10, 9, "}", 10, "}", 10, 10, "window.onload = blurry;", 10
DEFSTR s_ah_9,          10, "//]]>", 10, "</script>", 10, 10
DEFSTR s_ah_10,         "</head>", 10, "<body>", 10, 10, '<div id="wphead">', 10, "<h1>"
DEFSTR s_ah_11,         ' <span>(<a href="'
DEFSTR s_ah_12,         '/">'
DEFSTR s_ah_tr_viewsite,"View site"
DEFSTR s_ah_13,         " &raquo;</a>)</span></h1>", 10, "</div>", 10, 10

; admin-footer.php HTML (exact byte-for-byte WP 1.5.2)
DEFSTR s_af_f1,         10, '<div id="footer"><p><a href="http://wordpress.org/"><img src="../wp-images/wp-small.png" alt="WPASM" /></a><br />', 10
DEFSTR s_af_f2,         " <br /> ", 10, '<a href="http://codex.wordpress.org/">'
DEFSTR s_af_tr_docs,    "Documentation"
DEFSTR s_af_f3,         '</a> &#8212; <a href="http://wordpress.org/support/">'
DEFSTR s_af_tr_supp,    "Support Forums"
DEFSTR s_af_f4,         "</a> <br />", 10
DEFSTR s_af_tr_secs,    "%s seconds"
DEFSTR s_af_f5,         "</p>", 10, 10, "</div>", 10, 10
DEFSTR s_af_f6,         10, "</body>", 10, "</html>"

; options-head.php HTML (exact byte-for-byte WP 1.5.2)
DEFSTR s_oh_br,         10, '<br clear="all" />', 10, 10
DEFSTR s_oh_upd1,       '<div class="updated"><p><strong>'
DEFSTR s_oh_tr_saved,   "Options saved."
DEFSTR s_oh_upd2,       "</strong></p></div>", 10

; Direct-hit fragment script names & outputs (PHP 4.4 parity without admin.php boot)
DEFSTR s_fn_admin_footer,    "admin-footer.php"
DEFSTR s_fn_edit_form,       "edit-form.php"
DEFSTR s_fn_edit_page_form,  "edit-page-form.php"
DEFSTR s_fn_link_parse_opml, "link-parse-opml.php"
DEFSTR s_fn_menu_header,     "menu-header.php"
DEFSTR s_fn_options_head,    "options-head.php"
DEFSTR s_dir_edit_form,      10, '<div class="wrap">', 10, "<h2>"
DEFSTR s_dir_opml_err,       "XML error: no element found at line 1"
DEFSTR s_ad_k_active_plugs,  "active_plugins"
DEFSTR s_ad_k_noheader,      "noheader"
DEFSTR s_ad_hello_php,       "hello.php"
DEFSTR s_ad_dolly_css,       10, 9, "<style type='text/css'>", 10, 9, "#dolly {", 10, 9, 9, "position: absolute;", 10, 9, 9, "top: 5px;", 10, "margin: 0; padding: 0;", 10, 9, 9, "right: 3em;", 10, 9, 9, "font-size: 20px;", 10, 9, 9, "color: #666;", 10, 9, "}", 10, 9, "</style>", 10, 9
DEFSTR s_ad_dolly_p,         "<p id='dolly'>Hello, Dolly</p>"

; Dispatch table: pairs of (Str* script_name, void* handler)
align 8
admin_dispatch_tbl:
    dq s_fn_empty,          wp_admin_index_handler
    dq s_fn_index,          wp_admin_index_handler
    dq s_fn_admin,          wp_admin_page_handler
    dq s_fn_post,           wp_admin_post_handler
    dq s_fn_page_new,       wp_admin_page_new_handler
    dq s_fn_bookmarklet,    wp_admin_bookmarklet_handler
    dq s_fn_sidebar,        wp_admin_sidebar_handler
    dq s_fn_edit,           wp_admin_edit_handler
    dq s_fn_edit_pages,     wp_admin_edit_pages_handler
    dq s_fn_edit_comments,  wp_admin_edit_comments_handler
    dq s_fn_moderation,     wp_admin_moderation_handler
    dq s_fn_categories,     wp_admin_categories_handler
    dq s_fn_link_manager,   wp_admin_link_manager_handler
    dq s_fn_link_add,       wp_admin_link_add_handler
    dq s_fn_link_cats,      wp_admin_link_cats_handler
    dq s_fn_link_import,    wp_admin_link_import_handler
    dq s_fn_update_links,   wp_admin_update_links_handler
    dq s_fn_users,          wp_admin_users_handler
    dq s_fn_user_edit,      wp_admin_user_edit_handler
    dq s_fn_profile,        wp_admin_profile_handler
    dq s_fn_options,        wp_admin_options_handler
    dq s_fn_opt_general,    wp_admin_opt_general_handler
    dq s_fn_opt_writing,    wp_admin_opt_writing_handler
    dq s_fn_opt_reading,    wp_admin_opt_reading_handler
    dq s_fn_opt_discuss,    wp_admin_opt_discuss_handler
    dq s_fn_opt_misc,       wp_admin_opt_misc_handler
    dq s_fn_opt_permalink,  wp_admin_opt_permalink_handler
    dq s_fn_themes,         wp_admin_themes_handler
    dq s_fn_theme_editor,   wp_admin_theme_editor_handler
    dq s_fn_templates,      wp_admin_templates_handler
    dq s_fn_plugins,        wp_admin_plugins_handler
    dq s_fn_security,       wp_admin_security_handler
    dq s_fn_plugin_editor,  wp_admin_plugin_editor_handler
    dq s_fn_upload,         wp_admin_upload_handler
    dq s_fn_imp_mt,         wp_admin_import_mt_handler
    dq s_fn_imp_rss,        wp_admin_import_rss_handler
    dq s_fn_imp_lj,         wp_admin_import_lj_handler
    dq s_fn_imp_blogger,    wp_admin_import_blog_handler
    dq s_fn_imp_b2,         wp_admin_import_b2_handler
    dq s_fn_imp_gm,         wp_admin_import_gm_handler
    dq s_fn_imp_txp,        wp_admin_import_txp_handler
    dq s_fn_install,        wp_install_handler
    dq s_fn_upgrade,        wp_upgrade_handler
    dq s_fn_setup_cfg,      wp_setup_config_handler
    dq s_fn_admin_footer,   _ad_direct_admin_footer
    dq s_fn_edit_form,      _ad_direct_edit_form
    dq s_fn_edit_page_form, _ad_direct_edit_form
    dq s_fn_link_parse_opml,_ad_direct_link_parse_opml
    dq s_fn_menu_header,    _ad_direct_menu_header
    dq s_fn_options_head,   _ad_direct_options_head
    dq 0, 0

section .text

; ============================================================================
; void wp_admin_reset_globals(void)
; Zeroes all per-request A5 admin globals before running a screen.
; ============================================================================
global wp_admin_reset_globals
wp_admin_reset_globals:
    lea rdi, [adm_globals_start]
    xor esi, esi
    mov rdx, adm_globals_end - adm_globals_start
    jmp rt_memset

; Helper: create 3-element menu item array [__(label), level, file]
; rdi = label Str* (already translated if rcx==1), rsi = level, rdx = file Str*, rcx = already_tr
_mk_menu_item:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    test rcx, rcx
    jnz .have_lbl
    mov rdi, rbx
    xor esi, esi
    call __
    mov rbx, rax
.have_lbl:
    call arr_new
    push rax
    mov rdi, rbx
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r12
    call zval_int
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    mov rdi, r13
    call zval_str
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    pop rax
    pop r13
    pop r12
    pop rbx
    ret

; Helper: set $menu[idx] = item
; rdi = idx, rsi = label, rdx = level, rcx = file
_set_top_menu:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    mov rsi, rdx
    mov rdx, rcx
    xor ecx, ecx
    call _mk_menu_item
    mov rdi, rax
    call zval_array
    mov rdi, [g_menu]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_int
    pop rbx
    ret

; Helper: set $submenu[parent][idx] = item
; rdi = parent Str*, rsi = idx, rdx = label Str*, rcx = level, r8 = file Str*, r9 = already_tr
_set_sub_menu:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; parent
    mov r12, rsi                ; idx
    mov rdi, rdx                ; label
    mov rsi, rcx                ; level
    mov rdx, r8                 ; file
    mov rcx, r9                 ; already_tr
    call _mk_menu_item
    mov r13, rax                ; item array

    mov rdi, [g_submenu]
    mov rsi, rbx
    call arr_get_str
    test rax, rax
    jnz .have_par
    call arr_new
    push rax
    mov rdi, rax
    call zval_array
    mov rdi, [g_submenu]
    mov rsi, rbx
    mov rdx, rax
    call arr_set_str
    pop rax
    jmp .set_slot
.have_par:
    mov rax, [rax + ZVAL_VAL]
.set_slot:
    push rax
    mov rdi, r13
    call zval_array
    pop rdi
    mov rsi, r12
    mov rdx, rax
    call arr_set_int
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/menu.php:1
; void wp_admin_menu(void)
; ============================================================================
global wp_admin_menu
wp_admin_menu:
    push rbx
    push r12
    sub rsp, 8

    call arr_new
    mov [g_menu], rax
    call arr_new
    mov [g_submenu], rax
    call arr_new
    mov [g_adm_admin_page_hooks], rax

    ; Top-level menu entries
    mov rdi, 0
    lea rsi, [s_m_dash]
    mov rdx, 0
    lea rcx, [s_fn_index]
    call _set_top_menu

    mov rdi, 5
    lea rsi, [s_m_write]
    mov rdx, 1
    lea rcx, [s_fn_post]
    call _set_top_menu

    mov rdi, 10
    lea rsi, [s_m_manage]
    mov rdx, 1
    lea rcx, [s_fn_edit]
    call _set_top_menu

    mov rdi, 20
    lea rsi, [s_m_links]
    mov rdx, 5
    lea rcx, [s_fn_link_manager]
    call _set_top_menu

    mov rdi, 25
    lea rsi, [s_m_pres]
    mov rdx, 8
    lea rcx, [s_fn_themes]
    call _set_top_menu

    mov rdi, 30
    lea rsi, [s_m_plugins]
    mov rdx, 8
    lea rcx, [s_fn_plugins]
    call _set_top_menu

    mov rdi, 35
    lea rsi, [s_m_users]
    mov rdx, 0
    lea rcx, [s_fn_profile]
    call _set_top_menu

    mov rdi, 40
    lea rsi, [s_m_options]
    mov rdx, 6
    lea rcx, [s_fn_opt_general]
    call _set_top_menu

    ; Conditional WPASM Security menu [42] when wpasm-security plugin is active
    call wpasm_sec_is_active
    test rax, rax
    jz .after_sec_menu
    mov rdi, 42
    lea rsi, [s_m_security]
    mov rdx, 8
    lea rcx, [s_fn_security]
    call _set_top_menu
.after_sec_menu:

    ; Conditional Upload menu [45]
    lea rdi, [s_ad_k_use_fu_bytes]
    call adm_opt_int
    test rax, rax
    jz .submenus
    lea rdi, [s_ad_k_fu_lvl_bytes]
    call adm_opt_int
    mov rdx, rax
    mov rdi, 45
    lea rsi, [s_m_upload]
    lea rcx, [s_fn_upload]
    call _set_top_menu

.submenus:
    ; post.php
    lea rdi, [s_fn_post]
    mov rsi, 5
    lea rdx, [s_m_wpost]
    mov rcx, 1
    lea r8, [s_fn_post]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_post]
    mov rsi, 10
    lea rdx, [s_m_wpage]
    mov rcx, 5
    lea r8, [s_fn_page_new]
    xor r9d, r9d
    call _set_sub_menu

    ; edit.php
    lea rdi, [s_fn_edit]
    mov rsi, 5
    lea rdx, [s_m_posts]
    mov rcx, 1
    lea r8, [s_fn_edit]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_edit]
    mov rsi, 10
    lea rdx, [s_m_pages]
    mov rcx, 5
    lea r8, [s_fn_edit_pages]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_edit]
    mov rsi, 15
    lea rdx, [s_m_cats]
    mov rcx, 1
    lea r8, [s_fn_categories]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_edit]
    mov rsi, 20
    lea rdx, [s_m_comments]
    mov rcx, 1
    lea r8, [s_fn_edit_comments]
    xor r9d, r9d
    call _set_sub_menu

    ; Awaiting Moderation (%s)
    mov rdi, 128
    call adm_new_buf
    mov rbx, rax
    BUF_LIT rbx, s_ad_sql_mod1
    BUF_STR rbx, [g_wpdb + WPDB_COMMENTS]
    BUF_LIT rbx, s_ad_sql_mod2
    mov rdi, rbx
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .got_mod
    lea rax, [s_ad_zero]
.got_mod:
    push rax
    lea rdi, [s_m_mod_fmt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    mov rdx, rax
    lea rdi, [s_fn_edit]
    mov rsi, 25
    mov rcx, 1
    lea r8, [s_fn_moderation]
    mov r9, 1                   ; already translated
    call _set_sub_menu

    lea rdi, [s_fn_edit]
    mov rsi, 30
    lea rdx, [s_m_files]
    mov rcx, 8
    lea r8, [s_fn_templates]
    xor r9d, r9d
    call _set_sub_menu

    ; link-manager.php
    lea rdi, [s_fn_link_manager]
    mov rsi, 5
    lea rdx, [s_m_mlinks]
    mov rcx, 5
    lea r8, [s_fn_link_manager]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_link_manager]
    mov rsi, 10
    lea rdx, [s_m_addlink]
    mov rcx, 5
    lea r8, [s_fn_link_add]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_link_manager]
    mov rsi, 15
    lea rdx, [s_m_linkcats]
    mov rcx, 5
    lea r8, [s_fn_link_cats]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_link_manager]
    mov rsi, 20
    lea rdx, [s_m_implinks]
    mov rcx, 5
    lea r8, [s_fn_link_import]
    xor r9d, r9d
    call _set_sub_menu

    ; profile.php
    lea rdi, [s_fn_profile]
    mov rsi, 5
    lea rdx, [s_m_yourprof]
    mov rcx, 0
    lea r8, [s_fn_profile]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_profile]
    mov rsi, 10
    lea rdx, [s_m_authusers]
    mov rcx, 5
    lea r8, [s_fn_users]
    xor r9d, r9d
    call _set_sub_menu

    ; options-general.php
    lea rdi, [s_fn_opt_general]
    mov rsi, 5
    lea rdx, [s_m_general]
    mov rcx, 6
    lea r8, [s_fn_opt_general]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_opt_general]
    mov rsi, 10
    lea rdx, [s_m_writing]
    mov rcx, 6
    lea r8, [s_fn_opt_writing]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_opt_general]
    mov rsi, 15
    lea rdx, [s_m_reading]
    mov rcx, 6
    lea r8, [s_fn_opt_reading]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_opt_general]
    mov rsi, 20
    lea rdx, [s_m_discuss]
    mov rcx, 6
    lea r8, [s_fn_opt_discuss]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_opt_general]
    mov rsi, 25
    lea rdx, [s_m_perma]
    mov rcx, 6
    lea r8, [s_fn_opt_permalink]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_opt_general]
    mov rsi, 30
    lea rdx, [s_m_misc]
    mov rcx, 6
    lea r8, [s_fn_opt_misc]
    xor r9d, r9d
    call _set_sub_menu

    ; plugins.php
    lea rdi, [s_fn_plugins]
    mov rsi, 5
    lea rdx, [s_m_plugins]
    mov rcx, 8
    lea r8, [s_fn_plugins]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_plugins]
    mov rsi, 10
    lea rdx, [s_m_pluged]
    mov rcx, 8
    lea r8, [s_fn_plugin_editor]
    xor r9d, r9d
    call _set_sub_menu

    ; themes.php
    lea rdi, [s_fn_themes]
    mov rsi, 5
    lea rdx, [s_m_themes]
    mov rcx, 8
    lea r8, [s_fn_themes]
    xor r9d, r9d
    call _set_sub_menu

    lea rdi, [s_fn_themes]
    mov rsi, 10
    lea rdx, [s_m_themeed]
    mov rcx, 8
    lea r8, [s_fn_theme_editor]
    xor r9d, r9d
    call _set_sub_menu

    ; Populate admin_page_hooks from $menu
    mov rbx, [g_menu]
    mov rdi, rbx
    call arr_iter_reset
.hloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .hdone
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .hloop
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    push rax                    ; file
    mov rdi, r12
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    xor esi, esi
    call sanitize_title
    mov rdi, rax
    call zval_str
    pop rsi                     ; file
    mov rdi, [g_adm_admin_page_hooks]
    mov rdx, rax
    call arr_set_str
    jmp .hloop
.hdone:
    lea rdi, [s_ad_hk_menu]
    xor esi, esi
    xor edx, edx
    call do_action

    mov rdi, [g_menu]
    call arr_ksort

    call user_can_access_admin_page
    test rax, rax
    jnz .ok
    lea rdi, [s_ad_err_perm]
    call adm_die_tr
.ok:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin.php:1
; void wp_admin_boot(void) — idempotent require_once('admin.php')
; ============================================================================
global wp_admin_boot
wp_admin_boot:
    cmp qword [g_adm_admin_booted], 0
    je .run
    ret
.run:
    push rbx
    push r12
    sub rsp, 8
    mov qword [g_adm_admin_booted], 1

    ; Register pimp_firefox on admin_footer (admin-functions.php:1101)
    lea rdi, [s_ad_hk_footer]
    lea rsi, [pimp_firefox]
    mov rdx, 10
    mov rcx, 1
    call add_action

    ; If hello.php is in active_plugins, register dolly_css on admin_head & hello_dolly on admin_footer
    lea rdi, [s_ad_hello_php]
    call _ad_is_plugin_active
    test rax, rax
    jz .after_hello_hook
    lea rdi, [s_ad_hk_head]
    lea rsi, [_ad_dolly_css]
    mov rdx, 10
    mov rcx, 1
    call add_action
    lea rdi, [s_ad_hk_footer]
    lea rsi, [_ad_hello_dolly]
    mov rdx, 10
    mov rcx, 1
    call add_action
.after_hello_hook:

    call auth_redirect

    ; No-cache headers (admin.php:10-13)
    lea rdi, [s_ad_h_exp]
    mov rsi, 1
    xor edx, edx
    call http_header

    call rt_time
    lea rdi, [s_ad_h_lm_fmt]
    mov rsi, rax
    call rt_gmdate
    lea rdi, [s_ad_h_lm1]
    mov rsi, rax
    lea rdx, [s_ad_h_lm2]
    call adm_str_cat3
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_ad_h_cc]
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_ad_h_pr]
    mov rsi, 1
    xor edx, edx
    call http_header

    call update_category_cache
    call get_currentuserinfo

    lea rdi, [s_ad_k_ppp_bytes]
    call adm_opt_int
    mov [g_posts_per_page], rax
    lea rdi, [s_ad_k_wts_bytes]
    call adm_opt_str
    mov [g_what_to_show], rax
    lea rdi, [s_ad_k_df_bytes]
    call adm_opt_str
    mov [g_adm_date_format], rax
    lea rdi, [s_ad_k_tf_bytes]
    call adm_opt_str
    mov [g_adm_time_format], rax

    ; Populate $wpvarstoreset from POST / GET
    lea rdi, [s_ad_k_profile_bytes]
    call adm_req_str
    mov [g_adm_profile], rax
    lea rdi, [s_ad_k_redirect_bytes]
    call adm_req_str
    mov [g_adm_redirect], rax
    lea rdi, [s_ad_k_redirurl_bytes]
    call adm_req_str
    mov [g_adm_redirect_url], rax
    lea rdi, [s_ad_k_a_bytes]
    call adm_req_str
    mov [g_adm_a], rax
    lea rdi, [s_ad_k_poptitle_bytes]
    call adm_req_str
    mov [g_adm_popuptitle], rax
    lea rdi, [s_ad_k_popurl_bytes]
    call adm_req_str
    mov [g_adm_popupurl], rax
    lea rdi, [s_ad_k_text_bytes]
    call adm_req_str
    mov [g_adm_text], rax
    lea rdi, [s_ad_k_tb_bytes]
    call adm_req_str
    mov [g_adm_trackback], rax
    lea rdi, [s_ad_k_pb_bytes]
    call adm_req_str
    mov [g_adm_pingback], rax

    call wp_admin_menu

    ; Handle plugin admin pages (?page=...) — PATCHED (admin.php:43-72)
    mov rdi, [g_GET]
    lea rsi, [s_ad_k_page_bytes]
    call adm_arr_isset
    test rax, rax
    jz .done

    lea rdi, [s_ad_k_page_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    call plugin_basename
    mov [g_adm_plugin_page], rax
    mov rbx, rax

    call user_can_access_admin_page
    test rax, rax
    jnz .pg_perm_ok
    lea rdi, [s_ad_err_perm]
    call adm_die_tr
.pg_perm_ok:
    mov rdi, rbx
    mov rsi, [g_pagenow]
    call get_plugin_page_hook
    test rax, rax
    jz .pg_check_file
    cmp qword [rax + STR_LEN], 0
    je .pg_check_file
    mov r12, rax
    mov rdi, [g_GET]
    lea rsi, [s_ad_k_noheader_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .pg_do_hook
    call wp_admin_header
.pg_do_hook:
    mov rdi, r12
    xor esi, esi
    xor edx, edx
    call do_action
    jmp .pg_footer

.pg_check_file:
    mov rdi, rbx
    xor esi, esi
    call validate_file
    test rax, rax
    jz .pg_valid
    lea rdi, [s_ad_err_invpg]
    call adm_die_tr
.pg_valid:
    ; admin.php:60-71: check file_exists(ABSPATH . "wp-content/plugins/$plugin_page")
    mov rdi, rbx
    call _ad_plugin_file_exists
    test rax, rax
    jz .pg_cant_load

    mov rdi, [g_GET]
    lea rsi, [s_ad_k_noheader_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .pg_inc_plug
    call wp_admin_header
.pg_inc_plug:
    ; If the plugin is already active, PHP 4.4's include() aborts on function redeclaration
    ; right after admin-header.php with 0 additional output.
    mov rdi, rbx
    call _ad_is_plugin_active
    test rax, rax
    jnz .pg_abort_clean
.pg_footer:
    call wp_admin_footer
.pg_abort_clean:
    xor edi, edi
    call wp_die_abort

.pg_cant_load:
    mov rdi, rbx
    mov rsi, 1
    call wp_specialchars
    push rax
    lea rdi, [s_ad_err_cantld]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_sprintf1
    mov rdi, rax
    call adm_die

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; file_exists(ABSPATH . "wp-content/plugins/" . file)
_ad_plugin_file_exists:
    sub rsp, 8
    mov rdx, rdi
    mov rdi, [g_abspath]
    lea rsi, [s_ad_plug_pfx]
    call adm_str_cat3
    mov rdi, rax
    add rsp, 8
    jmp adm_file_exists

; Helper: _ad_is_plugin_active(Str* plugin_file) -> 1 if in active_plugins option, else 0
_ad_is_plugin_active:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    lea rdi, [s_ad_k_active_plugs]
    call get_option_zval
    test rax, rax
    jz .no
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .no
    mov r12, [rax + ZVAL_VAL]
    mov rdi, r12
    call arr_iter_reset
.loop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .no
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .yes
    jmp .loop
.yes:
    mov eax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret
.no:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret

; Hello Dolly admin_head CSS callback (wp-content/plugins/hello.php:60-74)
_ad_dolly_css:
    sub rsp, 8
    ECHO_LIT s_ad_dolly_css
    xor eax, eax
    add rsp, 8
    ret

_ad_hello_dolly:
    sub rsp, 8
    ECHO_LIT s_ad_dolly_p
    xor eax, eax
    add rsp, 8
    ret

; Direct-hit admin fragment handlers (PHP 4.4 parity without admin.php boot)
_ad_direct_admin_footer:
    sub rsp, 8
    ECHO_LIT s_af_f1
    add rsp, 8
    ret

_ad_direct_edit_form:
    sub rsp, 8
    ECHO_LIT s_dir_edit_form
    add rsp, 8
    ret

_ad_direct_link_parse_opml:
    sub rsp, 8
    ECHO_LIT s_dir_opml_err
    add rsp, 8
    ret

_ad_direct_menu_header:
    sub rsp, 8
    ECHO_LIT s_mh_ul1_o
    add rsp, 8
    ret

_ad_direct_options_head:
    sub rsp, 8
    ECHO_LIT s_oh_br
    add rsp, 8
    ret

; Direct handler for /wp-admin/admin.php
global wp_admin_page_handler
wp_admin_page_handler:
    jmp wp_admin_boot

; ============================================================================
; source: wp-admin/menu-header.php:1
; void wp_admin_menu_header(void)
; ============================================================================
global wp_admin_menu_header
wp_admin_menu_header:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24

    ECHO_LIT s_mh_ul1_o

    ; $self = preg_replace('|^.*/wp-admin/|i', '', stripslashes($_SERVER['PHP_SELF']));
    ; $self = preg_replace('|^.*/plugins/|i', '', $self);
    lea rdi, [s_ad_k_phpself_bytes]
    call adm_server_str
    mov rdi, rax
    call str_stripslashes
    mov r12, rax
    lea rdi, [s_ad_re_admin]
    call regex_compile
    test rax, rax
    jz .re2
    mov rdi, rax
    lea rsi, [s_fn_empty]
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.re2:
    lea rdi, [s_ad_re_plug]
    call regex_compile
    test rax, rax
    jz .got_self
    mov rdi, rax
    lea rsi, [s_fn_empty]
    mov rdx, r12
    xor ecx, ecx
    call regex_replace
    mov r12, rax
.got_self:
    ; If PHP_SELF didn't yield a filename, fall back to g_pagenow
    cmp qword [r12 + STR_LEN], 0
    jne .have_self
    mov r12, [g_pagenow]
.have_self:
    mov [rsp + 0], r12          ; $self

    call get_admin_page_parent
    mov r13, rax                ; $parent_file
    mov [rsp + 8], r13

    lea rdi, [s_ad_k_siteurl_bytes]
    call adm_opt_str
    mov [rsp + 16], rax         ; siteurl

    mov rbx, [g_menu]
    test rbx, rbx
    jz .after_top
    mov rdi, rbx
    call arr_iter_reset
.tloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .after_top
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .tloop
    mov r14, [rax + ZVAL_VAL]   ; item [0]=name, [1]=level, [2]=file

    ; Check user_level >= item[1]
    mov rdi, r14
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    cmp [g_user_level], rax
    jl .tloop

    mov rdi, r14
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r15, rax                ; item[2] (file)

    ; Determine $class
    lea r12, [s_fn_empty]
    mov rdi, [rsp + 8]          ; parent_file
    test rdi, rdi
    jz .chk_self_eq
    cmp qword [rdi + STR_LEN], 0
    je .chk_self_eq
    mov rsi, r15
    call str_eq
    test rax, rax
    jz .emit_top
    lea r12, [s_ad_cur_cls]
    jmp .emit_top
.chk_self_eq:
    mov rdi, [rsp + 0]
    mov rsi, r15
    call str_eq
    test rax, rax
    jz .emit_top
    lea r12, [s_ad_cur_cls]

.emit_top:
    ECHO_LIT s_mh_li_o
    mov rdi, [rsp + 16]
    call adm_echo_s
    mov rdi, r15
    call _ad_plugin_file_exists
    test rax, rax
    jz .top_core_url
    ECHO_LIT s_mh_ad_pg
    jmp .top_file
.top_core_url:
    ECHO_LIT s_mh_ad_pfx
.top_file:
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_mh_sq
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_mh_gt
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_mh_li_c
    jmp .tloop

.after_top:
    ; Logout item
    ECHO_LIT s_mh_last1
    mov rdi, [rsp + 16]
    call adm_echo_s
    call wpasm_sec_get_login_path
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_mh_last2
    ECHO_E s_mh_tr_logout
    ECHO_LIT s_mh_last3

    mov rdi, [g_userdata]
    lea rsi, [s_ad_k_unick_bytes]
    call adm_arr_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    push rax
    lea rdi, [s_mh_tr_loutfmt]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1
    ECHO_LIT s_mh_last4

    ; Submenu
    mov r13, [rsp + 8]          ; parent_file
    test r13, r13
    jz .done
    cmp qword [r13 + STR_LEN], 0
    je .done
    mov rdi, [g_submenu]
    test rdi, rdi
    jz .done
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov rbx, [rax + ZVAL_VAL]

    ECHO_LIT s_mh_ul2_o
    mov rdi, rbx
    call arr_iter_reset
.sloop:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .s_end
    mov rax, [rax + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .sloop
    mov r14, [rax + ZVAL_VAL]

    mov rdi, r14
    mov rsi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    cmp [g_user_level], rax
    jl .sloop

    mov rdi, r14
    mov rsi, 2
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov r15, rax                ; item[2]

    lea r12, [s_fn_empty]
    mov rdi, [g_submenu_file]
    test rdi, rdi
    jz .s_chk_self
    cmp qword [rdi + STR_LEN], 0
    je .s_chk_self
    mov rsi, r15
    call str_eq
    test rax, rax
    jz .emit_sub
    lea r12, [s_ad_cur_cls]
    jmp .emit_sub
.s_chk_self:
    mov rdi, [g_adm_plugin_page]
    test rdi, rdi
    jz .s_cmp_self
    cmp qword [rdi + STR_LEN], 0
    je .s_cmp_self
    mov rsi, r15
    call str_eq
    test rax, rax
    jz .emit_sub
    lea r12, [s_ad_cur_cls]
    jmp .emit_sub
.s_cmp_self:
    mov rdi, [rsp + 0]
    mov rsi, r15
    call str_eq
    test rax, rax
    jz .emit_sub
    lea r12, [s_ad_cur_cls]

.emit_sub:
    ECHO_LIT s_mh_li_o
    mov rdi, [rsp + 16]
    call adm_echo_s
    mov rdi, r15
    mov rsi, r13
    call get_plugin_page_hook
    test rax, rax
    jz .sub_check_file
    cmp qword [rax + STR_LEN], 0
    jne .sub_plugin_url
.sub_check_file:
    mov rdi, r15
    call _ad_plugin_file_exists
    test rax, rax
    jz .sub_core_url
.sub_plugin_url:
    mov rdi, [g_pagenow]
    lea rsi, [s_fn_admin]
    call str_eq
    test rax, rax
    jz .sub_parent_url
    ECHO_LIT s_mh_ad_pg
    jmp .sub_file
.sub_parent_url:
    ECHO_LIT s_mh_ad_pfx
    mov rdi, r13
    call adm_echo_s
    ECHO_LIT s_mh_q_pg
    jmp .sub_file
.sub_core_url:
    ECHO_LIT s_mh_ad_pfx
.sub_file:
    mov rdi, r15
    call adm_echo_s
    ECHO_LIT s_mh_sq
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_mh_gt
    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_mh_li_c
    jmp .sloop

.s_end:
    ECHO_LIT s_mh_ul2_c
.done:
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/options-head.php:1
; void wp_admin_options_head(void)
; ============================================================================
global wp_admin_options_head
wp_admin_options_head:
    sub rsp, 8
    lea rdi, [s_ad_k_action_bytes]
    call adm_req_str
    mov [g_adm_action], rax
    lea rdi, [s_ad_k_standal_bytes]
    call adm_req_int
    mov [g_adm_standalone], rax

    ECHO_LIT s_oh_br
    mov rdi, [g_GET]
    lea rsi, [s_ad_k_updated_bytes]
    call adm_arr_isset
    test rax, rax
    jz .done
    ECHO_LIT s_oh_upd1
    ECHO_E s_oh_tr_saved
    ECHO_LIT s_oh_upd2
.done:
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/admin-header.php:1
; void wp_admin_header(void)
; ============================================================================
global wp_admin_header
wp_admin_header:
    cmp qword [g_adm_header_sent], 0
    je .run
    ret
.run:
    push rbx
    push r12
    sub rsp, 8
    mov qword [g_adm_header_sent], 1

    ; Content-type header
    lea rdi, [s_ad_k_htmltype_bytes]
    call adm_opt_str
    mov rbx, rax
    lea rdi, [s_ad_k_charset_bytes]
    call adm_opt_str
    mov r12, rax
    lea rdi, [s_ad_h_ct1]
    mov rsi, rbx
    lea rdx, [s_ad_h_ct2]
    mov rcx, r12
    call adm_str_cat4
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    call http_header

    ; if (!isset($_GET['page'])) require_once('admin.php');
    mov rdi, [g_GET]
    lea rsi, [s_ad_k_page_bytes]
    call adm_arr_isset
    test rax, rax
    jnz .skip_boot
    call wp_admin_boot
.skip_boot:
    call get_admin_page_title

    ECHO_LIT s_ah_1
    lea rdi, [s_ad_k_name]
    call bloginfo
    ECHO_LIT s_ah_2
    mov rdi, [g_title]
    call adm_echo_s
    ECHO_LIT s_ah_3
    lea rdi, [s_ad_k_siteurl_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ah_4
    lea rdi, [s_ad_k_version]
    call bloginfo
    ECHO_LIT s_ah_5
    lea rdi, [s_ad_k_htmltype]
    call bloginfo
    ECHO_LIT s_ah_6
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_ah_7
    ECHO_E s_ah_tr_showhid
    ECHO_LIT s_ah_8

    cmp qword [g_adm_xfn], 0
    je .no_xfn
    ECHO_LIT s_ah_xfn_js
.no_xfn:
    ECHO_LIT s_ah_9
    lea rdi, [s_ad_hk_head]
    xor esi, esi
    xor edx, edx
    call do_action
    ECHO_LIT s_ah_10

    lea rdi, [s_ad_k_blogname_bytes]
    call adm_opt_str
    mov rdi, rax
    call wptexturize
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ah_11
    lea rdi, [s_ad_k_home_bytes]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_ah_12
    ECHO_E s_ah_tr_viewsite
    ECHO_LIT s_ah_13

    call wp_admin_menu_header

    mov rdi, [g_parent_file]
    test rdi, rdi
    jz .done
    lea rsi, [s_fn_opt_general]
    call str_eq
    test rax, rax
    jz .done
    call wp_admin_options_head
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/admin-footer.php:1
; void wp_admin_footer(void)
; ============================================================================
global wp_admin_footer
wp_admin_footer:
    sub rsp, 8
    ECHO_LIT s_af_f1
    lea rdi, [s_ad_k_version]
    call bloginfo
    ECHO_LIT s_af_f2
    ECHO_E s_af_tr_docs
    ECHO_LIT s_af_f3
    ECHO_E s_af_tr_supp
    ECHO_LIT s_af_f4

    xor edi, edi
    mov rsi, 2
    call timer_stop
    push rax
    lea rdi, [s_af_tr_secs]
    xor esi, esi
    call __
    pop rsi
    mov rdi, rax
    call adm_echo_sprintf1

    ECHO_LIT s_af_f5
    lea rdi, [s_ad_hk_footer]
    xor esi, esi
    xor edx, edx
    call do_action
    ECHO_LIT s_af_f6
    add rsp, 8
    ret

; ============================================================================
; int64_t wp_admin_dispatch(Str* script_name)
; Routes EVERY /wp-admin/*.php script! Returns 1 if handled, 0 if unknown.
; ============================================================================
global wp_admin_dispatch
wp_admin_dispatch:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi                ; script_name

    ; Normalize script_name: strip any leading path up to last '/'
    test rbx, rbx
    jnz .norm
    lea rbx, [s_fn_index]
    jmp .lookup
.norm:
    cmp qword [rbx + STR_LEN], 0
    je .use_idx
    ; Strip leading path component if present
    mov rdi, rbx
    xor esi, esi
    call str_basename
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    jne .lookup
.use_idx:
    lea rbx, [s_fn_index]

.lookup:
    lea r12, [admin_dispatch_tbl]
.loop:
    mov rsi, [r12]
    test rsi, rsi
    jz .not_found
    mov rdi, rbx
    call str_eq
    test rax, rax
    jnz .found
    add r12, 16
    jmp .loop

.found:
    call wp_admin_reset_globals
    ; Set g_pagenow (map "" -> "index.php")
    cmp qword [rbx + STR_LEN], 0
    jne .set_pn
    lea rbx, [s_fn_index]
.set_pn:
    mov [g_pagenow], rbx
    mov qword [g_wp_query + WPQ_IS_ADMIN], 1

    mov rax, [r12 + 8]          ; handler fn ptr
    call rax
    mov rax, 1
    add rsp, 8
    pop r12
    pop rbx
    ret

.not_found:
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret
