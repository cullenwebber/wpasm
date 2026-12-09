; ============================================================================
; src/wp_state.asm — Shared WPASM 1.5.2 Global Storage & Request Reset
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%define WP_STATE_IMPL
%include "wp_state.inc"
extern wpasm_sec_reset_request

section .rodata
s_default_host:     db "127.0.0.1", 0
s_default_user:     db "wp", 0
s_default_pass:     db "wppass", 0
s_default_db:       db "wordpress", 0
s_default_prefix:   db "wp_", 0
s_default_abspath:  db "/var/www/wordpress/", 0
s_wp_ver:           db "1.5.2", 0

section .data
global g_wp_db_version, g_db_port, g_blog_id, g_fcgi_children, g_fcgi_port, g_wp_turbo, g_http_port
g_wp_db_version:    dq 2541
g_db_port:          dq 3306
g_blog_id:          dq 1
g_fcgi_children:    dq 1
g_fcgi_port:        dq 9000
g_wp_turbo:         dq 0
g_http_port:        dq 0

section .bss
align 16
global g_wpdb, g_wp_query, g_wp_rewrite
g_wpdb:             resb WPDB_SIZE
g_wp_query:         resb WPQ_SIZE
g_wp_rewrite:       resb WPR_SIZE

; Process-lifetime config strings (initialized once at startup in g_arena_global)
global g_table_prefix, g_abspath, g_wp_version
global g_db_host, g_db_user, g_db_pass, g_db_name
g_table_prefix:     resq 1
g_abspath:          resq 1
g_wp_version:       resq 1
g_db_host:          resq 1
g_db_user:          resq 1
g_db_pass:          resq 1
g_db_name:          resq 1

; Per-request cleared region starts here
req_globals_start:

global g_cookiehash, g_cookiepath, g_sitecookiepath
global g_wp_use_themes, g_doing_rss, g_timestart_sec, g_timestart_usec
g_cookiehash:       resq 1
g_cookiepath:       resq 1
g_sitecookiepath:   resq 1
g_wp_use_themes:    resq 1
g_doing_rss:        resq 1
g_timestart_sec:    resq 1
g_timestart_usec:   resq 1

global g_posts, g_post, g_comments, g_comment, g_id, g_authordata
global g_currentday, g_currentmonth, g_previousday, g_previousweekday
global g_page, g_pages, g_multipage, g_more, g_numpages, g_single
global g_withcomments, g_preview, g_request, g_posts_per_page, g_what_to_show
global g_query_string, g_m, g_p, g_cat, g_s, g_paged, g_feed, g_error
global g_tb, g_pb, g_c
g_posts:            resq 1
g_post:             resq 1
g_comments:         resq 1
g_comment:          resq 1
g_id:               resq 1
g_authordata:       resq 1
g_currentday:       resq 1
g_currentmonth:     resq 1
g_previousday:      resq 1
g_previousweekday:  resq 1
g_page:             resq 1
g_pages:            resq 1
g_multipage:        resq 1
g_more:             resq 1
g_numpages:         resq 1
g_single:           resq 1
g_withcomments:     resq 1
g_preview:          resq 1
g_request:          resq 1
g_posts_per_page:   resq 1
g_what_to_show:     resq 1
g_query_string:     resq 1
g_m:                resq 1
g_p:                resq 1
g_cat:              resq 1
g_s:                resq 1
g_paged:            resq 1
g_feed:             resq 1
g_error:            resq 1
g_tb:               resq 1
g_pb:               resq 1
g_c:                resq 1

global g_user_login, g_user_pass_md5, g_user_ID, g_user_level
global g_user_email, g_user_url, g_user_identity, g_userdata
global g_comment_author, g_comment_author_email, g_comment_author_url
g_user_login:       resq 1
g_user_pass_md5:    resq 1
g_user_ID:          resq 1
g_user_level:       resq 1
g_user_email:       resq 1
g_user_url:         resq 1
g_user_identity:    resq 1
g_userdata:         resq 1
g_comment_author:   resq 1
g_comment_author_email: resq 1
g_comment_author_url:   resq 1

global g_cache_settings, g_cache_categories, g_cache_postcats
global g_cache_postmeta, g_cache_userdata, g_cache_userlogins
global g_cache_nonexistent_opts
g_cache_settings:   resq 1
g_cache_categories: resq 1
g_cache_postcats:   resq 1
g_cache_postmeta:   resq 1
g_cache_userdata:   resq 1
g_cache_userlogins: resq 1
g_cache_nonexistent_opts: resq 1

global g_month, g_month_abbrev, g_weekday, g_weekday_initial, g_weekday_abbrev
global g_wpsmiliestrans, g_allowedposttags, g_allowedtags, g_l10n
g_month:            resq 1
g_month_abbrev:     resq 1
g_weekday:          resq 1
g_weekday_initial:  resq 1
g_weekday_abbrev:   resq 1
g_wpsmiliestrans:   resq 1
g_allowedposttags:  resq 1
g_allowedtags:      resq 1
g_l10n:             resq 1

global g_pagenow, g_parent_file, g_submenu_file, g_title, g_menu, g_submenu
global g_is_lynx, g_is_gecko, g_is_winIE, g_is_macIE, g_is_opera
global g_is_NS4, g_is_IE, g_is_apache, g_is_IIS
g_pagenow:          resq 1
g_parent_file:      resq 1
g_submenu_file:     resq 1
g_title:            resq 1
g_menu:             resq 1
g_submenu:          resq 1
g_is_lynx:          resq 1
g_is_gecko:         resq 1
g_is_winIE:         resq 1
g_is_macIE:         resq 1
g_is_opera:         resq 1
g_is_NS4:           resq 1
g_is_IE:            resq 1
g_is_apache:        resq 1
g_is_IIS:           resq 1

req_globals_end:

section .text

; Helper: make global-arena Str* from cstr
; rdi = cstr -> rax = Str* in g_arena_global
_make_global_str:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call rt_strlen
    mov r12, rax
    lea rdi, [g_arena_global]
    mov rsi, rbx
    mov rdx, r12
    call str_from_arena
    add rsp, 8
    pop r12
    pop rbx
    ret

; Helper: find env var value (cstr) from envp array
; rdi = char** envp, rsi = "NAME=" cstr, rdx = prefix_len -> rax = value cstr or 0
_find_env:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    test rbx, rbx
    jz .not_found
.loop:
    mov r14, [rbx]
    test r14, r14
    jz .not_found
    mov rdi, r14
    mov rsi, r12
    mov rdx, r13
    call rt_memcmp
    test rax, rax
    jz .found
    add rbx, 8
    jmp .loop
.found:
    lea rax, [r14 + r13]
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.not_found:
    xor eax, eax
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

section .rodata
env_db_host:       db "WP_DB_HOST=", 0
env_db_port:       db "WP_DB_PORT=", 0
env_db_user:       db "WP_DB_USER=", 0
env_db_pass:       db "WP_DB_PASS=", 0
env_db_password:   db "WP_DB_PASSWORD=", 0
env_db_name:       db "WP_DB_NAME=", 0
env_prefix:        db "WP_TABLE_PREFIX=", 0
env_abspath:       db "WP_ABSPATH=", 0
env_wp_root:       db "WP_ROOT=", 0
env_fcgi_children: db "WP_FCGI_CHILDREN=", 0
env_fcgi_port:     db "WP_FCGI_PORT=", 0
env_wp_turbo:      db "WP_TURBO=", 0
env_http_port:     db "WP_HTTP_PORT=", 0

section .text

; void wp_config_load_env(char** envp)
; Initializes process-lifetime DB/path config from env vars (with defaults).
global wp_config_load_env
wp_config_load_env:
    push rbx
    sub rsp, 16
    mov rbx, rdi                ; envp

    ; Defaults
    lea rdi, [s_default_host]
    call _make_global_str
    mov [g_db_host], rax

    lea rdi, [s_default_user]
    call _make_global_str
    mov [g_db_user], rax

    lea rdi, [s_default_pass]
    call _make_global_str
    mov [g_db_pass], rax

    lea rdi, [s_default_db]
    call _make_global_str
    mov [g_db_name], rax

    lea rdi, [s_default_prefix]
    call _make_global_str
    mov [g_table_prefix], rax

    lea rdi, [s_default_abspath]
    call _make_global_str
    mov [g_abspath], rax

    lea rdi, [s_wp_ver]
    call _make_global_str
    mov [g_wp_version], rax

    mov qword [g_db_port], 3306

    ; Overrides from envp
    mov rdi, rbx
    lea rsi, [env_db_host]
    mov rdx, 11
    call _find_env
    test rax, rax
    jz .no_host
    mov rdi, rax
    call _make_global_str
    mov [g_db_host], rax
.no_host:

    mov rdi, rbx
    lea rsi, [env_db_user]
    mov rdx, 11
    call _find_env
    test rax, rax
    jz .no_user
    mov rdi, rax
    call _make_global_str
    mov [g_db_user], rax
.no_user:

    mov rdi, rbx
    lea rsi, [env_db_pass]
    mov rdx, 11
    call _find_env
    test rax, rax
    jnz .set_pass
    mov rdi, rbx
    lea rsi, [env_db_password]
    mov rdx, 15
    call _find_env
    test rax, rax
    jz .no_pass
.set_pass:
    mov rdi, rax
    call _make_global_str
    mov [g_db_pass], rax
.no_pass:

    mov rdi, rbx
    lea rsi, [env_db_name]
    mov rdx, 11
    call _find_env
    test rax, rax
    jz .no_name
    mov rdi, rax
    call _make_global_str
    mov [g_db_name], rax
.no_name:

    mov rdi, rbx
    lea rsi, [env_prefix]
    mov rdx, 16
    call _find_env
    test rax, rax
    jz .no_prefix
    mov rdi, rax
    call _make_global_str
    mov [g_table_prefix], rax
.no_prefix:

    mov rdi, rbx
    lea rsi, [env_abspath]
    mov rdx, 11
    call _find_env
    test rax, rax
    jnz .set_abspath
    mov rdi, rbx
    lea rsi, [env_wp_root]
    mov rdx, 8
    call _find_env
    test rax, rax
    jz .no_abspath
.set_abspath:
    mov rdi, rax
    call _make_global_str
    ; Ensure trailing '/' on g_abspath
    mov rcx, [rax + STR_LEN]
    test rcx, rcx
    jz .store_abspath
    mov rsi, [rax + STR_PTR]
    cmp byte [rsi + rcx - 1], '/'
    je .store_abspath
    mov [rsp], rax
    lea rdi, [g_arena_global]
    lea rsi, [rcx + 2]
    call arena_alloc
    test rax, rax
    jz .no_abspath
    mov [rsp + 8], rax
    mov rdx, [rsp]
    mov rcx, [rdx + STR_LEN]
    mov rdi, rax
    mov rsi, [rdx + STR_PTR]
    mov rdx, rcx
    call rt_memcpy
    mov rsi, [rsp + 8]
    mov rdx, [rsp]
    mov rcx, [rdx + STR_LEN]
    mov byte [rsi + rcx], '/'
    mov byte [rsi + rcx + 1], 0
    lea rdi, [g_arena_global]
    lea rdx, [rcx + 1]
    call str_from_arena
.store_abspath:
    mov [g_abspath], rax
.no_abspath:

    mov rdi, rbx
    lea rsi, [env_db_port]
    mov rdx, 11
    call _find_env
    test rax, rax
    jz .no_port
    mov rdi, rax
    call _make_global_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jle .no_port
    mov [g_db_port], rax
.no_port:

    mov rdi, rbx
    lea rsi, [env_fcgi_children]
    mov rdx, 17
    call _find_env
    test rax, rax
    jz .no_children
    mov rdi, rax
    call _make_global_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    cmp rax, 1
    jl .no_children
    cmp rax, 64
    jle .set_children
    mov rax, 64
.set_children:
    mov [g_fcgi_children], rax
.no_children:

    mov rdi, rbx
    lea rsi, [env_fcgi_port]
    mov rdx, 13
    call _find_env
    test rax, rax
    jz .no_fcgi_port
    mov rdi, rax
    call _make_global_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jle .no_fcgi_port
    mov [g_fcgi_port], rax
.no_fcgi_port:

    mov rdi, rbx
    lea rsi, [env_wp_turbo]
    mov rdx, 9
    call _find_env
    test rax, rax
    jz .no_turbo
    mov rdi, rax
    call _make_global_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov [g_wp_turbo], rax
.no_turbo:

    mov rdi, rbx
    lea rsi, [env_http_port]
    mov rdx, 13
    call _find_env
    test rax, rax
    jz .no_http_port
    mov rdi, rax
    call _make_global_str
    mov rdi, rax
    mov rsi, 10
    call str_intval
    test rax, rax
    jle .no_http_port
    mov [g_http_port], rax
.no_http_port:

    add rsp, 16
    pop rbx
    ret

; void wp_state_reset(void)
; Zeroes all per-request WP globals, g_wp_query, g_wp_rewrite, and per-request
; wpdb fields while preserving the persistent MySQL socket if connected.
global wp_state_reset
wp_state_reset:
    push rbx
    sub rsp, 16

    ; Save persistent wpdb conn pointer across request reset (reset WPDB_DBH_READY=0
    ; so per-request handlers know wp_settings_boot has not run yet!)
    mov rbx, [g_wpdb + WPDB_CONN]
    mov [rsp], rbx

    lea rdi, [g_wpdb]
    xor esi, esi
    mov rdx, WPDB_SIZE
    call rt_memset

    mov rbx, [rsp]
    mov [g_wpdb + WPDB_CONN], rbx
    mov qword [g_wpdb + WPDB_SHOW_ERRORS], 1

    lea rdi, [g_wp_query]
    xor esi, esi
    mov rdx, WPQ_SIZE
    call rt_memset
    mov qword [g_wp_query + WPQ_CURRENT_POST], -1
    mov qword [g_wp_query + WPQ_CURRENT_COMMENT], -1

    lea rdi, [g_wp_rewrite]
    xor esi, esi
    mov rdx, WPR_SIZE
    call rt_memset

    lea rdi, [req_globals_start]
    xor esi, esi
    mov rdx, req_globals_end - req_globals_start
    call rt_memset

    ; Initialize request hook table & per-request security state
    call hooks_init
    call wpasm_sec_reset_request

    ; Record request start time (gettimeofday)
    lea rdi, [g_timestart_sec]
    xor esi, esi
    call sys_gettimeofday

    add rsp, 16
    pop rbx
    ret
