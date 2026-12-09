; ============================================================================
; src/xmlrpc.asm — Full WPASM 1.5.2 XML-RPC Server [PATCHED]
; Ported from reference/wp-patched/xmlrpc.php
; Implements ALL 31 WP methods + 3 IXR system.* methods (34 total).
; ============================================================================
bits 64
default rel

%define A6_IMPL_XMLRPC
%include "a6_internal.inc"
extern wpasm_sec_block_xmlrpc

section .rodata
; Method names (exact order from xmlrpc.php:63-106)
m_b_getUsersBlogs:      db "blogger.getUsersBlogs", 0
m_b_getUserInfo:        db "blogger.getUserInfo", 0
m_b_getPost:            db "blogger.getPost", 0
m_b_getRecentPosts:     db "blogger.getRecentPosts", 0
m_b_getTemplate:        db "blogger.getTemplate", 0
m_b_setTemplate:        db "blogger.setTemplate", 0
m_b_newPost:            db "blogger.newPost", 0
m_b_editPost:           db "blogger.editPost", 0
m_b_deletePost:         db "blogger.deletePost", 0
m_mw_newPost:           db "metaWeblog.newPost", 0
m_mw_editPost:          db "metaWeblog.editPost", 0
m_mw_getPost:           db "metaWeblog.getPost", 0
m_mw_getRecentPosts:    db "metaWeblog.getRecentPosts", 0
m_mw_getCategories:     db "metaWeblog.getCategories", 0
m_mw_newMediaObject:    db "metaWeblog.newMediaObject", 0
m_mw_deletePost:        db "metaWeblog.deletePost", 0
m_mw_getTemplate:       db "metaWeblog.getTemplate", 0
m_mw_setTemplate:       db "metaWeblog.setTemplate", 0
m_mw_getUsersBlogs:     db "metaWeblog.getUsersBlogs", 0
m_mt_getCategoryList:   db "mt.getCategoryList", 0
m_mt_getRecentTitles:   db "mt.getRecentPostTitles", 0
m_mt_getPostCats:       db "mt.getPostCategories", 0
m_mt_setPostCats:       db "mt.setPostCategories", 0
m_mt_supportedMethods:  db "mt.supportedMethods", 0
m_mt_supportedFilters:  db "mt.supportedTextFilters", 0
m_mt_getTrackbackPings: db "mt.getTrackbackPings", 0
m_mt_publishPost:       db "mt.publishPost", 0
m_pb_ping:              db "pingback.ping", 0
m_pb_getPingbacks:      db "pingback.extensions.getPingbacks", 0
m_demo_sayHello:        db "demo.sayHello", 0
m_demo_addTwo:          db "demo.addTwoNumbers", 0

; Keys & strings
k_http_raw_post:        db "HTTP_RAW_POST_DATA", 0
k_doc_root:             db "DOCUMENT_ROOT", 0
s_f_xmlrpc_methods:     db "xmlrpc_methods", 0
s_f_content_save_pre:   db "content_save_pre", 0
s_a_publish_post:       db "publish_post", 0
s_a_edit_post:          db "edit_post", 0
s_a_pingback_post:      db "pingback_post", 0
s_hello:                db "Hello!", 0
s_star:                 db "*", 0
s_slash:                db "/", 0
s_comma:                db ",", 0
s_space:                db " ", 0
s_dot:                  db ".", 0
s_bslash:               db "\", 0
s_home:                 db "home", 0
s_blogname:             db "blogname", 0
s_def_comm_status:      db "default_comment_status", 0
s_def_ping_status:      db "default_ping_status", 0
s_fu_realpath:          db "fileupload_realpath", 0
s_fu_url:               db "fileupload_url", 0
s_use_fu:               db "use_fileupload", 0
s_fu_minlevel:          db "fileupload_minlevel", 0
s_fu_allowed:           db "fileupload_allowedtypes", 0
s_fu_maxk:              db "fileupload_maxk", 0
s_mysql:                db "mysql", 0
s_gmt:                  db "GMT", 0
s_publish:              db "publish", 0
s_draft:                db "draft", 0
s_open:                 db "open", 0
s_closed:               db "closed", 0
s_trackback:            db "trackback", 0
s_pingback:             db "pingback", 0
s_1:                    db "1", 0
s_fmt_iso_ixr:          db 'Ymd\TH:i:s', 0
s_more_sep:             db 10, "<!--more-->", 10, 0
s_title_open:           db "<title>", 0
s_title_close:          db "</title><category>", 0
s_cat_close:            db "</category>", 0
s_strong_close:         db "</strong>", 0
s_pat_http_host:        db "#http://.+?/#", 0
s_pat_safe_fname:       db "/[^a-zA-Z0-9._-]/", 0
s_pat_amp:              db "#&([^amp\;])#is", 0
s_repl_amp:             db "&amp;$1", 0
s_amp_ent:              db "&amp;", 0
s_amp:                  db "&", 0
s_http_pfx:             db "http://", 0
s_www_pfx:              db "www.", 0
s_pat_p_slash:          db "#p/[0-9]{1,}#", 0
s_pat_p_eq:             db "#p=[0-9]{1,}#", 0
s_pat_post_dash:        db "/post-[0-9]+/", 0
s_pat_non_digit:        db "/[^0-9]+/", 0
s_pat_non_alnum:        db "/[^a-z0-9]/i", 0
s_pat_ws:               db "/[\s\r\n\t]+/", 0
s_pat_block:            db "/ <(h1|h2|h3|h4|h5|h6|p|th|td|li|dt|dd|pre|caption|input|textarea|button|body)[^>]*>/", 0
s_pat_title:            db "|<title>([^<]*?)</title>|is", 0
s_doc_bad:              db "<!DOC", 0
s_doc_fix:              db "<DOC", 0
s_nl2:                  db 10, 10, 0
s_allow_a:              db "<a>", 0
s_eq:                   db "=", 0
s_pb_ctx_re1:           db "/.*<a[^>]+", 0
s_pb_ctx_re2:           db "[^>]*>([^>]+)<\/a>.*/", 0
s_pb_exc_re1:           db "|.*?\s(.{0,100}", 0
s_pb_exc_re2:           db ".{0,100})\s|s", 0
s_repl_g1:              db "$1", 0
s_pb_ellip_o:           db "[...] ", 0
s_pb_ellip_c:           db " [...]", 0
s_pb_ok_1:              db "Pingback from ", 0
s_pb_ok_2:              db " to ", 0
s_pb_ok_3:              db " registered. Keep the web talking! :-)", 0

; Field keys
k_ID:                   db "ID", 0
k_user_level:           db "user_level", 0
k_user_nickname:        db "user_nickname", 0
k_user_url:             db "user_url", 0
k_user_email:           db "user_email", 0
k_user_lastname:        db "user_lastname", 0
k_user_firstname:       db "user_firstname", 0
k_isAdmin:              db "isAdmin", 0
k_url:                  db "url", 0
k_blogid:               db "blogid", 0
k_blogName:             db "blogName", 0
k_nickname:             db "nickname", 0
k_userid:               db "userid", 0
k_email:                db "email", 0
k_lastname:             db "lastname", 0
k_firstname:            db "firstname", 0
k_dateCreated:          db "dateCreated", 0
k_content:              db "content", 0
k_postid:               db "postid", 0
k_post_status:          db "post_status", 0
k_post_title:           db "post_title", 0
k_post_content:         db "post_content", 0
k_post_author:          db "post_author", 0
k_post_date:            db "post_date", 0
k_post_date_gmt:        db "post_date_gmt", 0
k_post_excerpt:         db "post_excerpt", 0
k_post_category:        db "post_category", 0
k_blog_ID:              db "blog_ID", 0
k_comment_status:       db "comment_status", 0
k_ping_status:          db "ping_status", 0
k_to_ping:              db "to_ping", 0
k_title:                db "title", 0
k_description:          db "description", 0
k_mt_excerpt:           db "mt_excerpt", 0
k_mt_text_more:         db "mt_text_more", 0
k_mt_allow_comments:    db "mt_allow_comments", 0
k_mt_allow_pings:       db "mt_allow_pings", 0
k_mt_tb_ping_urls:      db "mt_tb_ping_urls", 0
k_categories:           db "categories", 0
k_link:                 db "link", 0
k_permaLink:            db "permaLink", 0
k_cat_ID:               db "cat_ID", 0
k_cat_name:             db "cat_name", 0
k_categoryId:           db "categoryId", 0
k_categoryName:         db "categoryName", 0
k_htmlUrl:              db "htmlUrl", 0
k_rssUrl:               db "rssUrl", 0
k_isPrimary:            db "isPrimary", 0
k_name:                 db "name", 0
k_type:                 db "type", 0
k_bits:                 db "bits", 0
k_pingTitle:            db "pingTitle", 0
k_pingURL:              db "pingURL", 0
k_pingIP:               db "pingIP", 0
k_comment_author_url:   db "comment_author_url", 0
k_comment_content:      db "comment_content", 0
k_comment_author_IP:    db "comment_author_IP", 0
k_comment_type:         db "comment_type", 0
k_comment_post_ID:      db "comment_post_ID", 0
k_comment_author:       db "comment_author", 0
k_path:                 db "path", 0
k_query:                db "query", 0
k_fragment:             db "fragment", 0

; SQL strings
s_sql_cats:             db "SELECT cat_ID,cat_name FROM ", 0
s_sql_cat_id1:          db "SELECT cat_ID FROM ", 0
s_sql_cat_id2:          db " WHERE cat_name='", 0
s_sql_cat_id3:          db "'", 0
s_sql_tb1:              db "SELECT comment_author_url, comment_content, comment_author_IP, comment_type FROM ", 0
s_sql_tb2:              db " WHERE comment_post_ID = ", 0
s_sql_tb3:              db " AND comment_approved = '1'", 0
s_sql_rlike1:           db "SELECT ID FROM ", 0
s_sql_rlike2:           db " WHERE post_title RLIKE '", 0
s_sql_pb_dup1:          db "SELECT * FROM ", 0
s_sql_pb_dup2:          db " WHERE comment_post_ID = '", 0
s_sql_pb_dup3:          db "' AND comment_author_url = '", 0

; Exact WP 1.5.2 error messages
e_bad_login:            db "Bad login/pass combination.", 0
e_no_post:              db "Sorry, no such post.", 0
e_no_view:              db "Sorry, you do not have the right to view this post.", 0
e_no_posts_err:         db "Either there are no posts, or something went wrong.", 0
e_lvl8_tpl:             db "Sorry, users whose level is less than 8, can not edit the template.", 0
e_tpl_write:            db "Either the file is not writable, or something wrong happened. The file has not been updated.", 0
e_cant_post:            db "Sorry, you can not post on this weblog or category.", 0
e_post_fail:            db "Sorry, your entry could not be posted. Something wrong happened.", 0
e_no_edit:              db "Sorry, you do not have the right to edit this post.", 0
e_cant_edit:            db "Sorry, you can not edit this post.", 0
e_edit_fail:            db "For some strange yet very annoying reason, this post could not be edited.", 0
e_mw_edit_fail:         db "Sorry, your entry could not be edited. Something wrong happened.", 0
e_no_delete:            db "Sorry, you do not have the right to delete this post.", 0
e_del_fail:             db "For some strange yet very annoying reason, this post could not be deleted.", 0
e_no_uploads:           db "No uploads allowed for this site.", 0
e_no_up_priv:           db "You are not allowed to upload files to this site.", 0
e_bad_up_cfg:           db "Please configure WPASM with valid paths for file upload.", 0
e_bad_ftype:            db "File type is not allowed.", 0
e_too_big:              db "File exceeds maximum upload size.", 0
e_no_up_dir:            db "Upload directory does not exist.", 0
e_bad_up_path:          db "Invalid upload path.", 0
e_cant_write_pfx:       db "Could not write file ", 0
e_bad_fname:            db "Invalid filename.", 0
e_pb_args:              db "Invalid pingback arguments.", 0
e_pb_no_us:             db "Is there no link to us?", 0
e_pb_target:            db "The specified target URI cannot be used as a target. It either doesn't exist, or it is not a pingback-enabled resource.", 0
e_pb_dup:               db "The pingback has already been registered.", 0
e_pb_src_404:           db "The source URI does not exist.", 0
e_pb_no_title:          db "We cannot find a title on that page.", 0
e_pb_no_link:           db "The source URI does not contain a link to the target URI, and so cannot be used as a source.", 0
e_pb_not_exist:         db "The specified target URI does not exist.", 0

align 8
c_xmlrpc_pos_inf:       dq 0x7FF0000000000000
c_xmlrpc_pow10:
    dq 1.0e0,  1.0e1,  1.0e2,  1.0e3,  1.0e4,  1.0e5,  1.0e6,  1.0e7
    dq 1.0e8,  1.0e9,  1.0e10, 1.0e11, 1.0e12, 1.0e13, 1.0e14, 1.0e15
    dq 1.0e16, 1.0e17, 1.0e18, 1.0e19, 1.0e20, 1.0e21, 1.0e22

section .text

; ============================================================================
; Top-level utility functions (xmlrpc.php:16-57)
; ============================================================================

; source: xmlrpc.php:16
; int64_t xmlrpc_logIO(Str *io, Str *msg) — $xmlrpc_logging = 0 by default
global xmlrpc_logIO
xmlrpc_logIO:
    mov eax, 1
    ret

; source: xmlrpc.php:28
; Str* xmlrpc_starify(Str *string)
global xmlrpc_starify
xmlrpc_starify:
    sub rsp, 8
    test rdi, rdi
    jz .empty
    mov rsi, [rdi + STR_LEN]
    push rsi
    lea rdi, [s_star]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    call str_repeat
    add rsp, 8
    ret
.empty:
    call str_empty
    add rsp, 8
    ret

; source: xmlrpc.php:36
; int64_t xmlrpc_mkdir_p(Str *target)
global xmlrpc_mkdir_p
xmlrpc_mkdir_p:
    push rbx
    sub rsp, STAT_SIZE + 16
    mov rbx, rdi
    test rbx, rbx
    jz .fail
    mov rdi, [rbx + STR_PTR]
    mov rsi, rsp
    call sys_stat
    test rax, rax
    js .try_mk
    mov eax, [rsp + STAT_ST_MODE]
    and eax, S_IFMT
    cmp eax, S_IFDIR
    je .ok
    jmp .fail
.try_mk:
    mov rdi, [rbx + STR_PTR]
    mov rsi, 0o777
    call sys_mkdir
    test rax, rax
    jns .ok
    mov rdi, rbx
    call str_dirname
    mov rdi, rax
    mov rsi, rbx
    call str_eq
    test eax, eax
    jnz .fail
    mov rdi, rbx
    call str_dirname
    mov rdi, rax
    call xmlrpc_mkdir_p
    test eax, eax
    jz .fail
    mov rdi, rbx
    call xmlrpc_mkdir_p
    jmp .ret
.ok:
    mov eax, 1
    jmp .ret
.fail:
    xor eax, eax
.ret:
    add rsp, STAT_SIZE + 16
    pop rbx
    ret

; ============================================================================
; Internal helpers for wp_xmlrpc_server
; ============================================================================

; Helper: _xmlrpc_get_arg(ZVal *args, int64_t idx) -> ZVal* or NULL
_xmlrpc_get_arg:
    test rdi, rdi
    jz .null
    cmp qword [rdi + ZVAL_TYPE], Z_ARRAY
    jne .single
    mov rdi, [rdi + ZVAL_VAL]
    jmp arr_get_int
.single:
    test rsi, rsi
    jnz .null
    mov rax, rdi
    ret
.null:
    xor eax, eax
    ret

; Helper: _xmlrpc_get_arg_str(ZVal *args, int64_t idx) -> Str*
_xmlrpc_get_arg_str:
    sub rsp, 8
    call _xmlrpc_get_arg
    test rax, rax
    jz .empty
    mov rdi, rax
    call zval_to_str
    add rsp, 8
    ret
.empty:
    call str_empty
    add rsp, 8
    ret

; Helper: _xmlrpc_get_arg_int(ZVal *args, int64_t idx) -> int64_t
_xmlrpc_get_arg_int:
    sub rsp, 8
    call _xmlrpc_get_arg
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

; Helper: _xmlrpc_err(int64_t code, const char *msg_cstr) -> ZVal* (IXR_Error*)
_xmlrpc_err:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call IXR_Error_new
    pop rbx
    ret

; Helper: _xmlrpc_get_cat_ID(Str *cat_name) -> int64_t (default 1)
_xmlrpc_get_cat_ID:
    push rbx
    sub rsp, BUF_SIZE
    call wpdb_escape
    mov rbx, rax
    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_cat_id1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cat_id2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, rbx
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cat_id3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .def
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .ret
.def:
    mov eax, 1
.ret:
    add rsp, BUF_SIZE
    pop rbx
    ret

; Helper: _xmlrpc_escape_zval(ZVal *v) -> ZVal* [PATCHED xmlrpc.php:129: handles scalars & arrays]
; source: xmlrpc.php:129
_xmlrpc_escape_zval:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    test rbx, rbx
    jz .ret_self
    mov rax, [rbx + ZVAL_TYPE]
    cmp rax, Z_OBJ
    je .ret_self
    cmp rax, Z_ARRAY
    je .do_arr
    ; Scalar: escape string representation
    mov rdi, rbx
    call zval_to_str
    mov rdi, rax
    call wpdb_escape
    mov rdi, rax
    call zval_str
    jmp .done
.do_arr:
    mov r12, [rbx + ZVAL_VAL]
    test r12, r12
    jz .ret_self
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .ret_self
    mov rdi, [r13 + ENTRY_VAL]
    call _xmlrpc_escape_zval
    mov [r13 + ENTRY_VAL], rax
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.ret_self:
    mov rax, rbx
.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:121
; int64_t xmlrpc_login_pass_ok(IXR_Server *self, Str *user_login, Str *user_pass)
_xmlrpc_login_pass_ok:
    push rbx
    mov rbx, rdi
    mov rdi, rsi
    mov rsi, rdx
    call user_pass_ok
    test rax, rax
    jnz .ok
    mov rdi, 403
    lea rsi, [e_bad_login]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    xor eax, eax
    pop rbx
    ret
.ok:
    mov eax, 1
    pop rbx
    ret

; ============================================================================
; Demo methods
; ============================================================================

; source: xmlrpc.php:111
global xmlrpc_sayHello
xmlrpc_sayHello:
    sub rsp, 8
    lea rdi, [s_hello]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    add rsp, 8
    ret

; Helper: _xmlrpc_parse_double(Str *s) -> double in xmm0
; Matches PHP 4.4 (double)$s prefix parsing with full 64-bit mantissa precision.
_xmlrpc_parse_double:
    push rbx
    push r12
    pxor xmm0, xmm0
    test rdi, rdi
    jz .done
    mov r8, [rdi + STR_PTR]
    mov r9, [rdi + STR_LEN]
    test r9, r9
    jz .done
    add r9, r8
.ws:
    cmp r8, r9
    jae .done
    mov al, [r8]
    cmp al, ' '
    je .ws_n
    cmp al, 9
    jb .sign
    cmp al, 13
    ja .sign
.ws_n:
    inc r8
    jmp .ws
.sign:
    xor r10d, r10d              ; neg = 0
    cmp al, '-'
    jne .chk_plus
    mov r10d, 1
    inc r8
    jmp .mant_init
.chk_plus:
    cmp al, '+'
    jne .mant_init
    inc r8
.mant_init:
    xor eax, eax                ; uint64 mantissa M
    xor ecx, ecx                ; signed exp10
    xor r11d, r11d              ; saw_digit = 0
    xor ebx, ebx                ; in_frac = 0
    mov r12, 1844674407370955160
.mloop:
    cmp r8, r9
    jae .after_mant
    movzx edx, byte [r8]
    cmp dl, '.'
    jne .chk_d
    test ebx, ebx
    jnz .after_mant
    mov ebx, 1
    inc r8
    jmp .mloop
.chk_d:
    cmp dl, '0'
    jb .chk_exp
    cmp dl, '9'
    ja .chk_exp
    mov r11d, 1
    sub edx, '0'
    cmp rax, r12
    ja .m_skip
    imul rax, 10
    add rax, rdx
    test ebx, ebx
    jz .m_next
    dec rcx
    jmp .m_next
.m_skip:
    test ebx, ebx
    jnz .m_next
    inc rcx
.m_next:
    inc r8
    jmp .mloop
.chk_exp:
    test r11d, r11d
    jz .done
    cmp dl, 'e'
    je .do_exp
    cmp dl, 'E'
    jne .after_mant
.do_exp:
    inc r8
    cmp r8, r9
    jae .after_mant
    mov r12, rax                ; preserve M
    mov rbx, 1                  ; exp_sign
    mov dl, [r8]
    cmp dl, '-'
    jne .ep_chk
    mov rbx, -1
    inc r8
    jmp .ep_num
.ep_chk:
    cmp dl, '+'
    jne .ep_num
    inc r8
.ep_num:
    xor eax, eax                ; exp_val
    xor edx, edx                ; exp_digs
.eloop:
    cmp r8, r9
    jae .edone
    movzx edi, byte [r8]
    cmp dil, '0'
    jb .edone
    cmp dil, '9'
    ja .edone
    inc edx
    sub edi, '0'
    cmp rax, 10000
    jae .enext
    imul rax, 10
    add rax, rdi
.enext:
    inc r8
    jmp .eloop
.edone:
    test edx, edx
    jz .erestore
    imul rax, rbx
    add rcx, rax
.erestore:
    mov rax, r12
.after_mant:
    test r11d, r11d
    jz .done
    test rax, rax
    jz .done
    jns .u64_pos
    mov rdx, rax
    shr rax, 1
    and edx, 1
    or rax, rdx
    cvtsi2sd xmm0, rax
    addsd xmm0, xmm0
    jmp .scale
.u64_pos:
    cvtsi2sd xmm0, rax
.scale:
    lea r8, [c_xmlrpc_pow10]
    test rcx, rcx
    jz .apply_sign
    js .scale_neg
    cmp rcx, 350
    jg .ret_inf
.sp_loop:
    cmp rcx, 22
    jbe .sp_last
    mulsd xmm0, [r8 + 22*8]
    sub rcx, 22
    jmp .sp_loop
.sp_last:
    mulsd xmm0, [r8 + rcx*8]
    jmp .apply_sign
.ret_inf:
    movsd xmm0, [c_xmlrpc_pos_inf]
    jmp .apply_sign
.scale_neg:
    neg rcx
    cmp rcx, 350
    jg .ret_zero
.sn_loop:
    cmp rcx, 22
    jbe .sn_last
    divsd xmm0, [r8 + 22*8]
    sub rcx, 22
    jmp .sn_loop
.sn_last:
    divsd xmm0, [r8 + rcx*8]
    jmp .apply_sign
.ret_zero:
    pxor xmm0, xmm0
    jmp .done
.apply_sign:
    test r10d, r10d
    jz .done
    pxor xmm1, xmm1
    subsd xmm1, xmm0
    movsd xmm0, xmm1
.done:
    pop r12
    pop rbx
    ret

; Helper: _xmlrpc_to_number(ZVal *z) -> (rax=0, rdx=int64) OR (rax=1, xmm0=double)
; Exact PHP 4.4 convert_scalar_to_number() semantics for numeric addition.
_xmlrpc_to_number:
    push rbx
    push r12
    sub rsp, 8                  ; 2 pushes + 8 + 8 ret = 32 (16-aligned)
    test rdi, rdi
    jz .ret_zero
    mov rax, [rdi + ZVAL_TYPE]
    cmp rax, Z_NULL
    je .ret_zero
    cmp rax, Z_BOOL
    je .ret_raw_int
    cmp rax, Z_INT
    je .ret_raw_int
    cmp rax, Z_FLOAT
    je .ret_raw_flt
    cmp rax, Z_STR
    je .do_str
    cmp rax, Z_ARRAY
    je .do_arr
    cmp rax, Z_OBJ
    je .do_arr
.ret_zero:
    xor eax, eax
    xor edx, edx
    jmp .done
.ret_raw_int:
    mov rdx, [rdi + ZVAL_VAL]
    xor eax, eax
    jmp .done
.ret_raw_flt:
    movsd xmm0, [rdi + ZVAL_VAL]
    mov eax, 1
    jmp .done
.do_arr:
    mov rcx, [rdi + ZVAL_VAL]
    xor edx, edx
    test rcx, rcx
    jz .arr_ret
    cmp qword [rcx + ARR_COUNT], 0
    setne dl
.arr_ret:
    xor eax, eax
    jmp .done

.do_str:
    mov r12, [rdi + ZVAL_VAL]
    test r12, r12
    jz .ret_zero
    mov r8, [r12 + STR_PTR]
    mov r9, [r12 + STR_LEN]
    test r9, r9
    jz .ret_zero

    ; PHP 4.4 hex string rule: only if entire string is "0x"/"0X" + 1+ hex digits
    ; and fits in signed int64 (<= INT64_MAX); otherwise fall through to decimal.
    cmp r9, 3
    jb .str_dec
    cmp byte [r8], '0'
    jne .str_dec
    mov al, [r8 + 1]
    cmp al, 'x'
    je .hex_go
    cmp al, 'X'
    jne .str_dec
.hex_go:
    mov rcx, 2
    xor eax, eax
    mov r11, 0x07FFFFFFFFFFFFFF
.hloop:
    cmp rcx, r9
    jae .hex_ok
    movzx edx, byte [r8 + rcx]
    cmp dl, '0'
    jb .str_dec
    cmp dl, '9'
    jbe .h_num
    cmp dl, 'A'
    jb .str_dec
    cmp dl, 'F'
    jbe .h_up
    cmp dl, 'a'
    jb .str_dec
    cmp dl, 'f'
    ja .str_dec
    sub dl, 'a' - 10
    jmp .h_acc
.h_up:
    sub dl, 'A' - 10
    jmp .h_acc
.h_num:
    sub dl, '0'
.h_acc:
    cmp rax, r11
    ja .str_dec                 ; overflows INT64_MAX -> falls back to decimal (0)
    shl rax, 4
    or rax, rdx
    inc rcx
    jmp .hloop
.hex_ok:
    mov rdx, rax
    xor eax, eax
    jmp .done

.str_dec:
    mov r8, [r12 + STR_PTR]
    mov r9, [r12 + STR_LEN]
    xor ecx, ecx
.ws:
    cmp rcx, r9
    jae .ret_zero
    mov al, [r8 + rcx]
    cmp al, ' '
    je .ws_n
    cmp al, 9
    jb .sign
    cmp al, 13
    ja .sign
.ws_n:
    inc rcx
    jmp .ws
.sign:
    xor r10d, r10d              ; neg = 0
    cmp al, '-'
    jne .chk_plus
    mov r10d, 1
    inc rcx
    jmp .dec_start
.chk_plus:
    cmp al, '+'
    jne .dec_start
    inc rcx
.dec_start:
    mov r11, 0x7FFFFFFFFFFFFFFF
    test r10d, r10d
    jz .lim_ok
    inc r11                     ; 0x8000000000000000
.lim_ok:
    xor eax, eax                ; acc = 0
    xor ebx, ebx                ; saw_digit = 0
.dloop:
    cmp rcx, r9
    jae .dec_end
    movzx edx, byte [r8 + rcx]
    sub edx, '0'
    cmp edx, 9
    ja .dec_after
    mov ebx, 1
    mov rdi, rdx
    mov rsi, 10
    mul rsi                     ; rdx:rax = acc * 10
    test rdx, rdx
    jnz .as_double
    add rax, rdi
    jc .as_double
    cmp rax, r11
    ja .as_double
    inc rcx
    jmp .dloop

.dec_after:
    mov dl, [r8 + rcx]
    cmp dl, '.'
    jne .chk_exp
    test ebx, ebx
    jnz .as_double              ; "1." or "1.5" -> double
    lea rsi, [rcx + 1]
    cmp rsi, r9
    jae .dec_end
    mov dl, [r8 + rsi]
    sub dl, '0'
    cmp dl, 9
    jbe .as_double              ; ".5" -> double
    jmp .dec_end
.chk_exp:
    test ebx, ebx
    jz .dec_end
    cmp dl, 'e'
    je .chk_exp_digs
    cmp dl, 'E'
    jne .dec_end
.chk_exp_digs:
    lea rsi, [rcx + 1]
    cmp rsi, r9
    jae .dec_end
    mov dl, [r8 + rsi]
    cmp dl, '+'
    je .exp_sgn
    cmp dl, '-'
    jne .exp_dchk
.exp_sgn:
    inc rsi
    cmp rsi, r9
    jae .dec_end
    mov dl, [r8 + rsi]
.exp_dchk:
    sub dl, '0'
    cmp dl, 9
    jbe .as_double
.dec_end:
    test r10d, r10d
    jz .dec_pos
    neg rax
.dec_pos:
    mov rdx, rax
    xor eax, eax
    jmp .done

.as_double:
    mov rdi, r12
    call _xmlrpc_parse_double
    mov eax, 1

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:115
global xmlrpc_addTwoNumbers
xmlrpc_addTwoNumbers:
    push rbx
    push r12
    push r13
    sub rsp, 32                 ; [0]=val0, [8]=type0, [16]=val1, [24]=type1
    mov rbx, rsi
    mov rdi, rbx
    xor esi, esi
    call _xmlrpc_get_arg
    mov r12, rax                ; arg0 ZVal*
    mov rdi, rbx
    mov esi, 1
    call _xmlrpc_get_arg
    mov r13, rax                ; arg1 ZVal*

    mov rdi, r12
    call _xmlrpc_to_number
    mov [rsp + 8], rax
    test rax, rax
    jnz .s0_f
    mov [rsp + 0], rdx
    jmp .conv1
.s0_f:
    movsd [rsp + 0], xmm0

.conv1:
    mov rdi, r13
    call _xmlrpc_to_number
    mov [rsp + 24], rax
    test rax, rax
    jnz .s1_f
    mov [rsp + 16], rdx
    jmp .add_chk
.s1_f:
    movsd [rsp + 16], xmm0

.add_chk:
    mov rax, [rsp + 8]
    or rax, [rsp + 24]
    jnz .do_float

    ; Both operands are int64: promote to double on signed 64-bit overflow (jo)
    mov rax, [rsp + 0]
    add rax, [rsp + 16]
    jo .int_ovf
    mov rdi, rax
    call zval_int
    jmp .done

.int_ovf:
    cvtsi2sd xmm0, qword [rsp + 0]
    cvtsi2sd xmm1, qword [rsp + 16]
    addsd xmm0, xmm1
    call zval_float
    jmp .done

.do_float:
    cmp qword [rsp + 8], 0
    jne .f0_raw
    cvtsi2sd xmm0, qword [rsp + 0]
    jmp .f1_chk
.f0_raw:
    movsd xmm0, [rsp + 0]
.f1_chk:
    cmp qword [rsp + 24], 0
    jne .f1_raw
    cvtsi2sd xmm1, qword [rsp + 16]
    jmp .f_add
.f1_raw:
    movsd xmm1, [rsp + 16]
.f_add:
    addsd xmm0, xmm1
    call zval_float

.done:
    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Blogger API methods
; ============================================================================

; source: xmlrpc.php:155
blogger_getUsersBlogs:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_user_level]
    call a6_arr_get_int
    xor r12d, r12d
    cmp rax, 3
    jle .not_adm
    mov r12d, 1
.not_adm:
    call arr_new
    mov r13, rax
    mov rdi, r12
    call zval_bool
    mov rdi, r13
    lea rsi, [k_isAdmin]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_home]
    call a6_get_settings_cstr
    push rax
    lea rdi, [s_slash]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_concat
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_url]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_1]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_blogid]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_blogname]
    call a6_get_settings_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_blogName]
    mov rdx, rax
    call arr_set_cstr

    call arr_new
    push rax
    mov rdi, r13
    call zval_array
    mov rdi, [rsp]
    mov rsi, rax
    call arr_push
    pop rdi
    call zval_array

.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:181
blogger_getUserInfo:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov r12, rax
    call arr_new
    mov r13, rax

    mov rdi, r12
    lea rsi, [k_user_nickname]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_nickname]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [k_ID]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_userid]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [k_user_url]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_url]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [k_user_email]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_email]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [k_user_lastname]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_lastname]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    lea rsi, [k_user_firstname]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_firstname]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r13
    call zval_array

.done:
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _blogger_build_post_struct(PhpArray *post_data) -> PhpArray*
_blogger_build_post_struct:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi                ; post_data

    mov rdi, rbx
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, 1
    mov rsi, rax
    call wp_get_post_cats
    push rax
    lea rdi, [s_comma]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    call str_implode
    mov r12, rax                ; categories CSV

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_title_open]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [k_post_title]
    call a6_arr_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_title_close]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_cat_close]
    call buf_append_cstr
    mov rdi, rbx
    lea rsi, [k_post_content]
    call a6_arr_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    call buf_to_str
    mov r12, rax                ; content

    call arr_new
    mov r13, rax

    mov rdi, rbx
    lea rsi, [k_post_author]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_userid]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [k_post_date]
    call a6_arr_get_str
    push rax
    lea rdi, [s_fmt_iso_ixr]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    mov rdx, 1
    call mysql2date
    mov rdi, rax
    call IXR_Date_new
    mov rdi, r13
    lea rsi, [k_dateCreated]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    call zval_str
    mov rdi, r13
    lea rsi, [k_content]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [k_ID]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_postid]
    mov rdx, rax
    call arr_set_cstr

    mov rax, r13
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:208 [PATCHED: (int)post_ID & non-publish authz]
blogger_getPost:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r14, rax                ; user_login
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r14
    call get_userdatabylogin
    mov r14, rax                ; user_data
    mov rdi, r13
    call wp_get_single_post
    mov r15, rax                ; post_data
    test r15, r15
    jnz .have_post
    mov rdi, 404
    lea rsi, [e_no_post]
    call _xmlrpc_err
    jmp .done

.have_post:
    ; PATCHED: if ('publish' != $post_data['post_status'] && !user_can_edit_post($user_data->ID, $post_ID))
    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .ok_view
    mov rdi, r14
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .ok_view
    mov rdi, 401
    lea rsi, [e_no_view]
    call _xmlrpc_err
    jmp .done

.ok_view:
    mov rdi, r15
    call _blogger_build_post_struct
    mov rdi, rax
    call zval_array

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:247 [PATCHED: (int)num_posts & non-publish authz filter]
blogger_getRecentPosts:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r13, rax                ; user_login
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov r14, rax                ; user_data->ID

    mov rdi, r12
    mov esi, 4
    call _xmlrpc_get_arg_int
    mov rdi, rax
    call wp_get_recent_posts
    test rax, rax
    jnz .have_list
    mov rdi, 500
    lea rsi, [e_no_posts_err]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    jmp .done

.have_list:
    mov r12, [rax + ARR_HEAD]
    call arr_new
    mov r13, rax                ; recent_posts
.loop:
    test r12, r12
    jz .ret_list
    mov rax, [r12 + ENTRY_VAL]
    test rax, rax
    jz .next
    mov r15, [rax + ZVAL_VAL]   ; entry

    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .inc_entry
    mov rdi, r15
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jz .next

.inc_entry:
    mov rdi, r15
    call _blogger_build_post_struct
    mov rdi, rax
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push
.next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop

.ret_list:
    mov rdi, r13
    call zval_array
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: _blogger_template_filename() -> Str*
_blogger_template_filename:
    push rbx
    push r12
    sub rsp, 8
    lea rdi, [s_home]
    call a6_get_settings_cstr
    mov rbx, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_concat
    mov rbx, rax                ; home . '/'

    mov rdi, [g_SERVER]
    lea rsi, [k_doc_root]
    call a6_arr_get_str
    mov r12, rax
    lea rdi, [s_slash]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_concat
    mov r12, rax                ; DOCUMENT_ROOT . '/'

    lea rdi, [s_pat_http_host]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .ret_raw
    mov rdi, rax
    mov rsi, r12
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    jmp .done
.ret_raw:
    mov rax, rbx
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:302 [PATCHED: user_level < 8 -> fault 401]
blogger_getTemplate:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_user_level]
    call a6_arr_get_int
    cmp rax, 8
    jge .ok_lvl
    mov rdi, 401
    lea rsi, [e_lvl8_tpl]
    call _xmlrpc_err
    jmp .done

.ok_lvl:
    call _blogger_template_filename
    mov rdi, [rax + STR_PTR]
    call sys_read_file_all
    test rax, rax
    jnz .ret_s
    call str_empty
.ret_s:
    mov rdi, rax
    call zval_str

.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:337 [PATCHED: user_level < 8 -> fault 401]
blogger_setTemplate:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_user_level]
    call a6_arr_get_int
    cmp rax, 8
    jge .ok_lvl
    mov rdi, 401
    lea rsi, [e_lvl8_tpl]
    call _xmlrpc_err
    jmp .done

.ok_lvl:
    call _blogger_template_filename
    mov r13, rax
    mov rdi, r12
    mov esi, 4
    call _xmlrpc_get_arg_str
    mov rdi, [r13 + STR_PTR]
    mov rsi, [rax + STR_PTR]
    mov rdx, [rax + STR_LEN]
    call sys_write_file_all
    test rax, rax
    jns .ok_w
    mov rdi, 500
    lea rsi, [e_tpl_write]
    call _xmlrpc_err
    jmp .done
.ok_w:
    mov edi, 1
    call zval_bool

.done:
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:373
blogger_newPost:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r13, rax                ; user_login
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov r14, rax                ; user_data->ID

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_int
    mov r15, rax                ; blog_ID

    mov rdi, r14
    mov rsi, r15
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jnz .can_post
    mov rdi, 401
    lea rsi, [e_cant_post]
    call _xmlrpc_err
    jmp .done

.can_post:
    call arr_new
    mov r13, rax                ; post_data

    mov rdi, r15
    call zval_int
    mov rdi, r13
    lea rsi, [k_blog_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    call zval_int
    mov rdi, r13
    lea rsi, [k_post_author]
    mov rdx, rax
    call arr_set_cstr

    ; post_status
    mov rdi, r12
    mov esi, 5
    call _xmlrpc_get_arg
    test rax, rax
    jz .st_draft
    mov rdi, rax
    call zval_to_bool
    test eax, eax
    jz .st_draft
    lea rdi, [s_publish]
    jmp .st_set
.st_draft:
    lea rdi, [s_draft]
.st_set:
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_post_status]
    mov rdx, rax
    call arr_set_cstr

    ; content -> title, category, cleaned content
    mov rdi, r12
    mov esi, 4
    call _xmlrpc_get_arg_str
    mov r15, rax

    mov rdi, r15
    call xmlrpc_getposttitle
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_post_title]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    call xmlrpc_getpostcategory
    mov rdi, rax
    call zval_array
    mov rdi, r13
    lea rsi, [k_post_category]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    call xmlrpc_removepostdata
    lea rdi, [s_f_content_save_pre]
    mov rsi, rax
    call a6_apply_filter_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_post_content]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_post_date]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    call current_time
    mov rdi, rax
    call zval_str
    mov rdi, r13
    lea rsi, [k_post_date_gmt]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r13
    call wp_insert_post
    test rax, rax
    jnz .ret_id
    mov rdi, 500
    lea rsi, [e_post_fail]
    call _xmlrpc_err
    jmp .done
.ret_id:
    mov rdi, rax
    call zval_int

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:422 [PATCHED: (int)post_ID]
blogger_editPost:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r14, rax                ; user_login
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call wp_get_single_post
    mov r15, rax
    test r15, r15
    jnz .have_post
    mov rdi, 404
    lea rsi, [e_no_post]
    call _xmlrpc_err
    jmp .done

.have_post:
    mov rdi, r15
    call zval_array
    mov rdi, rax
    call _xmlrpc_escape_zval

    mov rdi, r14
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .can_edit
    mov rdi, 401
    lea rsi, [e_no_edit]
    call _xmlrpc_err
    jmp .done

.can_edit:
    ; Exact WP 1.5.2 xmlrpc.php:455 ($content = $newcontent; which is empty string)
    call str_empty
    mov r14, rax
    call arr_new
    mov r12, rax

    mov rdi, r13
    call zval_int
    mov rdi, r12
    lea rsi, [k_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    call xmlrpc_getposttitle
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_post_title]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    call xmlrpc_getpostcategory
    mov rdi, rax
    call zval_array
    mov rdi, r12
    lea rsi, [k_post_category]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    call xmlrpc_removepostdata
    lea rdi, [s_f_content_save_pre]
    mov rsi, rax
    call a6_apply_filter_str
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_post_content]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_post_status]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_post_excerpt]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r12
    lea rsi, [k_post_excerpt]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    call wp_update_post
    test rax, rax
    jnz .ok_e
    mov rdi, 500
    lea rsi, [e_edit_fail]
    call _xmlrpc_err
    jmp .done
.ok_e:
    mov edi, 1
    call zval_bool

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:476 [PATCHED: (int)post_ID]
blogger_deletePost:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov r14, rax                ; user_login
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call wp_get_single_post
    test rax, rax
    jnz .exists
    mov rdi, 404
    lea rsi, [e_no_post]
    call _xmlrpc_err
    jmp .done
.exists:
    mov rdi, r14
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_delete_post
    test rax, rax
    jnz .can_del
    mov rdi, 401
    lea rsi, [e_no_delete]
    call _xmlrpc_err
    jmp .done
.can_del:
    mov rdi, r13
    call wp_delete_post
    test rax, rax
    jnz .ok_d
    mov rdi, 500
    lea rsi, [e_del_fail]
    call _xmlrpc_err
    jmp .done
.ok_d:
    mov edi, 1
    call zval_bool

.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; MetaWeblog API methods
; ============================================================================

; Helper: _mw_build_post_struct(PhpArray *postdata) -> PhpArray*
_mw_build_post_struct:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; postdata

    ; $post_date = mysql2date('Ymd\TH:i:s', $postdata['post_date']);
    mov rdi, rbx
    lea rsi, [k_post_date]
    call a6_arr_get_str
    push rax
    lea rdi, [s_fmt_iso_ixr]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    mov rdx, 1
    call mysql2date
    mov r12, rax                ; post_date iso

    ; categories
    call arr_new
    mov r13, rax
    mov rdi, rbx
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov r14, rax                ; ID
    xor edi, edi
    mov rsi, r14
    call wp_get_post_cats
    test rax, rax
    jz .cats_done
    mov r15, [rax + ARR_HEAD]
.cloop:
    test r15, r15
    jz .cats_done
    mov rdi, [r15 + ENTRY_VAL]
    call zval_to_int
    mov rdi, rax
    call get_catname
    test rax, rax
    jnz .cn_ok
    call str_empty
.cn_ok:
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
    mov r15, [r15 + ENTRY_NEXT]
    jmp .cloop
.cats_done:

    ; $post = get_extended($postdata['post_content']);
    mov rdi, rbx
    lea rsi, [k_post_content]
    call a6_arr_get_str
    mov rdi, rax
    call get_extended
    mov r15, rax                ; extended array ('main', 'extended')

    ; $link = get_permalink($ID)
    mov rdi, r14
    call get_permalink
    push rax                    ; save $link

    call arr_new
    mov r14, rax                ; $resp

    mov rdi, r12
    call IXR_Date_new
    mov rdi, r14
    lea rsi, [k_dateCreated]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [k_post_author]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_userid]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [k_ID]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_postid]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [s_main_k]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_description]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [k_post_title]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_title]
    mov rdx, rax
    call arr_set_cstr

    pop r12                     ; $link
    mov rdi, r12
    call zval_str
    mov rdi, r14
    lea rsi, [k_link]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r12
    call zval_str
    mov rdi, r14
    lea rsi, [k_permaLink]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r13
    call zval_array
    mov rdi, r14
    lea rsi, [k_categories]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, rbx
    lea rsi, [k_post_excerpt]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_mt_excerpt]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [s_extended_k]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_mt_text_more]
    mov rdx, rax
    call arr_set_cstr

    ; allow_comments
    mov rdi, rbx
    lea rsi, [k_comment_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_open]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    movzx edi, al
    call zval_int
    mov rdi, r14
    lea rsi, [k_mt_allow_comments]
    mov rdx, rax
    call arr_set_cstr

    ; allow_pings
    mov rdi, rbx
    lea rsi, [k_ping_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_open]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    movzx edi, al
    call zval_int
    mov rdi, r14
    lea rsi, [k_mt_allow_pings]
    mov rdx, rax
    call arr_set_cstr

    mov rax, r14
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

section .rodata
s_main_k:               db "main", 0
s_extended_k:           db "extended", 0

section .text

; Helper: _mw_populate_common(PhpArray *postdata, PhpArray *cs, ZVal *publish, PhpArray *orig_or_null)
_mw_populate_common:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                ; postdata
    mov r12, rsi                ; content_struct (may be NULL)
    mov r13, rdx                ; publish ZVal*
    mov r14, rcx                ; orig postdata (NULL for newPost)

    ; post_title
    mov rdi, r12
    lea rsi, [k_title]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_title]
    mov rdx, rax
    call arr_set_cstr

    ; post_content = apply_filters('content_save_pre', description) + optional \n<!--more-->\n + mt_text_more
    mov rdi, r12
    lea rsi, [k_description]
    call a6_arr_get_str
    lea rdi, [s_f_content_save_pre]
    mov rsi, rax
    call a6_apply_filter_str
    mov r15, rax

    mov rdi, r12
    lea rsi, [k_mt_text_more]
    call a6_arr_get_str
    cmp qword [rax + STR_LEN], 0
    je .no_more
    push rax
    lea rdi, [s_more_sep]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_concat
    pop rsi
    mov rdi, rax
    call str_concat
    mov r15, rax
.no_more:
    mov rdi, r15
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_content]
    mov rdx, rax
    call arr_set_cstr

    ; post_status
    test r13, r13
    jz .st_d
    mov rdi, r13
    call zval_to_bool
    test eax, eax
    jz .st_d
    lea rdi, [s_publish]
    jmp .st_s
.st_d:
    lea rdi, [s_draft]
.st_s:
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_status]
    mov rdx, rax
    call arr_set_cstr

    ; post_excerpt
    mov rdi, r12
    lea rsi, [k_mt_excerpt]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_excerpt]
    mov rdx, rax
    call arr_set_cstr

    ; comment_status: PHP empty($content_struct['mt_allow_comments']) treats '' and '0' as empty
    mov rdi, r12
    lea rsi, [k_mt_allow_comments]
    call a6_arr_get_str
    mov rcx, [rax + STR_LEN]
    test rcx, rcx
    jz .cs_def
    cmp rcx, 1
    jne .cs_set
    mov rdx, [rax + STR_PTR]
    cmp byte [rdx], '0'
    jne .cs_set
.cs_def:
    lea rdi, [s_def_comm_status]
    call a6_get_settings_cstr
.cs_set:
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_comment_status]
    mov rdx, rax
    call arr_set_cstr

    ; ping_status: PHP empty($content_struct['mt_allow_pings']) treats '' and '0' as empty
    mov rdi, r12
    lea rsi, [k_mt_allow_pings]
    call a6_arr_get_str
    mov rcx, [rax + STR_LEN]
    test rcx, rcx
    jz .ps_def
    cmp rcx, 1
    jne .ps_set
    mov rdx, [rax + STR_PTR]
    cmp byte [rdx], '0'
    jne .ps_set
.ps_def:
    lea rdi, [s_def_ping_status]
    call a6_get_settings_cstr
.ps_set:
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_ping_status]
    mov rdx, rax
    call arr_set_cstr

    ; to_ping
    test r12, r12
    jz .no_tp
    mov rdi, r12
    lea rsi, [k_mt_tb_ping_urls]
    call arr_get_cstr
    test rax, rax
    jz .no_tp
    mov rdi, rbx
    lea rsi, [k_to_ping]
    mov rdx, rax
    call arr_set_cstr
.no_tp:

    ; dateCreated
    test r12, r12
    jz .no_dc
    mov rdi, r12
    lea rsi, [k_dateCreated]
    call arr_get_cstr
    test rax, rax
    jz .no_dc
    mov r15, rax
    mov rdi, r15
    call IXR_Date_is_date
    test eax, eax
    jnz .dc_is_date
    ; PHP 4.4: if (!empty($dateCreatedd)) { $dateCreatedd->getIso(); }
    ; Calling ->getIso() on a non-object (e.g. <string>) causes fatal exit (display_errors=Off -> 200 text/html, empty body)
    mov rdi, r15
    call zval_to_bool
    test eax, eax
    jz .no_dc
    xor edi, edi
    call wp_die_abort
.dc_is_date:
    mov rdi, r15
    call IXR_Date_getIso
    mov r15, rax                ; $dateCreated iso string
    mov rdi, r15
    xor esi, esi
    call iso8601_to_datetime
    mov rdi, rax
    call get_date_from_gmt
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_gmt]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call iso8601_to_datetime
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date_gmt]
    mov rdx, rax
    call arr_set_cstr
    jmp .do_cats

.no_dc:
    test r14, r14
    jnz .keep_orig_dt
    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    xor esi, esi
    call current_time
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_mysql]
    call str_from_cstr
    mov rdi, rax
    mov esi, 1
    call current_time
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date_gmt]
    mov rdx, rax
    call arr_set_cstr
    jmp .do_cats

.keep_orig_dt:
    mov rdi, r14
    lea rsi, [k_post_date]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r14
    lea rsi, [k_post_date_gmt]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [k_post_date_gmt]
    mov rdx, rax
    call arr_set_cstr

.do_cats:
    call arr_new
    mov r15, rax                ; $post_category
    test r12, r12
    jz .cats_set
    mov rdi, r12
    lea rsi, [k_categories]
    call arr_get_cstr
    test rax, rax
    jz .cats_set
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .cats_set
    mov r14, [rax + ZVAL_VAL]
    test r14, r14
    jz .cats_set
    mov r14, [r14 + ARR_HEAD]
.cat_l:
    test r14, r14
    jz .cats_set
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    call _xmlrpc_get_cat_ID
    mov rdi, rax
    call zval_int
    mov rdi, r15
    mov rsi, rax
    call arr_push
    mov r14, [r14 + ENTRY_NEXT]
    jmp .cat_l
.cats_set:
    mov rdi, r15
    call zval_array
    mov rdi, rbx
    lea rsi, [k_post_category]
    mov rdx, rax
    call arr_set_cstr

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:519
mw_newPost:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov r14, rax                ; user_ID

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_int
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call user_can_create_post
    test rax, rax
    jnz .can_p
    mov rdi, 401
    lea rsi, [e_cant_post]
    call _xmlrpc_err
    jmp .done

.can_p:
    call arr_new
    mov r13, rax                ; postdata
    mov rdi, r14
    call zval_int
    mov rdi, r13
    lea rsi, [k_post_author]
    mov rdx, rax
    call arr_set_cstr

    ; content_struct = args[3], publish = args[4]
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg
    xor r15d, r15d
    test rax, rax
    jz .cs_ok
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .cs_ok
    mov r15, [rax + ZVAL_VAL]
.cs_ok:
    mov rdi, r12
    mov esi, 4
    call _xmlrpc_get_arg
    mov rdx, rax
    mov rdi, r13
    mov rsi, r15
    xor ecx, ecx
    call _mw_populate_common

    mov rdi, r13
    call wp_insert_post
    mov r14, rax
    test r14, r14
    jnz .posted
    mov rdi, 500
    lea rsi, [e_post_fail]
    call _xmlrpc_err
    jmp .done

.posted:
    ; if ('publish' == $post_status) { do_enclose('', $post_ID); do_trackbacks($post_ID); do_action('publish_post', $post_ID); }
    mov rdi, r13
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .ret_id
    call str_empty
    mov rdi, rax
    mov rsi, r14
    call do_enclose
    mov rdi, r14
    call do_trackbacks
    lea rdi, [s_a_publish_post]
    mov rsi, r14
    call a6_do_action_1_int

.ret_id:
    ; return strval($post_ID);
    mov rdi, r14
    call str_from_i64
    mov rdi, rax
    call zval_str

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:610 [PATCHED: (int)post_ID]
mw_editPost:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r14, rax                ; user_login
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r14
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .can_e
    mov rdi, 401
    lea rsi, [e_cant_edit]
    call _xmlrpc_err
    jmp .done

.can_e:
    mov rdi, r13
    call wp_get_single_post
    mov r14, rax                ; orig postdata
    test r14, r14
    jz .no_orig
    mov rdi, r14
    call zval_array
    mov rdi, rax
    call _xmlrpc_escape_zval
.no_orig:
    call arr_new
    mov r15, rax                ; newpost
    mov rdi, r13
    call zval_int
    mov rdi, r15
    lea rsi, [k_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg
    xor ecx, ecx
    test rax, rax
    jz .cs_ok
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .cs_ok
    mov rcx, [rax + ZVAL_VAL]
.cs_ok:
    push rcx
    mov rdi, r12
    mov esi, 4
    call _xmlrpc_get_arg
    pop rsi                     ; content_struct
    mov rdx, rax                ; publish
    mov rdi, r15                ; newpost
    mov rcx, r14                ; orig
    call _mw_populate_common

    mov rdi, r15
    call wp_update_post
    test rax, rax
    jnz .updated
    mov rdi, 500
    lea rsi, [e_mw_edit_fail]
    call _xmlrpc_err
    jmp .done

.updated:
    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .do_edit_act
    call str_empty
    mov rdi, rax
    mov rsi, r13
    call do_enclose
    mov rdi, r13
    call do_trackbacks
    lea rdi, [s_a_publish_post]
    mov rsi, r13
    call a6_do_action_1_int
.do_edit_act:
    lea rdi, [s_a_edit_post]
    mov rsi, r13
    call a6_do_action_1_int
    mov edi, 1
    call zval_bool

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:701 [PATCHED: (int)post_ID & non-publish authz]
mw_getPost:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r14, rax                ; user_login
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r14
    call get_userdatabylogin
    mov r14, rax
    mov rdi, r13
    call wp_get_single_post
    mov r15, rax
    test r15, r15
    jz .not_found
    mov rdi, r15
    lea rsi, [k_post_date]
    call a6_arr_get_str
    cmp qword [rax + STR_LEN], 0
    je .not_found

    ; PATCHED authz
    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .ok_v
    mov rdi, r14
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .ok_v
    mov rdi, 401
    lea rsi, [e_no_view]
    call _xmlrpc_err
    jmp .done

.ok_v:
    mov rdi, r15
    call _mw_build_post_struct
    mov rdi, rax
    call zval_array
    jmp .done

.not_found:
    mov rdi, 404
    lea rsi, [e_no_post]
    call _xmlrpc_err
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:762 [PATCHED: (int)num_posts & non-publish authz filter]
mw_getRecentPosts:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov r14, rax                ; user_ID

    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_int
    mov rdi, rax
    call wp_get_recent_posts
    test rax, rax
    jnz .have_list
    mov rdi, 500
    lea rsi, [e_no_posts_err]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    jmp .done

.have_list:
    mov r12, [rax + ARR_HEAD]
    call arr_new
    mov r13, rax
.loop:
    test r12, r12
    jz .ret_l
    mov rax, [r12 + ENTRY_VAL]
    test rax, rax
    jz .next
    mov r15, [rax + ZVAL_VAL]

    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .inc
    mov rdi, r15
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jz .next
.inc:
    mov rdi, r15
    call _mw_build_post_struct
    mov rdi, rax
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push
.next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop

.ret_l:
    mov rdi, r13
    call zval_array
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:831
mw_getCategories:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    call arr_new
    mov r13, rax                ; categories_struct

    lea rdi, [s_sql_cats]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call str_concat
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jz .ret_cats
    mov r12, [rax + ARR_HEAD]

.cloop:
    test r12, r12
    jz .ret_cats
    mov rax, [r12 + ENTRY_VAL]
    test rax, rax
    jz .cnext
    mov r14, [rax + ZVAL_VAL]   ; cat row

    call arr_new
    mov r15, rax

    mov rdi, r14
    lea rsi, [k_cat_ID]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_categoryId]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    lea rsi, [k_cat_name]
    call a6_arr_get_str
    push rax
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_description]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, [rsp]
    call zval_str
    mov rdi, r15
    lea rsi, [k_categoryName]
    mov rdx, rax
    call arr_set_cstr

    ; htmlUrl = wp_specialchars(get_category_link(0, cat_ID, ''))
    mov rdi, r14
    lea rsi, [k_cat_ID]
    call a6_arr_get_int
    push rax
    xor edi, edi
    mov rsi, rax
    xor edx, edx
    call get_category_link
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_htmlUrl]
    mov rdx, rax
    call arr_set_cstr

    ; rssUrl = wp_specialchars(get_category_rss_link(0, cat_ID, cat_name))
    pop rsi                     ; cat_ID
    pop rdx                     ; cat_name
    xor edi, edi
    call get_category_rss_link
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_rssUrl]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push
.cnext:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .cloop

.ret_cats:
    mov rdi, r13
    call zval_array
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:865 [PATCHED: basename, regex sanitize, ltrim '.', allowedtypes, maxk, dir check, 0644]
mw_newMediaObject:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, STAT_SIZE + 64     ; [rsp]=statbuf(144B), [rsp+144]=name, [rsp+152]=bits, [rsp+160]=realpath, [rsp+168]=file_url, [rsp+176]=localpath
    mov rbx, rdi
    mov r12, rsi

    ; Escape user_login, user_pass individually (do NOT escape $data['bits'] binary!)
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov rdi, rax
    call wpdb_escape
    mov r13, rax                ; user_login

    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rax
    call wpdb_escape
    mov r14, rax                ; user_pass

    ; Extract $data['name'], $data['bits']
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg
    xor r15d, r15d
    test rax, rax
    jz .no_data
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .no_data
    mov r15, [rax + ZVAL_VAL]
.no_data:
    mov rdi, r15
    lea rsi, [k_name]
    call a6_arr_get_str
    mov [rsp + 144], rax        ; name
    mov rdi, r15
    lea rsi, [k_bits]
    call a6_arr_get_str
    mov [rsp + 152], rax        ; bits

    lea rdi, [s_fu_realpath]
    call a6_get_settings_cstr
    mov [rsp + 160], rax
    lea rdi, [s_fu_url]
    call a6_get_settings_cstr
    mov [rsp + 168], rax

    ; Auth
    mov rdi, rbx
    mov rsi, r13
    mov rdx, r14
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov r14, rax                ; user_data

    ; if (!get_settings('use_fileupload')) -> 405
    lea rdi, [s_use_fu]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .up_allowed
    mov rdi, 405
    lea rsi, [e_no_uploads]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    jmp .done

.up_allowed:
    ; if (get_settings('fileupload_minlevel') > $user_data->user_level) -> 401
    lea rdi, [s_fu_minlevel]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    push rax
    mov rdi, r14
    lea rsi, [k_user_level]
    call a6_arr_get_int
    pop rcx
    cmp rcx, rax
    jle .lvl_ok
    mov rdi, 401
    lea rsi, [e_no_up_priv]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    jmp .done

.lvl_ok:
    ; if (trim($file_realpath) == '' || trim($file_url) == '') -> 500
    mov rdi, [rsp + 160]
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .bad_cfg
    mov rdi, [rsp + 168]
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    jne .cfg_ok
.bad_cfg:
    mov rdi, 500
    lea rsi, [e_bad_up_cfg]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    jmp .done

.cfg_ok:
    ; PATCHED sanitization:
    ; $name = basename(str_replace(array('\\', "\0"), '', $name));
    mov r15, [rsp + 144]
    call str_empty
    mov r13, rax
    lea rdi, [s_bslash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r13
    mov rdx, r15
    call str_replace
    mov r15, rax
    xor edi, edi
    call str_chr                ; "\0"
    mov rdi, rax
    mov rsi, r13
    mov rdx, r15
    call str_replace
    mov rdi, rax
    xor esi, esi
    call str_basename
    mov r15, rax

    ; $name = preg_replace('/[^a-zA-Z0-9._-]/', '', $name);
    lea rdi, [s_pat_safe_fname]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .skip_re
    mov rdi, rax
    mov rsi, r13
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov r15, rax
.skip_re:
    ; $name = ltrim($name, '.');
    lea rdi, [s_dot]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_ltrim
    mov r15, rax
    mov [rsp + 144], r15

    cmp qword [r15 + STR_LEN], 0
    je .bad_fname

    ; Check extension in fileupload_allowedtypes
    lea rdi, [s_dot]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    xor edx, edx
    call str_rpos
    test rax, rax
    js .bad_ftype
    inc rax
    mov rdi, r15
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call str_substr
    mov rdi, rax
    call str_tolower
    mov r14, rax                ; $ext
    cmp qword [r14 + STR_LEN], 0
    je .bad_ftype

    lea rdi, [s_fu_allowed]
    call a6_get_settings_cstr
    mov rdi, rax
    xor esi, esi
    call str_trim
    push rax
    lea rdi, [s_space]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov r13, rax                ; $allowed_types
    mov rdi, r14
    call zval_str
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call arr_in_array
    test eax, eax
    jz .bad_ftype

    ; Check fileupload_maxk
    lea rdi, [s_fu_maxk]
    call a6_get_settings_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jle .size_ok
    shl rax, 10                 ; maxk * 1024
    mov rcx, [rsp + 152]
    cmp [rcx + STR_LEN], rax
    jbe .size_ok
    mov rdi, 401
    lea rsi, [e_too_big]
    call _xmlrpc_err
    jmp .done

.size_ok:
    ; Check upload dir exists & is_dir (strip trailing slash)
    mov rdi, [rsp + 160]
    lea rsi, [s_slash]
    push rdi
    mov rdi, rsi
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_rtrim
    mov r14, rax                ; real_upload_dir
    cmp qword [r14 + STR_LEN], 0
    je .no_dir
    mov rdi, [r14 + STR_PTR]
    mov rsi, rsp
    call sys_stat
    test rax, rax
    js .no_dir
    mov eax, [rsp + STAT_ST_MODE]
    and eax, S_IFMT
    cmp eax, S_IFDIR
    jne .no_dir

    ; localpath = real_upload_dir . '/' . name
    lea rdi, [s_slash]
    call str_from_cstr
    mov r13, rax
    mov rdi, r14
    mov rsi, r13
    call str_concat
    mov rdi, rax
    mov rsi, r15
    call str_concat
    mov [rsp + 176], rax        ; localpath

    ; Verify dirname($localpath) === $real_upload_dir
    mov rdi, rax
    call str_dirname
    mov rdi, rax
    mov rsi, r14
    call str_eq
    test eax, eax
    jnz .path_ok
    mov rdi, 401
    lea rsi, [e_bad_up_path]
    call _xmlrpc_err
    jmp .done

.path_ok:
    ; Write binary data + chmod 0644
    mov r14, [rsp + 176]        ; localpath
    mov rcx, [rsp + 152]        ; bits
    mov rdi, [r14 + STR_PTR]
    mov rsi, [rcx + STR_PTR]
    mov rdx, [rcx + STR_LEN]
    call sys_write_file_all
    test rax, rax
    js .write_fail
    mov rdi, [r14 + STR_PTR]
    mov rsi, 0o644
    call sys_chmod

    ; Return array('url' => $file_url . '/' . $name)
    mov rdi, [rsp + 168]
    mov rsi, r13
    call str_concat
    mov rdi, rax
    mov rsi, r15
    call str_concat
    mov r14, rax
    call arr_new
    push rax
    mov rdi, r14
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_url]
    mov rdx, rax
    call arr_set_cstr
    pop rdi
    call zval_array
    jmp .done

.write_fail:
    lea rdi, [e_cant_write_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    call str_concat
    mov rdi, 500
    mov rsi, rax
    call IXR_Error_new
    jmp .done

.no_dir:
    mov rdi, 500
    lea rsi, [e_no_up_dir]
    call _xmlrpc_err
    jmp .done

.bad_ftype:
    mov rdi, 401
    lea rsi, [e_bad_ftype]
    call _xmlrpc_err
    jmp .done

.bad_fname:
    mov rdi, 400
    lea rsi, [e_bad_fname]
    call _xmlrpc_err

.done:
    add rsp, STAT_SIZE + 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; MovableType API methods
; ============================================================================

; source: xmlrpc.php:971 [PATCHED: (int)num_posts & non-publish authz filter]
mt_getRecentPostTitles:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r13
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov r14, rax

    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg_int
    mov rdi, rax
    call wp_get_recent_posts
    test rax, rax
    jnz .have_l
    mov rdi, 500
    lea rsi, [e_no_posts_err]
    call _xmlrpc_err
    mov [rbx + IXR_SRV_ERROR], rax
    jmp .done

.have_l:
    mov r12, [rax + ARR_HEAD]
    call arr_new
    mov r13, rax
.loop:
    test r12, r12
    jz .ret_l
    mov rax, [r12 + ENTRY_VAL]
    test rax, rax
    jz .next
    mov r15, [rax + ZVAL_VAL]

    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .inc
    mov rdi, r15
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jz .next

.inc:
    call arr_new
    push rax
    mov rdi, r15
    lea rsi, [k_post_date]
    call a6_arr_get_str
    push rax
    lea rdi, [s_fmt_iso_ixr]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    mov rdx, 1
    call mysql2date
    mov rdi, rax
    call IXR_Date_new
    mov rdi, [rsp]
    lea rsi, [k_dateCreated]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_post_author]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_userid]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_ID]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_postid]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_post_title]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_title]
    mov rdx, rax
    call arr_set_cstr

    pop rdi
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push
.next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop

.ret_l:
    mov rdi, r13
    call zval_array
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:1019
mt_getCategoryList:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r13, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r13
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    call arr_new
    mov r13, rax
    lea rdi, [s_sql_cats]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_wpdb + WPDB_CATEGORIES]
    call str_concat
    mov rdi, rax
    mov rsi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jz .ret_c
    mov r12, [rax + ARR_HEAD]
.loop:
    test r12, r12
    jz .ret_c
    mov rax, [r12 + ENTRY_VAL]
    test rax, rax
    jz .next
    mov r14, [rax + ZVAL_VAL]
    call arr_new
    mov r15, rax
    mov rdi, r14
    lea rsi, [k_cat_ID]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_categoryId]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r14
    lea rsi, [k_cat_name]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_categoryName]
    mov rdx, rax
    call arr_set_cstr
    mov rdi, r15
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push
.next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop
.ret_c:
    mov rdi, r13
    call zval_array
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:1050 [PATCHED: (int)post_ID & non-publish authz]
mt_getPostCategories:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r14, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r14
    call get_userdatabylogin
    mov r14, rax
    mov rdi, r13
    call wp_get_single_post
    test rax, rax
    jz .ok_c
    mov r15, rax
    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .ok_c
    mov rdi, r14
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .ok_c
    mov rdi, 401
    lea rsi, [e_no_view]
    call _xmlrpc_err
    jmp .done

.ok_c:
    call arr_new
    mov r12, rax                ; categories
    xor edi, edi
    mov rsi, r13
    call wp_get_post_cats
    test rax, rax
    jz .ret_c
    mov r14, [rax + ARR_HEAD]
    mov r15d, 1                 ; isPrimary = true
.cloop:
    test r14, r14
    jz .ret_c
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_int
    push rax
    call arr_new
    push rax
    mov rdi, [rsp + 8]
    call get_catname
    test rax, rax
    jnz .cn
    call str_empty
.cn:
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_categoryName]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 8]
    call str_from_i64
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_categoryId]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    call zval_bool
    mov rdi, [rsp]
    lea rsi, [k_isPrimary]
    mov rdx, rax
    call arr_set_cstr

    pop rdi
    pop rax                     ; pop saved catid
    call zval_array
    mov rdi, r12
    mov rsi, rax
    call arr_push
    xor r15d, r15d              ; isPrimary = false
    mov r14, [r14 + ENTRY_NEXT]
    jmp .cloop

.ret_c:
    mov rdi, r12
    call zval_array
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:1086 [PATCHED: (int)post_ID]
mt_setPostCategories:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r14, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r14
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .can_e
    mov rdi, 401
    lea rsi, [e_cant_edit]
    call _xmlrpc_err
    jmp .done

.can_e:
    call arr_new
    mov r14, rax                ; catids
    mov rdi, r12
    mov esi, 3
    call _xmlrpc_get_arg
    test rax, rax
    jz .do_set
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .do_set
    mov r15, [rax + ZVAL_VAL]
    test r15, r15
    jz .do_set
    mov r15, [r15 + ARR_HEAD]
.loop:
    test r15, r15
    jz .do_set
    mov rax, [r15 + ENTRY_VAL]
    test rax, rax
    jz .next
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .next
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [k_categoryId]
    call a6_arr_get_int
    mov rdi, rax
    call zval_int
    mov rdi, r14
    mov rsi, rax
    call arr_push
.next:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .loop

.do_set:
    xor edi, edi
    mov rsi, r13
    mov rdx, r14
    call wp_set_post_cats
    mov edi, 1
    call zval_bool

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:1115
mt_supportedMethods:
    sub rsp, 8
    mov rdi, [rdi + IXR_SRV_METHODS]
    call arr_keys
    mov rdi, rax
    call zval_array
    add rsp, 8
    ret

; source: xmlrpc.php:1128
mt_supportedTextFilters:
    sub rsp, 8
    call arr_new
    mov rdi, rax
    call zval_array
    add rsp, 8
    ret

; source: xmlrpc.php:1134 [PATCHED: publish check & comment_approved = '1']
mt_getTrackbackPings:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 8
    mov rdi, rsi
    call zval_to_int
    mov r12, rax                ; post_ID

    mov rdi, r12
    call wp_get_single_post
    test rax, rax
    jz .no_post
    mov rdi, rax
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .query
.no_post:
    mov rdi, 404
    lea rsi, [e_no_post]
    call _xmlrpc_err
    jmp .done

.query:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_tb1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_tb2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_tb3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r14, rax                ; comments

    call arr_new
    mov r13, rax                ; trackback_pings
    test r14, r14
    jz .ret_a
    mov r14, [r14 + ARR_HEAD]

.loop:
    test r14, r14
    jz .ret_a
    mov rax, [r14 + ENTRY_VAL]
    test rax, rax
    jz .next
    mov r15, [rax + ZVAL_VAL]   ; comment row

    mov rdi, r15
    lea rsi, [k_comment_type]
    call a6_arr_get_str
    push rax
    lea rdi, [s_trackback]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .next

    ; $title = substr($content, 8, (strpos($content, '</strong>') - 8));
    mov rdi, r15
    lea rsi, [k_comment_content]
    call a6_arr_get_str
    mov rbx, rax
    lea rdi, [s_strong_close]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    xor edx, edx
    call str_pos
    sub rax, 8
    mov rdi, rbx
    mov esi, 8
    mov rdx, rax
    mov ecx, 1
    call str_substr
    mov rbx, rax                ; title

    call arr_new
    push rax
    mov rdi, rbx
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_pingTitle]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_comment_author_url]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_pingURL]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    lea rsi, [k_comment_author_IP]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, [rsp]
    lea rsi, [k_pingIP]
    mov rdx, rax
    call arr_set_cstr

    pop rdi
    call zval_array
    mov rdi, r13
    mov rsi, rax
    call arr_push

.next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.ret_a:
    mov rdi, r13
    call zval_array
.done:
    add rsp, BUF_SIZE + 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:1170 [PATCHED: (int)post_ID]
mt_publishPost:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov r12, rax

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_int
    mov r13, rax                ; post_ID
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r14, rax
    mov rdi, r12
    mov esi, 2
    call _xmlrpc_get_arg_str
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call _xmlrpc_login_pass_ok
    test eax, eax
    jnz .authed
    mov rax, [rbx + IXR_SRV_ERROR]
    jmp .done

.authed:
    mov rdi, r14
    call get_userdatabylogin
    mov rdi, rax
    lea rsi, [k_ID]
    call a6_arr_get_int
    mov rdi, rax
    mov rsi, r13
    xor edx, edx
    call user_can_edit_post
    test rax, rax
    jnz .can_e
    mov rdi, 401
    lea rsi, [e_cant_edit]
    call _xmlrpc_err
    jmp .done

.can_e:
    mov rdi, r13
    call wp_get_single_post
    mov r14, rax
    test r14, r14
    jnz .have_p
    call arr_new
    mov r14, rax
.have_p:
    lea rdi, [s_publish]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r14
    lea rsi, [k_post_status]
    mov rdx, rax
    call arr_set_cstr

    xor edi, edi
    mov rsi, r13
    call wp_get_post_cats
    mov rdi, rax
    call zval_array
    mov rdi, r14
    lea rsi, [k_post_category]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    call zval_array
    mov rdi, rax
    call _xmlrpc_escape_zval

    mov rdi, r14
    call wp_update_post
    mov rdi, rax
    call zval_int

.done:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; PingBack API methods
; ============================================================================

; source: xmlrpc.php:1208 [PATCHED: SSRF, SQLi, regex delimiters, no sleep, publish check]
pingback_ping:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=from, [40]=to, [48]=post_ID, [56]=linea, [64]=title, [72]=context, [80]=excerpt, [88]=urltest
    sub rsp, BUF_SIZE + 72
    mov rbx, rdi
    mov r12, rsi

    ; if (!is_array($args) || count($args) < 2)
    test r12, r12
    jz .err_args
    cmp qword [r12 + ZVAL_TYPE], Z_ARRAY
    jne .err_args
    mov rdi, [r12 + ZVAL_VAL]
    call arr_count
    cmp rax, 2
    jb .err_args

    mov rdi, r12
    xor esi, esi
    call _xmlrpc_get_arg_str
    mov r13, rax                ; $pagelinkedfrom
    mov rdi, r12
    mov esi, 1
    call _xmlrpc_get_arg_str
    mov r14, rax                ; $pagelinkedto

    ; $pagelinkedfrom = str_replace('&amp;', '&', $pagelinkedfrom);
    lea rdi, [s_amp_ent]
    call str_from_cstr
    push rax
    lea rdi, [s_amp]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r13
    call str_replace
    mov [rsp + 32], rax         ; from

    ; $pagelinkedto = preg_replace('#&([^amp\;])#is', '&amp;$1', $pagelinkedto);
    lea rdi, [s_pat_amp]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .to_ok
    push rax
    lea rdi, [s_repl_amp]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r14
    xor ecx, ecx
    call regex_replace
    mov r14, rax
.to_ok:
    mov [rsp + 40], r14         ; to

    ; Check if target is on our site
    lea rdi, [s_home]
    call a6_get_settings_cstr
    mov r15, rax
    call str_empty
    mov r12, rax
    lea rdi, [s_www_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r15
    call str_replace
    mov r15, rax
    lea rdi, [s_http_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r12
    mov rdx, r15
    call str_replace
    mov rdi, r14
    mov rsi, rax
    xor edx, edx
    call str_pos
    test rax, rax
    jle .err_no_us              ; PHP: if (!$pos1) (0 or false)

    ; Resolve $post_ID
    mov rdi, r14
    call parse_url
    mov [rsp + 88], rax         ; $urltest

    mov rdi, r14
    call url_to_postid
    test rax, rax
    jnz .got_pid

    ; elseif (preg_match('#p/[0-9]{1,}#', $urltest['path'], $match))
    mov rdi, [rsp + 88]
    lea rsi, [k_path]
    call a6_arr_get_str
    mov r15, rax
    call arr_new
    mov r12, rax
    lea rdi, [s_pat_p_slash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    call regex_match_pat
    test rax, rax
    jz .try_qs
    mov rdi, r12
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    push rax
    lea rdi, [s_slash]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    jmp .got_pid

.try_qs:
    mov rdi, [rsp + 88]
    lea rsi, [k_query]
    call a6_arr_get_str
    mov r15, rax
    call arr_new
    mov r12, rax
    lea rdi, [s_pat_p_eq]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    call regex_match_pat
    test rax, rax
    jz .try_frag
    mov rdi, r12
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    push rax
    lea rdi, [s_eq]
    call str_from_cstr
    pop rsi
    mov rdi, rax
    xor edx, edx
    call str_explode
    mov rdi, rax
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_int
    jmp .got_pid

.try_frag:
    mov rdi, [rsp + 88]
    lea rsi, [k_fragment]
    call arr_get_cstr
    test rax, rax
    jz .err_target
    mov rdi, rax
    call zval_to_str
    mov r15, rax                ; fragment
    mov rdi, r15
    mov rsi, 10
    call str_intval
    test rax, rax
    jnz .got_pid

    lea rdi, [s_pat_post_dash]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .frag_title
    lea rdi, [s_pat_non_digit]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    push rax
    call str_empty
    pop rdi
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    mov rsi, 10
    call str_intval
    jmp .got_pid

.frag_title:
    ; PATCHED: $title_frag = $wpdb->escape(preg_replace('/[^a-z0-9]/i', '.', $urltest['fragment']));
    lea rdi, [s_pat_non_alnum]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    push rax
    lea rdi, [s_dot]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    call wpdb_escape
    mov r15, rax

    mov rdi, rsp
    mov rsi, 128
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_rlike1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_POSTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_rlike2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cat_id3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jz .err_zero
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jz .err_zero

.got_pid:
    mov [rsp + 48], rax         ; (int) $post_ID
    mov rdi, rax
    call get_post
    mov r15, rax
    test r15, r15
    jz .err_target
    ; PATCHED: 'publish' != $post->post_status
    mov rdi, r15
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .err_target
    ; Check pings open
    mov rdi, r15
    lea rsi, [k_ping_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_closed]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .err_target

    ; Duplicate pingback check (PATCHED: escaped)
    mov rdi, [rsp + 32]
    call wpdb_escape
    mov r15, rax
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_pb_dup1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_pb_dup2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 48]
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_pb_dup3]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_cat_id3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    cmp qword [g_wpdb + WPDB_NUM_ROWS], 0
    jne .err_dup

    ; Fetch remote site via SSRF-safe wp_remote_fopen (NO sleep!)
    mov rdi, [rsp + 32]
    call wp_remote_fopen
    test rax, rax
    jz .err_src404
    cmp qword [rax + STR_LEN], 0
    je .err_src404
    mov r15, rax                ; $linea

    ; Normalize HTML
    lea rdi, [s_doc_bad]
    call str_from_cstr
    push rax
    lea rdi, [s_doc_fix]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r15
    call str_replace
    mov r15, rax

    lea rdi, [s_pat_ws]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    push rax
    lea rdi, [s_space]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov r15, rax

    lea rdi, [s_pat_block]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    push rax
    lea rdi, [s_nl2]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r15
    xor ecx, ecx
    call regex_replace
    mov r15, rax

    ; Extract <title>
    call arr_new
    mov r12, rax
    lea rdi, [s_pat_title]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    mov rdx, r12
    call regex_match_pat
    mov rdi, r12
    mov esi, 1
    call arr_get_int
    test rax, rax
    jz .err_notitle
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .err_notitle
    mov [rsp + 64], rax         ; $title

    ; strip_tags($linea, '<a>') and explode("\n\n", $linea)
    lea rdi, [s_allow_a]
    call str_from_cstr
    mov rdi, r15
    mov rsi, rax
    call str_strip_tags
    mov r15, rax
    lea rdi, [s_nl2]
    call str_from_cstr
    mov rdi, rax
    mov rsi, r15
    xor edx, edx
    call str_explode
    mov r12, [rax + ARR_HEAD]   ; paragraphs

    ; $link = preg_quote($pagelinkedto, '/');
    mov rdi, [rsp + 40]
    mov esi, '/'
    call regex_quote
    mov r13, rax                ; $link

    call str_empty
    mov [rsp + 72], rax         ; $context = ""
    mov [rsp + 80], rax         ; $excerpt = ""

.para_loop:
    test r12, r12
    jz .para_done
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_str
    mov r14, rax                ; $para
    mov rdi, r14
    mov rsi, [rsp + 40]
    call str_strstr
    test rax, rax
    jz .para_next

    ; $context = preg_replace("/.*<a[^>]+".$link."[^>]*>([^>]+)<\/a>.*/", "$1", $para);
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_pb_ctx_re1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r13
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pb_ctx_re2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .para_next
    push rax
    lea rdi, [s_repl_g1]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r14
    xor ecx, ecx
    call regex_replace
    ; PATCHED: $context = str_replace("\0", '', $context);
    mov r15, rax
    xor edi, edi
    call str_chr
    push rax
    call str_empty
    pop rdi
    mov rsi, rax
    mov rdx, r15
    call str_replace
    mov [rsp + 72], rax         ; $context

    ; $excerpt = trim(strip_tags($para));
    mov rdi, r14
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov r14, rax

    ; PATCHED: $use = preg_quote($context, '|');
    mov rdi, [rsp + 72]
    mov esi, '|'
    call regex_quote
    mov r15, rax

    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_pb_exc_re1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r15
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pb_exc_re2]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .exc_raw
    push rax
    lea rdi, [s_repl_g1]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, r14
    xor ecx, ecx
    call regex_replace
    mov r14, rax
.exc_raw:
    mov [rsp + 80], r14
    jmp .para_done

.para_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .para_loop

.para_done:
    mov rax, [rsp + 72]
    cmp qword [rax + STR_LEN], 0
    je .err_nolink

    ; $pagelinkedfrom = preg_replace('#&([^amp\;])#is', '&amp;$1', $pagelinkedfrom);
    lea rdi, [s_pat_amp]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .from_ok
    push rax
    lea rdi, [s_repl_amp]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    mov rdx, [rsp + 32]
    xor ecx, ecx
    call regex_replace
    mov [rsp + 32], rax
.from_ok:

    ; $context = '[...] ' . wp_specialchars($excerpt) . ' [...]';
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_pb_ellip_o]
    call buf_append_cstr
    mov rdi, [rsp + 80]
    xor esi, esi
    call wp_specialchars
    mov rdi, rsp
    mov rsi, rax
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pb_ellip_c]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov r14, rax

    ; Build commentdata for wp_new_comment
    call arr_new
    mov r15, rax

    mov rdi, [rsp + 48]
    call zval_int
    mov rdi, r15
    lea rsi, [k_comment_post_ID]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 64]
    xor esi, esi
    call str_strip_tags
    mov rdi, rax
    call str_addslashes
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_comment_author]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, [rsp + 32]
    call str_addslashes
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_comment_author_url]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r14
    call str_addslashes
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_comment_content]
    mov rdx, rax
    call arr_set_cstr

    lea rdi, [s_pingback]
    call str_from_cstr
    mov rdi, rax
    call zval_str
    mov rdi, r15
    lea rsi, [k_comment_type]
    mov rdx, rax
    call arr_set_cstr

    mov rdi, r15
    call wp_new_comment
    lea rdi, [s_a_pingback_post]
    mov rsi, [g_wpdb + WPDB_INSERT_ID]
    call a6_do_action_1_int

    ; Return "Pingback from $from to $to registered. Keep the web talking! :-)"
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_pb_ok_1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 32]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pb_ok_2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [rsp + 40]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_pb_ok_3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call zval_str
    jmp .done

.err_args:
    xor edi, edi
    lea rsi, [e_pb_args]
    call _xmlrpc_err
    jmp .done
.err_no_us:
    xor edi, edi
    lea rsi, [e_pb_no_us]
    call _xmlrpc_err
    jmp .done
.err_zero:
    call str_empty
    xor edi, edi
    mov rsi, rax
    call IXR_Error_new
    jmp .done
.err_target:
    mov rdi, 33
    lea rsi, [e_pb_target]
    call _xmlrpc_err
    jmp .done
.err_dup:
    mov rdi, 48
    lea rsi, [e_pb_dup]
    call _xmlrpc_err
    jmp .done
.err_src404:
    mov rdi, 16
    lea rsi, [e_pb_src_404]
    call _xmlrpc_err
    jmp .done
.err_notitle:
    mov rdi, 32
    lea rsi, [e_pb_no_title]
    call _xmlrpc_err
    jmp .done
.err_nolink:
    mov rdi, 17
    lea rsi, [e_pb_no_link]
    call _xmlrpc_err

.done:
    add rsp, BUF_SIZE + 72
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:1354 [PATCHED: publish check & comment_approved = '1']
pingback_extensions_getPingbacks:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 8
    mov rdi, rsi
    call _xmlrpc_escape_zval
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call url_to_postid
    mov r12, rax
    test r12, r12
    jnz .have_id
    mov rdi, 33
    lea rsi, [e_pb_target]
    call _xmlrpc_err
    jmp .done

.have_id:
    mov rdi, r12
    call wp_get_single_post
    test rax, rax
    jz .not_exist
    mov rdi, rax
    lea rsi, [k_post_status]
    call a6_arr_get_str
    push rax
    lea rdi, [s_publish]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .query_pb
.not_exist:
    mov rdi, 32
    lea rsi, [e_pb_not_exist]
    call _xmlrpc_err
    jmp .done

.query_pb:
    mov rdi, rsp
    mov rsi, 256
    call buf_init
    mov rdi, rsp
    lea rsi, [s_sql_tb1]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, [g_wpdb + WPDB_COMMENTS]
    call buf_append_str
    mov rdi, rsp
    lea rsi, [s_sql_tb2]
    call buf_append_cstr
    mov rdi, rsp
    mov rsi, r12
    call buf_append_i64
    mov rdi, rsp
    lea rsi, [s_sql_tb3]
    call buf_append_cstr
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    mov rsi, WPDB_OBJECT
    call wpdb_get_results
    mov r14, rax

    call arr_new
    mov r13, rax
    test r14, r14
    jz .ret_pb
    mov r14, [r14 + ARR_HEAD]
.loop:
    test r14, r14
    jz .ret_pb
    mov rax, [r14 + ENTRY_VAL]
    test rax, rax
    jz .next
    mov r15, [rax + ZVAL_VAL]
    mov rdi, r15
    lea rsi, [k_comment_type]
    call a6_arr_get_str
    push rax
    lea rdi, [s_pingback]
    call str_from_cstr
    pop rdi
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .next
    mov rdi, r15
    lea rsi, [k_comment_author_url]
    call a6_arr_get_str
    mov rdi, rax
    call zval_str
    mov rdi, r13
    mov rsi, rax
    call arr_push
.next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .loop

.ret_pb:
    mov rdi, r13
    call zval_array
.done:
    add rsp, BUF_SIZE + 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Server initialization & top-level handler
; ============================================================================

; Helper macro to register one XML-RPC method
%macro REG_METHOD 2
    lea rdi, [%2]
    call zval_int
    mov rdi, rbx
    lea rsi, [%1]
    mov rdx, rax
    call arr_set_cstr
%endmacro

; source: xmlrpc.php:62
; IXR_Server* wp_xmlrpc_server_init(void)
global wp_xmlrpc_server_init
wp_xmlrpc_server_init:
    push rbx
    push r12
    sub rsp, 8
    call arr_new
    mov rbx, rax

    REG_METHOD m_b_getUsersBlogs,      blogger_getUsersBlogs
    REG_METHOD m_b_getUserInfo,        blogger_getUserInfo
    REG_METHOD m_b_getPost,            blogger_getPost
    REG_METHOD m_b_getRecentPosts,     blogger_getRecentPosts
    REG_METHOD m_b_getTemplate,        blogger_getTemplate
    REG_METHOD m_b_setTemplate,        blogger_setTemplate
    REG_METHOD m_b_newPost,            blogger_newPost
    REG_METHOD m_b_editPost,           blogger_editPost
    REG_METHOD m_b_deletePost,         blogger_deletePost
    REG_METHOD m_mw_newPost,           mw_newPost
    REG_METHOD m_mw_editPost,          mw_editPost
    REG_METHOD m_mw_getPost,           mw_getPost
    REG_METHOD m_mw_getRecentPosts,    mw_getRecentPosts
    REG_METHOD m_mw_getCategories,     mw_getCategories
    REG_METHOD m_mw_newMediaObject,    mw_newMediaObject
    REG_METHOD m_mw_deletePost,        blogger_deletePost
    REG_METHOD m_mw_getTemplate,       blogger_getTemplate
    REG_METHOD m_mw_setTemplate,       blogger_setTemplate
    REG_METHOD m_mw_getUsersBlogs,     blogger_getUsersBlogs
    REG_METHOD m_mt_getCategoryList,   mt_getCategoryList
    REG_METHOD m_mt_getRecentTitles,   mt_getRecentPostTitles
    REG_METHOD m_mt_getPostCats,       mt_getPostCategories
    REG_METHOD m_mt_setPostCats,       mt_setPostCategories
    REG_METHOD m_mt_supportedMethods,  mt_supportedMethods
    REG_METHOD m_mt_supportedFilters,  mt_supportedTextFilters
    REG_METHOD m_mt_getTrackbackPings, mt_getTrackbackPings
    REG_METHOD m_mt_publishPost,       mt_publishPost
    REG_METHOD m_pb_ping,              pingback_ping
    REG_METHOD m_pb_getPingbacks,      pingback_extensions_getPingbacks
    REG_METHOD m_demo_sayHello,        xmlrpc_sayHello
    REG_METHOD m_demo_addTwo,          xmlrpc_addTwoNumbers

    ; apply_filters('xmlrpc_methods', $this->methods)
    lea rdi, [s_f_xmlrpc_methods]
    call str_from_cstr
    mov r12, rax
    mov rdi, rbx
    call zval_array
    mov rdi, r12
    mov rsi, rax
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    test rax, rax
    jz .use_orig
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .use_orig
    mov rbx, [rax + ZVAL_VAL]
.use_orig:
    mov rdi, rbx
    call IXR_Server_init

    add rsp, 8
    pop r12
    pop rbx
    ret

; source: xmlrpc.php:4 & 1392
; void wp_xmlrpc_handler(void)
global wp_xmlrpc_handler
wp_xmlrpc_handler:
    push rbx
    cmp qword [g_wpdb + WPDB_DBH_READY], 0
    jne .booted
    call wp_settings_boot
.booted:
    call wpasm_sec_block_xmlrpc
    ; $HTTP_RAW_POST_DATA = trim($HTTP_RAW_POST_DATA);
    mov rdi, [g_SERVER]
    lea rsi, [k_http_raw_post]
    call a6_arr_get_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov rbx, rax

    call wp_xmlrpc_server_init
    mov rdi, rax
    mov rsi, rbx
    call IXR_Server_serve

    pop rbx
    ret
