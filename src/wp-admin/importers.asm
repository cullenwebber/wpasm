; ============================================================================
; src/wp-admin/importers.asm — WPASM 1.5.2 Importers (All 7, PATCHED)
; Ports (PATCHED: all 7 require auth_redirect + get_currentuserinfo + level>=8):
;   - wp-admin/import-mt.php
;   - wp-admin/import-rss.php
;   - wp-admin/import-livejournal.php
;   - wp-admin/import-blogger.php
;   - wp-admin/import-b2.php
;   - wp-admin/import-greymatter.php
;   - wp-admin/import-textpattern.php
; ============================================================================
default rel
%define WP_IMPL_A5_IMPORTERS
%include "admin_internal.inc"

section .rodata

; --- Keys & constants ---
DEFSTR s_im_k_step,             "step"
DEFSTR s_im_k_action,           "action"
DEFSTR s_im_k_step1,            "step1"
DEFSTR s_im_k_gmpath,           "gmpath"
DEFSTR s_im_k_archivespath,     "archivespath"
DEFSTR s_im_k_lastentry,        "lastentry"
DEFSTR s_im_k_user,             "user"
DEFSTR s_im_k_userselect,       "userselect"
DEFSTR s_im_k_ID,               "ID"
DEFSTR s_im_k_user_login,       "user_login"
DEFSTR s_im_k_Posted,           "Posted"
DEFSTR s_im_k_Body_html,        "Body_html"
DEFSTR s_im_k_Title,            "Title"
DEFSTR s_im_k_name,             "name"
DEFSTR s_im_k_email,            "email"
DEFSTR s_im_k_web,              "web"
DEFSTR s_im_k_ip,               "ip"
DEFSTR s_im_k_posted,           "posted"
DEFSTR s_im_k_message,          "message"
DEFSTR s_im_ct_hdr,             "Content-Type: text/html; charset=utf-8"
DEFSTR s_im_empty,              ""
DEFSTR s_im_nl,                 10
DEFSTR s_im_cr,                 13
DEFSTR s_im_crlf,               13, 10
DEFSTR s_im_space,              " "
DEFSTR s_im_slash,              "/"
DEFSTR s_im_colon,              ":"
DEFSTR s_im_pipe,               "|"
DEFSTR s_im_dash,               "-"
DEFSTR s_im_none_sel,           "#NONE#"
DEFSTR s_im_left_blank,         "left_blank"
DEFSTR s_im_changeme,           "changeme"
DEFSTR s_im_publish,            "publish"
DEFSTR s_im_open,               "open"
DEFSTR s_im_closed,             "closed"
DEFSTR s_im_PM,                 "PM"
DEFSTR s_im_AM,                 "AM"
DEFSTR s_im_12,                 "12"
DEFSTR s_im_00,                 "00"
DEFSTR s_im_fmt_Y,              "Y"
DEFSTR s_im_fmt_dt,             "Y-m-d H:i:s"
DEFSTR s_im_br_old,             "<br>"
DEFSTR s_im_br_new,             "<br />"
DEFSTR s_im_hr_old,             "<hr>"
DEFSTR s_im_hr_new,             "<hr />"
DEFSTR s_im_gm_br_old,          "|*|"
DEFSTR s_im_gm_br_new,          "<br />", 10
DEFSTR s_im_gm_more,            "<!--more--><br /><br />"
DEFSTR s_im_mt_more,            10, "<!--more-->", 10
DEFSTR s_im_mt_sep,             10, "--------", 10
DEFSTR s_im_mt_entry,           "--MT-ENTRY--"
DEFSTR s_im_mt_dash5,           "-----"
DEFSTR s_im_mt_comm_sep,        "-----", 10, "COMMENT:"
DEFSTR s_im_mt_ping_sep,        "-----", 10, "PING:"
DEFSTR s_im_mt_ping_d1,         "-----", 10, 10
DEFSTR s_im_mt_ping_d2,         "-----", 10
DEFSTR s_im_cdata_o,            "<![CDATA["
DEFSTR s_im_cdata_c,            "]]>"
DEFSTR s_im_bg_post_sep,        "<wordpresspost>"
DEFSTR s_im_bg_field_sep,       "|||"
DEFSTR s_im_bg_file_sfx,        "_01_wordpress.php"
DEFSTR s_im_dotdot_sl,          "../"
DEFSTR s_im_underscore,         "_"
DEFSTR s_im_gm_authors,         "gm-authors.cgi"
DEFSTR s_im_cgi_ext,            ".cgi"
DEFSTR s_im_zero_time,          " 00:00:00"
DEFSTR s_im_txp_host,           "localhost"
DEFSTR s_im_txp_user,           "username"
DEFSTR s_im_txp_pass,           "password"
DEFSTR s_im_txp_db,             "textpattern"
DEFSTR s_im_item_o,             "<item>"
DEFSTR s_im_item_c,             "</item>"
DEFSTR s_im_entry_o,            "<entry>"
DEFSTR s_im_entry_c,            "</entry>"
DEFSTR s_im_title_o,            "<title>"
DEFSTR s_im_title_c,            "</title>"
DEFSTR s_im_pubdate_o,          "<pubdate>"
DEFSTR s_im_pubdate_c,          "</pubdate>"
DEFSTR s_im_dcdate_o,           "<dc:date>"
DEFSTR s_im_dcdate_c,           "</dc:date>"
DEFSTR s_im_cat_o,              "<category>"
DEFSTR s_im_cat_c,              "</category>"
DEFSTR s_im_dcsub_o,            "<dc:subject>"
DEFSTR s_im_dcsub_c,            "</dc:subject>"
DEFSTR s_im_guid_o,             "<guid"
DEFSTR s_im_guid_c,             "</guid>"
DEFSTR s_im_ce_o,               "<content:encoded>"
DEFSTR s_im_ce_c,               "</content:encoded>"
DEFSTR s_im_desc_o,             "<description>"
DEFSTR s_im_desc_c,             "</description>"
DEFSTR s_im_subj_o,             "<subject>"
DEFSTR s_im_subj_c,             "</subject>"
DEFSTR s_im_evtime_o,           "<eventtime>"
DEFSTR s_im_evtime_c,           "</eventtime>"
DEFSTR s_im_event_o,            "<event>"
DEFSTR s_im_event_c,            "</event>"

; --- Translatable / Error Strings ---
DEFSTR s_im_tr_NoPerm,          "You do not have sufficient permissions to run importers."
DEFSTR s_im_mt_nofile,          "The file you specified does not seem to exist. Please check the path you've given."
DEFSTR s_im_mt_nomtexp,         "You must edit the MTEXPORT line as described on the <a href='import-mt.php'>previous page</a> to continue."
DEFSTR s_im_lj_noxml,           "You must edit the XMLFILE line as described on the <a href='import-rss.php'>previous page</a> to continue."
DEFSTR s_im_gm_wrong1,          "Wrong path, "
DEFSTR s_im_gm_wrong2,          10, "doesn't exist", 10, "on the server"
DEFSTR s_im_gm_err_usr,         "<strong>ERROR</strong>: couldn't register an user!"
DEFSTR s_im_gm_err_post,        "Error in posting..."
DEFSTR s_im_gm_err_comm,        "There is an error with the database, it can't store your comment.."
DEFSTR s_im_err_postid,         "couldn't get post ID"

; --- HTML headers & pages ---
DEFSTR s_im_mt_head,            '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, '<title>WPASM &rsaquo; Import from Movable Type</title>', 10, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10, '<style media="screen" type="text/css">', 10, 9, 'body {', 10, 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10, 9, 9, 'margin-left: 20%;', 10, 9, 9, 'margin-right: 20%;', 10, 9, '}', 10, 9, '#logo {', 10, 9, 9, 'margin: 0;', 10, 9, 9, 'padding: 0;', 10, 9, 9, 'background-image: url(http://wordpress.org/images/logo.png);', 10, 9, 9, 'background-repeat: no-repeat;', 10, 9, 9, 'height: 60px;', 10, 9, 9, 'border-bottom: 4px solid #333;', 10, 9, '}', 10, 9, '#logo a {', 10, 9, 9, 'display: block;', 10, 9, 9, 'text-decoration: none;', 10, 9, 9, 'text-indent: -100em;', 10, 9, 9, 'height: 60px;', 10, 9, '}', 10, 9, 'p {', 10, 9, 9, 'line-height: 140%;', 10, 9, '}', 10, 9, '#authors li ', 9, '{', 10, 9, 9, 'padding:3px;', 10, 9, 9, 'border: 1px solid #ccc;', 10, 9, 9, 'width: 40%;', 10, 9, 9, 'margin-bottom:2px;', 10, 9, '}', 10, 9, '</style>', 10, '</head><body> ', 10, '<h1 id="logo"><a href="http://wordpress.org">WPASM</a></h1> ', 10
DEFSTR s_im_mt_step0,           ' ', 10, '<p>Howdy! We&#8217;re about to begin the process to import all of your Movable Type entries into WPASM. Before we get started, you need to edit this file (<code>import-mt.php</code>) and change one line so we know where to find your MT export file. To make this easy put the import file into the <code>wp-admin</code> directory. Look for the line that says:</p>', 10, "<p><code>define('MTEXPORT', '');</code></p>", 10, '<p>and change it to</p>', 10, "<p><code>define('MTEXPORT', 'import.txt');</code></p>", 10, '<p>You have to do this manually for security reasons.</p>', 10, '<p>If you', 39, 've done that and you&#8217;re all ready, <a href="import-mt.php?step=1">let', 39, 's go</a>! Remember that the import process may take a minute or so if you have a large number of entries and comments. Think of all the rebuilding time you', 39, 'll be saving once it', 39, 's done. :)</p>', 10, '<p>The importer is smart enough not to import duplicates, so you can run this multiple times without worry if&#8212;for whatever reason&#8212;it doesn', 39, 't finish. If you get an <strong>out of memory</strong> error try splitting up the import file into pieces. </p>', 10

DEFSTR s_im_rss_head,           '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, '<title>WPASM &rsaquo; Import from RSS</title>', 10, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10, '<style media="screen" type="text/css">', 10, 9, 'body {', 10, 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10, 9, 9, 'margin-left: 20%;', 10, 9, 9, 'margin-right: 20%;', 10, 9, '}', 10, 9, '#logo {', 10, 9, 9, 'margin: 0;', 10, 9, 9, 'padding: 0;', 10, 9, 9, 'background-image: url(http://wordpress.org/images/logo.png);', 10, 9, 9, 'background-repeat: no-repeat;', 10, 9, 9, 'height: 60px;', 10, 9, 9, 'border-bottom: 4px solid #333;', 10, 9, '}', 10, 9, '#logo a {', 10, 9, 9, 'display: block;', 10, 9, 9, 'text-decoration: none;', 10, 9, 9, 'text-indent: -100em;', 10, 9, 9, 'height: 60px;', 10, 9, '}', 10, 9, 'p {', 10, 9, 9, 'line-height: 140%;', 10, 9, '}', 10, 9, '</style>', 10, '</head><body> ', 10, '<h1 id="logo"><a href="http://wordpress.org/">WPASM</a></h1> ', 10
DEFSTR s_im_rss_step0,          ' ', 10, '<p>Howdy! This importer allows you to extract posts from any RSS 2.0 file into your blog. This is useful if you want to import your posts from a system that is not handled by a custom import tool. To get started you must edit the following line in this file (<code>import-rss.php</code>) </p>', 10, "<p><code>define('RSSFILE', '');</code></p>", 10, '<p>You want to define where the RSS file we', 39, 'll be working with is, for example: </p>', 10, "<p><code>define('RSSFILE', 'rss.xml');</code></p>", 10, '<p>You have to do this manually for security reasons. When you', 39, 're done reload this page and we', 39, 'll take you to the next step.</p>', 10
DEFSTR s_im_lj_step0,           ' ', 10, '<p>Howdy! This importer allows you to extract posts from a LiveJournal XML export file. To get started you must edit the following line in this file (<code>import-livejournal.php</code>) </p>', 10, "<p><code>define('XMLFILE', '');</code></p>", 10, '<p>You want to define where the XML file we', 39, 'll be working with is, for example: </p>', 10, "<p><code>define('XMLFILE', '2002-04.xml');</code></p>", 10, '<p>You have to do this manually for security reasons.</p>', 10, '<p>If you', 39, 've done that and you&#8217;re all ready, <a href="import-livejournal.php?step=1">let', 39, 's go</a>!</p>', 10

DEFSTR s_im_bg_def,             '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="en">', 10, 9, '<title>Blogger to WPASM Import Utility</title>', 10, 9, '<link rel="stylesheet" href="wp-admin.css" type="text/css">', 10, '</head>', 10, 10, '<body>', 10, '<div class="wrap">', 10, '<h1>Blogger to <img src="../wp-images/wpminilogo.png" width="50" height="50" border="0" alt="WPASM" align="top" /></h1>', 10, '<p>This is a basic Blogger to WPASM import script.</p>', 10, '<p>What it does:</p>', 10, '<ul>', 10, 9, '<li>Parses your archives to retrieve your blogger posts.</li>', 10, 9, '<li>Adds an author whenever it sees a new nickname, all authors are imported at level 1, with a default profile and the password ', 39, 'password', 39, '</li>', 10, '</ul>', 10, '<p>What it does not:</p>', 10, '<ul>', 10, 9, '<li>It sucks at making coffee.</li>', 10, 9, '<li>It always forgets to call back.</li>', 10, '</ul>', 10, 10, '<h2>First step: Install WPASM</h2>', 10, '<p>Install the WPASM blog as explained in the <a href="../readme.html">read me</a>, then immediately come back here.</p>', 10, 10, '<h3>Second step: let', 39, 's play with Blogger</h3>', 10, '<p>Log into your Blogger account.<br />', 10, 'Go to the Settings, and make Blogger publish your files in the directory where your WPASM resides. Change the Date/Time format to be mm/dd/yyyy hh:mm:ss AM/PM (the first choice in the dropdown menu). In Archives: set the frequency to ', 39, 'monthly', 39, ' and the archive filename to ', 39, 'wordpress.php', 39, ' (without the quotes), set the ftp archive path to make Blogger publish the archives in your WPASM directory. Click ', 39, 'save changes', 39, '.<br />', 10, 'Go to the Templates. Replace your existing template with this line (copy and paste):', 10, '<blockquote>&lt;Blogger>&lt;wordpresspost>&lt;$BlogItemDateTime$>|||&lt;$BlogItemAuthorNickname$>|||&lt;$BlogItemBody$>|||&lt;$BlogItemNumber$>|||&lt;$BlogItemSubject$>&lt;/Blogger></blockquote>', 10, 'Go to the Archives, and click ', 39, 'republish all', 39, '.<br />', 10, 'Check in your FTP that you', 39, 've got the archive files published. They should look like this example: <code>2001_10_01_wordpress.php</code>. If they aren', 39, 't there, redo the republish process.</p>', 10, '<p>You', 39, 're done with the hard part. :)</p>', 10, 10, '<form name="stepOne" method="get">', 10, '<input type="hidden" name="action" value="step1" />', 10, '<h3>Third step: w00t, let', 39, 's click OK:</h3>', 10, '<p>When you', 39, 're ready, click OK to start importing: <input type="submit" name="submit" value="OK" /><br /><br />', 10, '<i>Note: the script might take some time, like 1 second for 100 entries', 10, 'imported. DO NOT STOP IT or else you won', 39, 't have a complete import.</i></p>', 10, '</form>', 10, '</div>', 10, '</body>', 10, '</html>', 10, 9
DEFSTR s_im_bg_s1_h,            '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="en">', 10, 9, '<title>Blogger to WPASM - Converting...</title>', 10, 9, '<link rel="stylesheet" href="wp-admin.css" type="text/css">', 10, '</head>', 10, '<body>', 10, '<div class="wrap">', 10, '<h1>Blogger to <img src="../wp-images/wpminilogo.png" width="50" height="50" border="0" alt="WPASM" align="top" /></h1>', 10, '<p>The importer is running...</p>', 10, '<ul>', 10, 9, '<li>Importing posts and users', 10, 9, 9, '<ul>'
DEFSTR s_im_bg_s1_f,            10, '</ul>', 10, '<strong>Done</strong>', 10, '</li>', 10, '</ul>', 10, '<p>&nbsp;</p>', 10, '<p>Completed Blogger to WPASM import!</p>', 10, '<p>Now you can go and <a href="../wp-login.php">log in</a>, have fun!</p>', 10, '</div>', 10, '</body>', 10, '</html>', 10

DEFSTR s_im_b2_head,            '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, 9, '<title>WPASM &#8212; b2 Conversion</title>', 10, 9, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10, 9, '<style media="screen" type="text/css">', 10, 9, 'body {', 10, 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10, 9, 9, 'margin-left: 15%;', 10, 9, 9, 'margin-right: 15%;', 10, 9, '}', 10, 9, '#logo {', 10, 9, 9, 'margin: 0;', 10, 9, 9, 'padding: 0;', 10, 9, 9, 'background-image: url(http://wordpress.org/images/wordpress.gif);', 10, 9, 9, 'background-repeat: no-repeat;', 10, 9, 9, 'height: 60px;', 10, 9, 9, 'border-bottom: 4px solid #333;', 10, 9, '}', 10, 9, '#logo a {', 10, 9, 9, 'display: block;', 10, 9, 9, 'height: 60px;', 10, 9, '}', 10, 9, '#logo a span {', 10, 9, 9, 'display: none;', 10, 9, '}', 10, 9, 'p, li {', 10, 9, 9, 'line-height: 140%;', 10, 9, '}', 10, 9, '</style>', 10, '</head>', 10, '<body>', 10, '<h1 id="logo"><a href="http://wordpress.org"><span>WPASM</span></a></h1>', 10
DEFSTR s_im_b2_step0,           '<p>Welcome to WPASM. Since you&#8217;re upgrading from b2 everything should be relatively ', 10, '  familiar to you. Here are some notes on upgrading:</p>', 10, '<ul>', 10, '  <li>If you&#8217;re using an older version of b2, it', 39, 's probably a good idea to upgrade ', 10, '    to at least .61 before making the leap to WPASM.</li>', 10, '  <li>The templates are so much better, and there is so much more going on than ', 10, '    before it&#8217;s probably worth it to start from scratch and work back to your ', 10, '    design.</li>', 10, '  <li>You need to transfer some of your settings from your old <code>b2config.php</code>', 10, '    to <code>wp-config.php</code> file.</li>', 10, '  <li>WPASM issues should be discussed in our <a href="http://wordpress.org/support/">support ', 10, '    forums</a>.</li>', 10, '  <li><strong>Back up</strong> your database before you do anything. Yes, you.</li>', 10, '</ul>', 10, '<p>Have you looked at the <a href="../readme.html">readme</a>? If ', 10, '  you&#8217;re all ready, <a href="import-b2.php?step=1">let&#8217;s go</a>!</p>', 10
DEFSTR s_im_b2_s1_h,            '<h1>Step 1</h1>', 10, '<p>Okay first we&#8217;re going to set up the links database. This will allow you to host your own blogroll, complete with Weblogs.com updates.</p>', 10, '<p>Installing WP-Links.</p>', 10, '<p>Checking for tables...</p>', 10
DEFSTR s_im_b2_s1_f,            '<p>Did you defeat the boss monster at the end? Good, then you&#8217;re ready for ', 10, '  <a href="import-b2.php?step=2">Step 2</a>.</p>', 10
DEFSTR s_im_b2_s2_1,            '<h1>Step 2</h1>', 10, '<p>First we&#8217;re going to add excerpt, post, and password functionality...</p>', 10
DEFSTR s_im_b2_s2_2,            10, '<p>That went well! Now let', 39, 's clean up the b2 database structure a bit...</p>', 10
DEFSTR s_im_b2_s2_3,            10, '<p>One down, two to go...</p>', 10, 10, '<p>So far so good.</p>', 10
DEFSTR s_im_b2_s2_4,            10, '<p>Almost there...</p>', 10
DEFSTR s_im_b2_s2_5,            10, '<p>Welcome to the family. <a href="../">Have fun</a>!</p>', 10

DEFSTR s_im_gm_head,            10, '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, '<title>WPASM &rsaquo; Import from GreyMatter</title>', 10, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10, '<style media="screen" type="text/css">', 10, 9, 'body {', 10, 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10, 9, 9, 'margin-left: 20%;', 10, 9, 9, 'margin-right: 20%;', 10, 9, '}', 10, 9, '#logo {', 10, 9, 9, 'margin: 0;', 10, 9, 9, 'padding: 0;', 10, 9, 9, 'background-image: url(http://wordpress.org/images/logo.png);', 10, 9, 9, 'background-repeat: no-repeat;', 10, 9, 9, 'height: 60px;', 10, 9, 9, 'border-bottom: 4px solid #333;', 10, 9, '}', 10, 9, '#logo a {', 10, 9, 9, 'display: block;', 10, 9, 9, 'text-decoration: none;', 10, 9, 9, 'text-indent: -100em;', 10, 9, 9, 'height: 60px;', 10, 9, '}', 10, 9, 'p {', 10, 9, 9, 'line-height: 140%;', 10, 9, '}', 10, 9, '#authors li ', 9, '{', 10, 9, 9, 'padding:3px;', 10, 9, 9, 'border: 1px solid #ccc;', 10, 9, 9, 'width: 40%;', 10, 9, 9, 'margin-bottom:2px;', 10, 9, '}', 10, 9, '</style>', 10, '</head><body> ', 10, '<h1 id="logo"><a href="http://wordpress.org">WPASM</a></h1> ', 10, 10
DEFSTR s_im_gm_def,             10, '<p>This is a basic GreyMatter to WPASM import script.</p>', 10, '<p>What it does:</p>', 10, '<ul>', 10, '<li>parses gm-authors.cgi to import authors: everyone is imported at level 1</li>', 10, '<li>parses the entries cgi files to import posts, comments, and karma on posts (although karma is not used on WPASM); if authors are found not to be in gm-authors.cgi, imports them at level 0</li>', 10, '</ul>', 10, '<p>What it does not:</p>', 10, '<ul>', 10, '<li>parse gm-counter.cgi (what', 39, 's the use of that file ?), gm-banlist.cgi, gm-cplog.cgi (you can make a CP log hack if you really feel like it, but I question the need of a CP log)</li>', 10, '<li>import gm-templates. you', 39, 'll start with the basic template wp.php</li>', 10, '<li>doesn', 39, 't keep entries on top</li>', 10, '</ul>', 10, 10, '<h3>First step: Install WPASM</h3>', 10, '<p>Install the WPASM blog as explained in the <a href="../readme.html" target="_blank">ReadMe</a>, then immediately come back here.</p>', 10, 10, '<form name="stepOne" method="get">', 10, '<input type="hidden" name="action" value="step1" />', 10, '<h3>Second step: Provide GreyMatter details</h3>', 10, '<table cellpadding="0">', 10, '<tr>', 10, '<td>Path to GM files:</td>', 10, '<td><input type="text" style="width:300px" name="gmpath" value="/home/my/site/cgi-bin/greymatter/" /></td>', 10, '</tr>', 10, '<tr>', 10, '<td>Path to GM entries:</td>', 10, '<td><input type="text" style="width:300px" name="archivespath" value="/home/my/site/cgi-bin/greymatter/archives/" /></td>', 10, '</tr>', 10, '</table>', 10, 10, '<p>This importer will search for files 00000001.cgi to 000-whatever.cgi, so you need to enter the number of the last GM post here. (If you don', 39, 't know that number, just log into your FTP and look it up in the entries', 39, ' folder)</p>', 10, 10, '<table>', 10, '<tr>', 10, '<td>Last entry', 39, 's number:</td>', 10, '<td><input type="text" name="lastentry" value="00000001" /></td>', 10, '</tr>', 10, '</table>', 10, 10, '<p>When you', 39, 're ready, click OK to start importing: <input type="submit" name="submit" value="OK" class="search" /></p>', 10, '</form>', 10, 10, '</body>', 10, '</html>', 10, 9
DEFSTR s_im_gm_s1_h,            10, '<p>The importer is running...</p>', 10, '<ul>', 10, '<li>importing users... <ul>'
DEFSTR s_im_gm_s1_m,            '</ul><b>Done</b></li>', 10, '<li>importing posts, comments, and karma...<br /><ul>'
DEFSTR s_im_gm_s1_f,            10, '</ul><b>Done</b></li></ul>', 10, '<p>&nbsp;</p>', 10, '<p>Completed GM 2 WPASM import !</p>', 10, '<p>Now you can go and <a href="wp-login.php">log in</a>, have fun !</p>', 10, '</body>', 10, '</html>', 10

DEFSTR s_im_txp_head,           '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">', 10, '<html xmlns="http://www.w3.org/1999/xhtml">', 10, '<title>WPASM &rsaquo; Textpattern Import</title>', 10, '<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />', 10, '<style media="screen" type="text/css">', 10, 9, 'body {', 10, 9, 9, 'font-family: Georgia, "Times New Roman", Times, serif;', 10, 9, 9, 'margin-left: 15%;', 10, 9, 9, 'margin-right: 15%;', 10, 9, '}', 10, 9, '#logo {', 10, 9, 9, 'margin: 0;', 10, 9, 9, 'padding: 0;', 10, 9, 9, 'background-image: url(http://wordpress.org/images/wordpress.gif);', 10, 9, 9, 'background-repeat: no-repeat;', 10, 9, 9, 'height: 60px;', 10, 9, 9, 'border-bottom: 4px solid #333;', 10, 9, '}', 10, 9, '#logo a {', 10, 9, 9, 'display: block;', 10, 9, 9, 'text-decoration: none;', 10, 9, 9, 'text-indent: -100em;', 10, 9, 9, 'height: 60px;', 10, 9, '}', 10, 9, 'p {', 10, 9, 9, 'line-height: 140%;', 10, 9, '}', 10, 9, '</style>', 10, '</head><body> ', 10, '<h1 id="logo"><a href="http://wordpress.org">WPASM</a></h1> ', 10
DEFSTR s_im_txp_s0_1,           ' ', 10, '<p>This script imports your entries from Textpattern into WPASM. It should be relatively painless, and we hope you', 39, 're happy with the result.</p>', 10, '<p>To run this, you first need to edit this file (<code>import-textpattern.php</code>) and enter your Textpattern database connection details. Let', 39, 's check if the database connection information works...</p>', 10
DEFSTR s_im_txp_s0_ok,          '<p>Everything seems dandy so far, <a href="?step=1">let', 39, 's get started</a>!</p>', 10
DEFSTR s_im_txp_s0_err,         '<p><em>It looks like your database information is incorrect. Please re-edit this file and double-check all the settings.</em></p>', 10
DEFSTR s_im_txp_s1_h,           ' ', 10, '<h1>Step 1</h1> ', 10, '<p>First let', 39, 's get posts and comments.</p> ', 10
DEFSTR s_im_txp_s1_f,           '<p><strong>All done.</strong> Wasn&#8217;t that fun? <a href="../">Have fun</a>.</p> ', 10

DEFSTR s_im_foot,               ' ', 10, '</body>', 10, '</html>'
DEFSTR s_im_foot_nl,            ' ', 10, '</body>', 10, '</html>', 10
DEFSTR s_im_foot_b2,            10, '</body>', 10, '</html>'
DEFSTR s_im_foot_txp,           ' ', 10, 10, '</body>', 10, '</html>', 10
DEFSTR s_im_ol_o,               '<ol>'
DEFSTR s_im_ol_c,               '</ol>', 10, 10, '<h3>All done. <a href="../">Have fun!</a></h3>', 10
DEFSTR s_im_li_imp,             '<li>Importing post... '
DEFSTR s_im_li_dup,             'Post already imported'
DEFSTR s_im_li_done,            'Done!</li>'
DEFSTR s_im_li_open,            '<li>'
DEFSTR s_im_li_bg_done,         '... <strong>Done</strong></li>'
DEFSTR s_im_bg_reg1,            ': Registered user <strong>'
DEFSTR s_im_bg_reg2,            '</strong>'
DEFSTR s_im_bg_dup1,            '<br />', 10, "Skipping duplicate post, ID = '"
DEFSTR s_im_bg_dup2,            "'<br />", 10, 'Timestamp: '
DEFSTR s_im_bg_dup3,            '<br />', 10, "Post Title: '"
DEFSTR s_im_bg_dup4,            "'<br />", 10
DEFSTR s_im_gm_u1,              '<li>user <i>'
DEFSTR s_im_gm_u_ex,            '</i>... <b>Already exists</b></li>'
DEFSTR s_im_gm_u_ok,            '</i>... <b>Done</b></li>'
DEFSTR s_im_gm_e1,              '<li>entry # '
DEFSTR s_im_gm_del1,            ': registered deleted user <i>'
DEFSTR s_im_gm_del2,            '</i> at level 0 '
DEFSTR s_im_gm_c1,              ': imported '
DEFSTR s_im_gm_c2,              ' comment'
DEFSTR s_im_gm_cs,              's'
DEFSTR s_im_gm_edone,           '... <b>Done</b></li>'

; --- SQL strings ---
DEFSTR s_im_sql_show_tbl,       "SHOW TABLES"
DEFSTR s_im_sql_sel_u1,         "SELECT * FROM "
DEFSTR s_im_sql_sel_u2,         " WHERE user_login = '"
DEFSTR s_im_sql_sel_id1,        "SELECT ID FROM "
DEFSTR s_im_sql_q_end,          "'"
DEFSTR s_im_sql_ins_bgu1,       "INSERT INTO "
DEFSTR s_im_sql_ins_bgu2,       " (user_login,user_pass,user_nickname,user_email,user_url,user_ip,user_domain,user_browser,user_registered,user_level,user_idmode) VALUES ('"
DEFSTR s_im_sql_ins_bgu3,       "','password','"
DEFSTR s_im_sql_ins_bgu4,       "','user@wordpress.org','','127.0.0.1','localhost','server','1979-06-06 00:41:00','1','nickname')"
DEFSTR s_im_sql_ins_gmu4,       "','user@deleted.com','','127.0.0.1','localhost','server','1979-06-06 00:41:00','0','nickname')"
DEFSTR s_im_sql_dup_bg1,        "SELECT ID,post_date,post_title FROM "
DEFSTR s_im_sql_dup_bg2,        " WHERE post_date='"
DEFSTR s_im_sql_dup_bg3,        "' AND post_title='"
DEFSTR s_im_sql_dup_bg4,        "' LIMIT 1"
DEFSTR s_im_sql_ins_bgp1,       "INSERT INTO "
DEFSTR s_im_sql_ins_bgp2,       " (post_author,post_date,post_content,post_title,post_category) VALUES ('"
DEFSTR s_im_sql_vsep,           "','"
DEFSTR s_im_sql_ins_bgp3,       "','1')"
DEFSTR s_im_sql_ins_gmp2,       " (post_author,post_date,post_content,post_title) VALUES ('"
DEFSTR s_im_sql_endp,           "')"
DEFSTR s_im_sql_last_pid,       " ORDER BY ID DESC LIMIT 1"
DEFSTR s_im_sql_def_cat1,       "SELECT cat_ID FROM "
DEFSTR s_im_sql_def_cat2,       " LIMIT 1"
DEFSTR s_im_sql_p2c_chk1,       "SELECT * FROM "
DEFSTR s_im_sql_p2c_chk2,       " WHERE post_id = "
DEFSTR s_im_sql_p2c_chk3,       " AND category_id = "
DEFSTR s_im_sql_p2c_ins1,       "INSERT INTO "
DEFSTR s_im_sql_p2c_ins2,       " (post_id, category_id) VALUES ("
DEFSTR s_im_sql_comma,          ", "
DEFSTR s_im_sql_rp,             ")"
DEFSTR s_im_sql_ins_gmc2,       " (comment_post_ID,comment_author,comment_author_email,comment_author_url,comment_author_IP,comment_date,comment_content) VALUES ('"
DEFSTR s_im_sql_alt_b2_1,       "ALTER TABLE "
DEFSTR s_im_sql_alt_b2_2,       " ADD COLUMN post_excerpt text NOT NULL"
DEFSTR s_im_sql_alt_b2_3,       " ADD post_status ENUM('publish','draft','private') NOT NULL, ADD comment_status ENUM('open','closed') NOT NULL, ADD ping_status ENUM('open','closed') NOT NULL, ADD post_password varchar(20) NOT NULL"
DEFSTR s_im_sql_alt_b2_4,       " DROP INDEX ID"
DEFSTR s_im_sql_alt_b2_5,       " DROP post_karma"
DEFSTR s_im_sql_b2_lc1,         "CREATE TABLE "
DEFSTR s_im_sql_b2_lc2,         " ( cat_id int(11) NOT NULL auto_increment, cat_name tinytext NOT NULL, auto_toggle enum ('Y','N') NOT NULL default 'N', PRIMARY KEY (cat_id) )"
DEFSTR s_im_sql_b2_l2,          " ( link_id int(11) NOT NULL auto_increment, link_url varchar(255) NOT NULL default '', link_name varchar(255) NOT NULL default '', link_image varchar(255) NOT NULL default '', link_target varchar(25) NOT NULL default '', link_category int(11) NOT NULL default 0, link_description varchar(255) NOT NULL default '', link_visible enum ('Y','N') NOT NULL default 'Y', link_owner int NOT NULL DEFAULT '1', link_rating int NOT NULL DEFAULT '0', link_updated DATETIME NOT NULL DEFAULT '0000-00-00 00:00:00', link_rel varchar(255) NOT NULL default '', link_notes MEDIUMTEXT NOT NULL default '', PRIMARY KEY (link_id) )"
DEFSTR s_im_sql_b2_cat1,        "SELECT * FROM "
DEFSTR s_im_sql_b2_cat2,        " WHERE cat_id=1"
DEFSTR s_im_sql_b2_cat_ins,     " (cat_id, cat_name) VALUES (1, 'General')"
DEFSTR s_im_b2_found1,          "<p>Found table '"
DEFSTR s_im_b2_found2,          "', don't need to create it...</p>", 10
DEFSTR s_im_b2_crt1,            "<p>Can't find table '"
DEFSTR s_im_b2_crt2,            "', gonna create it...</p>", 10
DEFSTR s_im_b2_crtok1,          "<p>Table '"
DEFSTR s_im_b2_crtok2,          "' created OK</p>", 10
DEFSTR s_im_b2_cat_chk,         "<p>Looking for category 1...</p>", 10
DEFSTR s_im_b2_cat_has,         "<p>You have at least 1 category. Good!</p>", 10
DEFSTR s_im_b2_cat_add,         "<p>Gonna insert category 1...</p>", 10
DEFSTR s_im_b2_cat_ok,          "<p>Inserted category Ok</p>", 10
DEFSTR s_im_b2_alldone,         "<p>All done!</p>", 10
DEFSTR s_im_sql_txp_adm,        " WHERE user_level = 10 LIMIT 1"
DEFSTR s_im_sql_txp_posts,      "SELECT * FROM textpattern"
DEFSTR s_im_sql_txp_comm1,      "SELECT * FROM txp_Discuss WHERE parentid = "
DEFSTR s_im_sql_txp_insp2,      " (post_author, post_date, post_content, post_title, post_category, post_name, post_status) VALUES ('"
DEFSTR s_im_sql_txp_insp3,      "','publish')"
DEFSTR s_im_sql_txp_insc2,      " (comment_post_ID, comment_author, comment_author_email, comment_author_url, comment_author_IP, comment_date, comment_content) VALUES ("
DEFSTR s_im_sql_txp_insc3,      ", '"

section .text

; ============================================================================
; Internal helper: _im_require_admin(void)
; Shared security gate for all 7 PATCHED importers:
;   auth_redirect(); get_currentuserinfo(); if ($user_level < 8) die(...);
; ============================================================================
_im_require_admin:
    sub rsp, 8
    call auth_redirect
    call get_currentuserinfo
    cmp qword [g_user_level], 8
    jge .ok
    lea rdi, [s_im_tr_NoPerm]
    call adm_die_tr
.ok:
    lea rdi, [s_im_ct_hdr]
    xor esi, esi
    mov edx, 200
    call http_header
    add rsp, 8
    ret

; ============================================================================
; Internal helper: _im_gm2autobr(Str* s) -> Str*
; ============================================================================
_im_gm2autobr:
    mov rdx, rdi
    lea rdi, [s_im_gm_br_old]
    lea rsi, [s_im_gm_br_new]
    jmp str_replace

; ============================================================================
; Internal helper: _im_arr_str_i(PhpArray* arr, int64_t idx) -> Str* (never NULL)
; ============================================================================
_im_arr_str_i:
    sub rsp, 8
    test rdi, rdi
    jz .empty
    call arr_get_int
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .empty
    add rsp, 8
    ret
.empty:
    lea rax, [s_im_empty]
    add rsp, 8
    ret

; ============================================================================
; source: wp-admin/import-mt.php:1
; void wp_admin_import_mt_handler(void) — PATCHED auth + level>=8
; ============================================================================
global wp_admin_import_mt_handler
wp_admin_import_mt_handler:
    push rbx
    push r12
    sub rsp, 8

    call _im_require_admin

    ECHO_LIT s_im_mt_head

    lea rdi, [s_im_k_step_bytes]
    call adm_get_int
    mov rbx, rax

    cmp rbx, 1
    je .step1
    cmp rbx, 2
    je .step2

    ; case 0:
    ECHO_LIT s_im_mt_step0
    jmp .done

.step1:
    ; MTEXPORT defaults to '' in WP 1.5.2 for security reasons
    lea rdi, [s_im_mt_nomtexp]
    call adm_die
    jmp .done

.step2:
    lea rdi, [s_im_mt_nomtexp]
    call adm_die

.done:
    ECHO_LIT s_im_foot_nl
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/import-rss.php:1
; void wp_admin_import_rss_handler(void) — PATCHED auth + level>=8
; ============================================================================
global wp_admin_import_rss_handler
wp_admin_import_rss_handler:
    push rbx
    sub rsp, 8

    call _im_require_admin
    ECHO_LIT s_im_rss_head

    lea rdi, [s_im_k_step_bytes]
    call adm_get_int
    cmp rax, 1
    je .step1

    ; case 0:
    ECHO_LIT s_im_rss_step0
    jmp .done

.step1:
    ; RSSFILE defaults to '' in WP 1.5.2 for security reasons
    ECHO_LIT s_im_ol_o
    ECHO_LIT s_im_ol_c

.done:
    ECHO_LIT s_im_foot
    add rsp, 8
    pop rbx
    ret

; ============================================================================
; source: wp-admin/import-livejournal.php:1
; void wp_admin_import_lj_handler(void) — PATCHED auth + level>=8
; ============================================================================
global wp_admin_import_lj_handler
wp_admin_import_lj_handler:
    push rbx
    sub rsp, 8

    call _im_require_admin
    ECHO_LIT s_im_rss_head

    lea rdi, [s_im_k_step_bytes]
    call adm_get_int
    cmp rax, 1
    je .step1

    ; case 0:
    ECHO_LIT s_im_lj_step0
    jmp .done

.step1:
    ; XMLFILE defaults to '' in WP 1.5.2 for security reasons
    lea rdi, [s_im_lj_noxml]
    call adm_die

.done:
    ECHO_LIT s_im_foot
    add rsp, 8
    pop rbx
    ret

; ============================================================================
; source: wp-admin/import-blogger.php:1
; void wp_admin_import_blog_handler(void) — PATCHED auth + level>=8
; ============================================================================
global wp_admin_import_blog_handler
wp_admin_import_blog_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104
    ; [rsp+0]  = cur_year
    ; [rsp+8]  = bgy
    ; [rsp+16] = bgm
    ; [rsp+24] = posts PhpArray*
    ; [rsp+32] = i
    ; [rsp+40] = count(posts)
    ; [rsp+48] = post_author
    ; [rsp+56] = post_date
    ; [rsp+64] = post_content
    ; [rsp+72] = post_title
    ; [rsp+80] = post_author_ID

    call _im_require_admin

    lea rdi, [s_im_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_im_k_step1]
    call str_eq
    test rax, rax
    jz .bg_default

    ; --- case 'step1': ---
    ECHO_LIT s_im_bg_s1_h

    call rt_time
    mov rsi, rax
    lea rdi, [s_im_fmt_Y]
    xor edx, edx
    call rt_date
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov [rsp + 0], rax          ; cur_year

    mov qword [rsp + 8], 1999   ; bgy = 1999
.bg_yr_loop:
    mov rax, [rsp + 8]
    cmp rax, [rsp + 0]
    jg .bg_done_scan

    mov qword [rsp + 16], 1     ; bgm = 1
.bg_mo_loop:
    cmp qword [rsp + 16], 12
    jg .bg_yr_next

    ; Build "../$bgy_$bgmm_01_wordpress.php"
    mov rdi, [rsp + 16]
    mov esi, 2
    call zeroise
    mov r12, rax                ; bgmm

    mov rdi, 64
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_dotdot_sl
    BUF_I64 r13, [rsp + 8]
    BUF_LIT r13, s_im_underscore
    BUF_STR r13, r12
    BUF_LIT r13, s_im_bg_file_sfx
    mov rdi, r13
    call buf_to_str
    mov r14, rax                ; archivefile

    mov rdi, r14
    call adm_file_exists
    test rax, rax
    jz .bg_mo_next

    mov rdi, [r14 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .bg_mo_next
    mov r15, rax                ; archive content

    ECHO_LIT s_im_li_open
    mov rdi, [rsp + 8]
    call adm_echo_int
    ECHO_LIT s_im_slash
    mov rdi, r12
    call adm_echo_s
    ECHO_LIT s_im_space

    lea rdi, [s_im_bg_post_sep]
    mov rsi, r15
    call str_explode
    mov [rsp + 24], rax
    mov rdi, rax
    call arr_count
    mov [rsp + 40], rax
    mov qword [rsp + 32], 1     ; $i = 1
.bg_p_loop:
    mov rax, [rsp + 32]
    cmp rax, [rsp + 40]
    jge .bg_p_done

    mov rdi, [rsp + 24]
    mov rsi, rax
    call _im_arr_str_i
    mov rsi, rax
    lea rdi, [s_im_bg_field_sep]
    call str_explode
    mov rbx, rax                ; $postinfo

    ; post_author = trim(addslashes(postinfo[1]))
    mov rdi, rbx
    mov esi, 1
    call _im_arr_str_i
    mov rdi, rax
    call str_addslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 48], rax

    ; Check if user exists
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_sel_u1
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_im_sql_sel_u2
    BUF_ESC r13, [rsp + 48]
    BUF_LIT r13, s_im_sql_q_end
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jnz .bg_got_user

    ; Register user
    mov rdi, 256
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_ins_bgu1
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_im_sql_ins_bgu2
    BUF_ESC r13, [rsp + 48]
    BUF_LIT r13, s_im_sql_ins_bgu3
    BUF_ESC r13, [rsp + 48]
    BUF_LIT r13, s_im_sql_ins_bgu4
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    ECHO_LIT s_im_bg_reg1
    mov rdi, [rsp + 48]
    call adm_echo_esc0
    ECHO_LIT s_im_bg_reg2

.bg_got_user:
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_sel_id1
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_im_sql_sel_u2
    BUF_ESC r13, [rsp + 48]
    BUF_LIT r13, s_im_sql_q_end
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov [rsp + 80], rax

    ; Format date via rt_strtotime -> rt_date('Y-m-d H:i:s', ts)
    mov rdi, rbx
    xor esi, esi
    call _im_arr_str_i
    mov rdi, rax
    xor esi, esi
    call rt_strtotime
    mov rsi, rax
    lea rdi, [s_im_fmt_dt]
    xor edx, edx
    call rt_date
    mov [rsp + 56], rax

    ; post_content = str_replace('<br>', '<br />', postinfo[2])
    mov rdi, rbx
    mov esi, 2
    call _im_arr_str_i
    mov rdx, rax
    lea rdi, [s_im_br_old]
    lea rsi, [s_im_br_new]
    call str_replace
    mov [rsp + 64], rax

    ; post_title = postinfo[4]
    mov rdi, rbx
    mov esi, 4
    call _im_arr_str_i
    mov [rsp + 72], rax

    ; Duplicate check
    mov rdi, 256
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_dup_bg1
    BUF_STR r13, [g_wpdb + WPDB_POSTS]
    BUF_LIT r13, s_im_sql_dup_bg2
    BUF_ESC r13, [rsp + 56]
    BUF_LIT r13, s_im_sql_dup_bg3
    BUF_ESC r13, [rsp + 72]
    BUF_LIT r13, s_im_sql_dup_bg4
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_ARRAY_A
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .bg_ins_post

    mov r14, rax
    ECHO_LIT s_im_bg_dup1
    mov rdi, r14
    lea rsi, [s_im_k_ID_bytes]
    call adm_arr_str
    mov rdi, rax
    call adm_echo_s
    ECHO_LIT s_im_bg_dup2
    mov rdi, [rsp + 56]
    call adm_echo_s
    ECHO_LIT s_im_bg_dup3
    mov rdi, [rsp + 72]
    call adm_echo_esc0
    ECHO_LIT s_im_bg_dup4
    jmp .bg_p_next

.bg_ins_post:
    mov rdi, 512
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_ins_bgp1
    BUF_STR r13, [g_wpdb + WPDB_POSTS]
    BUF_LIT r13, s_im_sql_ins_bgp2
    BUF_ESC r13, [rsp + 80]
    BUF_LIT r13, s_im_sql_vsep
    BUF_ESC r13, [rsp + 56]
    BUF_LIT r13, s_im_sql_vsep
    BUF_ESC r13, [rsp + 64]
    BUF_LIT r13, s_im_sql_vsep
    BUF_ESC r13, [rsp + 72]
    BUF_LIT r13, s_im_sql_ins_bgp3
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.bg_p_next:
    inc qword [rsp + 32]
    jmp .bg_p_loop

.bg_p_done:
    ECHO_LIT s_im_li_bg_done

.bg_mo_next:
    inc qword [rsp + 16]
    jmp .bg_mo_loop

.bg_yr_next:
    inc qword [rsp + 8]
    jmp .bg_yr_loop

.bg_done_scan:
    call upgrade_all
    ECHO_LIT s_im_bg_s1_f
    jmp .ret

.bg_default:
    ECHO_LIT s_im_bg_def

.ret:
    add rsp, 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/import-b2.php:1
; void wp_admin_import_b2_handler(void) — PATCHED auth + level>=8
; ============================================================================
global wp_admin_import_b2_handler
wp_admin_import_b2_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56

    call _im_require_admin
    ECHO_LIT s_im_b2_head

    lea rdi, [s_im_k_step_bytes]
    call adm_get_int
    cmp rax, 1
    je .b2_step1
    cmp rax, 2
    je .b2_step2

    ; case 0:
    ECHO_LIT s_im_b2_step0
    jmp .b2_foot

.b2_step1:
    ECHO_LIT s_im_b2_s1_h

    lea rdi, [s_im_sql_show_tbl]
    call wpdb_get_col
    mov r12, rax                ; PhpArray* tables
    xor r13d, r13d              ; got_links
    xor r14d, r14d              ; got_cats

    test r12, r12
    jz .b2_chk_cats
    mov rdi, r12
    call arr_iter_reset
.b2_tloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .b2_chk_cats
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax
    mov rdi, rbx
    mov rsi, [g_wpdb + WPDB_LINKS]
    call str_eq
    test rax, rax
    jz .b2_t2
    mov r13d, 1
.b2_t2:
    mov rdi, rbx
    mov rsi, [g_wpdb + WPDB_LINKCATEGORIES]
    call str_eq
    test rax, rax
    jz .b2_tloop
    mov r14d, 1
    jmp .b2_tloop

.b2_chk_cats:
    test r14, r14
    jnz .b2_has_cats
    ECHO_LIT s_im_b2_crt1
    mov rdi, [g_wpdb + WPDB_LINKCATEGORIES]
    call adm_echo_s
    ECHO_LIT s_im_b2_crt2
    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_b2_lc1
    BUF_STR r15, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r15, s_im_sql_b2_lc2
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    ECHO_LIT s_im_b2_crtok1
    mov rdi, [g_wpdb + WPDB_LINKCATEGORIES]
    call adm_echo_s
    ECHO_LIT s_im_b2_crtok2
    jmp .b2_chk_links
.b2_has_cats:
    ECHO_LIT s_im_b2_found1
    mov rdi, [g_wpdb + WPDB_LINKCATEGORIES]
    call adm_echo_s
    ECHO_LIT s_im_b2_found2

.b2_chk_links:
    test r13, r13
    jnz .b2_has_links
    ECHO_LIT s_im_b2_crt1
    mov rdi, [g_wpdb + WPDB_LINKS]
    call adm_echo_s
    ECHO_LIT s_im_b2_crt2
    mov rdi, 512
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_b2_lc1
    BUF_STR r15, [g_wpdb + WPDB_LINKS]
    BUF_LIT r15, s_im_sql_b2_l2
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    ECHO_LIT s_im_b2_crtok1
    mov rdi, [g_wpdb + WPDB_LINKS]
    call adm_echo_s
    ECHO_LIT s_im_b2_crtok2
    jmp .b2_chk_cat1
.b2_has_links:
    ECHO_LIT s_im_b2_found1
    mov rdi, [g_wpdb + WPDB_LINKS]
    call adm_echo_s
    ECHO_LIT s_im_b2_found2

.b2_chk_cat1:
    ECHO_LIT s_im_b2_cat_chk
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_b2_cat1
    BUF_STR r15, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r15, s_im_sql_b2_cat2
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_OBJECT
    xor edx, edx
    call wpdb_get_row
    test rax, rax
    jz .b2_add_cat1
    ECHO_LIT s_im_b2_cat_has
    jmp .b2_s1_end
.b2_add_cat1:
    ECHO_LIT s_im_b2_cat_add
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_ins_bgu1
    BUF_STR r15, [g_wpdb + WPDB_LINKCATEGORIES]
    BUF_LIT r15, s_im_sql_b2_cat_ins
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    ECHO_LIT s_im_b2_cat_ok

.b2_s1_end:
    ECHO_LIT s_im_b2_alldone
    ECHO_LIT s_im_b2_s1_f
    jmp .b2_foot

.b2_step2:
    ECHO_LIT s_im_b2_s2_1
    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_alt_b2_1
    BUF_STR r15, [g_wpdb + WPDB_POSTS]
    BUF_LIT r15, s_im_sql_alt_b2_2
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    mov rdi, 256
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_alt_b2_1
    BUF_STR r15, [g_wpdb + WPDB_POSTS]
    BUF_LIT r15, s_im_sql_alt_b2_3
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ECHO_LIT s_im_b2_s2_2
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_alt_b2_1
    BUF_STR r15, [g_wpdb + WPDB_POSTS]
    BUF_LIT r15, s_im_sql_alt_b2_4
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ECHO_LIT s_im_b2_s2_3
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_alt_b2_1
    BUF_STR r15, [g_wpdb + WPDB_POSTS]
    BUF_LIT r15, s_im_sql_alt_b2_5
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ECHO_LIT s_im_b2_s2_4
    mov rdi, 128
    call adm_new_buf
    mov r15, rax
    BUF_LIT r15, s_im_sql_alt_b2_1
    BUF_STR r15, [g_wpdb + WPDB_USERS]
    BUF_LIT r15, s_im_sql_alt_b2_4
    mov rdi, r15
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    call upgrade_all
    ECHO_LIT s_im_b2_s2_5

.b2_foot:
    ECHO_LIT s_im_foot_b2
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/import-greymatter.php:1
; void wp_admin_import_gm_handler(void) — PATCHED auth + level>=8 + XSS path esc
; ============================================================================
global wp_admin_import_gm_handler
wp_admin_import_gm_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 120
    ; [rsp+0]  = gmpath
    ; [rsp+8]  = archivespath
    ; [rsp+16] = lastentry (int)
    ; [rsp+24] = iter
    ; [rsp+32] = key zval
    ; [rsp+40] = val zval
    ; [rsp+48] = i
    ; [rsp+56] = entry lines PhpArray*
    ; [rsp+64] = postinfo PhpArray*
    ; [rsp+72] = post_ID
    ; [rsp+80] = entryfile Str*
    ; [rsp+88] = post_author
    ; [rsp+96] = post_author_ID

    call _im_require_admin
    ECHO_LIT s_im_gm_head

    lea rdi, [s_im_k_action_bytes]
    call adm_req_str
    mov rdi, rax
    lea rsi, [s_im_k_step1]
    call str_eq
    test rax, rax
    jz .gm_default

    ; --- case 'step1': ---
    lea rdi, [s_im_k_gmpath_bytes]
    call adm_req_str
    mov [rsp + 0], rax
    lea rdi, [s_im_k_archivespath_bytes]
    call adm_req_str
    mov [rsp + 8], rax
    lea rdi, [s_im_k_lastentry_bytes]
    call adm_req_int
    mov [rsp + 16], rax

    ; Verify archivespath & gmpath exist (patched XSS escaping on die)
    mov rdi, [rsp + 8]
    call adm_is_dir
    test rax, rax
    jnz .gm_ap_ok
    mov rdi, [rsp + 8]
    call str_stripslashes
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rsi, rax
    lea rdi, [s_im_gm_wrong1]
    lea rdx, [s_im_gm_wrong2]
    call adm_str_cat3
    mov rdi, rax
    call adm_die

.gm_ap_ok:
    mov rdi, [rsp + 0]
    call adm_is_dir
    test rax, rax
    jnz .gm_gp_ok
    mov rdi, [rsp + 0]
    call str_stripslashes
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    mov rsi, rax
    lea rdi, [s_im_gm_wrong1]
    lea rdx, [s_im_gm_wrong2]
    call adm_str_cat3
    mov rdi, rax
    call adm_die

.gm_gp_ok:
    ECHO_LIT s_im_gm_s1_h

    ; Read $gmpath/gm-authors.cgi
    mov rdi, [rsp + 0]
    lea rsi, [s_im_slash]
    lea rdx, [s_im_gm_authors]
    call adm_str_cat3
    mov rdi, [rax + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .gm_posts_sec

    mov rsi, rax
    lea rdi, [s_im_nl]
    call str_explode
    mov r12, rax
    mov rdi, r12
    call arr_iter_reset
.gm_uloop:
    mov rdi, r12
    call arr_iter_next
    test rax, rax
    jz .gm_posts_sec
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    test rax, rax
    jz .gm_uloop
    cmp qword [rax + STR_LEN], 0
    je .gm_uloop
    mov rsi, rax
    lea rdi, [s_im_pipe]
    call str_explode
    mov rbx, rax                ; userdata[]
    mov rdi, rbx
    xor esi, esi
    call _im_arr_str_i
    mov r13, rax                ; user_login
    cmp qword [r13 + STR_LEN], 0
    je .gm_uloop

    ; Check if user already exists
    mov rdi, 128
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_im_sql_sel_u1
    BUF_STR r14, [g_wpdb + WPDB_USERS]
    BUF_LIT r14, s_im_sql_sel_u2
    BUF_ESC r14, r13
    BUF_LIT r14, s_im_sql_q_end
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .gm_ins_u
    cmp qword [rax + STR_LEN], 0
    je .gm_ins_u
    ECHO_LIT s_im_gm_u1
    mov rdi, r13
    call adm_echo_esc0
    ECHO_LIT s_im_gm_u_ex
    jmp .gm_uloop

.gm_ins_u:
    mov rdi, 256
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_im_sql_ins_bgu1
    BUF_STR r14, [g_wpdb + WPDB_USERS]
    BUF_LIT r14, s_im_sql_ins_bgu2
    BUF_ESC r14, r13
    BUF_LIT r14, s_im_sql_vsep
    mov rdi, rbx
    mov esi, 1
    call _im_arr_str_i
    BUF_ESC r14, rax
    BUF_LIT r14, s_im_sql_vsep
    BUF_ESC r14, r13
    BUF_LIT r14, s_im_sql_vsep
    mov rdi, rbx
    mov esi, 2
    call _im_arr_str_i
    BUF_ESC r14, rax
    BUF_LIT r14, s_im_sql_vsep
    mov rdi, rbx
    mov esi, 3
    call _im_arr_str_i
    BUF_ESC r14, rax
    BUF_LIT r14, s_im_sql_ins_bgu4
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    ECHO_LIT s_im_gm_u1
    mov rdi, r13
    call adm_echo_esc0
    ECHO_LIT s_im_gm_u_ok
    jmp .gm_uloop

.gm_posts_sec:
    ECHO_LIT s_im_gm_s1_m
    mov qword [rsp + 48], 0     ; i = 0
.gm_eloop:
    mov rax, [rsp + 48]
    cmp rax, [rsp + 16]
    jg .gm_done

    mov rdi, rax
    mov esi, 8
    call zeroise
    mov [rsp + 80], rax

    ; Full path: $archivespath/$entryfile.cgi
    mov rdi, 256
    call adm_new_buf
    mov r12, rax
    BUF_STR r12, [rsp + 8]
    BUF_LIT r12, s_im_slash
    BUF_STR r12, [rsp + 80]
    BUF_LIT r12, s_im_cgi_ext
    mov rdi, r12
    call buf_to_str
    mov r13, rax

    mov rdi, r13
    call adm_file_exists
    test rax, rax
    jz .gm_enext

    mov rdi, [r13 + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jz .gm_enext

    mov rsi, rax
    lea rdi, [s_im_nl]
    call str_explode
    mov [rsp + 56], rax

    ECHO_LIT s_im_gm_e1
    mov rdi, [rsp + 80]
    call adm_echo_s
    ECHO_LIT s_im_space

    mov rdi, [rsp + 56]
    xor esi, esi
    call _im_arr_str_i
    mov rsi, rax
    lea rdi, [s_im_pipe]
    call str_explode
    mov [rsp + 64], rax         ; postinfo

    ; post_author = trim(postinfo[1])
    mov rdi, rax
    mov esi, 1
    call _im_arr_str_i
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [rsp + 88], rax

    ; Ensure author exists
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_im_sql_sel_id1
    BUF_STR r12, [g_wpdb + WPDB_USERS]
    BUF_LIT r12, s_im_sql_sel_u2
    BUF_ESC r12, [rsp + 88]
    BUF_LIT r12, s_im_sql_q_end
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .gm_add_del_u
    cmp qword [rax + STR_LEN], 0
    jne .gm_got_aid
.gm_add_del_u:
    mov rdi, 256
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_im_sql_ins_bgu1
    BUF_STR r12, [g_wpdb + WPDB_USERS]
    BUF_LIT r12, s_im_sql_ins_bgu2
    BUF_ESC r12, [rsp + 88]
    BUF_LIT r12, s_im_sql_ins_bgu3
    BUF_ESC r12, [rsp + 88]
    BUF_LIT r12, s_im_sql_ins_gmu4
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    ECHO_LIT s_im_gm_del1
    mov rdi, [rsp + 88]
    call adm_echo_esc0
    ECHO_LIT s_im_gm_del2
    mov rdi, 128
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_im_sql_sel_id1
    BUF_STR r12, [g_wpdb + WPDB_USERS]
    BUF_LIT r12, s_im_sql_sel_u2
    BUF_ESC r12, [rsp + 88]
    BUF_LIT r12, s_im_sql_q_end
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
.gm_got_aid:
    mov [rsp + 96], rax

    ; Content = gm2autobr(entry[2]) [+ more + gm2autobr(entry[3])]
    mov rdi, [rsp + 56]
    mov esi, 2
    call _im_arr_str_i
    mov rdi, rax
    call _im_gm2autobr
    mov r13, rax
    mov rdi, [rsp + 56]
    mov esi, 3
    call _im_arr_str_i
    mov rdi, rax
    call _im_gm2autobr
    cmp qword [rax + STR_LEN], 3
    jle .gm_got_body
    mov rdx, rax
    mov rdi, r13
    lea rsi, [s_im_gm_more]
    call adm_str_cat3
    mov r13, rax
.gm_got_body:
    ; Title = gm2autobr(postinfo[2])
    mov rdi, [rsp + 64]
    mov esi, 2
    call _im_arr_str_i
    mov rdi, rax
    call _im_gm2autobr
    mov r14, rax

    ; Date: YYYY-MM-DD HH:MM:SS from postinfo[6,4,5,7,8,9,10]
    mov rdi, 64
    call adm_new_buf
    mov r15, rax
    mov rdi, [rsp + 64]
    mov esi, 6
    call _im_arr_str_i
    BUF_STR r15, rax
    BUF_LIT r15, s_im_dash
    mov rdi, [rsp + 64]
    mov esi, 4
    call _im_arr_str_i
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rdi, rax
    mov esi, 2
    call zeroise
    BUF_STR r15, rax
    BUF_LIT r15, s_im_dash
    mov rdi, [rsp + 64]
    mov esi, 5
    call _im_arr_str_i
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rdi, rax
    mov esi, 2
    call zeroise
    BUF_STR r15, rax
    BUF_LIT r15, s_im_space
    mov rdi, [rsp + 64]
    mov esi, 7
    call _im_arr_str_i
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rbx, rax
    mov rdi, [rsp + 64]
    mov esi, 10
    call _im_arr_str_i
    mov rdi, rax
    lea rsi, [s_im_PM]
    call str_eq
    test rax, rax
    jz .gm_hr_ok
    cmp rbx, 12
    je .gm_hr_ok
    add rbx, 12
.gm_hr_ok:
    mov rdi, rbx
    mov esi, 2
    call zeroise
    BUF_STR r15, rax
    BUF_LIT r15, s_im_colon
    mov rdi, [rsp + 64]
    mov esi, 8
    call _im_arr_str_i
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rdi, rax
    mov esi, 2
    call zeroise
    BUF_STR r15, rax
    BUF_LIT r15, s_im_colon
    mov rdi, [rsp + 64]
    mov esi, 9
    call _im_arr_str_i
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rdi, rax
    mov esi, 2
    call zeroise
    BUF_STR r15, rax
    mov rdi, r15
    call buf_to_str
    mov r15, rax                ; post_date

    ; Insert post
    mov rdi, 512
    call adm_new_buf
    mov r12, rax
    BUF_LIT r12, s_im_sql_ins_bgp1
    BUF_STR r12, [g_wpdb + WPDB_POSTS]
    BUF_LIT r12, s_im_sql_ins_gmp2
    BUF_ESC r12, [rsp + 96]
    BUF_LIT r12, s_im_sql_vsep
    BUF_ESC r12, r15
    BUF_LIT r12, s_im_sql_vsep
    BUF_ESC r12, r13
    BUF_LIT r12, s_im_sql_vsep
    BUF_ESC r12, r14
    BUF_LIT r12, s_im_sql_endp
    mov rdi, r12
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ECHO_LIT s_im_gm_edone

.gm_enext:
    inc qword [rsp + 48]
    jmp .gm_eloop

.gm_done:
    call upgrade_all
    ECHO_LIT s_im_gm_s1_f
    jmp .ret

.gm_default:
    ECHO_LIT s_im_gm_def

.ret:
    add rsp, 120
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-admin/import-textpattern.php:1
; void wp_admin_import_txp_handler(void) — PATCHED auth + level>=8
; ============================================================================
global wp_admin_import_txp_handler
wp_admin_import_txp_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40

    call _im_require_admin
    ECHO_LIT s_im_txp_head

    lea rdi, [s_im_k_step_bytes]
    call adm_get_int
    cmp rax, 1
    je .txp_step1

    ; case 0:
    ECHO_LIT s_im_txp_s0_1
    ; Attempt connection with default Textpattern credentials
    lea rdi, [s_im_txp_host]
    lea rsi, [s_im_txp_user]
    lea rdx, [s_im_txp_pass]
    mov ecx, 3306
    call mysql_connect
    mov rbx, rax
    test rbx, rbx
    jz .txp_conn_fail
    mov rdi, rbx
    lea rsi, [s_im_txp_db]
    call mysql_select_db
    test rax, rax
    jnz .txp_conn_fail
    mov rdi, rbx
    call mysql_close
    ECHO_LIT s_im_txp_s0_ok
    jmp .txp_foot

.txp_conn_fail:
    test rbx, rbx
    jz .txp_err_msg
    mov rdi, rbx
    call mysql_close
.txp_err_msg:
    ECHO_LIT s_im_txp_s0_err
    jmp .txp_foot

.txp_step1:
    ECHO_LIT s_im_txp_s1_h

    lea rdi, [s_im_txp_host]
    lea rsi, [s_im_txp_user]
    lea rdx, [s_im_txp_pass]
    mov ecx, 3306
    call mysql_connect
    mov r12, rax
    test r12, r12
    jz .txp_s1_done
    mov rdi, r12
    lea rsi, [s_im_txp_db]
    call mysql_select_db
    test rax, rax
    jnz .txp_s1_close

    ; Fetch default admin author & category
    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_sel_id1
    BUF_STR r13, [g_wpdb + WPDB_USERS]
    BUF_LIT r13, s_im_sql_txp_adm
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov [rsp + 0], rax          ; author

    mov rdi, 128
    call adm_new_buf
    mov r13, rax
    BUF_LIT r13, s_im_sql_def_cat1
    BUF_STR r13, [g_wpdb + WPDB_CATEGORIES]
    BUF_LIT r13, s_im_sql_def_cat2
    mov rdi, r13
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov [rsp + 8], rax          ; category

    mov rdi, r12
    lea rsi, [s_im_sql_txp_posts]
    call mysql_query
    mov r13, rax                ; MysqlRes*
    test r13, r13
    jz .txp_s1_close

.txp_ploop:
    mov rdi, r13
    call mysql_fetch_assoc
    test rax, rax
    jz .txp_s1_close
    mov r14, rax                ; PhpArray* post

    mov rdi, r14
    lea rsi, [s_im_k_Posted_bytes]
    call adm_arr_str
    mov r15, rax                ; posted timestamp/date
    mov rdi, r14
    lea rsi, [s_im_k_Title_bytes]
    call adm_arr_str
    mov rbx, rax                ; title
    mov rdi, rbx
    xor esi, esi
    call sanitize_title
    mov [rsp + 16], rax         ; post_name
    mov rdi, r14
    lea rsi, [s_im_k_Body_html_bytes]
    call adm_arr_str
    mov [rsp + 24], rax         ; content

    mov rdi, 512
    call adm_new_buf
    mov r14, rax
    BUF_LIT r14, s_im_sql_ins_bgp1
    BUF_STR r14, [g_wpdb + WPDB_POSTS]
    BUF_LIT r14, s_im_sql_txp_insp2
    BUF_ESC r14, [rsp + 0]
    BUF_LIT r14, s_im_sql_vsep
    BUF_ESC r14, r15
    BUF_LIT r14, s_im_sql_vsep
    BUF_ESC r14, [rsp + 24]
    BUF_LIT r14, s_im_sql_vsep
    BUF_ESC r14, rbx
    BUF_LIT r14, s_im_sql_vsep
    BUF_ESC r14, [rsp + 8]
    BUF_LIT r14, s_im_sql_vsep
    BUF_ESC r14, [rsp + 16]
    BUF_LIT r14, s_im_sql_txp_insp3
    mov rdi, r14
    call buf_to_str
    mov rdi, rax
    call wpdb_query
    jmp .txp_ploop

.txp_s1_close:
    mov rdi, r12
    call mysql_close

.txp_s1_done:
    call upgrade_all
    ECHO_LIT s_im_txp_s1_f

.txp_foot:
    ECHO_LIT s_im_foot_txp
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
