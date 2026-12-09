; ============================================================================
; src/wp-includes/functions-formatting.asm
; Port of wp-includes/functions-formatting.php (PATCHED WP 1.5.2)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_IMPL_FORMATTING
%include "wp_api.inc"

extern g_wp_smiliessearch
extern g_wp_smiliesreplace

global wptexturize
global clean_pre
global wpautop
global seems_utf8
global wp_specialchars
global utf8_uri_encode
global remove_accents
global sanitize_title
global sanitize_title_with_dashes
global convert_chars
global funky_javascript_fix
global balanceTags
global format_to_edit
global format_to_post
global zeroise
global backslashit
global trailingslashit
global addslashes_gpc_arr
global antispambot
global make_clickable
global wp_rel_nofollow
global convert_smilies
global ent2ncr
global wp_trim_excerpt
global strip_all_but_one_link
global human_time_diff

section .rodata

; --- wptexturize patterns & literals ---
s_wpt_split:        db "/(<.*>)/Us", 0
s_wpt_ddd:          db "---", 0
s_wpt_mdash:        db "&#8212;", 0
s_wpt_sdd:          db " -- ", 0
s_wpt_smd:          db " &#8212; ", 0
s_wpt_dd:           db "--", 0
s_wpt_ndash:        db "&#8211;", 0
s_wpt_xnd:          db "xn&#8211;", 0
s_wpt_xndd:         db "xn--", 0
s_wpt_dots:         db "...", 0
s_wpt_hellip:       db "&#8230;", 0
s_wpt_bqt:          db "``", 0
s_wpt_ldquo:        db "&#8220;", 0
s_wpt_sqt2:         db "''", 0
s_wpt_rdquo:        db "&#8221;", 0
s_wpt_code:         db "<code", 0
s_wpt_pre:          db "<pre", 0
s_wpt_soh:          db 1, 0

; Cockney replacements (lines 20-21)
s_ck0: db "'tain't", 0
s_cr0: db "&#8217;tain&#8217;t", 0
s_ck1: db "'twere", 0
s_cr1: db "&#8217;twere", 0
s_ck2: db "'twas", 0
s_cr2: db "&#8217;twas", 0
s_ck3: db "'tis", 0
s_cr3: db "&#8217;tis", 0
s_ck4: db "'twill", 0
s_cr4: db "&#8217;twill", 0
s_ck5: db "'til", 0
s_cr5: db "&#8217;til", 0
s_ck6: db "'bout", 0
s_cr6: db "&#8217;bout", 0
s_ck7: db "'nuff", 0
s_cr7: db "&#8217;nuff", 0
s_ck8: db "'round", 0
s_cr8: db "&#8217;round", 0
s_ck9: db "'cause", 0
s_cr9: db "&#8217;cause", 0

align 8
cockney_tbl:
    dq s_ck0, s_cr0, s_ck1, s_cr1, s_ck2, s_cr2, s_ck3, s_cr3, s_ck4, s_cr4
    dq s_ck5, s_cr5, s_ck6, s_cr6, s_ck7, s_cr7, s_ck8, s_cr8, s_ck9, s_cr9
    dq 0, 0

; wptexturize regexes (lines 24-36, 44)
s_wpt_p01: db "/'s/", 0
s_wpt_r01: db "&#8217;s", 0
s_wpt_p02: db "/'(\d\d(?:&#8217;|')?s)/", 0
s_wpt_r02: db "&#8217;$1", 0
s_wpt_p03: db '/(\s|\A|")', "'/", 0
s_wpt_r03: db "$1&#8216;", 0
s_wpt_p04: db '/(\d+)"/', 0
s_wpt_r04: db "$1&#8243;", 0
s_wpt_p05: db "/(\d+)'/", 0
s_wpt_r05: db "$1&#8242;", 0
s_wpt_p06: db "/(\S)'([^'\s])/", 0
s_wpt_r06: db "$1&#8217;$2", 0
s_wpt_p07: db '/(\s|\A)"(?!\s)/', 0
s_wpt_r07: db "$1&#8220;$2", 0
s_wpt_p08: db '/"(\s|\S|\Z)/', 0
s_wpt_r08: db "&#8221;$1", 0
s_wpt_p09: db "/'([\s.]|\Z)/", 0
s_wpt_r09: db "&#8217;$1", 0
s_wpt_p10: db "/ \(tm\)/i", 0
s_wpt_r10: db " &#8482;", 0
s_wpt_p11: db "/(\d+)x(\d+)/", 0
s_wpt_r11: db "$1&#215;$2", 0
s_wpt_pamp: db "/&([^#])(?![a-z12]{1,8};)/", 0
s_wpt_ramp: db "&#038;$1", 0

align 8
wpt_re_before_sqt2:
    dq s_wpt_p01, s_wpt_r01
    dq s_wpt_p02, s_wpt_r02
    dq s_wpt_p03, s_wpt_r03
    dq s_wpt_p04, s_wpt_r04
    dq s_wpt_p05, s_wpt_r05
    dq s_wpt_p06, s_wpt_r06
    dq s_wpt_p07, s_wpt_r07
    dq s_wpt_p08, s_wpt_r08
    dq s_wpt_p09, s_wpt_r09
    dq s_wpt_p10, s_wpt_r10
    dq 0, 0

; --- clean_pre & wpautop literals ---
s_br_xhtml:         db "<br />", 0
s_p_open:           db "<p>", 0
s_p_close:          db "</p>", 0
s_nl:               db 10, 0
s_nl2:              db 10, 10, 0
s_crlf:             db 13, 10, 0
s_cr:               db 13, 0
s_empty:            db 0
s_bq_close_p:       db "</blockquote></p>", 0
s_p_close_bq:       db "</p></blockquote>", 0
s_pre_close:        db "</pre>", 0
s_dquote:           db '"', 0
s_esc_dquote:       db '\"', 0

s_wpa_p01: db "|<br />\s*<br />|", 0
s_wpa_p02: db "!(<(?:table|thead|tfoot|caption|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|pre|select|form|blockquote|address|math|p|h[1-6])[^>]*>)!", 0
s_wpa_r02: db 10, "$1", 0
s_wpa_p03: db "!(</(?:table|thead|tfoot|caption|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|pre|select|form|blockquote|address|math|p|h[1-6])>)!", 0
s_wpa_r03: db "$1", 10, 0
s_wpa_p04: db "/\n\n+/", 0
s_wpa_p05: db "/\n?(.+?)(?:\n\s*\n|\z)/s", 0
s_wpa_r05: db 9, "<p>$1</p>", 10, 0
s_wpa_p06: db "|<p>\s*?</p>|", 0
s_wpa_p07: db "!<p>\s*(</?(?:table|thead|tfoot|caption|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|hr|pre|select|form|blockquote|address|math|p|h[1-6])[^>]*>)\s*</p>!", 0
s_wpa_r07: db "$1", 0
s_wpa_p08: db "|<p>(<li.+?)</p>|", 0
s_wpa_p09: db "|<p><blockquote([^>]*)>|i", 0
s_wpa_r09: db "<blockquote$1><p>", 0
s_wpa_p10: db "!<p>\s*(</?(?:table|thead|tfoot|caption|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|hr|pre|select|form|blockquote|address|math|p|h[1-6])[^>]*>)!", 0
s_wpa_p11: db "!(</?(?:table|thead|tfoot|caption|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|pre|select|form|blockquote|address|math|p|h[1-6])[^>]*>)\s*</p>!", 0
s_wpa_p12: db "|(?<!<br />)\s*\n|", 0
s_wpa_r12: db "<br />", 10, 0
s_wpa_p13: db "!(</?(?:table|thead|tfoot|caption|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|pre|select|form|blockquote|address|math|p|h[1-6])[^>]*>)\s*<br />!", 0
s_wpa_p14: db "!<br />(\s*</?(?:p|li|div|dl|dd|dt|th|pre|td|ul|ol)>)!", 0
s_wpa_p15: db "!(<pre.*?>)(.*?)</pre>!is", 0

; --- wp_specialchars literals ---
s_lt:       db "<", 0
s_lt_e:     db "&lt;", 0
s_gt:       db ">", 0
s_gt_e:     db "&gt;", 0
s_dq_e:     db "&quot;", 0
s_sq:       db "'", 0
s_sq_e:     db "&#039;", 0

; --- remove_accents UTF-8 table (exact wp-includes/functions-formatting.php:147-241) ---
; Format: byte count (2 or 3), bytes..., NUL, replacement string, NUL; terminated by 0
ra_utf8_table:
    ; Latin-1 Supplement
    db 2, 195, 128, "A", 0
    db 2, 195, 129, "A", 0
    db 2, 195, 130, "A", 0
    db 2, 195, 131, "A", 0
    db 2, 195, 132, "A", 0
    db 2, 195, 133, "A", 0
    db 2, 195, 135, "C", 0
    db 2, 195, 136, "E", 0
    db 2, 195, 137, "E", 0
    db 2, 195, 138, "E", 0
    db 2, 195, 139, "E", 0
    db 2, 195, 140, "I", 0
    db 2, 195, 141, "I", 0
    db 2, 195, 142, "I", 0
    db 2, 195, 143, "I", 0
    db 2, 195, 145, "N", 0
    db 2, 195, 146, "O", 0
    db 2, 195, 147, "O", 0
    db 2, 195, 148, "O", 0
    db 2, 195, 149, "O", 0
    db 2, 195, 150, "O", 0
    db 2, 195, 153, "U", 0
    db 2, 195, 154, "U", 0
    db 2, 195, 155, "U", 0
    db 2, 195, 156, "U", 0
    db 2, 195, 157, "Y", 0
    db 2, 195, 159, "s", 0
    db 2, 195, 160, "a", 0
    db 2, 195, 161, "a", 0
    db 2, 195, 162, "a", 0
    db 2, 195, 163, "a", 0
    db 2, 195, 164, "a", 0
    db 2, 195, 165, "a", 0
    db 2, 195, 167, "c", 0
    db 2, 195, 168, "e", 0
    db 2, 195, 169, "e", 0
    db 2, 195, 170, "e", 0
    db 2, 195, 171, "e", 0
    db 2, 195, 172, "i", 0
    db 2, 195, 173, "i", 0
    db 2, 195, 174, "i", 0
    db 2, 195, 175, "i", 0
    db 2, 195, 177, "n", 0
    db 2, 195, 178, "o", 0
    db 2, 195, 179, "o", 0
    db 2, 195, 180, "o", 0
    db 2, 195, 181, "o", 0
    db 2, 195, 182, "o", 0
    db 2, 195, 182, "o", 0
    db 2, 195, 185, "u", 0
    db 2, 195, 186, "u", 0
    db 2, 195, 187, "u", 0
    db 2, 195, 188, "u", 0
    db 2, 195, 189, "y", 0
    db 2, 195, 191, "y", 0
    ; Latin Extended-A (exact WP 1.5.2 table including duplicate keys)
    db 2, 196, 128, "A", 0
    db 2, 196, 129, "a", 0
    db 2, 196, 130, "A", 0
    db 2, 196, 131, "a", 0
    db 2, 196, 132, "A", 0
    db 2, 196, 133, "a", 0
    db 2, 196, 134, "C", 0
    db 2, 196, 134, "c", 0
    db 2, 196, 136, "C", 0
    db 2, 196, 137, "c", 0
    db 2, 196, 138, "C", 0
    db 2, 196, 139, "c", 0
    db 2, 196, 140, "C", 0
    db 2, 196, 141, "c", 0
    db 2, 196, 142, "D", 0
    db 2, 196, 143, "d", 0
    db 2, 196, 144, "D", 0
    db 2, 196, 145, "d", 0
    db 2, 196, 146, "E", 0
    db 2, 196, 147, "e", 0
    db 2, 196, 148, "E", 0
    db 2, 196, 149, "e", 0
    db 2, 196, 150, "E", 0
    db 2, 196, 151, "e", 0
    db 2, 196, 152, "E", 0
    db 2, 196, 153, "e", 0
    db 2, 196, 154, "E", 0
    db 2, 196, 155, "e", 0
    db 2, 196, 156, "G", 0
    db 2, 196, 157, "g", 0
    db 2, 196, 158, "G", 0
    db 2, 196, 159, "g", 0
    db 2, 196, 160, "G", 0
    db 2, 196, 161, "g", 0
    db 2, 196, 162, "G", 0
    db 2, 196, 163, "g", 0
    db 2, 196, 164, "H", 0
    db 2, 196, 165, "h", 0
    db 2, 196, 166, "H", 0
    db 2, 196, 167, "h", 0
    db 2, 196, 168, "I", 0
    db 2, 196, 169, "i", 0
    db 2, 196, 170, "I", 0
    db 2, 196, 171, "i", 0
    db 2, 196, 172, "I", 0
    db 2, 196, 173, "i", 0
    db 2, 196, 174, "I", 0
    db 2, 196, 175, "i", 0
    db 2, 196, 176, "I", 0
    db 2, 196, 177, "i", 0
    db 2, 196, 178, "IJ", 0
    db 2, 196, 179, "ij", 0
    db 2, 196, 180, "J", 0
    db 2, 196, 181, "j", 0
    db 2, 196, 182, "K", 0
    db 2, 196, 183, "k", 0
    db 2, 196, 184, "k", 0
    db 2, 196, 185, "L", 0
    db 2, 196, 186, "l", 0
    db 2, 196, 187, "L", 0
    db 2, 196, 188, "l", 0
    db 2, 196, 189, "L", 0
    db 2, 196, 190, "l", 0
    db 2, 196, 191, "L", 0
    db 2, 197, 128, "l", 0
    db 2, 196, 129, "L", 0
    db 2, 197, 130, "l", 0
    db 2, 196, 131, "N", 0
    db 2, 197, 132, "n", 0
    db 2, 196, 133, "N", 0
    db 2, 197, 134, "n", 0
    db 2, 196, 135, "N", 0
    db 2, 197, 136, "n", 0
    db 2, 196, 137, "N", 0
    db 2, 197, 138, "n", 0
    db 2, 196, 139, "N", 0
    db 2, 197, 140, "O", 0
    db 2, 196, 141, "o", 0
    db 2, 197, 142, "O", 0
    db 2, 196, 143, "o", 0
    db 2, 197, 144, "O", 0
    db 2, 196, 145, "o", 0
    db 2, 197, 146, "OE", 0
    db 2, 197, 147, "oe", 0
    db 2, 197, 148, "R", 0
    db 2, 197, 149, "r", 0
    db 2, 197, 150, "R", 0
    db 2, 197, 151, "r", 0
    db 2, 197, 152, "R", 0
    db 2, 197, 153, "r", 0
    db 2, 197, 154, "S", 0
    db 2, 197, 155, "s", 0
    db 2, 197, 156, "S", 0
    db 2, 197, 157, "s", 0
    db 2, 197, 158, "S", 0
    db 2, 197, 159, "s", 0
    db 2, 197, 160, "S", 0
    db 2, 197, 161, "s", 0
    db 2, 197, 162, "T", 0
    db 2, 197, 163, "t", 0
    db 2, 197, 164, "T", 0
    db 2, 197, 165, "t", 0
    db 2, 197, 166, "T", 0
    db 2, 197, 167, "t", 0
    db 2, 197, 168, "U", 0
    db 2, 197, 169, "u", 0
    db 2, 197, 170, "U", 0
    db 2, 197, 171, "u", 0
    db 2, 197, 172, "U", 0
    db 2, 197, 173, "u", 0
    db 2, 197, 174, "U", 0
    db 2, 197, 175, "u", 0
    db 2, 197, 176, "U", 0
    db 2, 197, 177, "u", 0
    db 2, 197, 178, "U", 0
    db 2, 197, 179, "u", 0
    db 2, 197, 180, "W", 0
    db 2, 197, 181, "w", 0
    db 2, 197, 182, "Y", 0
    db 2, 197, 183, "y", 0
    db 2, 197, 184, "Y", 0
    db 2, 197, 185, "Z", 0
    db 2, 197, 186, "z", 0
    db 2, 197, 187, "Z", 0
    db 2, 197, 188, "z", 0
    db 2, 197, 189, "Z", 0
    db 2, 197, 190, "z", 0
    db 2, 197, 191, "s", 0
    ; Euro sign
    db 3, 226, 130, 172, "E", 0
    db 0

; ISO-8859-1 single-byte table (66 bytes)
ra_iso_in:
    db 128,131,138,142,154,158,159,162,165,181,192,193,194,195,196,197
    db 199,200,201,202,203,204,205,206,207,209,210,211,212,213,214,216
    db 217,218,219,220,221,224,225,226,227,228,229,231,232,233,234,235
    db 236,237,238,239,241,242,243,244,245,246,248,249,250,251,252,253,255
ra_iso_in_len equ $ - ra_iso_in
ra_iso_out:
    db "EfSZszYcYuAAAAAACEEEEIIIINOOOOOOUUUUYaaaaaaceeeeiiiinoooooouuuuyy"
ra_iso_out_len equ $ - ra_iso_out

ra_dbl_in:
    db 140, 156, 198, 208, 222, 223, 230, 240, 254, 0
s_OE: db "OE", 0
s_oe: db "oe", 0
s_AE: db "AE", 0
s_DH: db "DH", 0
s_TH: db "TH", 0
s_ss: db "ss", 0
s_ae: db "ae", 0
s_dh: db "dh", 0
s_th: db "th", 0
align 8
ra_dbl_out:
    dq s_OE, s_oe, s_AE, s_DH, s_TH, s_ss, s_ae, s_dh, s_th

; --- sanitize_title / sanitize_title_with_dashes ---
s_san_tag:          db "sanitize_title", 0
s_san_p1:           db "|%([a-fA-F0-9][a-fA-F0-9])|", 0
s_san_r1:           db "---$1---", 0
s_pct:              db "%", 0
s_san_p2:           db "|---([a-fA-F0-9][a-fA-F0-9])---|", 0
s_san_r2:           db "%$1", 0
s_san_p3:           db "/&.+?;/", 0
s_san_p4:           db "/[^%a-z0-9 _-]/", 0
s_san_p5:           db "/\s+/", 0
s_san_p6:           db "|-+|", 0
s_dash:             db "-", 0

; --- convert_chars ---
s_cc_p1:            db "/<title>(.+?)<\/title>/", 0
s_cc_p2:            db "/<category>(.+?)<\/category>/", 0
s_cc_p3:            db "/&([^#])(?![a-z]{1,8};)/i", 0
s_cc_r3:            db "&#038;$1", 0
s_br_old:           db "<br>", 0
s_hr_old:           db "<hr>", 0
s_hr_xhtml:         db "<hr />", 0

; CP1252 numeric entity replacements (lines 308-341)
cc_k128: db "&#128;", 0
cc_v128: db "&#8364;", 0
cc_k129: db "&#129;", 0
cc_k130: db "&#130;", 0
cc_v130: db "&#8218;", 0
cc_k131: db "&#131;", 0
cc_v131: db "&#402;", 0
cc_k132: db "&#132;", 0
cc_v132: db "&#8222;", 0
cc_k133: db "&#133;", 0
cc_v133: db "&#8230;", 0
cc_k134: db "&#134;", 0
cc_v134: db "&#8224;", 0
cc_k135: db "&#135;", 0
cc_v135: db "&#8225;", 0
cc_k136: db "&#136;", 0
cc_v136: db "&#710;", 0
cc_k137: db "&#137;", 0
cc_v137: db "&#8240;", 0
cc_k138: db "&#138;", 0
cc_v138: db "&#352;", 0
cc_k139: db "&#139;", 0
cc_v139: db "&#8249;", 0
cc_k140: db "&#140;", 0
cc_v140: db "&#338;", 0
cc_k141: db "&#141;", 0
cc_k142: db "&#142;", 0
cc_v142: db "&#382;", 0
cc_k143: db "&#143;", 0
cc_k144: db "&#144;", 0
cc_k145: db "&#145;", 0
cc_v145: db "&#8216;", 0
cc_k146: db "&#146;", 0
cc_v146: db "&#8217;", 0
cc_k147: db "&#147;", 0
cc_v147: db "&#8220;", 0
cc_k148: db "&#148;", 0
cc_v148: db "&#8221;", 0
cc_k149: db "&#149;", 0
cc_v149: db "&#8226;", 0
cc_k150: db "&#150;", 0
cc_v150: db "&#8211;", 0
cc_k151: db "&#151;", 0
cc_v151: db "&#8212;", 0
cc_k152: db "&#152;", 0
cc_v152: db "&#732;", 0
cc_k153: db "&#153;", 0
cc_v153: db "&#8482;", 0
cc_k154: db "&#154;", 0
cc_v154: db "&#353;", 0
cc_k155: db "&#155;", 0
cc_v155: db "&#8250;", 0
cc_k156: db "&#156;", 0
cc_v156: db "&#339;", 0
cc_k157: db "&#157;", 0
cc_k158: db "&#158;", 0
cc_k159: db "&#159;", 0
cc_v159: db "&#376;", 0

align 8
cc_winuni_tbl:
    dq cc_k128, cc_v128
    dq cc_k129, s_empty
    dq cc_k130, cc_v130
    dq cc_k131, cc_v131
    dq cc_k132, cc_v132
    dq cc_k133, cc_v133
    dq cc_k134, cc_v134
    dq cc_k135, cc_v135
    dq cc_k136, cc_v136
    dq cc_k137, cc_v137
    dq cc_k138, cc_v138
    dq cc_k139, cc_v139
    dq cc_k140, cc_v140
    dq cc_k141, s_empty
    dq cc_k142, cc_v142
    dq cc_k143, s_empty
    dq cc_k144, s_empty
    dq cc_k145, cc_v145
    dq cc_k146, cc_v146
    dq cc_k147, cc_v147
    dq cc_k148, cc_v148
    dq cc_k149, cc_v149
    dq cc_k150, cc_v150
    dq cc_k151, cc_v151
    dq cc_k152, cc_v152
    dq cc_k153, cc_v153
    dq cc_k154, cc_v154
    dq cc_k155, cc_v155
    dq cc_k156, cc_v156
    dq cc_k157, s_empty
    dq cc_k158, s_empty
    dq cc_k159, cc_v159
    dq 0, 0

; --- funky_javascript_fix ---
s_funky_p:          db "/%u([0-9A-F]{4,4})/", 0

; --- balanceTags ---
s_use_bt:           db "use_balanceTags", 0
s_bt_c1:            db "< !--", 0
s_bt_c4:            db "<    !--", 0
s_bt_c0:            db "<!--", 0
s_bt_pnum:          db "#<([0-9]{1})#", 0
s_bt_rnum:          db "&lt;$1", 0
s_bt_ptag:          db "/<(\/?\w*)\s*([^>]*)>/", 0
s_tag_br:           db "br", 0
s_tag_img:          db "img", 0
s_tag_hr:           db "hr", 0
s_tag_input:        db "input", 0
s_tag_div:          db "div", 0
s_slash:            db "/", 0
s_space:            db " ", 0
s_close_pre:        db "</", 0

; --- format_to_edit / format_to_post ---
s_fmt_edit:         db "format_to_edit", 0
s_fmt_post:         db "format_to_post", 0

; --- make_clickable (PATCHED) & wp_rel_nofollow & convert_smilies ---
s_mc_p1:            db '#([\s>])(https?)://([^\s<>{}()', "'", '"]+[^\s.,<>{}()', "'", '"])#i', 0
s_mc_r1:            db "$1<a href='$2://$3' rel='nofollow'>$2://$3</a>", 0
s_mc_p2:            db '#(\s)www\.([a-z0-9\-]+)\.([a-z0-9\-.\~]+)((?:/[^ <>{}()', "'", '"\n\r]*[^., <>{}()', "'", '"\n\r]?)?)#i', 0
s_mc_r2:            db "$1<a href='http://www.$2.$3$4' rel='nofollow'>www.$2.$3$4</a>", 0
s_mc_p3:            db '#(\s)([a-z0-9\-_.]+)@([^,< \n\r', "'", '"]+)#i', 0
s_mc_r3:            db '$1<a href="mailto:$2@$3">$2@$3</a>', 0

s_rel_nf_p:         db "|<a (.+?)>|i", 0
s_rel_nf_r:         db '<a $1 rel="nofollow">', 0

s_use_smilies:      db "use_smilies", 0
s_sm_split:         db "/(<.*>)/U", 0

; --- antispambot ---
s_at:               db "@", 0
s_at_ent:           db "&#64;", 0
hex_lower:          db "0123456789abcdef"

; --- wp_trim_excerpt ---
s_post_content:     db "post_content", 0
s_the_content:      db "the_content", 0
s_cdata_end:        db "]]>", 0
s_cdata_esc:        db "]]&gt;", 0
s_ellipsis_br:      db "[...]", 0

; --- strip_all_but_one_link ---
s_sabol_p:          db "#(<a.+?href.+?>)(.+?)(</a>)#", 0

; --- human_time_diff ---
s_1_min:            db "1 min", 0
s_n_mins:           db "%s mins", 0
s_1_hour:           db "1 hour", 0
s_n_hours:          db "%s hours", 0
s_1_day:            db "1 day", 0
s_n_days:           db "%s days", 0

; --- ent2ncr packed table: name (without & and ;), NUL, uint16_t ncr_code ---
; Exact WP 1.5.2 ent2ncr table (with frasl -> 8260 overriding earlier 47, as PHP array literal does)
%macro ENT 2
    db %1, 0
    dw %2
%endmacro

ent2ncr_table:
    ENT "quot", 34
    ENT "amp", 38
    ENT "frasl", 8260
    ENT "lt", 60
    ENT "gt", 62
    ENT "nbsp", 160
    ENT "iexcl", 161
    ENT "cent", 162
    ENT "pound", 163
    ENT "curren", 164
    ENT "yen", 165
    ENT "brvbar", 166
    ENT "brkbar", 166
    ENT "sect", 167
    ENT "uml", 168
    ENT "die", 168
    ENT "copy", 169
    ENT "ordf", 170
    ENT "laquo", 171
    ENT "not", 172
    ENT "shy", 173
    ENT "reg", 174
    ENT "macr", 175
    ENT "hibar", 175
    ENT "deg", 176
    ENT "plusmn", 177
    ENT "sup2", 178
    ENT "sup3", 179
    ENT "acute", 180
    ENT "micro", 181
    ENT "para", 182
    ENT "middot", 183
    ENT "cedil", 184
    ENT "sup1", 185
    ENT "ordm", 186
    ENT "raquo", 187
    ENT "frac14", 188
    ENT "frac12", 189
    ENT "frac34", 190
    ENT "iquest", 191
    ENT "Agrave", 192
    ENT "Aacute", 193
    ENT "Acirc", 194
    ENT "Atilde", 195
    ENT "Auml", 196
    ENT "Aring", 197
    ENT "AElig", 198
    ENT "Ccedil", 199
    ENT "Egrave", 200
    ENT "Eacute", 201
    ENT "Ecirc", 202
    ENT "Euml", 203
    ENT "Igrave", 204
    ENT "Iacute", 205
    ENT "Icirc", 206
    ENT "Iuml", 207
    ENT "ETH", 208
    ENT "Ntilde", 209
    ENT "Ograve", 210
    ENT "Oacute", 211
    ENT "Ocirc", 212
    ENT "Otilde", 213
    ENT "Ouml", 214
    ENT "times", 215
    ENT "Oslash", 216
    ENT "Ugrave", 217
    ENT "Uacute", 218
    ENT "Ucirc", 219
    ENT "Uuml", 220
    ENT "Yacute", 221
    ENT "THORN", 222
    ENT "szlig", 223
    ENT "agrave", 224
    ENT "aacute", 225
    ENT "acirc", 226
    ENT "atilde", 227
    ENT "auml", 228
    ENT "aring", 229
    ENT "aelig", 230
    ENT "ccedil", 231
    ENT "egrave", 232
    ENT "eacute", 233
    ENT "ecirc", 234
    ENT "euml", 235
    ENT "igrave", 236
    ENT "iacute", 237
    ENT "icirc", 238
    ENT "iuml", 239
    ENT "eth", 240
    ENT "ntilde", 241
    ENT "ograve", 242
    ENT "oacute", 243
    ENT "ocirc", 244
    ENT "otilde", 245
    ENT "ouml", 246
    ENT "divide", 247
    ENT "oslash", 248
    ENT "ugrave", 249
    ENT "uacute", 250
    ENT "ucirc", 251
    ENT "uuml", 252
    ENT "yacute", 253
    ENT "thorn", 254
    ENT "yuml", 255
    ENT "OElig", 338
    ENT "oelig", 339
    ENT "Scaron", 352
    ENT "scaron", 353
    ENT "Yuml", 376
    ENT "fnof", 402
    ENT "circ", 710
    ENT "tilde", 732
    ENT "Alpha", 913
    ENT "Beta", 914
    ENT "Gamma", 915
    ENT "Delta", 916
    ENT "Epsilon", 917
    ENT "Zeta", 918
    ENT "Eta", 919
    ENT "Theta", 920
    ENT "Iota", 921
    ENT "Kappa", 922
    ENT "Lambda", 923
    ENT "Mu", 924
    ENT "Nu", 925
    ENT "Xi", 926
    ENT "Omicron", 927
    ENT "Pi", 928
    ENT "Rho", 929
    ENT "Sigma", 931
    ENT "Tau", 932
    ENT "Upsilon", 933
    ENT "Phi", 934
    ENT "Chi", 935
    ENT "Psi", 936
    ENT "Omega", 937
    ENT "alpha", 945
    ENT "beta", 946
    ENT "gamma", 947
    ENT "delta", 948
    ENT "epsilon", 949
    ENT "zeta", 950
    ENT "eta", 951
    ENT "theta", 952
    ENT "iota", 953
    ENT "kappa", 954
    ENT "lambda", 955
    ENT "mu", 956
    ENT "nu", 957
    ENT "xi", 958
    ENT "omicron", 959
    ENT "pi", 960
    ENT "rho", 961
    ENT "sigmaf", 962
    ENT "sigma", 963
    ENT "tau", 964
    ENT "upsilon", 965
    ENT "phi", 966
    ENT "chi", 967
    ENT "psi", 968
    ENT "omega", 969
    ENT "thetasym", 977
    ENT "upsih", 978
    ENT "piv", 982
    ENT "ensp", 8194
    ENT "emsp", 8195
    ENT "thinsp", 8201
    ENT "zwnj", 8204
    ENT "zwj", 8205
    ENT "lrm", 8206
    ENT "rlm", 8207
    ENT "ndash", 8211
    ENT "mdash", 8212
    ENT "lsquo", 8216
    ENT "rsquo", 8217
    ENT "sbquo", 8218
    ENT "ldquo", 8220
    ENT "rdquo", 8221
    ENT "bdquo", 8222
    ENT "dagger", 8224
    ENT "Dagger", 8225
    ENT "bull", 8226
    ENT "hellip", 8230
    ENT "permil", 8240
    ENT "prime", 8242
    ENT "Prime", 8243
    ENT "lsaquo", 8249
    ENT "rsaquo", 8250
    ENT "oline", 8254
    ENT "euro", 8364
    ENT "image", 8465
    ENT "weierp", 8472
    ENT "real", 8476
    ENT "trade", 8482
    ENT "alefsym", 8501
    ENT "crarr", 8629
    ENT "lArr", 8656
    ENT "uArr", 8657
    ENT "rArr", 8658
    ENT "dArr", 8659
    ENT "hArr", 8660
    ENT "forall", 8704
    ENT "part", 8706
    ENT "exist", 8707
    ENT "empty", 8709
    ENT "nabla", 8711
    ENT "isin", 8712
    ENT "notin", 8713
    ENT "ni", 8715
    ENT "prod", 8719
    ENT "sum", 8721
    ENT "minus", 8722
    ENT "lowast", 8727
    ENT "radic", 8730
    ENT "prop", 8733
    ENT "infin", 8734
    ENT "ang", 8736
    ENT "and", 8743
    ENT "or", 8744
    ENT "cap", 8745
    ENT "cup", 8746
    ENT "int", 8747
    ENT "there4", 8756
    ENT "sim", 8764
    ENT "cong", 8773
    ENT "asymp", 8776
    ENT "ne", 8800
    ENT "equiv", 8801
    ENT "le", 8804
    ENT "ge", 8805
    ENT "sub", 8834
    ENT "sup", 8835
    ENT "nsub", 8836
    ENT "sube", 8838
    ENT "supe", 8839
    ENT "oplus", 8853
    ENT "otimes", 8855
    ENT "perp", 8869
    ENT "sdot", 8901
    ENT "lceil", 8968
    ENT "rceil", 8969
    ENT "lfloor", 8970
    ENT "rfloor", 8971
    ENT "lang", 9001
    ENT "rang", 9002
    ENT "larr", 8592
    ENT "uarr", 8593
    ENT "rarr", 8594
    ENT "darr", 8595
    ENT "harr", 8596
    ENT "loz", 9674
    ENT "spades", 9824
    ENT "clubs", 9827
    ENT "hearts", 9829
    ENT "diams", 9830
    db 0

; Exact PHP 4.4.4 mb_strtolower(..., 'UTF-8') Unicode case-folding table
; Sorted entries: dd lo, hi, delta, step (16 bytes each, 92 entries covering U+0080..U+10FFFF)
%define UTF8_TOLOWER_COUNT 92
align 16
utf8_tolower_tbl:
    dd 0x000C0, 0x000D6, 32, 1
    dd 0x000D8, 0x000DE, 32, 1
    dd 0x00100, 0x0012E, 1, 2
    dd 0x00130, 0x00130, -199, 1
    dd 0x00132, 0x00136, 1, 2
    dd 0x00139, 0x00147, 1, 2
    dd 0x0014A, 0x00176, 1, 2
    dd 0x00178, 0x00178, -121, 1
    dd 0x00179, 0x0017D, 1, 2
    dd 0x00181, 0x00181, 210, 1
    dd 0x00182, 0x00184, 1, 2
    dd 0x00186, 0x00186, 206, 1
    dd 0x00187, 0x00187, 1, 1
    dd 0x00189, 0x0018A, 205, 1
    dd 0x0018B, 0x0018B, 1, 1
    dd 0x0018E, 0x0018E, 79, 1
    dd 0x0018F, 0x0018F, 202, 1
    dd 0x00190, 0x00190, 203, 1
    dd 0x00191, 0x00191, 1, 1
    dd 0x00193, 0x00193, 205, 1
    dd 0x00194, 0x00194, 207, 1
    dd 0x00196, 0x00196, 211, 1
    dd 0x00197, 0x00197, 209, 1
    dd 0x00198, 0x00198, 1, 1
    dd 0x0019C, 0x0019C, 211, 1
    dd 0x0019D, 0x0019D, 213, 1
    dd 0x0019F, 0x0019F, 214, 1
    dd 0x001A0, 0x001A4, 1, 2
    dd 0x001A6, 0x001A6, 218, 1
    dd 0x001A7, 0x001A7, 1, 1
    dd 0x001A9, 0x001A9, 218, 1
    dd 0x001AC, 0x001AC, 1, 1
    dd 0x001AE, 0x001AE, 218, 1
    dd 0x001AF, 0x001AF, 1, 1
    dd 0x001B1, 0x001B2, 217, 1
    dd 0x001B3, 0x001B5, 1, 2
    dd 0x001B7, 0x001B7, 219, 1
    dd 0x001B8, 0x001B8, 1, 1
    dd 0x001BC, 0x001BC, 1, 1
    dd 0x001C4, 0x001C4, 2, 1
    dd 0x001C7, 0x001C7, 2, 1
    dd 0x001CA, 0x001CA, 2, 1
    dd 0x001CD, 0x001DB, 1, 2
    dd 0x001DE, 0x001EE, 1, 2
    dd 0x001F1, 0x001F1, 2, 1
    dd 0x001F4, 0x001F4, 1, 1
    dd 0x001F6, 0x001F6, -97, 1
    dd 0x001F7, 0x001F7, -56, 1
    dd 0x001F8, 0x0021E, 1, 2
    dd 0x00220, 0x00220, -130, 1
    dd 0x00222, 0x00232, 1, 2
    dd 0x00386, 0x00386, 38, 1
    dd 0x00388, 0x0038A, 37, 1
    dd 0x0038C, 0x0038C, 64, 1
    dd 0x0038E, 0x0038F, 63, 1
    dd 0x00391, 0x003A1, 32, 1
    dd 0x003A3, 0x003AB, 32, 1
    dd 0x003D8, 0x003EE, 1, 2
    dd 0x003F4, 0x003F4, -60, 1
    dd 0x00400, 0x0040F, 80, 1
    dd 0x00410, 0x0042F, 32, 1
    dd 0x00460, 0x00480, 1, 2
    dd 0x0048A, 0x004BE, 1, 2
    dd 0x004C1, 0x004CD, 1, 2
    dd 0x004D0, 0x004F4, 1, 2
    dd 0x004F8, 0x004F8, 1, 1
    dd 0x00500, 0x0050E, 1, 2
    dd 0x00531, 0x00556, 48, 1
    dd 0x01E00, 0x01E94, 1, 2
    dd 0x01EA0, 0x01EF8, 1, 2
    dd 0x01F08, 0x01F0F, -8, 1
    dd 0x01F18, 0x01F1D, -8, 1
    dd 0x01F28, 0x01F2F, -8, 1
    dd 0x01F38, 0x01F3F, -8, 1
    dd 0x01F48, 0x01F4D, -8, 1
    dd 0x01F59, 0x01F5F, -8, 2
    dd 0x01F68, 0x01F6F, -8, 1
    dd 0x01FB8, 0x01FB9, -8, 1
    dd 0x01FBA, 0x01FBB, -74, 1
    dd 0x01FC8, 0x01FCB, -86, 1
    dd 0x01FD8, 0x01FD9, -8, 1
    dd 0x01FDA, 0x01FDB, -100, 1
    dd 0x01FE8, 0x01FE9, -8, 1
    dd 0x01FEA, 0x01FEB, -112, 1
    dd 0x01FEC, 0x01FEC, -7, 1
    dd 0x01FF8, 0x01FF9, -128, 1
    dd 0x01FFA, 0x01FFB, -126, 1
    dd 0x02126, 0x02126, -7517, 1
    dd 0x0212A, 0x0212A, -8383, 1
    dd 0x0212B, 0x0212B, -8262, 1
    dd 0x0FF21, 0x0FF3A, 32, 1
    dd 0x10400, 0x10425, 40, 1

section .text

; _utf8_strtolower(Str *s) -> Str*
; Mirrors PHP 4.4.4 mb_strtolower($s, 'UTF-8') for sanitize_title_with_dashes.
_utf8_strtolower:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [rsp..rsp+31]=StrBuf, [rsp+32..35]=tmp UTF-8 bytes

    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    xor r14d, r14d              ; idx
    lea r15, [utf8_tolower_tbl]

    lea rdi, [rsp]
    lea rsi, [r13 + 16]
    call buf_init

.loop:
    cmp r14, r13
    jae .done
    movzx ebx, byte [r12 + r14]
    cmp bl, 0x80
    jae .non_ascii
    ; ASCII fast path
    cmp bl, 'A'
    jb .emit_ascii
    cmp bl, 'Z'
    ja .emit_ascii
    add bl, 32
.emit_ascii:
    lea rdi, [rsp]
    mov esi, ebx
    call buf_append_byte
    inc r14
    jmp .loop

.non_ascii:
    ; 2-byte UTF-8: 110xxxxx 10xxxxxx
    mov eax, ebx
    and eax, 0xE0
    cmp eax, 0xC0
    jne .chk_3b
    lea rcx, [r14 + 1]
    cmp rcx, r13
    jae .raw_byte
    movzx edx, byte [r12 + r14 + 1]
    mov eax, edx
    and eax, 0xC0
    cmp eax, 0x80
    jne .raw_byte
    and ebx, 0x1F
    shl ebx, 6
    and edx, 0x3F
    or ebx, edx
    add r14, 2
    jmp .lookup

.chk_3b:
    ; 3-byte UTF-8: 1110xxxx 10xxxxxx 10xxxxxx
    mov eax, ebx
    and eax, 0xF0
    cmp eax, 0xE0
    jne .chk_4b
    lea rcx, [r14 + 2]
    cmp rcx, r13
    jae .raw_byte
    movzx edx, byte [r12 + r14 + 1]
    movzx r8d, byte [r12 + r14 + 2]
    mov eax, edx
    and eax, 0xC0
    cmp eax, 0x80
    jne .raw_byte
    mov eax, r8d
    and eax, 0xC0
    cmp eax, 0x80
    jne .raw_byte
    and ebx, 0x0F
    shl ebx, 12
    and edx, 0x3F
    shl edx, 6
    and r8d, 0x3F
    or ebx, edx
    or ebx, r8d
    add r14, 3
    jmp .lookup

.chk_4b:
    ; 4-byte UTF-8: 11110xxx 10xxxxxx 10xxxxxx 10xxxxxx
    mov eax, ebx
    and eax, 0xF8
    cmp eax, 0xF0
    jne .raw_byte
    lea rcx, [r14 + 3]
    cmp rcx, r13
    jae .raw_byte
    movzx edx, byte [r12 + r14 + 1]
    movzx r8d, byte [r12 + r14 + 2]
    movzx r9d, byte [r12 + r14 + 3]
    mov eax, edx
    and eax, 0xC0
    cmp eax, 0x80
    jne .raw_byte
    mov eax, r8d
    and eax, 0xC0
    cmp eax, 0x80
    jne .raw_byte
    mov eax, r9d
    and eax, 0xC0
    cmp eax, 0x80
    jne .raw_byte
    and ebx, 0x07
    shl ebx, 18
    and edx, 0x3F
    shl edx, 12
    and r8d, 0x3F
    shl r8d, 6
    and r9d, 0x3F
    or ebx, edx
    or ebx, r8d
    or ebx, r9d
    add r14, 4
    jmp .lookup

.raw_byte:
    lea rdi, [rsp]
    mov esi, ebx
    call buf_append_byte
    inc r14
    jmp .loop

.lookup:
    xor eax, eax                ; lo = 0
    mov ecx, UTF8_TOLOWER_COUNT - 1
.bs_loop:
    cmp eax, ecx
    jg .encode_cp
    lea edx, [rax + rcx]
    shr edx, 1                  ; mid
    mov r8d, edx
    shl r8d, 4                  ; mid * 16
    cmp ebx, [r15 + r8 + 0]
    jb .bs_left
    cmp ebx, [r15 + r8 + 4]
    ja .bs_right
    cmp dword [r15 + r8 + 12], 1
    je .bs_apply
    mov r9d, ebx
    sub r9d, [r15 + r8 + 0]
    test r9d, 1
    jnz .encode_cp
.bs_apply:
    add ebx, [r15 + r8 + 8]
    jmp .encode_cp
.bs_left:
    lea ecx, [rdx - 1]
    jmp .bs_loop
.bs_right:
    lea eax, [rdx + 1]
    jmp .bs_loop

.encode_cp:
    cmp ebx, 0x80
    jb .enc1
    cmp ebx, 0x800
    jb .enc2
    cmp ebx, 0x10000
    jb .enc3
    ; 4-byte UTF-8
    mov eax, ebx
    shr eax, 18
    or eax, 0xF0
    mov [rsp + 32], al
    mov eax, ebx
    shr eax, 12
    and eax, 0x3F
    or eax, 0x80
    mov [rsp + 33], al
    mov eax, ebx
    shr eax, 6
    and eax, 0x3F
    or eax, 0x80
    mov [rsp + 34], al
    mov eax, ebx
    and eax, 0x3F
    or eax, 0x80
    mov [rsp + 35], al
    mov edx, 4
    jmp .emit_utf8
.enc3:
    mov eax, ebx
    shr eax, 12
    or eax, 0xE0
    mov [rsp + 32], al
    mov eax, ebx
    shr eax, 6
    and eax, 0x3F
    or eax, 0x80
    mov [rsp + 33], al
    mov eax, ebx
    and eax, 0x3F
    or eax, 0x80
    mov [rsp + 34], al
    mov edx, 3
    jmp .emit_utf8
.enc2:
    mov eax, ebx
    shr eax, 6
    or eax, 0xC0
    mov [rsp + 32], al
    mov eax, ebx
    and eax, 0x3F
    or eax, 0x80
    mov [rsp + 33], al
    mov edx, 2
    jmp .emit_utf8
.enc1:
    mov [rsp + 32], bl
    mov edx, 1
.emit_utf8:
    lea rdi, [rsp]
    lea rsi, [rsp + 32]
    call buf_append
    jmp .loop

.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal helpers for concise str_replace / regex_replace with C-strings
; ============================================================================

; _str_rep_c(Str *subj, const char *search_c, const char *repl_c) -> Str*
_str_rep_c:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; subj
    mov r12, rsi                ; search_c
    mov r13, rdx                ; repl_c
    mov rdi, r12
    call str_from_cstr
    mov r12, rax
    mov rdi, r13
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    call str_replace
    pop r13
    pop r12
    pop rbx
    ret

; _re_rep_c(Str *subj, const char *pat_c, const char *repl_c) -> Str*
_re_rep_c:
    push rbx
    push r12
    push r13
    mov rbx, rdi                ; subj
    mov r12, rsi                ; pat_c
    mov r13, rdx                ; repl_c
    mov rdi, r12
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .ret_subj
    mov r12, rax                ; Regex*
    mov rdi, r13
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx                ; limit = 0 (unlimited)
    call regex_replace
    pop r13
    pop r12
    pop rbx
    ret
.ret_subj:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:3
; Str* wptexturize(Str *text)
; ============================================================================
wptexturize:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; [rsp] = out StrBuf (32B), [rsp+32] = re_amp, [rsp+40] = s_amp_repl, [rsp+48] = next_flag

    mov r12, rdi                ; text
    lea rdi, [rsp]
    mov rsi, [r12 + STR_LEN]
    add rsi, 64
    call buf_init

    ; Compile split regex and amp regex once
    lea rdi, [s_wpt_pamp]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 32], rax
    lea rdi, [s_wpt_ramp]
    call str_from_cstr
    mov [rsp + 40], rax

    lea rdi, [s_wpt_split]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r12
    mov rdx, -1
    mov rcx, PREG_SPLIT_DELIM_CAPTURE
    call regex_split
    mov r13, rax                ; textarr (PhpArray*)

    mov qword [rsp + 48], 1     ; $next = true
    mov r14, [r13 + ARR_HEAD]
.loop:
    test r14, r14
    jz .done
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax                ; $curl

    ; if (isset($curl{0}) && '<' != $curl{0} && $next)
    cmp qword [rbx + STR_LEN], 0
    je .elseif_tag
    mov rax, [rbx + STR_PTR]
    cmp byte [rax], '<'
    je .elseif_tag
    cmp qword [rsp + 48], 0
    je .elseif_tag

    ; Literal replacements (lines 12-17)
    mov rdi, rbx
    lea rsi, [s_wpt_ddd]
    lea rdx, [s_wpt_mdash]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_wpt_sdd]
    lea rdx, [s_wpt_smd]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_wpt_dd]
    lea rdx, [s_wpt_ndash]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_wpt_xnd]
    lea rdx, [s_wpt_xndd]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_wpt_dots]
    lea rdx, [s_wpt_hellip]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_wpt_bqt]
    lea rdx, [s_wpt_ldquo]
    call _str_rep_c
    mov rbx, rax

    ; Cockney replacements (lines 20-22)
    lea r15, [cockney_tbl]
.ck_loop:
    mov rsi, [r15]
    test rsi, rsi
    jz .ck_done
    mov rdi, rbx
    mov rdx, [r15 + 8]
    call _str_rep_c
    mov rbx, rax
    add r15, 16
    jmp .ck_loop
.ck_done:

    ; Regex replacements (lines 24-33)
    lea r15, [wpt_re_before_sqt2]
.re_loop:
    mov rsi, [r15]
    test rsi, rsi
    jz .re_done
    mov rdi, rbx
    mov rdx, [r15 + 8]
    call _re_rep_c
    mov rbx, rax
    add r15, 16
    jmp .re_loop
.re_done:

    ; Line 34: str_replace("''", '&#8221;', $curl)
    mov rdi, rbx
    lea rsi, [s_wpt_sqt2]
    lea rdx, [s_wpt_rdquo]
    call _str_rep_c
    ; Line 36: preg_replace('/(\d+)x(\d+)/', "$1&#215;$2", $curl)
    mov rdi, rax
    lea rsi, [s_wpt_p11]
    lea rdx, [s_wpt_r11]
    call _re_rep_c
    mov rbx, rax
    jmp .do_amp

.elseif_tag:
    ; Exact PHP 4.4 quirk (line 38):
    ; strstr($curl, '<code') || strstr($curl, '<pre') || strstr($curl, chr(1))
    lea rdi, [s_wpt_code]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .set_next_false

    lea rdi, [s_wpt_pre]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .set_next_false

    lea rdi, [s_wpt_soh]
    mov rsi, 1
    call str_new
    mov rdi, rbx
    mov rsi, rax
    call str_strstr
    test rax, rax
    jnz .set_next_false

    mov qword [rsp + 48], 1
    jmp .do_amp

.set_next_false:
    mov qword [rsp + 48], 0

.do_amp:
    ; Line 44: $curl = preg_replace('/&([^#])(?![a-z12]{1,8};)/', '&#038;$1', $curl);
    mov rdi, [rsp + 32]
    mov rsi, [rsp + 40]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str

    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:50
; Str* clean_pre(Str *text)
; ============================================================================
clean_pre:
    test rdi, rdi
    jz str_empty
    push rbx
    mov rbx, rdi
    mov rdi, rbx
    lea rsi, [s_br_xhtml]
    lea rdx, [s_empty]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_p_open]
    lea rdx, [s_nl]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_p_close]
    lea rdx, [s_empty]
    call _str_rep_c
    pop rbx
    ret

; Internal callback for wpautop line 76:
; preg_replace('!(<pre.*?>)(.*?)</pre>!ise', " stripslashes('$1') . clean_pre('$2') . '</pre>' ", $pee)
; Matches PHP 4.4 /e quirk: $1 unslashed (raw), $2 has '"' -> '\"' before clean_pre(), then '</pre>'
_wpautop_pre_cb:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi                ; matches PhpArray*

    lea rdi, [rsp]
    mov rsi, 128
    call buf_init

    ; $1 (raw)
    mov rdi, rbx
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .no_m1
    mov rdi, rax
    call zval_to_str
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.no_m1:

    ; $2: escape '"' -> '\"' (PHP 4.4 /e single-quote quirk), then clean_pre()
    mov rdi, rbx
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jz .no_m2
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    lea rsi, [s_dquote]
    lea rdx, [s_esc_dquote]
    call _str_rep_c
    mov rdi, rax
    call clean_pre
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
.no_m2:

    lea rdi, [rsp]
    lea rsi, [s_pre_close]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str

    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:57
; Str* wpautop(Str *pee, int64_t br)
; ============================================================================
wpautop:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi                ; br flag
    test rdi, rdi
    jnz .have_pee
    call str_empty
    mov rdi, rax
.have_pee:
    mov rbx, rdi
    ; Line 58: $pee = $pee . "\n";
    lea rdi, [s_nl]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    ; Line 59
    mov rdi, rax
    lea rsi, [s_wpa_p01]
    lea rdx, [s_nl2]
    call _re_rep_c
    ; Line 61
    mov rdi, rax
    lea rsi, [s_wpa_p02]
    lea rdx, [s_wpa_r02]
    call _re_rep_c
    ; Line 62
    mov rdi, rax
    lea rsi, [s_wpa_p03]
    lea rdx, [s_wpa_r03]
    call _re_rep_c
    ; Line 63: str_replace(array("\r\n", "\r"), "\n", $pee)
    mov rdi, rax
    lea rsi, [s_crlf]
    lea rdx, [s_nl]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_cr]
    lea rdx, [s_nl]
    call _str_rep_c
    ; Line 64
    mov rdi, rax
    lea rsi, [s_wpa_p04]
    lea rdx, [s_nl2]
    call _re_rep_c
    ; Line 65
    mov rdi, rax
    lea rsi, [s_wpa_p05]
    lea rdx, [s_wpa_r05]
    call _re_rep_c
    ; Line 66
    mov rdi, rax
    lea rsi, [s_wpa_p06]
    lea rdx, [s_empty]
    call _re_rep_c
    ; Line 67
    mov rdi, rax
    lea rsi, [s_wpa_p07]
    lea rdx, [s_wpa_r07]
    call _re_rep_c
    ; Line 68
    mov rdi, rax
    lea rsi, [s_wpa_p08]
    lea rdx, [s_wpa_r07]
    call _re_rep_c
    ; Line 69
    mov rdi, rax
    lea rsi, [s_wpa_p09]
    lea rdx, [s_wpa_r09]
    call _re_rep_c
    ; Line 70
    mov rdi, rax
    lea rsi, [s_bq_close_p]
    lea rdx, [s_p_close_bq]
    call _str_rep_c
    ; Line 71
    mov rdi, rax
    lea rsi, [s_wpa_p10]
    lea rdx, [s_wpa_r07]
    call _re_rep_c
    ; Line 72
    mov rdi, rax
    lea rsi, [s_wpa_p11]
    lea rdx, [s_wpa_r07]
    call _re_rep_c
    ; Line 73: if ($br)
    test r12, r12
    jz .skip_br
    mov rdi, rax
    lea rsi, [s_wpa_p12]
    lea rdx, [s_wpa_r12]
    call _re_rep_c
.skip_br:
    ; Line 74
    mov rdi, rax
    lea rsi, [s_wpa_p13]
    lea rdx, [s_wpa_r07]
    call _re_rep_c
    ; Line 75
    mov rdi, rax
    lea rsi, [s_wpa_p14]
    lea rdx, [s_wpa_r07]
    call _re_rep_c
    ; Line 76: pre cleanup callback
    mov rbx, rax
    lea rdi, [s_wpa_p15]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    lea rsi, [_wpautop_pre_cb]
    xor edx, edx
    mov rcx, rbx
    xor r8d, r8d
    call regex_replace_cb

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:82
; int64_t seems_utf8(Str *str)
; ============================================================================
seems_utf8:
    test rdi, rdi
    jz .ret_true
    mov rcx, [rdi + STR_LEN]
    mov rsi, [rdi + STR_PTR]
    xor r8d, r8d                ; i = 0
.loop:
    cmp r8, rcx
    jae .ret_true
    movzx eax, byte [rsi + r8]
    cmp al, 0x80
    jb .next_i
    mov edx, eax
    and edx, 0xE0
    cmp edx, 0xC0
    je .n1
    mov edx, eax
    and edx, 0xF0
    cmp edx, 0xE0
    je .n2
    mov edx, eax
    and edx, 0xF8
    cmp edx, 0xF0
    je .n3
    mov edx, eax
    and edx, 0xFC
    cmp edx, 0xF8
    je .n4
    mov edx, eax
    and edx, 0xFE
    cmp edx, 0xFC
    je .n5
    jmp .ret_false
.n1:
    mov r9d, 1
    jmp .chk_cont
.n2:
    mov r9d, 2
    jmp .chk_cont
.n3:
    mov r9d, 3
    jmp .chk_cont
.n4:
    mov r9d, 4
    jmp .chk_cont
.n5:
    mov r9d, 5
.chk_cont:
    inc r8
    cmp r8, rcx
    je .ret_false
    movzx eax, byte [rsi + r8]
    and eax, 0xC0
    cmp eax, 0x80
    jne .ret_false
    dec r9
    jnz .chk_cont
.next_i:
    inc r8
    jmp .loop
.ret_true:
    mov eax, 1
    ret
.ret_false:
    xor eax, eax
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:99
; Str* wp_specialchars(Str *text, int64_t quotes)
; ============================================================================
wp_specialchars:
    test rdi, rdi
    jz str_empty
    push rbx
    mov rbx, rsi                ; quotes
    lea rsi, [s_wpt_pamp]
    lea rdx, [s_wpt_ramp]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_lt]
    lea rdx, [s_lt_e]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_gt]
    lea rdx, [s_gt_e]
    call _str_rep_c
    test rbx, rbx
    jz .done
    mov rdi, rax
    lea rsi, [s_dquote]
    lea rdx, [s_dq_e]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_sq]
    lea rdx, [s_sq_e]
    call _str_rep_c
.done:
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:111
; Str* utf8_uri_encode(Str *utf8_string)
; ============================================================================
utf8_uri_encode:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 32      ; [rsp]=StrBuf, [rsp+32]=values[3] (bytes), [rsp+40]=val_cnt, [rsp+48]=num_octets

    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    lea rdi, [rsp]
    lea rsi, [r13 + 32]
    call buf_init

    mov qword [rsp + 40], 0     ; count(values) = 0
    mov qword [rsp + 48], 1     ; num_octets = 1
    xor r14d, r14d              ; i = 0
    lea r15, [hex_lower]

.loop:
    cmp r14, r13
    jae .done
    movzx ebx, byte [r12 + r14]
    cmp bl, 128
    jae .hi_byte
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_byte
    jmp .next

.hi_byte:
    mov rax, [rsp + 40]         ; val_cnt
    test rax, rax
    jnz .store_val
    mov qword [rsp + 48], 3
    cmp bl, 224
    jae .store_val
    mov qword [rsp + 48], 2
.store_val:
    mov [rsp + 32 + rax], bl
    inc rax
    mov [rsp + 40], rax
    cmp rax, [rsp + 48]
    jne .next

    ; Emit %xx for each value (2 or 3)
    xor ebx, ebx
.emit_oct:
    cmp rbx, [rsp + 48]
    jae .reset_vals
    lea rdi, [rsp]
    mov esi, '%'
    call buf_append_byte
    movzx eax, byte [rsp + 32 + rbx]
    mov rcx, rax
    shr ecx, 4
    movzx esi, byte [r15 + rcx]
    push rax
    lea rdi, [rsp + 8]
    call buf_append_byte
    pop rax
    and eax, 0x0F
    movzx esi, byte [r15 + rax]
    lea rdi, [rsp]
    call buf_append_byte
    inc rbx
    jmp .emit_oct

.reset_vals:
    mov qword [rsp + 40], 0
    mov qword [rsp + 48], 1

.next:
    inc r14
    jmp .loop

.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:143
; Str* remove_accents(Str *string)
; ============================================================================
remove_accents:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; string

    call seems_utf8
    test rax, rax
    jz .iso_branch

    ; UTF-8 branch: build PhpArray from ra_utf8_table and call str_tr_array
    call arr_new
    mov r13, rax
    lea r14, [ra_utf8_table]
.u8_loop:
    movzx r15d, byte [r14]
    test r15, r15
    jz .u8_apply
    inc r14
    mov rdi, r14
    mov rsi, r15
    call str_new
    mov rbx, rax                ; key Str*
    add r14, r15
    mov rdi, r14
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rbx
    mov rdx, rax
    call arr_set_str
    ; advance r14 past NUL-terminated replacement string
.skip_rep:
    mov al, [r14]
    inc r14
    test al, al
    jnz .skip_rep
    jmp .u8_loop

.u8_apply:
    mov rdi, r12
    mov rsi, r13
    call str_tr_array
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.iso_branch:
    ; Single-byte strtr
    lea rdi, [ra_iso_in]
    mov rsi, ra_iso_in_len
    call str_new
    mov r13, rax
    lea rdi, [ra_iso_out]
    mov rsi, ra_iso_out_len
    call str_new
    mov rdi, r12
    mov rsi, r13
    mov rdx, rax
    call str_tr
    mov r12, rax

    ; Double-char str_replace loop
    xor r13d, r13d
.dbl_loop:
    lea rax, [ra_dbl_in]
    movzx ecx, byte [rax + r13]
    test cl, cl
    jz .iso_done
    lea rdi, [rax + r13]
    mov rsi, 1
    call str_new
    mov r14, rax
    lea rax, [ra_dbl_out]
    mov rdi, [rax + r13*8]
    call str_from_cstr
    mov rdi, r14
    mov rsi, rax
    mov rdx, r12
    call str_replace
    mov r12, rax
    inc r13
    jmp .dbl_loop

.iso_done:
    mov rax, r12
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:268
; Str* sanitize_title(Str *title, Str *fallback_title)
; ============================================================================
sanitize_title:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rsi                ; fallback_title
    test rdi, rdi
    jnz .have_t
    call str_empty
    mov rdi, rax
.have_t:
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_san_tag]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    jne .check_zero
    ; PHP empty("0") is also true — check len==1 && '0'
    jmp .use_fb
.check_zero:
    cmp qword [rax + STR_LEN], 1
    jne .done
    mov rcx, [rax + STR_PTR]
    cmp byte [rcx], '0'
    jne .done
.use_fb:
    test r12, r12
    jnz .ret_fb
    call str_empty
    jmp .done
.ret_fb:
    mov rax, r12
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:279
; Str* sanitize_title_with_dashes(Str *title)
; ============================================================================
sanitize_title_with_dashes:
    test rdi, rdi
    jz str_empty
    push rbx
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    lea rsi, [s_san_p1]
    lea rdx, [s_san_r1]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_pct]
    lea rdx, [s_empty]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_san_p2]
    lea rdx, [s_san_r2]
    call _re_rep_c
    mov rdi, rax
    call remove_accents
    mov rbx, rax
    mov rdi, rbx
    call seems_utf8
    test rax, rax
    jz .not_utf8
    ; Lowercase UTF-8 (matching PHP mb_strtolower($title, 'UTF-8')) then utf8_uri_encode
    mov rdi, rbx
    call _utf8_strtolower
    mov rdi, rax
    call utf8_uri_encode
    mov rbx, rax
.not_utf8:
    mov rdi, rbx
    call str_tolower
    mov rdi, rax
    lea rsi, [s_san_p3]
    lea rdx, [s_empty]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_san_p4]
    lea rdx, [s_empty]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_san_p5]
    lea rdx, [s_dash]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_san_p6]
    lea rdx, [s_dash]
    call _re_rep_c
    mov rbx, rax
    lea rdi, [s_dash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_trim
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:306
; Str* convert_chars(Str *content, Str *flag)
; ============================================================================
convert_chars:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    mov rbx, rdi

    ; Remove metadata tags
    mov rdi, rbx
    lea rsi, [s_cc_p1]
    lea rdx, [s_empty]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_cc_p2]
    lea rdx, [s_empty]
    call _re_rep_c
    ; Convert lone &
    mov rdi, rax
    lea rsi, [s_cc_p3]
    lea rdx, [s_cc_r3]
    call _re_rep_c
    mov rbx, rax

    ; Fix Word pasting via str_tr_array
    call arr_new
    mov r12, rax
    lea r13, [cc_winuni_tbl]
.cc_tbl:
    mov rdi, [r13]
    test rdi, rdi
    jz .cc_apply
    call str_from_cstr
    push rax
    mov rdi, [r13 + 8]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    pop rsi
    mov rdi, r12
    mov rdx, rax
    call arr_set_str
    add r13, 16
    jmp .cc_tbl
.cc_apply:
    mov rdi, rbx
    mov rsi, r12
    call str_tr_array

    ; XHTML help
    mov rdi, rax
    lea rsi, [s_br_old]
    lea rdx, [s_br_xhtml]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_hr_old]
    lea rdx, [s_hr_xhtml]
    call _str_rep_c

    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:360
; Str* funky_javascript_fix(Str *text)
; ============================================================================
_funky_cb:
    push rbx
    sub rsp, BUF_SIZE
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call str_hexdec
    mov rbx, rax
    lea rdi, [rsp]
    mov rsi, 16
    call buf_init
    lea rdi, [rsp]
    mov esi, '&'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, '#'
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_u64
    lea rdi, [rsp]
    mov esi, ';'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE
    pop rbx
    ret
.empty:
    add rsp, BUF_SIZE
    pop rbx
    jmp str_empty

funky_javascript_fix:
    test rdi, rdi
    jz str_empty
    mov rax, [g_is_winIE]
    or rax, [g_is_macIE]
    jz .ret_orig
    push rbx
    mov rbx, rdi
    lea rdi, [s_funky_p]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    lea rsi, [_funky_cb]
    xor edx, edx
    mov rcx, rbx
    xor r8d, r8d
    call regex_replace_cb
    pop rbx
    ret
.ret_orig:
    mov rax, rdi
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:389
; Str* balanceTags(Str *text, int64_t is_comment)
; ============================================================================
balanceTags:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Frame:
    ; [rsp+0]   = newtext StrBuf (32B)
    ; [rsp+32]  = tagqueue Str*
    ; [rsp+40]  = tagstack PhpArray*
    ; [rsp+48]  = stacksize int64
    ; [rsp+56]  = re_tag Regex*
    ; [rsp+64]  = regex matches PhpArray*
    ; [rsp+72]  = match0 Str*
    ; [rsp+80]  = match1 Str*
    ; [rsp+88]  = match2 Str*
    ; [rsp+96]  = match_pos i
    ; [rsp+104] = match_len l
    ; [rsp+112] = tag Str*
    ; [rsp+120] = tmp StrBuf (32B)
    sub rsp, 160                ; 5 pushes + 160 + 8 = 208 (16-aligned!)

    mov r12, rdi                ; text

    ; Check get_settings('use_balanceTags') == 0
    lea rdi, [s_use_bt]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .ret_unchanged
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .ret_unchanged

    ; Line 398-400
    mov rdi, r12
    lea rsi, [s_bt_c1]
    lea rdx, [s_bt_c4]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_bt_pnum]
    lea rdx, [s_bt_rnum]
    call _re_rep_c
    mov r12, rax

    ; Init state
    lea rdi, [rsp]
    mov rsi, [r12 + STR_LEN]
    add rsi, 64
    call buf_init
    call str_empty
    mov [rsp + 32], rax         ; tagqueue = ''
    call arr_new
    mov [rsp + 40], rax         ; tagstack = array()
    mov qword [rsp + 48], 0     ; stacksize = 0

    lea rdi, [s_bt_ptag]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov [rsp + 56], rax

.while_loop:
    call arr_new
    mov [rsp + 64], rax
    mov rdi, [rsp + 56]
    mov rsi, r12
    mov rdx, rax
    call regex_match
    test rax, rax
    jz .while_done

    ; $newtext .= $tagqueue
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str

    ; Extract regex[0], regex[1], regex[2]
    mov rdi, [rsp + 64]
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov [rsp + 72], rax         ; regex[0]

    mov rdi, [rsp + 64]
    mov rsi, 1
    call arr_get_int
    test rax, rax
    jnz .have_m1
    call str_empty
    jmp .set_m1
.have_m1:
    mov rdi, rax
    call zval_to_str
.set_m1:
    mov [rsp + 80], rax         ; regex[1]

    mov rdi, [rsp + 64]
    mov rsi, 2
    call arr_get_int
    test rax, rax
    jnz .have_m2
    call str_empty
    jmp .set_m2
.have_m2:
    mov rdi, rax
    call zval_to_str
.set_m2:
    mov [rsp + 88], rax         ; regex[2]

    ; $i = strpos($text, $regex[0]); $l = strlen($regex[0]);
    mov rdi, r12
    mov rsi, [rsp + 72]
    xor edx, edx
    call str_pos
    mov [rsp + 96], rax         ; i
    mov rax, [rsp + 72]
    mov rax, [rax + STR_LEN]
    mov [rsp + 104], rax        ; l

    ; $tagqueue = '';
    call str_empty
    mov [rsp + 32], rax

    ; Check if ($regex[1][0] == "/")
    mov rax, [rsp + 80]
    cmp qword [rax + STR_LEN], 0
    je .begin_tag
    mov rcx, [rax + STR_PTR]
    cmp byte [rcx], '/'
    jne .begin_tag

    ; === End Tag (lines 411-436) ===
    mov rdi, rax
    mov rsi, 1
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov rdi, rax
    call str_tolower
    mov r13, rax                ; $tag

    mov r14, [rsp + 48]         ; stacksize
    cmp r14, 0
    jg .chk_stacktop
    call str_empty
    mov [rsp + 112], rax
    jmp .append_piece

.chk_stacktop:
    mov rdi, [rsp + 40]
    lea rsi, [r14 - 1]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r13
    call str_eq
    test rax, rax
    jz .search_stack

    ; Top matches: $tag = '</' . $tag . '>'; array_pop($tagstack); $stacksize--;
    lea rdi, [rsp + 120]
    mov rsi, 32
    call buf_init
    lea rdi, [rsp + 120]
    lea rsi, [s_close_pre]
    call buf_append_cstr
    lea rdi, [rsp + 120]
    mov rsi, r13
    call buf_append_str
    lea rdi, [rsp + 120]
    mov esi, '>'
    call buf_append_byte
    lea rdi, [rsp + 120]
    call buf_to_str
    mov [rsp + 112], rax

    dec qword [rsp + 48]
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 48]
    call arr_unset_int
    jmp .append_piece

.search_stack:
    ; for ($j = $stacksize - 1; $j >= 0; $j--)
    lea r15, [r14 - 1]
.j_loop:
    cmp r15, 0
    jl .search_done
    mov rdi, [rsp + 40]
    mov rsi, r15
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r13
    call str_eq
    test rax, rax
    jnz .found_j
    dec r15
    jmp .j_loop

.found_j:
    ; for ($k = $stacksize - 1; $k >= $j; $k--) $tagqueue .= '</' . array_pop($tagstack) . '>'
    lea rdi, [rsp + 120]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 120]
    mov rsi, [rsp + 32]
    call buf_append_str
.k_loop:
    mov rax, [rsp + 48]
    dec rax
    cmp rax, r15
    jl .k_done
    mov [rsp + 48], rax
    mov rdi, [rsp + 40]
    mov rsi, rax
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 48]
    call arr_unset_int
    lea rdi, [rsp + 120]
    lea rsi, [s_close_pre]
    call buf_append_cstr
    lea rdi, [rsp + 120]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 120]
    mov esi, '>'
    call buf_append_byte
    jmp .k_loop
.k_done:
    lea rdi, [rsp + 120]
    call buf_to_str
    mov [rsp + 32], rax
.search_done:
    call str_empty
    mov [rsp + 112], rax
    jmp .append_piece

.begin_tag:
    ; === Begin Tag (lines 437-468) ===
    mov rdi, [rsp + 80]
    call str_tolower
    mov r13, rax                ; $tag

    ; Check if (substr($regex[2], -1) == '/' || $tag == '')
    cmp qword [r13 + STR_LEN], 0
    je .build_open_tag
    mov rax, [rsp + 88]
    mov rcx, [rax + STR_LEN]
    test rcx, rcx
    jz .chk_single_entity
    mov rdx, [rax + STR_PTR]
    cmp byte [rdx + rcx - 1], '/'
    je .build_open_tag

.chk_single_entity:
    ; br, img, hr, input
    lea rdi, [s_tag_br]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .add_self_slash

    lea rdi, [s_tag_img]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .add_self_slash

    lea rdi, [s_tag_hr]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .add_self_slash

    lea rdi, [s_tag_input]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .push_onto_stack

.add_self_slash:
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, [rsp + 88]
    mov rsi, rax
    call str_concat
    mov [rsp + 88], rax
    jmp .build_open_tag

.push_onto_stack:
    ; if (($stacksize > 0) && ($tag != 'div') && ($tagstack[$stacksize - 1] == $tag))
    mov r14, [rsp + 48]
    cmp r14, 0
    jle .do_push
    lea rdi, [s_tag_div]
    call str_from_cstr
    mov rdi, r13
    mov rsi, rax
    call str_eq
    test rax, rax
    jnz .do_push
    mov rdi, [rsp + 40]
    lea rsi, [r14 - 1]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, r13
    call str_eq
    test rax, rax
    jz .do_push

    ; $tagqueue = '</' . array_pop($tagstack) . '>'; $stacksize--;
    dec qword [rsp + 48]
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 48]
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 48]
    call arr_unset_int
    lea rdi, [rsp + 120]
    mov rsi, 32
    call buf_init
    lea rdi, [rsp + 120]
    lea rsi, [s_close_pre]
    call buf_append_cstr
    lea rdi, [rsp + 120]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp + 120]
    mov esi, '>'
    call buf_append_byte
    lea rdi, [rsp + 120]
    call buf_to_str
    mov [rsp + 32], rax

.do_push:
    mov rdi, r13
    call zval_str
    mov rdi, [rsp + 40]
    mov rsi, [rsp + 48]
    mov rdx, rax
    call arr_set_int
    inc qword [rsp + 48]

.build_open_tag:
    lea rdi, [rsp + 120]
    mov rsi, 64
    call buf_init
    lea rdi, [rsp + 120]
    mov esi, '<'
    call buf_append_byte
    lea rdi, [rsp + 120]
    mov rsi, r13
    call buf_append_str
    mov rax, [rsp + 88]         ; attributes = regex[2]
    cmp qword [rax + STR_LEN], 0
    je .no_attrs
    ; PHP: if($attributes) { $attributes = ' '.$attributes; } $tag = '<'.$tag.$attributes.'>';
    ; '0' is falsy in PHP so no leading space is added, but '0' is still concatenated!
    cmp qword [rax + STR_LEN], 1
    jne .has_attrs
    mov rcx, [rax + STR_PTR]
    cmp byte [rcx], '0'
    je .append_attrs
.has_attrs:
    lea rdi, [rsp + 120]
    mov esi, ' '
    call buf_append_byte
.append_attrs:
    lea rdi, [rsp + 120]
    mov rsi, [rsp + 88]
    call buf_append_str
.no_attrs:
    lea rdi, [rsp + 120]
    mov esi, '>'
    call buf_append_byte
    lea rdi, [rsp + 120]
    call buf_to_str
    mov [rsp + 112], rax

    ; if ($tagqueue) { $tagqueue .= $tag; $tag = ''; }
    mov rax, [rsp + 32]
    cmp qword [rax + STR_LEN], 0
    je .append_piece
    mov rdi, rax
    mov rsi, [rsp + 112]
    call str_concat
    mov [rsp + 32], rax
    call str_empty
    mov [rsp + 112], rax

.append_piece:
    ; $newtext .= substr($text, 0, $i) . $tag;
    mov rdx, [rsp + 96]         ; i
    test rdx, rdx
    jle .append_tag_only
    lea rdi, [rsp]
    mov rsi, [r12 + STR_PTR]
    call buf_append
.append_tag_only:
    lea rdi, [rsp]
    mov rsi, [rsp + 112]
    call buf_append_str

    ; $text = substr($text, $i + $l);
    mov rsi, [rsp + 96]
    add rsi, [rsp + 104]
    mov rdi, r12
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov r12, rax
    jmp .while_loop

.while_done:
    ; $newtext .= $tagqueue . $text
    lea rdi, [rsp]
    mov rsi, [rsp + 32]
    call buf_append_str
    lea rdi, [rsp]
    mov rsi, r12
    call buf_append_str

    ; Empty stack
.pop_rem:
    mov rax, [rsp + 48]
    test rax, rax
    jle .finish_bt
    dec rax
    mov [rsp + 48], rax
    mov rdi, [rsp + 40]
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .finish_bt
    mov rdi, rax
    call zval_to_str
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .finish_bt
    cmp qword [rbx + STR_LEN], 1
    jne .emit_pop_rem
    mov rcx, [rbx + STR_PTR]
    cmp byte [rcx], '0'
    je .finish_bt
.emit_pop_rem:
    lea rdi, [rsp]
    lea rsi, [s_close_pre]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    mov esi, '>'
    call buf_append_byte
    jmp .pop_rem

.finish_bt:
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    lea rsi, [s_bt_c1]
    lea rdx, [s_bt_c0]
    call _str_rep_c
    mov rdi, rax
    lea rsi, [s_bt_c4]
    lea rdx, [s_bt_c1]
    call _str_rep_c
    jmp .epilogue

.ret_unchanged:
    mov rax, r12

.epilogue:
    add rsp, 160
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:492
; Str* format_to_edit(Str *content)
; ============================================================================
format_to_edit:
    test rdi, rdi
    jnz .go
    call str_empty
    mov rdi, rax
.go:
    push rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_fmt_edit]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov rsi, ENT_COMPAT
    call htmlspecialchars
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:498
; Str* format_to_post(Str *content)
; ============================================================================
format_to_post:
    test rdi, rdi
    jnz .go
    call str_empty
    mov rdi, rax
.go:
    push rbx
    call zval_str
    mov rbx, rax
    lea rdi, [s_fmt_post]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:504
; Str* zeroise(int64_t number, int64_t threshold)
; ============================================================================
zeroise:
    push rbx
    push r12
    sub rsp, BUF_SIZE + 8
    mov r12, rsi                ; threshold
    call str_from_i64
    mov rbx, rax                ; num_str
    mov rcx, [rbx + STR_LEN]
    cmp rcx, r12
    jge .ret_num
    sub r12, rcx                ; zeros to prepend
    lea rdi, [rsp]
    lea rsi, [rcx + r12 + 4]
    call buf_init
.zloop:
    test r12, r12
    jle .zapp
    lea rdi, [rsp]
    mov esi, '0'
    call buf_append_byte
    dec r12
    jmp .zloop
.zapp:
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret
.ret_num:
    mov rax, rbx
    add rsp, BUF_SIZE + 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:509
; Str* backslashit(Str *string)
; ============================================================================
backslashit:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    lea rdi, [rsp]
    lea rsi, [r13 * 2 + 8]
    call buf_init
    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    ; ASCII letter [A-Za-z] -> prepend '\'
    mov ecx, eax
    or ecx, 0x20
    cmp ecx, 'a'
    jb .emit
    cmp ecx, 'z'
    ja .emit
    push rax
    lea rdi, [rsp + 8]
    mov esi, '\'
    call buf_append_byte
    pop rax
.emit:
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_byte
    inc rbx
    jmp .loop
.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:514
; Str* trailingslashit(Str *string)
; ============================================================================
trailingslashit:
    test rdi, rdi
    jnz .have
    lea rdi, [s_slash]
    jmp str_from_cstr
.have:
    mov rcx, [rdi + STR_LEN]
    test rcx, rcx
    jz .add_sl
    mov rax, [rdi + STR_PTR]
    cmp byte [rax + rcx - 1], '/'
    je .ret_same
.add_sl:
    push rbx
    mov rbx, rdi
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    pop rbx
    ret
.ret_same:
    mov rax, rdi
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:521 (array variant)
; PhpArray* addslashes_gpc_arr(PhpArray *arr)
; PHP 4.4.4 target runs with magic_quotes_gpc = On -> returns arr unchanged.
; ============================================================================
addslashes_gpc_arr:
    mov rax, rdi
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:528
; Str* antispambot(Str *emailaddy, int64_t mailto)
; ============================================================================
antispambot:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [rsp] = StrBuf, [rsp+32] = max_j (1 + mailto)

    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    lea rax, [rsi + 1]
    mov [rsp + 32], rax

    lea rdi, [rsp]
    lea rsi, [r13 * 8 + 16]
    call buf_init

    ; Seed PRNG (similar to srand((float)microtime() * 1000000))
    lea rdi, [rsp + 40]
    xor esi, esi
    ; Use sys_time for fast seed if needed; wp_rand already maintains state
    call sys_time
    mov rdi, rax
    call wp_srand

    xor r14d, r14d
    lea r15, [hex_lower]
.loop:
    cmp r14, r13
    jae .done
    xor edi, edi
    mov rsi, [rsp + 32]
    call wp_rand                ; j in [0, 1 + mailto]
    movzx ebx, byte [r12 + r14]
    cmp rax, 0
    je .enc_dec
    cmp rax, 1
    je .enc_raw
    cmp rax, 2
    je .enc_hex
    jmp .next
.enc_dec:
    lea rdi, [rsp]
    mov esi, '&'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, '#'
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_u64
    lea rdi, [rsp]
    mov esi, ';'
    call buf_append_byte
    jmp .next
.enc_raw:
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_byte
    jmp .next
.enc_hex:
    lea rdi, [rsp]
    mov esi, '%'
    call buf_append_byte
    mov ecx, ebx
    shr ecx, 4
    movzx esi, byte [r15 + rcx]
    lea rdi, [rsp]
    call buf_append_byte
    mov ecx, ebx
    and ecx, 0x0F
    movzx esi, byte [r15 + rcx]
    lea rdi, [rsp]
    call buf_append_byte
.next:
    inc r14
    jmp .loop

.done:
    lea rdi, [rsp]
    call buf_to_str
    ; str_replace('@', '&#64;', $emailNOSPAMaddy)
    mov rdi, rax
    lea rsi, [s_at]
    lea rdx, [s_at_ent]
    call _str_rep_c

    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:545 (PATCHED Patch 03)
; Str* make_clickable(Str *ret)
; ============================================================================
make_clickable:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi

    ; $ret = ' ' . $ret . ' ';
    lea rdi, [s_space]
    call str_from_cstr
    mov r12, rax
    mov rdi, r12
    mov rsi, rbx
    call str_concat
    mov rdi, rax
    mov rsi, r12
    call str_concat

    ; 3 patched regex replacements
    mov rdi, rax
    lea rsi, [s_mc_p1]
    lea rdx, [s_mc_r1]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_mc_p2]
    lea rdx, [s_mc_r2]
    call _re_rep_c
    mov rdi, rax
    lea rsi, [s_mc_p3]
    lea rdx, [s_mc_r3]
    call _re_rep_c

    ; $ret = trim($ret);
    mov rdi, rax
    xor esi, esi
    call str_trim

    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:554
; Str* wp_rel_nofollow(Str *text)
; ============================================================================
wp_rel_nofollow:
    test rdi, rdi
    jz str_empty
    lea rsi, [s_rel_nf_p]
    lea rdx, [s_rel_nf_r]
    jmp _re_rep_c

; ============================================================================
; source: wp-includes/functions-formatting.php:559
; Str* convert_smilies(Str *text)
; ============================================================================
convert_smilies:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [rsp] = StrBuf

    mov r12, rdi                ; text

    ; if (get_settings('use_smilies'))
    lea rdi, [s_use_smilies]
    call str_from_cstr
    mov rdi, rax
    call get_settings
    test rax, rax
    jz .ret_orig
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .ret_orig

    ; Ensure smilies arrays initialized
    cmp qword [g_wp_smiliessearch], 0
    jne .sm_ready
    call wp_vars_init
.sm_ready:

    lea rdi, [rsp]
    mov rsi, [r12 + STR_LEN]
    add rsi, 64
    call buf_init

    ; $textarr = preg_split("/(<.*>)/U", $text, -1, PREG_SPLIT_DELIM_CAPTURE);
    lea rdi, [s_sm_split]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r12
    mov rdx, -1
    mov rcx, PREG_SPLIT_DELIM_CAPTURE
    call regex_split
    mov r13, [rax + ARR_HEAD]

.chunk_loop:
    test r13, r13
    jz .done
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    mov rbx, rax                ; $content
    cmp qword [rbx + STR_LEN], 0
    je .append_chunk
    mov rax, [rbx + STR_PTR]
    cmp byte [rax], '<'
    je .append_chunk

    ; Apply str_replace($wp_smiliessearch, $wp_smiliesreplace, $content) sequentially (PHP str_replace array behavior)
    mov r14, [g_wp_smiliessearch]
    mov r15, [g_wp_smiliesreplace]
    test r14, r14
    jz .append_chunk
    test r15, r15
    jz .append_chunk
    mov r14, [r14 + ARR_HEAD]
    mov r15, [r15 + ARR_HEAD]
.sm_loop:
    test r14, r14
    jz .append_chunk
    test r15, r15
    jz .append_chunk
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    push rax
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    pop rdi                     ; search
    mov rsi, rax                ; repl
    mov rdx, rbx                ; subj
    call str_replace
    mov rbx, rax
    mov r14, [r14 + ENTRY_NEXT]
    mov r15, [r15 + ENTRY_NEXT]
    jmp .sm_loop

.append_chunk:
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_str
    mov r13, [r13 + ENTRY_NEXT]
    jmp .chunk_loop

.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.ret_orig:
    mov rax, r12
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:726
; Str* ent2ncr(Str *text)
; Single-pass exact match for '|' -> '&#166;' and all 255 named entities
; ============================================================================
ent2ncr:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16

    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    lea rdi, [rsp]
    lea rsi, [r13 + 32]
    call buf_init

    xor r14d, r14d              ; pos
.scan:
    cmp r14, r13
    jae .done
    movzx eax, byte [r12 + r14]
    cmp al, '|'
    je .emit_pipe
    cmp al, '&'
    je .try_ent
.emit_char:
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_byte
    inc r14
    jmp .scan

.emit_pipe:
    lea rdi, [rsp]
    mov esi, '&'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, '#'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, 166
    call buf_append_u64
    lea rdi, [rsp]
    mov esi, ';'
    call buf_append_byte
    inc r14
    jmp .scan

.try_ent:
    ; Find ';' within next 10 chars (longest entity name is "thetasym" = 8)
    lea rbx, [r14 + 1]
    mov r15, rbx
    add r15, 10
    cmp r15, r13
    jbe .semi_loop
    mov r15, r13
.semi_loop:
    cmp rbx, r15
    jae .not_ent
    movzx ecx, byte [r12 + rbx]
    cmp cl, ';'
    je .have_semi
    ; Allow only alphanumeric in entity name
    cmp cl, '0'
    jb .not_ent
    cmp cl, '9'
    jbe .semi_next
    or cl, 0x20
    cmp cl, 'a'
    jb .not_ent
    cmp cl, 'z'
    ja .not_ent
.semi_next:
    inc rbx
    jmp .semi_loop

.have_semi:
    ; Entity name is [r12 + r14 + 1 .. r12 + rbx), length = rbx - r14 - 1
    mov r15, rbx
    sub r15, r14
    dec r15
    test r15, r15
    jz .not_ent

    ; Search ent2ncr_table
    lea r8, [ent2ncr_table]
.tbl_loop:
    cmp byte [r8], 0
    je .not_ent
    ; Compare name against [r12 + r14 + 1] of length r15
    xor r9d, r9d
.cmp_loop:
    movzx edx, byte [r8 + r9]
    cmp r9, r15
    je .chk_end
    test dl, dl
    jz .skip_ent
    lea r10, [r14 + 1]
    add r10, r9
    cmp dl, [r12 + r10]
    jne .skip_ent
    inc r9
    jmp .cmp_loop
.chk_end:
    test dl, dl
    jnz .skip_ent
    ; Match! 16-bit code is at [r8 + r9 + 1]
    movzx ebx, word [r8 + r9 + 1]
    lea rdi, [rsp]
    mov esi, '&'
    call buf_append_byte
    lea rdi, [rsp]
    mov esi, '#'
    call buf_append_byte
    lea rdi, [rsp]
    mov rsi, rbx
    call buf_append_u64
    lea rdi, [rsp]
    mov esi, ';'
    call buf_append_byte
    add r14, r15
    add r14, 2                  ; skip '&' + name + ';'
    jmp .scan

.skip_ent:
    ; Advance r8 past NUL + 2-byte word
.sk_nul:
    mov al, [r8]
    inc r8
    test al, al
    jnz .sk_nul
    add r8, 2
    jmp .tbl_loop

.not_ent:
    mov eax, '&'
    jmp .emit_char

.done:
    lea rdi, [rsp]
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:708
; Str* wp_trim_excerpt(Str *text)
; ============================================================================
wp_trim_excerpt:
    push rbx
    push r12
    sub rsp, 8
    test rdi, rdi
    jz .is_empty
    cmp qword [rdi + STR_LEN], 0
    jne .ret_in
.is_empty:
    ; $text = $post->post_content;
    mov rdi, [g_post]
    test rdi, rdi
    jz .ret_empty
    lea rsi, [s_post_content]
    call arr_get_cstr
    test rax, rax
    jz .ret_empty
    mov rdi, rax
    call zval_to_str

    ; $text = apply_filters('the_content', $text);
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_the_content]
    call str_from_cstr
    mov rdi, rax
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str

    ; $text = str_replace(']]>', ']]&gt;', $text);
    mov rdi, rax
    lea rsi, [s_cdata_end]
    lea rdx, [s_cdata_esc]
    call _str_rep_c
    ; $text = strip_tags($text);
    mov rdi, rax
    xor esi, esi
    call str_strip_tags
    mov rbx, rax

    ; $words = explode(' ', $text, 56);
    lea rdi, [s_space]
    call str_from_cstr
    mov r12, rax
    mov rdi, r12
    mov rsi, rbx
    mov rdx, 56
    call str_explode
    mov rbx, rax
    mov rdi, rbx
    call arr_count
    cmp rax, 55
    jle .join_or_ret

    mov rdi, rbx
    call arr_pop
    lea rdi, [s_ellipsis_br]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    mov rsi, rax
    call arr_push
    mov rdi, r12
    mov rsi, rbx
    call str_implode
    jmp .done

.join_or_ret:
    mov rdi, r12
    mov rsi, rbx
    call str_implode
    jmp .done

.ret_empty:
    call str_empty
    jmp .done
.ret_in:
    mov rax, rdi
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: wp-includes/functions-formatting.php:595
; Str* strip_all_but_one_link(Str *text, Str *mylink)
; ============================================================================
strip_all_but_one_link:
    test rdi, rdi
    jz str_empty
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; text
    mov r13, rsi                ; mylink

    call arr_new
    mov r14, rax                ; matches
    lea rdi, [s_sabol_p]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    mov rdi, rax
    mov rsi, r12
    mov rdx, r14
    mov rcx, PREG_PATTERN_ORDER
    call regex_match_all
    test rax, rax
    jle .done

    mov rdi, r14
    xor esi, esi
    call arr_get_int
    mov r15, [rax + ZVAL_VAL]   ; matches[0]
    mov rdi, r14
    mov rsi, 2
    call arr_get_int
    mov rbx, [rax + ZVAL_VAL]   ; matches[2]

    mov r15, [r15 + ARR_HEAD]
    mov rbx, [rbx + ARR_HEAD]
.loop:
    test r15, r15
    jz .done
    test rbx, rbx
    jz .done
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_str
    push rax
    mov rdi, rax
    mov rsi, r13
    call str_strstr
    pop rdi                     ; matches[0][i]
    test rax, rax
    jnz .next
    push rdi
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    pop rdi
    mov rsi, rax
    mov rdx, r12
    call str_replace
    mov r12, rax
.next:
    mov r15, [r15 + ENTRY_NEXT]
    mov rbx, [rbx + ENTRY_NEXT]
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
; source: wp-includes/functions-formatting.php:682
; Str* human_time_diff(int64_t from, int64_t to)
; ============================================================================
human_time_diff:
    push rbx
    push r12
    sub rsp, 24
    mov rbx, rdi                ; from
    mov r12, rsi                ; to
    test r12, r12
    jnz .have_to
    call rt_time
    mov r12, rax
.have_to:
    mov rax, r12
    sub rax, rbx
    jns .pos
    neg rax
.pos:
    cmp rax, 3600
    jg .chk_hours
    ; mins = round(diff / 60) = (diff + 30) / 60
    add rax, 30
    xor edx, edx
    mov rcx, 60
    div rcx
    cmp rax, 1
    jg .n_mins
    lea rdi, [s_1_min]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    jmp .done
.n_mins:
    mov rdi, rax
    call zval_int
    mov [rsp], rax
    lea rdi, [s_n_mins]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp]
    mov rdx, 1
    call rt_sprintf
    jmp .done

.chk_hours:
    cmp rax, 86400
    jg .days
    add rax, 1800
    xor edx, edx
    mov rcx, 3600
    div rcx
    cmp rax, 1
    jg .n_hours
    lea rdi, [s_1_hour]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    jmp .done
.n_hours:
    mov rdi, rax
    call zval_int
    mov [rsp], rax
    lea rdi, [s_n_hours]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp]
    mov rdx, 1
    call rt_sprintf
    jmp .done

.days:
    add rax, 43200
    xor edx, edx
    mov rcx, 86400
    div rcx
    cmp rax, 1
    jg .n_days
    lea rdi, [s_1_day]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    jmp .done
.n_days:
    mov rdi, rax
    call zval_int
    mov [rsp], rax
    lea rdi, [s_n_days]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp]
    mov rdx, 1
    call rt_sprintf

.done:
    add rsp, 24
    pop r12
    pop rbx
    ret
