; ============================================================================
; src/main.asm — WPASM 1.5.2 x86-64 Assembly Daemon Entry Point & Supervisor
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (zero libc)
;
; Usage:
;   wp-fcgi [port | /path/to/unix.sock]    (default: TCP port 9000)
; Env overrides:
;   WP_DB_HOST, WP_DB_PORT, WP_DB_USER, WP_DB_PASS, WP_DB_NAME,
;   WP_TABLE_PREFIX, WP_ABSPATH, WP_FCGI_CHILDREN, WP_TURBO, WP_HTTP_PORT
;
; Multi-worker supervision (WP_FCGI_CHILDREN > 1):
;   Master installs SIGTERM/SIGINT handlers, preforks N workers, automatically
;   respawns any crashed worker, and on SIGTERM broadcasts SIGTERM to all
;   workers and waits for graceful drain before exiting 0.
; ============================================================================
bits 64
default rel

%include "wp_api.inc"
extern wpasm_sec_shm_init

%define MAX_WORKERS 64

section .rodata
s_err_bind: db "wp-assembly: failed to bind FastCGI socket", 10, 0
s_err_init: db "wp-assembly: failed to initialize arenas", 10, 0

section .bss
alignb 8
g_worker_pids:  resq MAX_WORKERS
g_worker_cnt:   resq 1
g_sup_mode:     resq 1          ; 0 = FastCGI, 1 = native HTTP/1.1
g_sup_listen:   resq 1          ; listen_fd (FastCGI mode)
g_wait_status:  resd 1
g_respawn_ts:   resq 2          ; struct timespec (100ms backoff on rapid crash)

section .text

; Internal: _spawn_worker_slot(uint64_t slot_idx) -> child never returns; parent returns 0
_spawn_worker_slot:
    push rbx
    mov rbx, rdi                ; slot_idx
    call sys_fork
    test rax, rax
    js .fork_err
    jz .in_child
    mov [g_worker_pids + rbx * 8], rax
    xor eax, eax
    pop rbx
    ret
.fork_err:
    mov qword [g_worker_pids + rbx * 8], 0
    mov rax, -1
    pop rbx
    ret
.in_child:
    ; Reset shutdown flag & install worker SIGTERM/SIGINT handlers
    mov qword [g_shutdown_flag], 0
    call sys_install_shutdown_handlers
    cmp qword [g_sup_mode], 1
    je .run_http
    mov rdi, [g_sup_listen]
    lea rsi, [wp_dispatch_request]
    call fcgi_serve_loop
    xor edi, edi
    call sys_exit_group
.run_http:
    mov rdi, [g_http_port]
    lea rsi, [wp_dispatch_request]
    call http_serve_loop
    xor edi, edi
    call sys_exit_group

; Internal: _supervise_workers(uint64_t n_workers) -> exits 0 after graceful shutdown
_supervise_workers:
    push rbx
    push r12
    push r13
    ; Clamp worker count to [1..MAX_WORKERS]
    cmp rdi, MAX_WORKERS
    jbe .cnt_ok
    mov edi, MAX_WORKERS
.cnt_ok:
    mov [g_worker_cnt], rdi
    mov r12, rdi

    ; Spawn all N workers
    xor ebx, ebx
.spawn_all:
    cmp rbx, r12
    jae .sup_loop
    mov rdi, rbx
    call _spawn_worker_slot
    inc rbx
    jmp .spawn_all

.sup_loop:
    cmp qword [g_shutdown_flag], 0
    jne .graceful_stop
    mov rdi, -1
    lea rsi, [g_wait_status]
    xor edx, edx
    xor ecx, ecx
    call sys_wait4
    cmp qword [g_shutdown_flag], 0
    jne .graceful_stop
    cmp rax, -4                 ; EINTR
    je .sup_loop
    cmp rax, 0
    jle .sup_loop
    ; Worker PID rax exited unexpectedly -> find its slot and respawn!
    mov r13, rax
    xor ebx, ebx
.find_slot:
    cmp rbx, r12
    jae .sup_loop
    cmp [g_worker_pids + rbx * 8], r13
    je .do_respawn
    inc rbx
    jmp .find_slot
.do_respawn:
    mov qword [g_worker_pids + rbx * 8], 0
    ; Brief 50ms backoff to prevent tight fork-storm if config/port fails
    mov qword [g_respawn_ts + 0], 0
    mov qword [g_respawn_ts + 8], 50000000
    lea rdi, [g_respawn_ts]
    xor esi, esi
    call sys_nanosleep
    cmp qword [g_shutdown_flag], 0
    jne .graceful_stop
    mov rdi, rbx
    call _spawn_worker_slot
    jmp .sup_loop

.graceful_stop:
    ; Broadcast SIGTERM to all active workers
    xor ebx, ebx
.sig_all:
    cmp rbx, r12
    jae .wait_all
    mov rdi, [g_worker_pids + rbx * 8]
    test rdi, rdi
    jz .sig_next
    mov esi, SIGTERM
    call sys_kill
.sig_next:
    inc rbx
    jmp .sig_all

.wait_all:
    ; Reap all children until ECHILD (-10)
    mov rdi, -1
    lea rsi, [g_wait_status]
    xor edx, edx
    xor ecx, ecx
    call sys_wait4
    cmp rax, -4                 ; EINTR
    je .wait_all
    cmp rax, 0
    jg .wait_all

    ; Close shared FastCGI listen_fd if any
    cmp qword [g_sup_mode], 0
    jne .exit_ok
    mov rdi, [g_sup_listen]
    test rdi, rdi
    jle .exit_ok
    call sys_close
.exit_ok:
    xor edi, edi
    call sys_exit_group

global _start
_start:
    ; Linux x86-64 entry stack:
    ;   [rsp]                    = argc
    ;   [rsp + 8]                = argv[0]
    ;   [rsp + 8 + (argc+1)*8]   = envp[0]
    mov r12, [rsp]              ; argc
    lea r13, [rsp + 8]          ; argv
    lea r14, [r13 + r12*8 + 8]  ; envp
    and rsp, ~15                ; 16-byte stack alignment

    ; Ignore SIGPIPE and install graceful SIGTERM/SIGINT handlers
    call sys_ignore_sigpipe
    call sys_install_shutdown_handlers

    ; Initialize process-lifetime global arena and per-request arena
    lea rdi, [g_arena_global]
    mov rsi, ARENA_DEFAULT_GLOBAL_CAP
    call arena_init
    test rax, rax
    js .init_err

    lea rdi, [g_arena_req]
    mov rsi, ARENA_DEFAULT_REQ_CAP
    call arena_init
    test rax, rax
    js .init_err

    ; Load DB/path configuration from environment variables (with defaults)
    mov rdi, r14
    call wp_config_load_env

    ; Allocate 64 KiB MAP_SHARED security lockout/event store BEFORE fork()
    call wpasm_sec_shm_init

    ; If WP_TURBO=1, allocate 32 MiB MAP_SHARED response cache BEFORE fork() so all workers share it
    cmp qword [g_wp_turbo], 0
    je .no_turbo_init
    call turbo_init
    test rax, rax
    js .init_err
.no_turbo_init:

    ; If WP_HTTP_PORT > 0, serve native io_uring/epoll HTTP/1.1 directly (SO_REUSEPORT)!
    cmp qword [g_http_port], 0
    jle .fcgi_mode
    mov qword [g_sup_mode], 1
    mov rdi, [g_fcgi_children]
    cmp rdi, 1
    jle .serve_http_single
    call _supervise_workers
.serve_http_single:
    mov rdi, [g_http_port]
    lea rsi, [wp_dispatch_request]
    call http_serve_loop
    xor edi, edi
    call sys_exit_group

.fcgi_mode:
    ; Default port from WP_FCGI_PORT (9000); if argv[1] starts with '/', listen Unix socket, else parse port
    mov rdi, [g_fcgi_port]
    cmp r12, 2
    jb .listen_tcp
    mov rbx, [r13 + 8]          ; argv[1]
    cmp byte [rbx], '/'
    jne .parse_port
    mov rdi, rbx
    call fcgi_listen_unix
    jmp .got_fd
.parse_port:
    mov rdi, rbx
    call str_from_cstr
    mov rdi, rax
    mov rsi, 10
    call str_intval
    mov rdi, rax
.listen_tcp:
    call fcgi_listen_tcp
.got_fd:
    test rax, rax
    js .bind_err
    mov [g_sup_listen], rax
    mov qword [g_sup_mode], 0

    mov rdi, [g_fcgi_children]
    cmp rdi, 1
    jle .serve_fcgi_single
    call _supervise_workers
.serve_fcgi_single:
    mov rdi, [g_sup_listen]
    lea rsi, [wp_dispatch_request]
    call fcgi_serve_loop
    xor edi, edi
    call sys_exit_group

.init_err:
    mov rdi, 2
    lea rsi, [s_err_init]
    mov rdx, 41
    call sys_write
    jmp .fatal

.bind_err:
    mov rdi, 2
    lea rsi, [s_err_bind]
    mov rdx, 43
    call sys_write
.fatal:
    mov rdi, 1
    call sys_exit_group
