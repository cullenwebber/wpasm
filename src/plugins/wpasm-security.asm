; ============================================================================
; src/plugins/wpasm-security.asm — WPASM Security Native Plugin (x86-64 NASM)
;
; Compiled-in security & brute-force hardening plugin (`wpasm-security/wpasm-security.php`):
;   - Custom login URL slug (hides /wp-login.php, /login, and unauthenticated /wp-admin)
;   - Disable XML-RPC (/xmlrpc.php -> 403 Forbidden)
;   - Block unauthenticated author enumeration (/?author=N -> 403 Forbidden)
;   - Generic login error messages (prevents username probing)
;   - HTTP security headers (X-Content-Type-Options, X-Frame-Options,
;     Referrer-Policy, Permissions-Policy)
;   - Cross-worker shared-memory brute-force rate limiter & IP lockouts
;   - Full wp-admin Security dashboard (/wp-admin/security.php)
; ============================================================================
bits 64
default rel

%define WP_IMPL_SECURITY
%include "admin_internal.inc"

extern sys_mmap
extern turbo_invalidate

; Shared-memory layout (64 KiB MAP_SHARED allocated before fork())
%define SEC_SHM_SIZE        65536
%define SEC_HDR_LOCK        0       ; uint64_t spinlock
%define SEC_HDR_ACTIVE      8       ; uint64_t 1 if plugin active
%define SEC_HDR_SLUG_LEN    16      ; uint64_t length of active custom login slug
%define SEC_HDR_SLUG_BUF    24      ; char[72] NUL-terminated custom login slug
%define SEC_HDR_EVT_HEAD    96      ; uint64_t next ring write index
%define SEC_HDR_EVT_COUNT   104     ; uint64_t total stored events (0..SEC_MAX_EVENTS)

; IP lockout table: 64 slots x 128 bytes = 8192 bytes @ offset 256
%define SEC_MAX_IPS         64
%define SEC_IPS_OFF         256
%define SEC_IP_STR          0       ; char[48] NUL-terminated IP
%define SEC_IP_USER         48      ; char[32] last attempted username
%define SEC_IP_ATTEMPTS     80      ; uint64_t failed attempts in current window
%define SEC_IP_WIN_START    88      ; uint64_t window start unix ts
%define SEC_IP_LOCK_UNTIL   96      ; uint64_t lockout expiry unix ts (0 = not locked)
%define SEC_IP_IN_USE       104     ; uint64_t 1 = occupied
%define SEC_IP_LAST_TS      112     ; uint64_t last activity ts
%define SEC_IP_SLOT_SIZE    128

; Security event ring buffer: 64 entries x 160 bytes = 10240 bytes @ offset 8448
%define SEC_MAX_EVENTS      64
%define SEC_EVTS_OFF        8448
%define SEC_EVT_TS          0       ; uint64_t unix timestamp
%define SEC_EVT_IP          8       ; char[48]
%define SEC_EVT_USER        56      ; char[32]
%define SEC_EVT_KIND        88      ; char[16]
%define SEC_EVT_DETAIL      104     ; char[56]
%define SEC_EVT_SIZE        160

section .rodata

DEFSTR s_sec_plugin_file,       "wpasm-security/wpasm-security.php"
DEFSTR s_sec_opt_active,        "active_plugins"
DEFSTR s_sec_opt_settings,      "wpasm_security_settings"
DEFSTR s_sec_page_file,         "security.php"
DEFSTR s_sec_page_title,        "Security"

; Option keys inside wpasm_security_settings (key=val\n format)
k_sec_slug:                     db "custom_login_slug", 0
k_sec_xmlrpc:                   db "disable_xmlrpc", 0
k_sec_author:                   db "block_author_enum", 0
k_sec_generic:                  db "generic_login_errors", 0
k_sec_headers:                  db "security_headers", 0
k_sec_rl:                       db "rate_limit_enabled", 0
k_sec_max_att:                  db "max_login_attempts", 0
k_sec_win_m:                    db "attempt_window_mins", 0
k_sec_lock_m:                   db "lockout_duration_mins", 0

; Request / form keys
k_sec_action:                   db "wpasm_sec_action", 0
k_sec_notice:                   db "notice", 0
k_sec_ip:                       db "ip", 0
k_sec_raddr:                    db "REMOTE_ADDR", 0
k_sec_req_uri:                  db "REQUEST_URI", 0
k_sec_script_name:              db "SCRIPT_NAME", 0
k_sec_req_method:               db "REQUEST_METHOD", 0
k_sec_get_author:               db "author", 0
k_sec_get_author_name:          db "author_name", 0
k_sec_siteurl:                  db "siteurl", 0
s_sec_POST:                     db "POST", 0

; Action values
DEFSTR s_sec_act_save,          "save_settings"
DEFSTR s_sec_act_unlock,        "unlock_ip"
DEFSTR s_sec_act_clr_lock,      "clear_lockouts"
DEFSTR s_sec_act_clr_evt,       "clear_events"

; Notice values
DEFSTR s_sec_n_saved,           "saved"
DEFSTR s_sec_n_unlocked,        "unlocked"
DEFSTR s_sec_n_clr_lock,        "cleared_lockouts"
DEFSTR s_sec_n_clr_evt,         "cleared_events"

; Notice messages
s_sec_msg_saved:                db "Security settings saved.", 0
s_sec_msg_unlocked:             db "IP address unlocked.", 0
s_sec_msg_clr_lock:             db "All active lockouts cleared.", 0
s_sec_msg_clr_evt:              db "Security event log cleared.", 0

; Redirect URLs
DEFSTR s_sec_loc_saved,         "security.php?notice=saved"
DEFSTR s_sec_loc_unlocked,      "security.php?notice=unlocked"
DEFSTR s_sec_loc_clr_lock,      "security.php?notice=cleared_lockouts"
DEFSTR s_sec_loc_clr_evt,       "security.php?notice=cleared_events"

; Default login paths
DEFSTR s_sec_def_login_rel,     "wp-login.php"
DEFSTR s_sec_def_login_abs,     "/wp-login.php"
s_sec_slash:                    db "/", 0
s_sec_login_path:               db "/login", 0
s_sec_login_path_sl:            db "/login/", 0
s_sec_wplogin_path:             db "/wp-login.php", 0
s_sec_q_action_logout:          db "?action=logout", 0

; Security HTTP headers
DEFSTR s_sec_h_xcto,            "X-Content-Type-Options: nosniff"
DEFSTR s_sec_h_xfo,             "X-Frame-Options: SAMEORIGIN"
DEFSTR s_sec_h_rp,              "Referrer-Policy: strict-origin-when-cross-origin"
DEFSTR s_sec_h_pp,              "Permissions-Policy: geolocation=(), microphone=(), camera=()"

; HTTP status headers & error responses
DEFSTR s_sec_h_403,             "Status: 403 Forbidden"
DEFSTR s_sec_h_404,             "Status: 404 Not Found"
DEFSTR s_sec_h_429,             "Status: 429 Too Many Requests"
DEFSTR s_sec_h_ct_txt,          "Content-Type: text/plain; charset=UTF-8"
DEFSTR s_sec_h_ct_html,         "Content-Type: text/html; charset=UTF-8"
s_sec_403_xmlrpc_body:          db "XML-RPC services are disabled on this site.", 10, 0
s_sec_403_author_body:          db "Author enumeration is disabled on this site.", 10, 0
s_sec_404_body:                 db "<!DOCTYPE html><html><head><title>404 Not Found</title></head><body><h1>404 Not Found</h1><p>The requested URL was not found on this server.</p></body></html>", 10, 0
s_sec_generic_err:              db "<strong>ERROR</strong>: Invalid login credentials.", 0
s_sec_lockout_err_1:            db "<strong>ERROR</strong>: Too many failed login attempts. Try again in ", 0
s_sec_lockout_err_2:            db " minute(s).", 0
s_sec_no_perm:                  db "You do not have sufficient permissions to manage security settings.", 0

; Event kinds & details
s_sec_ev_login_fail:            db "login_fail", 0
s_sec_ev_lockout:               db "lockout", 0
s_sec_ev_xmlrpc:                db "xmlrpc_block", 0
s_sec_ev_author:                db "author_enum", 0
s_sec_ev_hidden:                db "login_hidden", 0
s_sec_det_fail:                 db "Invalid credentials", 0
s_sec_det_lock:                 db "IP locked out after max failed attempts", 0
s_sec_det_xmlrpc:               db "Blocked /xmlrpc.php request", 0
s_sec_det_author:               db "Blocked unauthenticated author probe", 0
s_sec_det_hidden:               db "Blocked hidden login/admin probe", 0
s_sec_dash:                     db "-", 0
s_sec_local_ip:                 db "127.0.0.1", 0
s_sec_dt_fmt:                   db "Y-m-d H:i:s", 0

; Slug validation error messages
s_sec_err_short:                db "Custom login slug must be at least 3 characters long.", 0
s_sec_err_long:                 db "Custom login slug must be 64 characters or fewer.", 0
s_sec_err_slash:                db "Custom login slug must be a single path segment (no slashes).", 0
s_sec_err_chars:                db "Custom login slug may only contain lowercase letters, numbers, hyphens (-), and underscores (_).", 0
s_sec_err_reserved:             db "That slug is a reserved WPASM path. Choose a different login slug.", 0

; Reserved WPASM paths (cannot be used as custom login slug)
rsv_0:  db "admin", 0
rsv_1:  db "author", 0
rsv_2:  db "category", 0
rsv_3:  db "comments", 0
rsv_4:  db "dashboard", 0
rsv_5:  db "embed", 0
rsv_6:  db "feed", 0
rsv_7:  db "healthz", 0
rsv_8:  db "index", 0
rsv_9:  db "index.php", 0
rsv_10: db "login", 0
rsv_11: db "login.php", 0
rsv_12: db "page", 0
rsv_13: db "robots.txt", 0
rsv_14: db "search", 0
rsv_15: db "security.php", 0
rsv_16: db "sitemap.xml", 0
rsv_17: db "tag", 0
rsv_18: db "wp-admin", 0
rsv_19: db "wp-comments-post.php", 0
rsv_20: db "wp-config.php", 0
rsv_21: db "wp-content", 0
rsv_22: db "wp-includes", 0
rsv_23: db "wp-login", 0
rsv_24: db "wp-login.php", 0
rsv_25: db "wp-register.php", 0
rsv_26: db "wp-rss2.php", 0
rsv_27: db "wp-atom.php", 0
rsv_28: db "wp-feed.php", 0
rsv_29: db "xmlrpc", 0
rsv_30: db "xmlrpc.php", 0
align 8
reserved_slugs:
    dq rsv_0, rsv_1, rsv_2, rsv_3, rsv_4, rsv_5, rsv_6, rsv_7
    dq rsv_8, rsv_9, rsv_10, rsv_11, rsv_12, rsv_13, rsv_14, rsv_15
    dq rsv_16, rsv_17, rsv_18, rsv_19, rsv_20, rsv_21, rsv_22, rsv_23
    dq rsv_24, rsv_25, rsv_26, rsv_27, rsv_28, rsv_29, rsv_30, 0

; Cookie prefix for checking auth on author enum probe
s_sec_ck_user_pfx:              db "wordpressuser_", 0
s_sec_ck_pass_pfx:              db "wordpresspass_", 0

; ---- Admin UI HTML fragments (WPASM 1.5.2 native look + clean cards) ----
h_sec_style:
    db '<style type="text/css">', 10
    db '.wpasm-sec-cards{display:flex;flex-wrap:wrap;gap:10px;margin:12px 0 18px 0;}', 10
    db '.wpasm-sec-card{flex:1 1 180px;background:#f7faff;border:1px solid #c5d9e8;padding:10px 12px;}', 10
    db '.wpasm-sec-card-lbl{font-size:10px;text-transform:uppercase;color:#555;letter-spacing:0.5px;}', 10
    db '.wpasm-sec-card-val{font-size:15px;font-weight:bold;color:#14568a;margin-top:4px;word-break:break-all;}', 10
    db '.wpasm-sec-ok{color:#1b6e2d;} .wpasm-sec-warn{color:#9a2b2b;}', 10
    db '.wpasm-sec-err{background:#ffebe8;border:1px solid #c00;padding:8px 12px;margin:10px 0;}', 10
    db '.wpasm-sec-tbl{width:100%;border-collapse:collapse;margin:8px 0 16px 0;}', 10
    db '.wpasm-sec-tbl th,.wpasm-sec-tbl td{text-align:left;padding:6px 8px;border-bottom:1px solid #ddd;font-size:12px;}', 10
    db '.wpasm-sec-tbl th{background:#eef4fa;color:#222;}', 10
    db '.wpasm-sec-badge{display:inline-block;padding:1px 6px;font-size:11px;font-family:monospace;background:#e8eff7;border:1px solid #b8cde0;}', 10
    db '</style>', 10, 0

h_sec_notice_o:  db '<div class="updated"><p><strong>', 0
h_sec_notice_c:  db '</strong></p></div>', 10, 0
h_sec_err_o:     db '<div class="wpasm-sec-err"><p><strong>', 0
h_sec_err_c:     db '</strong></p></div>', 10, 0

h_sec_wrap_o:
    db '<div class="wrap">', 10
    db '<h2>WPASM Security</h2>', 10
    db '<p>Native x86-64 assembly hardening: custom login URL, XML-RPC kill-switch, cross-worker brute-force lockouts, author enumeration blocking, and HTTP security headers.</p>', 10
    db '<div class="wpasm-sec-cards">', 10
    db '<div class="wpasm-sec-card"><div class="wpasm-sec-card-lbl">Login Endpoint</div><div class="wpasm-sec-card-val"><code>', 0
h_sec_card_2:
    db '</code></div></div>', 10
    db '<div class="wpasm-sec-card"><div class="wpasm-sec-card-lbl">XML-RPC</div><div class="wpasm-sec-card-val">', 0
h_sec_card_3:
    db '</div></div>', 10
    db '<div class="wpasm-sec-card"><div class="wpasm-sec-card-lbl">Brute-Force Limiter</div><div class="wpasm-sec-card-val">', 0
h_sec_card_4:
    db '</div></div>', 10
    db '<div class="wpasm-sec-card"><div class="wpasm-sec-card-lbl">Active IP Lockouts</div><div class="wpasm-sec-card-val">', 0
h_sec_cards_c:
    db '</div></div>', 10, '</div>', 10, 0

h_sec_st_blocked:  db '<span class="wpasm-sec-ok">Disabled (403)</span>', 0
h_sec_st_open:     db '<span class="wpasm-sec-warn">Enabled</span>', 0
h_sec_st_on:       db '<span class="wpasm-sec-ok">Active</span>', 0
h_sec_st_off:      db '<span class="wpasm-sec-warn">Off</span>', 0

h_sec_form_1:
    db '<form method="post" action="security.php">', 10
    db '<input type="hidden" name="wpasm_sec_action" value="save_settings" />', 10
    db '<fieldset class="options"><legend>Access &amp; Hardening Settings</legend>', 10
    db '<table width="100%" cellspacing="2" cellpadding="5" class="editform">', 10
    db '<tr valign="top"><th width="30%" scope="row"><label for="custom_login_slug">Custom Login URL Slug:</label></th><td><code>', 0
h_sec_form_2:
    db '/</code><input type="text" name="custom_login_slug" id="custom_login_slug" value="', 0
h_sec_form_3:
    db '" size="24" /><br /><small>Leave blank to keep <code>/wp-login.php</code>. When set (3–64 chars, <code>a-z0-9_-</code>), <code>/wp-login.php</code>, <code>/login</code>, and unauthenticated <code>/wp-admin</code> return <strong>404 Not Found</strong>.</small></td></tr>', 10
    db '<tr valign="top"><th scope="row">Protections:</th><td>', 10
    db '<label><input type="checkbox" name="disable_xmlrpc" value="1"', 0
h_sec_chk_xmlrpc:
    db ' /> Disable <code>/xmlrpc.php</code> (returns 403 Forbidden)</label><br />', 10
    db '<label><input type="checkbox" name="block_author_enum" value="1"', 0
h_sec_chk_author:
    db ' /> Block unauthenticated <code>/?author=N</code> user enumeration probes (403 Forbidden)</label><br />', 10
    db '<label><input type="checkbox" name="generic_login_errors" value="1"', 0
h_sec_chk_gen:
    db ' /> Return generic login error messages (hide whether username exists)</label><br />', 10
    db '<label><input type="checkbox" name="security_headers" value="1"', 0
h_sec_chk_hdr:
    db ' /> Send HTTP security headers (<code>X-Content-Type-Options</code>, <code>X-Frame-Options</code>, <code>Referrer-Policy</code>, <code>Permissions-Policy</code>)</label><br />', 10
    db '<label><input type="checkbox" name="rate_limit_enabled" value="1"', 0
h_sec_chk_rl:
    db ' /> Enable IP-based login brute-force rate limiting &amp; lockouts</label>', 10
    db '</td></tr>', 10
    db '<tr valign="top"><th scope="row"><label for="max_login_attempts">Max Failed Attempts:</label></th><td><input type="text" name="max_login_attempts" id="max_login_attempts" value="', 0
h_sec_form_win:
    db '" size="5" /> failed logins (1–100)</td></tr>', 10
    db '<tr valign="top"><th scope="row"><label for="attempt_window_mins">Observation Window:</label></th><td><input type="text" name="attempt_window_mins" id="attempt_window_mins" value="', 0
h_sec_form_lock:
    db '" size="5" /> minutes (1–1440)</td></tr>', 10
    db '<tr valign="top"><th scope="row"><label for="lockout_duration_mins">Lockout Duration:</label></th><td><input type="text" name="lockout_duration_mins" id="lockout_duration_mins" value="', 0
h_sec_form_end:
    db '" size="5" /> minutes (1–10080)</td></tr>', 10
    db '</table>', 10
    db '<p class="submit"><input type="submit" name="Submit" value="Save Security Settings &raquo;" /></p>', 10
    db '</fieldset></form>', 10, 0

h_sec_checked:     db ' checked="checked"', 0

h_sec_lock_hdr:
    db '<h3>Active IP Lockouts</h3>', 10, 0
h_sec_no_locks:
    db '<p>No IP addresses are currently locked out.</p>', 10, 0
h_sec_lock_tbl_o:
    db '<form method="post" action="security.php" style="margin-bottom:8px;"><input type="hidden" name="wpasm_sec_action" value="clear_lockouts" /><input type="submit" value="Clear All Lockouts" /></form>', 10
    db '<table class="wpasm-sec-tbl"><thead><tr><th>IP Address</th><th>Last Username</th><th>Attempts</th><th>Remaining</th><th>Action</th></tr></thead><tbody>', 10, 0
h_sec_tr_o:        db '<tr><td><code>', 0
h_sec_td_code_c:   db '</code></td><td>', 0
h_sec_td_m:        db '</td><td>', 0
h_sec_td_mins:     db ' min</td><td><form method="post" action="security.php" style="display:inline;"><input type="hidden" name="wpasm_sec_action" value="unlock_ip" /><input type="hidden" name="ip" value="', 0
h_sec_td_unlock_c: db '" /><input type="submit" value="Unlock" /></form></td></tr>', 10, 0
h_sec_tbl_c:       db '</tbody></table>', 10, 0

h_sec_evt_hdr:
    db '<h3>Recent Security Events</h3>', 10, 0
h_sec_no_evts:
    db '<p>No security events recorded yet.</p>', 10, 0
h_sec_evt_tbl_o:
    db '<form method="post" action="security.php" style="margin-bottom:8px;"><input type="hidden" name="wpasm_sec_action" value="clear_events" /><input type="submit" value="Clear Event Log" /></form>', 10
    db '<table class="wpasm-sec-tbl"><thead><tr><th>Time (UTC)</th><th>Event</th><th>IP Address</th><th>User</th><th>Detail</th></tr></thead><tbody>', 10, 0
h_sec_evt_r1:      db '<tr><td><code>', 0
h_sec_evt_r2:      db '</code></td><td><span class="wpasm-sec-badge">', 0
h_sec_evt_r3:      db '</span></td><td><code>', 0
h_sec_evt_r4:      db '</code></td><td>', 0
h_sec_evt_r5:      db '</td><td>', 0
h_sec_evt_r6:      db '</td></tr>', 10, 0
h_sec_wrap_c:      db '</div>', 10, 0

section .bss
alignb 8
global g_sec_shm
g_sec_shm:                  resq 1      ; 64 KiB MAP_SHARED pointer (allocated before fork)

; Per-request loaded policy (reset/reloaded at wp_settings_boot)
g_sec_loaded:               resq 1      ; 1 once loaded for current request
g_sec_active:               resq 1      ; 1 if wpasm-security/wpasm-security.php is active
g_sec_slug_len:             resq 1
g_sec_slug_buf:             resb 72     ; NUL-terminated active custom login slug
alignb 8
g_sec_disable_xmlrpc:       resq 1
g_sec_block_author:         resq 1
g_sec_generic_errors:       resq 1
g_sec_security_headers:     resq 1
g_sec_rate_limit:           resq 1
g_sec_max_attempts:         resq 1
g_sec_window_mins:          resq 1
g_sec_lockout_mins:         resq 1
g_sec_via_custom_slug:      resq 1      ; 1 if current request entered via /<custom_login_slug>
g_sec_hdrs_emitted:         resq 1      ; 1 once security headers emitted for current request

section .text

; ============================================================================
; Internal: _sec_lock / _sec_unlock — atomic spinlock on g_sec_shm
; ============================================================================
_sec_lock:
    mov rdx, [g_sec_shm]
    test rdx, rdx
    jz .done
.spin:
    mov eax, 1
    xchg [rdx + SEC_HDR_LOCK], rax
    test rax, rax
    jz .done
    pause
    jmp .spin
.done:
    ret

_sec_unlock:
    mov rdx, [g_sec_shm]
    test rdx, rdx
    jz .done
    mov qword [rdx + SEC_HDR_LOCK], 0
.done:
    ret

; Internal: _sec_copy_cstr(dst=rdi, src_ptr=rsi, src_len=rdx, max_cap=rcx)
; Copies min(src_len, max_cap-1) bytes and NUL-terminates dst.
_sec_copy_cstr:
    test rcx, rcx
    jz .done
    dec rcx
    cmp rdx, rcx
    jbe .len_ok
    mov rdx, rcx
.len_ok:
    xor eax, eax
.lp:
    cmp rax, rdx
    jae .term
    mov r8b, [rsi + rax]
    mov [rdi + rax], r8b
    inc rax
    jmp .lp
.term:
    mov byte [rdi + rax], 0
.done:
    ret

; Internal: _sec_cstr_eq(a=rdi, b=rsi) -> 1 if equal, 0 else
_sec_cstr_eq:
.lp:
    mov al, [rdi]
    mov dl, [rsi]
    cmp al, dl
    jne .no
    test al, al
    jz .yes
    inc rdi
    inc rsi
    jmp .lp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; Internal: _sec_cstr_len(s=rdi) -> length in rax
_sec_cstr_len:
    xor eax, eax
.lp:
    cmp byte [rdi + rax], 0
    je .done
    inc rax
    jmp .lp
.done:
    ret

; Internal: _sec_set_defaults()
_sec_set_defaults:
    mov qword [g_sec_slug_len], 0
    mov byte [g_sec_slug_buf], 0
    mov qword [g_sec_disable_xmlrpc], 1
    mov qword [g_sec_block_author], 1
    mov qword [g_sec_generic_errors], 1
    mov qword [g_sec_security_headers], 1
    mov qword [g_sec_rate_limit], 1
    mov qword [g_sec_max_attempts], 5
    mov qword [g_sec_window_mins], 15
    mov qword [g_sec_lockout_mins], 30
    ret

; Internal: _sec_clamp(val=rdi, min=rsi, max=rdx) -> rax
_sec_clamp:
    mov rax, rdi
    cmp rax, rsi
    jge .chk_max
    mov rax, rsi
.chk_max:
    cmp rax, rdx
    jle .ok
    mov rax, rdx
.ok:
    ret

; Internal: _sec_get_client_ip() -> Str* (never NULL; defaults to "127.0.0.1")
_sec_get_client_ip:
    push rbx
    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .fallback
    lea rsi, [k_sec_raddr]
    call arr_get_cstr
    test rax, rax
    jz .fallback
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .fallback
    cmp qword [rax + STR_LEN], 0
    je .fallback
    pop rbx
    ret
.fallback:
    lea rdi, [s_sec_local_ip]
    call str_from_cstr
    pop rbx
    ret

; ============================================================================
; wpasm_sec_shm_init(void) — called once in main.asm BEFORE fork()
; Allocates 64 KiB MAP_SHARED | MAP_ANONYMOUS region for cross-worker lockouts.
; ============================================================================
global wpasm_sec_shm_init
wpasm_sec_shm_init:
    cmp qword [g_sec_shm], 0
    jne .already
    xor edi, edi
    mov rsi, SEC_SHM_SIZE
    mov edx, 3                  ; PROT_READ | PROT_WRITE
    mov ecx, 0x21               ; MAP_SHARED | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    call sys_mmap
    cmp rax, -4096
    ja .fail
    mov [g_sec_shm], rax
.already:
    xor eax, eax
    ret
.fail:
    mov rax, -1
    ret

; ============================================================================
; wpasm_sec_reset_request(void) — called on every new request (wp_state_reset)
; ============================================================================
global wpasm_sec_reset_request
wpasm_sec_reset_request:
    mov qword [g_sec_loaded], 0
    mov qword [g_sec_active], 0
    mov qword [g_sec_via_custom_slug], 0
    mov qword [g_sec_hdrs_emitted], 0
    call _sec_set_defaults
    ret

; ============================================================================
; wpasm_sec_is_nocache_key(const uint8_t *key, uint64_t klen) -> 1 if uncacheable
; Called from turbo_can_cache() without hitting MySQL.
; Rejects caching if key contains "/<active_custom_slug>" or "/login".
; ============================================================================
global wpasm_sec_is_nocache_key
wpasm_sec_is_nocache_key:
    mov rax, [g_sec_shm]
    test rax, rax
    jz .allow
    cmp qword [rax + SEC_HDR_ACTIVE], 0
    je .allow
    mov rcx, [rax + SEC_HDR_SLUG_LEN]
    test rcx, rcx
    jz .allow
    ; Check if key contains "/" + slug (klen >= rcx + 1)
    lea r8, [rcx + 1]
    cmp rsi, r8
    jb .allow
    push rbx
    push r12
    mov r12, rax
    add r12, SEC_HDR_SLUG_BUF   ; slug bytes
    mov r9, rsi
    sub r9, r8                  ; max start pos
    xor ebx, ebx
.scan:
    cmp rbx, r9
    ja .scan_done
    cmp byte [rdi + rbx], '/'
    jne .next_pos
    ; Compare rcx bytes starting at rdi + rbx + 1
    lea r11, [rdi + rbx + 1]
    xor r10d, r10d
.cmp_lp:
    cmp r10, rcx
    jae .matched
    mov al, [r11 + r10]
    cmp al, [r12 + r10]
    jne .next_pos
    inc r10
    jmp .cmp_lp
.matched:
    ; Boundary check: next char must be end, '/', '?', or '|' (turbo key delimiter)
    lea r11, [rbx + 1]
    add r11, rcx
    cmp r11, rsi
    je .reject
    mov al, [rdi + r11]
    cmp al, '/'
    je .reject
    cmp al, '?'
    je .reject
    cmp al, '|'
    je .reject
    cmp al, ' '
    je .reject
.next_pos:
    inc rbx
    jmp .scan
.scan_done:
    pop r12
    pop rbx
.allow:
    xor eax, eax
    ret
.reject:
    pop r12
    pop rbx
    mov eax, 1
    ret

; ============================================================================
; Internal: _sec_check_plugin_active() -> 1 if wpasm-security/wpasm-security.php
; is listed in wp_options.active_plugins, else 0.
; ============================================================================
_sec_check_plugin_active:
    push rbx
    push r12
    sub rsp, 8
    lea rdi, [s_sec_opt_active]
    call get_option_zval
    test rax, rax
    jz .no
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .no
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, rbx
    call arr_iter_reset
.lp:
    mov rdi, rbx
    call arr_iter_next
    test rax, rax
    jz .no
    mov rdi, [rax + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    lea rsi, [s_sec_plugin_file]
    call str_eq
    test rax, rax
    jnz .yes
    jmp .lp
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

; ============================================================================
; Internal: _sec_parse_int_bytes(ptr=rdi, len=rsi) -> int64_t
; ============================================================================
_sec_parse_int_bytes:
    xor eax, eax
    xor ecx, ecx
.lp:
    cmp rcx, rsi
    jae .done
    movzx edx, byte [rdi + rcx]
    cmp dl, '0'
    jb .done
    cmp dl, '9'
    ja .done
    sub dl, '0'
    imul rax, rax, 10
    add rax, rdx
    inc rcx
    jmp .lp
.done:
    ret

; ============================================================================
; Internal: _sec_apply_kv(key_ptr=rdi, key_len=rsi, val_ptr=rdx, val_len=rcx)
; ============================================================================
_sec_apply_kv:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi                ; kptr
    mov r13, rsi                ; klen
    mov r14, rdx                ; vptr
    mov rbx, rcx                ; vlen

    ; Helper macro to match literal key
%macro MATCH_KEY 2
    lea rdi, [%1]
    call _sec_cstr_len
    cmp rax, r13
    jne %%skip
    xor ecx, ecx
%%cmp:
    cmp rcx, r13
    jae %2
    mov al, [r12 + rcx]
    cmp al, [rdi + rcx]
    jne %%skip
    inc rcx
    jmp %%cmp
%%skip:
%endmacro

    MATCH_KEY k_sec_slug, .set_slug
    MATCH_KEY k_sec_xmlrpc, .set_xmlrpc
    MATCH_KEY k_sec_author, .set_author
    MATCH_KEY k_sec_generic, .set_generic
    MATCH_KEY k_sec_headers, .set_headers
    MATCH_KEY k_sec_rl, .set_rl
    MATCH_KEY k_sec_max_att, .set_max_att
    MATCH_KEY k_sec_win_m, .set_win_m
    MATCH_KEY k_sec_lock_m, .set_lock_m
    jmp .done

.set_slug:
    cmp rbx, 64
    jbe .sl_ok
    mov rbx, 64
.sl_ok:
    mov [g_sec_slug_len], rbx
    lea rdi, [g_sec_slug_buf]
    mov rsi, r14
    mov rdx, rbx
    mov ecx, 72
    call _sec_copy_cstr
    jmp .done
.set_xmlrpc:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_sec_disable_xmlrpc], rax
    jmp .done
.set_author:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_sec_block_author], rax
    jmp .done
.set_generic:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_sec_generic_errors], rax
    jmp .done
.set_headers:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_sec_security_headers], rax
    jmp .done
.set_rl:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    test rax, rax
    setnz al
    movzx eax, al
    mov [g_sec_rate_limit], rax
    jmp .done
.set_max_att:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    mov rdi, rax
    mov esi, 1
    mov edx, 100
    call _sec_clamp
    mov [g_sec_max_attempts], rax
    jmp .done
.set_win_m:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    mov rdi, rax
    mov esi, 1
    mov edx, 1440
    call _sec_clamp
    mov [g_sec_window_mins], rax
    jmp .done
.set_lock_m:
    mov rdi, r14
    mov rsi, rbx
    call _sec_parse_int_bytes
    mov rdi, rax
    mov esi, 1
    mov edx, 10080
    call _sec_clamp
    mov [g_sec_lockout_mins], rax

.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _sec_sync_shm_header() — updates active flag & slug in MAP_SHARED
; ============================================================================
_sec_sync_shm_header:
    push rbx
    mov rbx, [g_sec_shm]
    test rbx, rbx
    jz .done
    call _sec_lock
    mov rax, [g_sec_active]
    mov [rbx + SEC_HDR_ACTIVE], rax
    test rax, rax
    jz .clr_slug
    mov rdx, [g_sec_slug_len]
    mov [rbx + SEC_HDR_SLUG_LEN], rdx
    lea rdi, [rbx + SEC_HDR_SLUG_BUF]
    lea rsi, [g_sec_slug_buf]
    mov ecx, 72
    call _sec_copy_cstr
    jmp .unlk
.clr_slug:
    mov qword [rbx + SEC_HDR_SLUG_LEN], 0
    mov byte [rbx + SEC_HDR_SLUG_BUF], 0
.unlk:
    call _sec_unlock
.done:
    pop rbx
    ret

; ============================================================================
; wpasm_sec_boot_request(void) — called at end of wp_settings_boot
; Loads active status + settings from wp_options & emits HTTP security headers.
; ============================================================================
global wpasm_sec_boot_request
wpasm_sec_boot_request:
    cmp qword [g_sec_loaded], 0
    jne .already
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov qword [g_sec_loaded], 1
    call _sec_set_defaults
    call _sec_check_plugin_active
    mov [g_sec_active], rax
    test rax, rax
    jz .sync_only

    ; Load wpasm_security_settings option (key=val\n)
    lea rdi, [s_sec_opt_settings]
    call get_option_zval
    test rax, rax
    jz .sync_and_hdr
    mov rdi, rax
    call zval_to_str
    test rax, rax
    jz .sync_and_hdr
    mov r12, [rax + STR_PTR]
    mov r13, [rax + STR_LEN]
    xor r14d, r14d              ; offset
.line_lp:
    cmp r14, r13
    jae .sync_and_hdr
    ; Find end of line ('\n' or end)
    mov r15, r14
.find_nl:
    cmp r15, r13
    jae .have_line
    cmp byte [r12 + r15], 10
    je .have_line
    inc r15
    jmp .find_nl
.have_line:
    ; Strip optional '\r'
    mov rbx, r15
    cmp rbx, r14
    jbe .next_line
    cmp byte [r12 + rbx - 1], 13
    jne .find_eq
    dec rbx
.find_eq:
    ; Find '=' in [r14..rbx)
    mov rcx, r14
.eq_lp:
    cmp rcx, rbx
    jae .next_line
    cmp byte [r12 + rcx], '='
    je .got_eq
    inc rcx
    jmp .eq_lp
.got_eq:
    lea rdi, [r12 + r14]        ; key_ptr
    mov rsi, rcx
    sub rsi, r14                ; key_len
    lea rdx, [r12 + rcx + 1]    ; val_ptr
    mov rcx, rbx
    sub rcx, rdx
    add rcx, r12                ; val_len = rbx - (eq_idx + 1)
    call _sec_apply_kv
.next_line:
    lea r14, [r15 + 1]
    jmp .line_lp

.sync_and_hdr:
    call _sec_sync_shm_header
    call wpasm_sec_emit_headers
    jmp .out
.sync_only:
    call _sec_sync_shm_header
.out:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.already:
    ret

; ============================================================================
; wpasm_sec_is_active(void) -> 1 if active, 0 else
; ============================================================================
global wpasm_sec_is_active
wpasm_sec_is_active:
    cmp qword [g_sec_loaded], 0
    jne .ret_val
    call wpasm_sec_boot_request
.ret_val:
    mov rax, [g_sec_active]
    ret

; ============================================================================
; wpasm_sec_emit_headers(void) — sends 4 security headers if active & enabled
; ============================================================================
global wpasm_sec_emit_headers
wpasm_sec_emit_headers:
    cmp qword [g_sec_active], 0
    je .done
    cmp qword [g_sec_security_headers], 0
    je .done
    cmp qword [g_sec_hdrs_emitted], 0
    jne .done
    sub rsp, 8
    mov qword [g_sec_hdrs_emitted], 1

    lea rdi, [s_sec_h_xcto]
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_sec_h_xfo]
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_sec_h_rp]
    mov rsi, 1
    xor edx, edx
    call http_header

    lea rdi, [s_sec_h_pp]
    mov rsi, 1
    xor edx, edx
    call http_header

    add rsp, 8
.done:
    ret

; ============================================================================
; wpasm_sec_record_event(const char *kind, const char *user, const char *detail)
; Records an event in the 64-entry shared-memory ring buffer.
; ============================================================================
_sec_record_event:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; kind
    mov r13, rsi                ; user (may be NULL)
    mov r14, rdx                ; detail

    mov rbx, [g_sec_shm]
    test rbx, rbx
    jz .done

    call _sec_get_client_ip
    mov r15, rax                ; IP Str*
    call rt_time
    push rax                    ; save timestamp on stack

    call _sec_lock
    mov rcx, [rbx + SEC_HDR_EVT_HEAD]
    mov rax, rcx
    and eax, (SEC_MAX_EVENTS - 1)
    imul rax, rax, SEC_EVT_SIZE
    lea r9, [rbx + SEC_EVTS_OFF + rax]

    ; Advance head & count
    inc rcx
    mov [rbx + SEC_HDR_EVT_HEAD], rcx
    cmp qword [rbx + SEC_HDR_EVT_COUNT], SEC_MAX_EVENTS
    jae .cnt_full
    inc qword [rbx + SEC_HDR_EVT_COUNT]
.cnt_full:
    pop rax                     ; timestamp
    mov [r9 + SEC_EVT_TS], rax

    push r9
    lea rdi, [r9 + SEC_EVT_IP]
    mov rsi, [r15 + STR_PTR]
    mov rdx, [r15 + STR_LEN]
    mov ecx, 48
    call _sec_copy_cstr
    pop r9

    push r9
    test r13, r13
    jnz .have_u
    lea r13, [s_sec_dash]
.have_u:
    mov rdi, r13
    call _sec_cstr_len
    mov rdx, rax
    mov r9, [rsp]
    lea rdi, [r9 + SEC_EVT_USER]
    mov rsi, r13
    mov ecx, 32
    call _sec_copy_cstr

    mov rdi, r12
    call _sec_cstr_len
    mov rdx, rax
    mov r9, [rsp]
    lea rdi, [r9 + SEC_EVT_KIND]
    mov rsi, r12
    mov ecx, 16
    call _sec_copy_cstr

    mov rdi, r14
    call _sec_cstr_len
    mov rdx, rax
    pop r9
    lea rdi, [r9 + SEC_EVT_DETAIL]
    mov rsi, r14
    mov ecx, 56
    call _sec_copy_cstr

    call _sec_unlock
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _sec_emit_404_and_die() / _sec_emit_403_and_die(body_cstr=rdi)
; ============================================================================
_sec_emit_404_and_die:
    sub rsp, 8
    lea rdi, [s_sec_h_404]
    mov rsi, 1
    mov edx, 404
    call http_header
    lea rdi, [s_sec_h_ct_html]
    mov rsi, 1
    xor edx, edx
    call http_header
    lea rdi, [s_sec_404_body]
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

_sec_emit_403_and_die:
    push rbx
    mov rbx, rdi
    lea rdi, [s_sec_h_403]
    mov rsi, 1
    mov edx, 403
    call http_header
    lea rdi, [s_sec_h_ct_txt]
    mov rsi, 1
    xor edx, edx
    call http_header
    mov rdi, rbx
    call http_echo_cstr
    xor edi, edi
    call wp_die_abort

; ============================================================================
; wpasm_sec_block_xmlrpc(void) -> returns 0 if allowed; aborts with 403 if blocked
; Called at top of wp_xmlrpc_handler right after wp_settings_boot.
; ============================================================================
global wpasm_sec_block_xmlrpc
wpasm_sec_block_xmlrpc:
    cmp qword [g_sec_active], 0
    je .allow
    cmp qword [g_sec_disable_xmlrpc], 0
    je .allow
    sub rsp, 8
    lea rdi, [s_sec_ev_xmlrpc]
    xor esi, esi
    lea rdx, [s_sec_det_xmlrpc]
    call _sec_record_event
    lea rdi, [s_sec_403_xmlrpc_body]
    call _sec_emit_403_and_die
.allow:
    xor eax, eax
    ret

; ============================================================================
; wpasm_sec_block_default_login(void)
; Called at top of wp_login_handler right after wp_settings_boot.
; If custom_login_slug is active and request did NOT arrive via custom slug,
; emits 404 Not Found and aborts!
; ============================================================================
global wpasm_sec_block_default_login
wpasm_sec_block_default_login:
    cmp qword [g_sec_active], 0
    je .allow
    cmp qword [g_sec_slug_len], 0
    je .allow
    cmp qword [g_sec_via_custom_slug], 0
    jne .allow
    sub rsp, 8
    lea rdi, [s_sec_ev_hidden]
    xor esi, esi
    lea rdx, [s_sec_det_hidden]
    call _sec_record_event
    call _sec_emit_404_and_die
.allow:
    xor eax, eax
    ret

; ============================================================================
; wpasm_sec_hide_admin_redirect(void) -> 0 to proceed with normal 302 redirect;
; aborts with 404 if active & custom_login_slug is set (hides /wp-admin).
; ============================================================================
global wpasm_sec_hide_admin_redirect
wpasm_sec_hide_admin_redirect:
    cmp qword [g_sec_active], 0
    je .allow
    cmp qword [g_sec_slug_len], 0
    je .allow
    sub rsp, 8
    lea rdi, [s_sec_ev_hidden]
    xor esi, esi
    lea rdx, [s_sec_det_hidden]
    call _sec_record_event
    call _sec_emit_404_and_die
.allow:
    xor eax, eax
    ret

; ============================================================================
; wpasm_sec_check_front_request(void) -> 0 continue normal front page;
; returns 1 if handled (e.g. routed to wp_login_handler via custom slug);
; or aborts with 403/404 if blocked.
; Called in wp_blog_header right after wp_settings_boot!
; ============================================================================
extern wp_login_handler
global wpasm_sec_check_front_request
wpasm_sec_check_front_request:
    cmp qword [g_sec_active], 0
    je .cont
    push rbx
    push r12
    push r13

    ; Fetch REQUEST_URI path (strip ?query)
    mov rdi, [g_SERVER]
    test rdi, rdi
    jz .chk_author
    lea rsi, [k_sec_req_uri]
    call arr_get_cstr
    test rax, rax
    jz .chk_author
    mov rdi, rax
    call zval_to_str
    mov r12, [rax + STR_PTR]
    mov r13, [rax + STR_LEN]
    ; Trim ?query
    xor ecx, ecx
.qscan:
    cmp rcx, r13
    jae .qdone
    cmp byte [r12 + rcx], '?'
    je .qcut
    inc rcx
    jmp .qscan
.qcut:
    mov r13, rcx
.qdone:
    ; Strip trailing '/' if len > 1
    cmp r13, 1
    jbe .chk_slug
    cmp byte [r12 + r13 - 1], '/'
    jne .chk_slug
    dec r13

.chk_slug:
    mov rbx, [g_sec_slug_len]
    test rbx, rbx
    jz .chk_author

    ; Check if path == "/<custom_login_slug>"
    lea rax, [rbx + 1]
    cmp r13, rax
    jne .chk_login_alias
    cmp byte [r12], '/'
    jne .chk_login_alias
    xor ecx, ecx
    lea rdx, [g_sec_slug_buf]
.scmp:
    cmp rcx, rbx
    jae .matched_slug
    mov al, [r12 + 1 + rcx]
    cmp al, [rdx + rcx]
    jne .chk_login_alias
    inc rcx
    jmp .scmp

.matched_slug:
    mov qword [g_sec_via_custom_slug], 1
    call wp_login_handler
    mov eax, 1
    pop r13
    pop r12
    pop rbx
    ret

.chk_login_alias:
    ; Block /login when custom login slug is set
    cmp r13, 6
    jne .chk_author
    lea rdi, [s_sec_login_path]
    xor ecx, ecx
.lcmp:
    cmp rcx, 6
    jae .hide_login
    mov al, [r12 + rcx]
    cmp al, [rdi + rcx]
    jne .chk_author
    inc rcx
    jmp .lcmp
.hide_login:
    lea rdi, [s_sec_ev_hidden]
    xor esi, esi
    lea rdx, [s_sec_det_hidden]
    call _sec_record_event
    call _sec_emit_404_and_die

.chk_author:
    ; Block unauthenticated /?author=N or /?author_name=... probes
    cmp qword [g_sec_block_author], 0
    je .ret_cont
    mov rdi, [g_GET]
    test rdi, rdi
    jz .ret_cont
    lea rsi, [k_sec_get_author]
    call arr_get_cstr
    test rax, rax
    jnz .have_author_q
    mov rdi, [g_GET]
    lea rsi, [k_sec_get_author_name]
    call arr_get_cstr
    test rax, rax
    jz .ret_cont
.have_author_q:
    mov rdi, rax
    call zval_to_str
    cmp qword [rax + STR_LEN], 0
    je .ret_cont
    ; Allow if user has a valid login cookie
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .block_author
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jz .block_author
    lea rdi, [s_sec_ck_user_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_cookiehash]
    call str_concat
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .block_author
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    cmp qword [r12 + STR_LEN], 0
    je .block_author
    lea rdi, [s_sec_ck_pass_pfx]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [g_cookiehash]
    call str_concat
    mov rdi, [g_COOKIE]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .block_author
    mov rdi, rax
    call zval_to_str
    mov rdi, r12
    mov rsi, rax
    mov edx, 1
    call wp_login
    test rax, rax
    jnz .ret_cont
.block_author:
    lea rdi, [s_sec_ev_author]
    xor esi, esi
    lea rdx, [s_sec_det_author]
    call _sec_record_event
    lea rdi, [s_sec_403_author_body]
    call _sec_emit_403_and_die

.ret_cont:
    pop r13
    pop r12
    pop rbx
.cont:
    xor eax, eax
    ret

; ============================================================================
; wpasm_sec_get_login_path(void) -> Str* ("/<slug>" or "/wp-login.php")
; wpasm_sec_get_login_rel(void)  -> Str* ("/<slug>" or "wp-login.php")
; ============================================================================
global wpasm_sec_get_login_path
wpasm_sec_get_login_path:
    cmp qword [g_sec_active], 0
    je .def
    cmp qword [g_sec_slug_len], 0
    je .def
    sub rsp, 8
    lea rdi, [s_sec_slash]
    call str_from_cstr
    push rax
    lea rdi, [g_sec_slug_buf]
    mov rsi, [g_sec_slug_len]
    call str_new
    pop rdi
    mov rsi, rax
    call str_concat
    add rsp, 8
    ret
.def:
    lea rax, [s_sec_def_login_abs]
    ret

global wpasm_sec_get_login_rel
wpasm_sec_get_login_rel:
    cmp qword [g_sec_active], 0
    je .def
    cmp qword [g_sec_slug_len], 0
    je .def
    jmp wpasm_sec_get_login_path
.def:
    lea rax, [s_sec_def_login_rel]
    ret

; ============================================================================
; Internal: _sec_find_or_alloc_ip(ip_cstr=rdi, now=rsi, create=edx) -> slot_ptr or NULL
; Caller MUST hold _sec_lock!
; ============================================================================
_sec_find_or_alloc_ip:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; ip_cstr
    mov r13, rsi                ; now
    mov r14d, edx               ; create
    mov rbx, [g_sec_shm]
    lea r15, [rbx + SEC_IPS_OFF]

    xor ecx, ecx
    xor r8d, r8d                ; free slot ptr
    xor r9d, r9d                ; oldest unlocked slot ptr
    mov r10, 0x7fffffffffffffff ; oldest ts
.scan:
    cmp ecx, SEC_MAX_IPS
    jae .not_found
    imul eax, ecx, SEC_IP_SLOT_SIZE
    lea rdx, [r15 + rax]
    cmp qword [rdx + SEC_IP_IN_USE], 0
    jne .used
    test r8, r8
    jnz .next
    mov r8, rdx
    jmp .next
.used:
    push rcx
    push rdx
    push r8
    push r9
    push r10
    lea rdi, [rdx + SEC_IP_STR]
    mov rsi, r12
    call _sec_cstr_eq
    pop r10
    pop r9
    pop r8
    pop rdx
    pop rcx
    test eax, eax
    jnz .found
    ; Track oldest evictable slot
    mov rax, [rdx + SEC_IP_LAST_TS]
    cmp rax, r10
    jge .next
    mov r10, rax
    mov r9, rdx
.next:
    inc ecx
    jmp .scan

.found:
    mov rax, rdx
    jmp .ret
.not_found:
    test r14d, r14d
    jz .ret_null
    mov rax, r8
    test rax, rax
    jnz .init_slot
    mov rax, r9
    test rax, rax
    jz .ret_null
.init_slot:
    push rax
    mov rdi, r12
    call _sec_cstr_len
    mov rdx, rax
    mov rdi, [rsp]
    lea rdi, [rdi + SEC_IP_STR]
    mov rsi, r12
    mov ecx, 48
    call _sec_copy_cstr
    pop rax
    mov byte [rax + SEC_IP_USER], 0
    mov qword [rax + SEC_IP_ATTEMPTS], 0
    mov [rax + SEC_IP_WIN_START], r13
    mov qword [rax + SEC_IP_LOCK_UNTIL], 0
    mov qword [rax + SEC_IP_IN_USE], 1
    mov [rax + SEC_IP_LAST_TS], r13
    jmp .ret
.ret_null:
    xor eax, eax
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _sec_set_lockout_error(uint64_t rem_mins)
; Sets HTTP 429 + g_error = "<strong>ERROR</strong>: Too many failed login attempts..."
; ============================================================================
_sec_set_lockout_error:
    push rbx
    sub rsp, BUF_SIZE + 8
    mov rbx, rdi
    cmp rbx, 1
    jae .m_ok
    mov ebx, 1
.m_ok:
    lea rdi, [s_sec_h_429]
    mov rsi, 1
    mov edx, 429
    call http_header

    lea rdi, [rsp]
    mov esi, 192
    call buf_init
    lea rdi, [rsp]
    lea rsi, [s_sec_lockout_err_1]
    call buf_append_cstr
    mov rdi, rbx
    call str_from_i64
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [s_sec_lockout_err_2]
    call buf_append_cstr
    lea rdi, [rsp]
    call buf_to_str
    mov [g_error], rax
    add rsp, BUF_SIZE + 8
    pop rbx
    ret

; ============================================================================
; wpasm_sec_check_lockout(void) -> remaining minutes (>0 if locked out), 0 if ok
; If locked out, also sets HTTP 429 and g_error.
; ============================================================================
global wpasm_sec_check_lockout
wpasm_sec_check_lockout:
    cmp qword [g_sec_active], 0
    je .ok
    cmp qword [g_sec_rate_limit], 0
    je .ok
    cmp qword [g_sec_shm], 0
    je .ok
    push rbx
    push r12
    sub rsp, 8

    call _sec_get_client_ip
    mov r12, rax
    call rt_time
    mov rbx, rax                ; now

    call _sec_lock
    mov rdi, [r12 + STR_PTR]
    mov rsi, rbx
    xor edx, edx                ; don't create
    call _sec_find_or_alloc_ip
    test rax, rax
    jz .unlock_ok
    mov rcx, [rax + SEC_IP_LOCK_UNTIL]
    cmp rcx, rbx
    jle .unlock_ok
    sub rcx, rbx                ; remaining secs
    add rcx, 59
    mov rax, rcx
    xor edx, edx
    mov r8d, 60
    div r8                      ; remaining mins (ceil)
    mov r12, rax
    call _sec_unlock

    mov rdi, r12
    call _sec_set_lockout_error
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

.unlock_ok:
    call _sec_unlock
    add rsp, 8
    pop r12
    pop rbx
.ok:
    xor eax, eax
    ret

; ============================================================================
; wpasm_sec_on_login_fail(Str *username)
; Records failed attempt, locks IP if threshold reached, sets generic/lockout error.
; ============================================================================
global wpasm_sec_on_login_fail
wpasm_sec_on_login_fail:
    cmp qword [g_sec_active], 0
    je .done
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; username Str*
    xor r15d, r15d              ; newly_locked_mins = 0

    ; Generic login error (may be superseded by lockout message below)
    cmp qword [g_sec_generic_errors], 0
    je .chk_rl
    lea rdi, [s_sec_generic_err]
    call str_from_cstr
    mov [g_error], rax

.chk_rl:
    cmp qword [g_sec_rate_limit], 0
    je .done_pop
    cmp qword [g_sec_shm], 0
    je .done_pop

    call _sec_get_client_ip
    mov r13, rax                ; IP Str*
    call rt_time
    mov r14, rax                ; now

    call _sec_lock
    mov rdi, [r13 + STR_PTR]
    mov rsi, r14
    mov edx, 1                  ; create
    call _sec_find_or_alloc_ip
    test rax, rax
    jz .unlk
    mov rbx, rax                ; slot

    ; Reset window if expired or previous lockout expired
    mov rax, [g_sec_window_mins]
    imul rax, rax, 60
    mov rcx, [rbx + SEC_IP_WIN_START]
    add rcx, rax
    cmp r14, rcx
    jg .reset_win
    mov rcx, [rbx + SEC_IP_LOCK_UNTIL]
    test rcx, rcx
    jz .inc_att
    cmp r14, rcx
    jle .inc_att
.reset_win:
    mov qword [rbx + SEC_IP_ATTEMPTS], 0
    mov [rbx + SEC_IP_WIN_START], r14
    mov qword [rbx + SEC_IP_LOCK_UNTIL], 0

.inc_att:
    inc qword [rbx + SEC_IP_ATTEMPTS]
    mov [rbx + SEC_IP_LAST_TS], r14
    ; Store attempted username
    test r12, r12
    jz .chk_thresh
    lea rdi, [rbx + SEC_IP_USER]
    mov rsi, [r12 + STR_PTR]
    mov rdx, [r12 + STR_LEN]
    mov ecx, 32
    call _sec_copy_cstr

.chk_thresh:
    mov rax, [rbx + SEC_IP_ATTEMPTS]
    cmp rax, [g_sec_max_attempts]
    jb .unlk
    mov r15, [g_sec_lockout_mins]
    mov rax, r15
    imul rax, rax, 60
    add rax, r14
    mov [rbx + SEC_IP_LOCK_UNTIL], rax
.unlk:
    call _sec_unlock

    ; Record event
    xor esi, esi
    test r12, r12
    jz .ev_go
    mov rsi, [r12 + STR_PTR]
.ev_go:
    test r15, r15
    jnz .ev_locked
    lea rdi, [s_sec_ev_login_fail]
    lea rdx, [s_sec_det_fail]
    call _sec_record_event
    jmp .done_pop
.ev_locked:
    lea rdi, [s_sec_ev_lockout]
    lea rdx, [s_sec_det_lock]
    call _sec_record_event
    mov rdi, r15
    call _sec_set_lockout_error

.done_pop:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.done:
    ret

; ============================================================================
; wpasm_sec_on_login_success(void) — clears failed attempts for client IP
; ============================================================================
global wpasm_sec_on_login_success
wpasm_sec_on_login_success:
    cmp qword [g_sec_active], 0
    je .done
    cmp qword [g_sec_shm], 0
    je .done
    push rbx
    call _sec_get_client_ip
    mov rbx, rax
    call _sec_lock
    mov rdi, [rbx + STR_PTR]
    xor esi, esi
    xor edx, edx
    call _sec_find_or_alloc_ip
    test rax, rax
    jz .unlk
    mov qword [rax + SEC_IP_IN_USE], 0
    mov qword [rax + SEC_IP_ATTEMPTS], 0
    mov qword [rax + SEC_IP_LOCK_UNTIL], 0
.unlk:
    call _sec_unlock
    pop rbx
.done:
    ret

; ============================================================================
; Internal: _sec_validate_and_norm_slug(Str *raw, char *out_buf72, uint64_t *out_len)
; -> rax = NULL on success, or const char *err_msg on validation error.
; ============================================================================
_sec_validate_and_norm_slug:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rsi                ; out_buf72
    mov r13, rdx                ; out_len*
    mov qword [r13], 0
    mov byte [r12], 0
    test rdi, rdi
    jz .ok

    mov rbx, [rdi + STR_PTR]
    mov rcx, [rdi + STR_LEN]
    ; Trim leading whitespace and '/'
.ltrim:
    test rcx, rcx
    jz .ok
    mov al, [rbx]
    cmp al, ' '
    je .lskip
    cmp al, 9
    je .lskip
    cmp al, 10
    je .lskip
    cmp al, 13
    je .lskip
    cmp al, '/'
    je .lskip
    jmp .rtrim
.lskip:
    inc rbx
    dec rcx
    jmp .ltrim

.rtrim:
    test rcx, rcx
    jz .ok
    mov al, [rbx + rcx - 1]
    cmp al, ' '
    je .rskip
    cmp al, 9
    je .rskip
    cmp al, 10
    je .rskip
    cmp al, 13
    je .rskip
    cmp al, '/'
    je .rskip
    jmp .chk_len
.rskip:
    dec rcx
    jmp .rtrim

.chk_len:
    cmp rcx, 3
    jb .e_short
    cmp rcx, 64
    ja .e_long

    ; Lowercase & validate each char: [a-z0-9_-]
    xor edx, edx
.vloop:
    cmp rdx, rcx
    jae .vterm
    movzx eax, byte [rbx + rdx]
    cmp al, '/'
    je .e_slash
    cmp al, 'A'
    jb .chk_low
    cmp al, 'Z'
    ja .chk_low
    add al, 32
.chk_low:
    cmp al, 'a'
    jb .chk_dig
    cmp al, 'z'
    jbe .ch_ok
.chk_dig:
    cmp al, '0'
    jb .chk_sym
    cmp al, '9'
    jbe .ch_ok
.chk_sym:
    cmp al, '-'
    je .ch_ok
    cmp al, '_'
    je .ch_ok
    jmp .e_chars
.ch_ok:
    mov [r12 + rdx], al
    inc rdx
    jmp .vloop

.vterm:
    mov byte [r12 + rcx], 0
    mov [r13], rcx

    ; Check reserved_slugs table
    lea r14, [reserved_slugs]
.rsv_lp:
    mov rsi, [r14]
    test rsi, rsi
    jz .ok
    mov rdi, r12
    call _sec_cstr_eq
    test eax, eax
    jnz .e_reserved
    add r14, 8
    jmp .rsv_lp

.ok:
    xor eax, eax
    jmp .ret
.e_short:
    lea rax, [s_sec_err_short]
    jmp .ret
.e_long:
    lea rax, [s_sec_err_long]
    jmp .ret
.e_slash:
    lea rax, [s_sec_err_slash]
    jmp .ret
.e_chars:
    lea rax, [s_sec_err_chars]
    jmp .ret
.e_reserved:
    lea rax, [s_sec_err_reserved]
.ret:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: _sec_save_settings_to_db(void)
; Serializes current g_sec_* settings into wp_options.wpasm_security_settings
; ============================================================================
_sec_save_settings_to_db:
    sub rsp, BUF_SIZE + 8
    lea rdi, [rsp]
    mov esi, 512
    call buf_init

%macro APPEND_KV_INT 2
    lea rdi, [rsp]
    lea rsi, [%1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov esi, '='
    call buf_append_byte
    mov rdi, [%2]
    call str_from_i64
    lea rdi, [rsp]
    mov rsi, rax
    call buf_append_str
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte
%endmacro

    lea rdi, [rsp]
    lea rsi, [k_sec_slug]
    call buf_append_cstr
    lea rdi, [rsp]
    mov esi, '='
    call buf_append_byte
    lea rdi, [rsp]
    lea rsi, [g_sec_slug_buf]
    call buf_append_cstr
    lea rdi, [rsp]
    mov esi, 10
    call buf_append_byte

    APPEND_KV_INT k_sec_xmlrpc, g_sec_disable_xmlrpc
    APPEND_KV_INT k_sec_author, g_sec_block_author
    APPEND_KV_INT k_sec_generic, g_sec_generic_errors
    APPEND_KV_INT k_sec_headers, g_sec_security_headers
    APPEND_KV_INT k_sec_rl, g_sec_rate_limit
    APPEND_KV_INT k_sec_max_att, g_sec_max_attempts
    APPEND_KV_INT k_sec_win_m, g_sec_window_mins
    APPEND_KV_INT k_sec_lock_m, g_sec_lockout_mins

    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    call zval_str
    mov rsi, rax
    lea rdi, [s_sec_opt_settings]
    call update_option
    call _sec_sync_shm_header
    call turbo_invalidate

    add rsp, BUF_SIZE + 8
    ret

; ============================================================================
; wp_admin_security_handler(void) — /wp-admin/security.php
; ============================================================================
global wp_admin_security_handler
wp_admin_security_handler:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104
    ; [rsp+0]  = err_cstr (const char* or NULL)
    ; [rsp+8]  = draft_slug_str (Str* or NULL)
    ; [rsp+16] = now unix ts
    ; [rsp+24] = active lockout count
    ; [rsp+32..103] = temp slug buf (72 B)
    mov qword [rsp + 0], 0
    mov qword [rsp + 8], 0

    call wp_admin_boot

    cmp qword [g_user_level], 8
    jge .lvl_ok
    lea rdi, [s_sec_no_perm]
    call adm_die_cstr
.lvl_ok:
    ; Set title & parent_file
    lea rax, [s_sec_page_title]
    mov [g_title], rax
    lea rax, [s_sec_page_file]
    mov [g_parent_file], rax

    ; Handle POST actions
    mov rdi, [g_SERVER]
    lea rsi, [k_sec_req_method]
    call arr_get_cstr
    test rax, rax
    jz .render
    mov rdi, rax
    call zval_to_str
    mov r12, rax
    lea rdi, [s_sec_POST]
    call str_from_cstr
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .render

    call check_admin_referer

    lea rdi, [k_sec_action]
    call adm_post_str
    mov rbx, rax

    ; save_settings?
    mov rdi, rbx
    lea rsi, [s_sec_act_save]
    call str_eq
    test rax, rax
    jnz .do_save

    ; unlock_ip?
    mov rdi, rbx
    lea rsi, [s_sec_act_unlock]
    call str_eq
    test rax, rax
    jnz .do_unlock

    ; clear_lockouts?
    mov rdi, rbx
    lea rsi, [s_sec_act_clr_lock]
    call str_eq
    test rax, rax
    jnz .do_clr_locks

    ; clear_events?
    mov rdi, rbx
    lea rsi, [s_sec_act_clr_evt]
    call str_eq
    test rax, rax
    jnz .do_clr_evts
    jmp .render

.do_save:
    lea rdi, [k_sec_slug]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov r12, rax
    lea rsi, [rsp + 32]
    lea rdx, [rsp + 24]
    mov rdi, r12
    call _sec_validate_and_norm_slug
    test rax, rax
    jz .slug_valid
    mov [rsp + 0], rax          ; validation error message
    mov [rsp + 8], r12          ; preserve draft input
    jmp .render

.slug_valid:
    mov rdx, [rsp + 24]
    mov [g_sec_slug_len], rdx
    lea rdi, [g_sec_slug_buf]
    lea rsi, [rsp + 32]
    mov ecx, 72
    call _sec_copy_cstr

    ; Checkboxes (present in $_POST => 1, absent => 0)
    mov rdi, [g_POST]
    lea rsi, [k_sec_xmlrpc]
    call adm_arr_isset
    mov [g_sec_disable_xmlrpc], rax

    mov rdi, [g_POST]
    lea rsi, [k_sec_author]
    call adm_arr_isset
    mov [g_sec_block_author], rax

    mov rdi, [g_POST]
    lea rsi, [k_sec_generic]
    call adm_arr_isset
    mov [g_sec_generic_errors], rax

    mov rdi, [g_POST]
    lea rsi, [k_sec_headers]
    call adm_arr_isset
    mov [g_sec_security_headers], rax

    mov rdi, [g_POST]
    lea rsi, [k_sec_rl]
    call adm_arr_isset
    mov [g_sec_rate_limit], rax

    lea rdi, [k_sec_max_att]
    call adm_post_int
    mov rdi, rax
    mov esi, 1
    mov edx, 100
    call _sec_clamp
    mov [g_sec_max_attempts], rax

    lea rdi, [k_sec_win_m]
    call adm_post_int
    mov rdi, rax
    mov esi, 1
    mov edx, 1440
    call _sec_clamp
    mov [g_sec_window_mins], rax

    lea rdi, [k_sec_lock_m]
    call adm_post_int
    mov rdi, rax
    mov esi, 1
    mov edx, 10080
    call _sec_clamp
    mov [g_sec_lockout_mins], rax

    call _sec_save_settings_to_db
    lea rdi, [s_sec_loc_saved]
    call adm_header_loc
    jmp .done

.do_unlock:
    lea rdi, [k_sec_ip]
    call adm_post_str
    mov r12, rax
    cmp qword [g_sec_shm], 0
    je .unlk_redir
    call _sec_lock
    mov rdi, [r12 + STR_PTR]
    xor esi, esi
    xor edx, edx
    call _sec_find_or_alloc_ip
    test rax, rax
    jz .unlk_end
    mov qword [rax + SEC_IP_IN_USE], 0
    mov qword [rax + SEC_IP_ATTEMPTS], 0
    mov qword [rax + SEC_IP_LOCK_UNTIL], 0
.unlk_end:
    call _sec_unlock
.unlk_redir:
    lea rdi, [s_sec_loc_unlocked]
    call adm_header_loc
    jmp .done

.do_clr_locks:
    mov rbx, [g_sec_shm]
    test rbx, rbx
    jz .cl_redir
    call _sec_lock
    lea r12, [rbx + SEC_IPS_OFF]
    xor ecx, ecx
.cl_lp:
    cmp ecx, SEC_MAX_IPS
    jae .cl_unlk
    imul eax, ecx, SEC_IP_SLOT_SIZE
    mov qword [r12 + rax + SEC_IP_IN_USE], 0
    mov qword [r12 + rax + SEC_IP_ATTEMPTS], 0
    mov qword [r12 + rax + SEC_IP_LOCK_UNTIL], 0
    inc ecx
    jmp .cl_lp
.cl_unlk:
    call _sec_unlock
.cl_redir:
    lea rdi, [s_sec_loc_clr_lock]
    call adm_header_loc
    jmp .done

.do_clr_evts:
    mov rbx, [g_sec_shm]
    test rbx, rbx
    jz .ce_redir
    call _sec_lock
    mov qword [rbx + SEC_HDR_EVT_HEAD], 0
    mov qword [rbx + SEC_HDR_EVT_COUNT], 0
    call _sec_unlock
.ce_redir:
    lea rdi, [s_sec_loc_clr_evt]
    call adm_header_loc
    jmp .done

; ---- Render HTML Page ----
.render:
    call wp_admin_header
    lea rdi, [h_sec_style]
    call http_echo_cstr

    ; Optional notice banner from ?notice=...
    lea rdi, [k_sec_notice]
    call adm_get_str
    mov rbx, rax
    cmp qword [rbx + STR_LEN], 0
    je .chk_err_banner
    xor r12d, r12d
    mov rdi, rbx
    lea rsi, [s_sec_n_saved]
    call str_eq
    test rax, rax
    jz .n2
    lea r12, [s_sec_msg_saved]
    jmp .show_notice
.n2:
    mov rdi, rbx
    lea rsi, [s_sec_n_unlocked]
    call str_eq
    test rax, rax
    jz .n3
    lea r12, [s_sec_msg_unlocked]
    jmp .show_notice
.n3:
    mov rdi, rbx
    lea rsi, [s_sec_n_clr_lock]
    call str_eq
    test rax, rax
    jz .n4
    lea r12, [s_sec_msg_clr_lock]
    jmp .show_notice
.n4:
    mov rdi, rbx
    lea rsi, [s_sec_n_clr_evt]
    call str_eq
    test rax, rax
    jz .chk_err_banner
    lea r12, [s_sec_msg_clr_evt]
.show_notice:
    lea rdi, [h_sec_notice_o]
    call http_echo_cstr
    mov rdi, r12
    call http_echo_cstr
    lea rdi, [h_sec_notice_c]
    call http_echo_cstr

.chk_err_banner:
    mov r12, [rsp + 0]
    test r12, r12
    jz .count_locks
    lea rdi, [h_sec_err_o]
    call http_echo_cstr
    mov rdi, r12
    call http_echo_cstr
    lea rdi, [h_sec_err_c]
    call http_echo_cstr

.count_locks:
    call rt_time
    mov [rsp + 16], rax         ; now
    xor r13d, r13d              ; active_lockout_count
    mov rbx, [g_sec_shm]
    test rbx, rbx
    jz .cards
    call _sec_lock
    lea r12, [rbx + SEC_IPS_OFF]
    xor ecx, ecx
    mov rdx, [rsp + 16]
.cnt_lp:
    cmp ecx, SEC_MAX_IPS
    jae .cnt_done
    imul eax, ecx, SEC_IP_SLOT_SIZE
    cmp qword [r12 + rax + SEC_IP_IN_USE], 0
    je .cnt_next
    cmp [r12 + rax + SEC_IP_LOCK_UNTIL], rdx
    jle .cnt_next
    inc r13
.cnt_next:
    inc ecx
    jmp .cnt_lp
.cnt_done:
    call _sec_unlock

.cards:
    mov [rsp + 24], r13
    lea rdi, [h_sec_wrap_o]
    call http_echo_cstr
    call wpasm_sec_get_login_path
    mov rdi, rax
    call adm_echo_esc

    lea rdi, [h_sec_card_2]
    call http_echo_cstr
    cmp qword [g_sec_disable_xmlrpc], 0
    je .c_xml_on
    lea rdi, [h_sec_st_blocked]
    jmp .c_xml_p
.c_xml_on:
    lea rdi, [h_sec_st_open]
.c_xml_p:
    call http_echo_cstr

    lea rdi, [h_sec_card_3]
    call http_echo_cstr
    cmp qword [g_sec_rate_limit], 0
    je .c_rl_off
    lea rdi, [h_sec_st_on]
    jmp .c_rl_p
.c_rl_off:
    lea rdi, [h_sec_st_off]
.c_rl_p:
    call http_echo_cstr

    lea rdi, [h_sec_card_4]
    call http_echo_cstr
    mov rdi, [rsp + 24]
    call adm_echo_int
    lea rdi, [h_sec_cards_c]
    call http_echo_cstr

    ; ---- Settings form ----
    lea rdi, [h_sec_form_1]
    call http_echo_cstr
    lea rdi, [k_sec_siteurl]
    call adm_opt_str
    mov rdi, rax
    call adm_echo_esc
    lea rdi, [h_sec_form_2]
    call http_echo_cstr

    mov rax, [rsp + 8]
    test rax, rax
    jnz .echo_draft_slug
    lea rdi, [g_sec_slug_buf]
    mov rsi, [g_sec_slug_len]
    call str_new
.echo_draft_slug:
    mov rdi, rax
    call adm_echo_esc

    lea rdi, [h_sec_form_3]
    call http_echo_cstr
    cmp qword [g_sec_disable_xmlrpc], 0
    je .f_no_x
    lea rdi, [h_sec_checked]
    call http_echo_cstr
.f_no_x:
    lea rdi, [h_sec_chk_xmlrpc]
    call http_echo_cstr
    cmp qword [g_sec_block_author], 0
    je .f_no_a
    lea rdi, [h_sec_checked]
    call http_echo_cstr
.f_no_a:
    lea rdi, [h_sec_chk_author]
    call http_echo_cstr
    cmp qword [g_sec_generic_errors], 0
    je .f_no_g
    lea rdi, [h_sec_checked]
    call http_echo_cstr
.f_no_g:
    lea rdi, [h_sec_chk_gen]
    call http_echo_cstr
    cmp qword [g_sec_security_headers], 0
    je .f_no_h
    lea rdi, [h_sec_checked]
    call http_echo_cstr
.f_no_h:
    lea rdi, [h_sec_chk_hdr]
    call http_echo_cstr
    cmp qword [g_sec_rate_limit], 0
    je .f_no_rl
    lea rdi, [h_sec_checked]
    call http_echo_cstr
.f_no_rl:
    lea rdi, [h_sec_chk_rl]
    call http_echo_cstr
    mov rdi, [g_sec_max_attempts]
    call adm_echo_int
    lea rdi, [h_sec_form_win]
    call http_echo_cstr
    mov rdi, [g_sec_window_mins]
    call adm_echo_int
    lea rdi, [h_sec_form_lock]
    call http_echo_cstr
    mov rdi, [g_sec_lockout_mins]
    call adm_echo_int
    lea rdi, [h_sec_form_end]
    call http_echo_cstr

    ; ---- Active IP Lockouts Table ----
    lea rdi, [h_sec_lock_hdr]
    call http_echo_cstr
    cmp qword [rsp + 24], 0
    jne .render_locks
    lea rdi, [h_sec_no_locks]
    call http_echo_cstr
    jmp .render_events

.render_locks:
    lea rdi, [h_sec_lock_tbl_o]
    call http_echo_cstr
    mov rbx, [g_sec_shm]
    lea r12, [rbx + SEC_IPS_OFF]
    xor r13d, r13d              ; idx
.lk_lp:
    cmp r13d, SEC_MAX_IPS
    jae .lk_end
    imul eax, r13d, SEC_IP_SLOT_SIZE
    lea r14, [r12 + rax]
    cmp qword [r14 + SEC_IP_IN_USE], 0
    je .lk_next
    mov rax, [r14 + SEC_IP_LOCK_UNTIL]
    cmp rax, [rsp + 16]
    jle .lk_next

    sub rax, [rsp + 16]
    add rax, 59
    xor edx, edx
    mov ecx, 60
    div rcx
    mov r15, rax                ; remaining mins

    lea rdi, [h_sec_tr_o]
    call http_echo_cstr
    lea rdi, [r14 + SEC_IP_STR]
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc
    lea rdi, [h_sec_td_code_c]
    call http_echo_cstr
    lea rdi, [r14 + SEC_IP_USER]
    cmp byte [rdi], 0
    jne .lk_u
    lea rdi, [s_sec_dash]
.lk_u:
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc
    lea rdi, [h_sec_td_m]
    call http_echo_cstr
    mov rdi, [r14 + SEC_IP_ATTEMPTS]
    call adm_echo_int
    lea rdi, [h_sec_td_m]
    call http_echo_cstr
    mov rdi, r15
    call adm_echo_int
    lea rdi, [h_sec_td_mins]
    call http_echo_cstr
    lea rdi, [r14 + SEC_IP_STR]
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc
    lea rdi, [h_sec_td_unlock_c]
    call http_echo_cstr

.lk_next:
    inc r13d
    jmp .lk_lp
.lk_end:
    lea rdi, [h_sec_tbl_c]
    call http_echo_cstr

    ; ---- Recent Security Events Table (newest first) ----
.render_events:
    lea rdi, [h_sec_evt_hdr]
    call http_echo_cstr
    mov rbx, [g_sec_shm]
    test rbx, rbx
    jz .no_evts
    mov r13, [rbx + SEC_HDR_EVT_COUNT]
    test r13, r13
    jnz .have_evts
.no_evts:
    lea rdi, [h_sec_no_evts]
    call http_echo_cstr
    jmp .page_end

.have_evts:
    lea rdi, [h_sec_evt_tbl_o]
    call http_echo_cstr
    mov r15, [rbx + SEC_HDR_EVT_HEAD]
    xor r12d, r12d              ; i = 0 .. r13-1
.ev_lp:
    cmp r12, r13
    jae .ev_end
    mov rax, r15
    sub rax, 1
    sub rax, r12
    and eax, (SEC_MAX_EVENTS - 1)
    imul rax, rax, SEC_EVT_SIZE
    lea r14, [rbx + SEC_EVTS_OFF + rax]

    lea rdi, [h_sec_evt_r1]
    call http_echo_cstr
    lea rdi, [s_sec_dt_fmt]
    call str_from_cstr
    mov rdi, rax
    mov rsi, [r14 + SEC_EVT_TS]
    call rt_gmdate
    mov rdi, rax
    call adm_echo_s

    lea rdi, [h_sec_evt_r2]
    call http_echo_cstr
    lea rdi, [r14 + SEC_EVT_KIND]
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc

    lea rdi, [h_sec_evt_r3]
    call http_echo_cstr
    lea rdi, [r14 + SEC_EVT_IP]
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc

    lea rdi, [h_sec_evt_r4]
    call http_echo_cstr
    lea rdi, [r14 + SEC_EVT_USER]
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc

    lea rdi, [h_sec_evt_r5]
    call http_echo_cstr
    lea rdi, [r14 + SEC_EVT_DETAIL]
    call str_from_cstr
    mov rdi, rax
    call adm_echo_esc

    lea rdi, [h_sec_evt_r6]
    call http_echo_cstr
    inc r12
    jmp .ev_lp
.ev_end:
    lea rdi, [h_sec_tbl_c]
    call http_echo_cstr

.page_end:
    lea rdi, [h_sec_wrap_c]
    call http_echo_cstr
    call wp_admin_footer

.done:
    add rsp, 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
