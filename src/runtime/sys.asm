; ============================================================================
; sys.asm — Linux x86-64 Raw Syscall Wrappers, Error State & Request Guard
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern req_alloc
extern str_new
extern rt_strlen

section .data
align 8
global rt_abi_version
rt_abi_version:     dq 1

section .bss
global wp_errno
align 8
wp_errno:           resq 1
g_rand_state:       resq 1
global g_shutdown_flag
g_shutdown_flag:    resq 1
g_req_guard_active: resq 1
g_req_jmpbuf:       resb JMPBUF_SIZE

section .text

; Internal helper: if rax in [-4095, -1], store -rax in wp_errno
_check_sys:
    cmp rax, -4095
    jae .is_err
    mov qword [wp_errno], 0
    ret
.is_err:
    mov rdx, rax
    neg rdx
    mov [wp_errno], rdx
    ret

; ----------------------------------------------------------------------------
; File I/O Syscalls
; ----------------------------------------------------------------------------
global sys_open
; sys_open(const char *path, int64_t flags, int64_t mode) -> fd or -errno
sys_open:
    mov rax, SYS_open
    syscall
    jmp _check_sys

global sys_read
; sys_read(int64_t fd, void *buf, uint64_t count) -> bytes or -errno
sys_read:
    mov rax, SYS_read
    syscall
    jmp _check_sys

global sys_write
; sys_write(int64_t fd, const void *buf, uint64_t count) -> bytes or -errno
sys_write:
    mov rax, SYS_write
    syscall
    jmp _check_sys

global sys_close
; sys_close(int64_t fd) -> 0 or -errno
sys_close:
    mov rax, SYS_close
    syscall
    jmp _check_sys

global sys_stat
; sys_stat(const char *path, void *statbuf) -> 0 or -errno
sys_stat:
    mov rax, SYS_stat
    syscall
    jmp _check_sys

global sys_fstat
; sys_fstat(int64_t fd, void *statbuf) -> 0 or -errno
sys_fstat:
    mov rax, SYS_fstat
    syscall
    jmp _check_sys

global sys_lseek
; sys_lseek(int64_t fd, int64_t offset, int64_t whence) -> pos or -errno
sys_lseek:
    mov rax, SYS_lseek
    syscall
    jmp _check_sys

global sys_access
; sys_access(const char *path, int64_t mode) -> 0 or -errno
sys_access:
    mov rax, SYS_access
    syscall
    jmp _check_sys

global sys_unlink
; sys_unlink(const char *path) -> 0 or -errno
sys_unlink:
    mov rax, SYS_unlink
    syscall
    jmp _check_sys

global sys_rename
; sys_rename(const char *oldpath, const char *newpath) -> 0 or -errno
sys_rename:
    mov rax, SYS_rename
    syscall
    jmp _check_sys

global sys_mkdir
; sys_mkdir(const char *path, int64_t mode) -> 0 or -errno
sys_mkdir:
    mov rax, SYS_mkdir
    syscall
    jmp _check_sys

global sys_chmod
; sys_chmod(const char *path, int64_t mode) -> 0 or -errno
sys_chmod:
    mov rax, SYS_chmod
    syscall
    jmp _check_sys

global sys_getdents64
; sys_getdents64(int64_t fd, void *dirp, uint64_t count) -> bytes or -errno
sys_getdents64:
    mov rax, SYS_getdents64
    syscall
    jmp _check_sys

global sys_getcwd
; sys_getcwd(char *buf, uint64_t size) -> len or -errno
sys_getcwd:
    mov rax, SYS_getcwd
    syscall
    jmp _check_sys

global sys_chdir
; sys_chdir(const char *path) -> 0 or -errno
sys_chdir:
    mov rax, SYS_chdir
    syscall
    jmp _check_sys

; ----------------------------------------------------------------------------
; Memory Syscalls
; ----------------------------------------------------------------------------
global sys_mmap
; sys_mmap(addr, length, prot, flags, fd, offset) -> ptr or -errno
sys_mmap:
    mov r10, rcx
    mov rax, SYS_mmap
    syscall
    jmp _check_sys

global sys_munmap
; sys_munmap(addr, length) -> 0 or -errno
sys_munmap:
    mov rax, SYS_munmap
    syscall
    jmp _check_sys

global sys_mprotect
; sys_mprotect(addr, length, prot) -> 0 or -errno
sys_mprotect:
    mov rax, SYS_mprotect
    syscall
    jmp _check_sys

; ----------------------------------------------------------------------------
; Network & Socket Syscalls
; ----------------------------------------------------------------------------
global sys_socket
; sys_socket(domain, type, protocol) -> fd or -errno
sys_socket:
    mov rax, SYS_socket
    syscall
    jmp _check_sys

global sys_connect
; sys_connect(fd, addr, addrlen) -> 0 or -errno
sys_connect:
    mov rax, SYS_connect
    syscall
    jmp _check_sys

global sys_bind
; sys_bind(fd, addr, addrlen) -> 0 or -errno
sys_bind:
    mov rax, SYS_bind
    syscall
    jmp _check_sys

global sys_listen
; sys_listen(fd, backlog) -> 0 or -errno
sys_listen:
    mov rax, SYS_listen
    syscall
    jmp _check_sys

global sys_accept
; sys_accept(fd, addr, addrlen_ptr) -> fd or -errno
sys_accept:
    mov rax, SYS_accept
    syscall
    jmp _check_sys

global sys_setsockopt
; sys_setsockopt(fd, level, optname, optval, optlen) -> 0 or -errno
sys_setsockopt:
    mov r10, rcx
    mov rax, SYS_setsockopt
    syscall
    jmp _check_sys

global sys_poll
; sys_poll(fds, nfds, timeout_ms) -> count or -errno
sys_poll:
    mov rax, SYS_poll
    syscall
    jmp _check_sys

global sys_fcntl
; sys_fcntl(fd, cmd, arg) -> res or -errno
sys_fcntl:
    mov rax, SYS_fcntl
    syscall
    jmp _check_sys

global sys_epoll_create1
; sys_epoll_create1(flags) -> epfd or -errno
sys_epoll_create1:
    mov rax, SYS_epoll_create1
    syscall
    jmp _check_sys

global sys_epoll_ctl
; sys_epoll_ctl(epfd, op, fd, event_ptr) -> 0 or -errno
sys_epoll_ctl:
    mov r10, rcx
    mov rax, SYS_epoll_ctl
    syscall
    jmp _check_sys

global sys_epoll_wait
; sys_epoll_wait(epfd, events, maxevents, timeout_ms) -> count or -errno
sys_epoll_wait:
    mov r10, rcx
    mov rax, SYS_epoll_wait
    syscall
    jmp _check_sys

; ----------------------------------------------------------------------------
; Time & Process Syscalls
; ----------------------------------------------------------------------------
global sys_gettimeofday
; sys_gettimeofday(struct timeval *tv, void *tz) -> 0 or -errno
sys_gettimeofday:
    mov rax, SYS_gettimeofday
    syscall
    jmp _check_sys

global sys_clock_gettime
; sys_clock_gettime(int64_t clkid, struct timespec *tp) -> 0 or -errno
sys_clock_gettime:
    mov rax, SYS_clock_gettime
    syscall
    jmp _check_sys

global sys_time
; sys_time() -> int64_t unix epoch seconds
sys_time:
    sub rsp, 24
    mov rdi, CLOCK_REALTIME
    mov rsi, rsp
    mov rax, SYS_clock_gettime
    syscall
    mov rax, [rsp]
    add rsp, 24
    ret

global sys_time_mono
; sys_time_mono() -> int64_t monotonic seconds (CLOCK_MONOTONIC)
sys_time_mono:
    sub rsp, 24
    mov rdi, CLOCK_MONOTONIC
    mov rsi, rsp
    mov rax, SYS_clock_gettime
    syscall
    mov rax, [rsp]
    add rsp, 24
    ret

global sys_nanosleep
; sys_nanosleep(struct timespec *req, struct timespec *rem) -> 0 or -errno
sys_nanosleep:
    mov rax, SYS_nanosleep
    syscall
    jmp _check_sys

global sys_getpid
sys_getpid:
    mov rax, SYS_getpid
    syscall
    ret

global sys_fork
sys_fork:
    mov rax, 57                 ; SYS_fork (Linux x86-64)
    syscall
    jmp _check_sys

global sys_wait4
; sys_wait4(int64_t pid, int32_t *status, int64_t options, void *rusage) -> pid or -errno
sys_wait4:
    mov r10, rcx
    mov eax, SYS_wait4
    syscall
    ret

global sys_kill
; sys_kill(int64_t pid, int64_t sig) -> 0 or -errno
sys_kill:
    mov eax, SYS_kill
    syscall
    ret

global sys_exit_group
; sys_exit_group(int64_t code) -> noreturn
sys_exit_group:
    mov rax, SYS_exit_group
    syscall
    hlt

global sys_ignore_sigpipe
; Ignore SIGPIPE so closed client sockets return EPIPE instead of killing daemon
sys_ignore_sigpipe:
    sub rsp, 40
    ; struct sigaction (x86-64 kernel): sa_handler (8), sa_flags (8), sa_restorer (8), sa_mask (8)
    mov qword [rsp + 0], SIG_IGN
    mov qword [rsp + 8], 0
    mov qword [rsp + 16], 0
    mov qword [rsp + 24], 0
    mov rax, SYS_rt_sigaction
    mov rdi, SIGPIPE
    mov rsi, rsp
    xor rdx, rdx
    mov r10, 8
    syscall
    add rsp, 40
    ret

; Signal trampoline required by Linux x86-64 rt_sigaction (SA_RESTORER)
_sig_restorer:
    mov eax, SYS_rt_sigreturn
    syscall

_shutdown_handler:
    mov qword [g_shutdown_flag], 1
    ret

global sys_install_shutdown_handlers
; Installs async-signal-safe SIGTERM & SIGINT handlers setting g_shutdown_flag = 1
sys_install_shutdown_handlers:
    sub rsp, 40
    lea rax, [_shutdown_handler]
    mov [rsp + 0], rax          ; sa_handler
    mov qword [rsp + 8], SA_RESTORER ; sa_flags (no SA_RESTART -> wakes syscalls with EINTR)
    lea rax, [_sig_restorer]
    mov [rsp + 16], rax         ; sa_restorer
    mov qword [rsp + 24], 0     ; sa_mask
    mov eax, SYS_rt_sigaction
    mov edi, SIGTERM
    mov rsi, rsp
    xor edx, edx
    mov r10d, 8
    syscall
    mov eax, SYS_rt_sigaction
    mov edi, SIGINT
    mov rsi, rsp
    xor edx, edx
    mov r10d, 8
    syscall
    add rsp, 40
    ret

; ----------------------------------------------------------------------------
; Reliable I/O Helpers
; ----------------------------------------------------------------------------
global sys_read_exact
; sys_read_exact(int64_t fd, uint8_t *buf, uint64_t len) -> 0 on success, -1 on EOF/error
sys_read_exact:
    push rbx
    push r12
    push r13
    mov rbx, rdi        ; fd
    mov r12, rsi        ; buf
    mov r13, rdx        ; remaining
.loop:
    test r13, r13
    jz .ok
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    mov rax, SYS_read
    syscall
    cmp rax, -4         ; EINTR
    je .loop
    cmp rax, 0
    jle .fail
    add r12, rax
    sub r13, rax
    jmp .loop
.ok:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov qword [wp_errno], WP_ERR_EOF
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

global sys_write_all
; sys_write_all(int64_t fd, const uint8_t *buf, uint64_t len) -> 0 on success, -1 on error
sys_write_all:
    push rbx
    push r12
    push r13
    mov rbx, rdi        ; fd
    mov r12, rsi        ; buf
    mov r13, rdx        ; remaining
.loop:
    test r13, r13
    jz .ok
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    mov rax, SYS_write
    syscall
    cmp rax, -4         ; EINTR
    je .loop
    cmp rax, 0
    jle .fail
    add r12, rax
    sub r13, rax
    jmp .loop
.ok:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov qword [wp_errno], WP_ERR_IO
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

global sys_writev_all
; sys_writev_all(int64_t fd, struct iovec *iov, uint64_t iovcnt) -> 0 on success, -1 on error
; Gathers all iovecs in as few writev(2) calls as possible. Mutates iov[] on
; partial writes (caller-owned scratch). Splits batches at IOV_MAX.
sys_writev_all:
    push rbx
    push r12
    push r13
    mov rbx, rdi        ; fd
    mov r12, rsi        ; iov cursor
    mov r13, rdx        ; iovs remaining
.loop:
    ; Skip leading zero-length iovecs
    test r13, r13
    jz .ok
    cmp qword [r12 + 8], 0
    jne .go
    add r12, 16
    dec r13
    jmp .loop
.go:
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    cmp rdx, IOV_MAX
    jbe .cnt_ok
    mov rdx, IOV_MAX
.cnt_ok:
    mov rax, SYS_writev
    syscall
    cmp rax, -4         ; EINTR
    je .loop
    cmp rax, 0
    jle .fail
.adv:
    test rax, rax
    jz .loop
    test r13, r13
    jz .ok
    mov rcx, [r12 + 8]
    cmp rax, rcx
    jb .partial
    sub rax, rcx
    add r12, 16
    dec r13
    jmp .adv
.partial:
    add [r12], rax
    sub [r12 + 8], rax
    jmp .loop
.ok:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov qword [wp_errno], WP_ERR_IO
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; File Read/Write Convenience Helpers
; ----------------------------------------------------------------------------
global sys_read_file_all
; sys_read_file_all(const char *path) -> Str* in g_arena_req, or NULL on error
sys_read_file_all:
    push rbx
    push r12
    push r13
    sub rsp, STAT_SIZE      ; 144 bytes; 3 pushes (24) + ret (8) + 144 = 176 (16-aligned!)
    mov rdi, rdi
    mov rsi, O_RDONLY
    xor edx, edx
    call sys_open
    test rax, rax
    js .fail
    mov rbx, rax            ; fd

    mov rdi, rbx
    mov rsi, rsp
    call sys_fstat
    test rax, rax
    js .fail_close

    mov r12, [rsp + STAT_ST_SIZE]
    test r12, r12
    js .fail_close

    ; Allocate buffer of size r12 + 1 in request arena
    lea rdi, [r12 + 1]
    call req_alloc
    test rax, rax
    jz .fail_close
    mov r13, rax

    ; Read all bytes
    mov rdi, rbx
    mov rsi, r13
    mov rdx, r12
    call sys_read_exact
    test rax, rax
    js .fail_close

    mov byte [r13 + r12], 0
    mov rdi, rbx
    call sys_close

    ; Wrap in Str* (avoid double-copy by allocating Str struct directly)
    mov rdi, STR_SIZE
    call req_alloc
    test rax, rax
    jz .fail
    mov [rax + STR_LEN], r12
    mov [rax + STR_PTR], r13
    add rsp, STAT_SIZE
    pop r13
    pop r12
    pop rbx
    ret

.fail_close:
    mov rdi, rbx
    call sys_close
.fail:
    xor eax, eax
    add rsp, STAT_SIZE
    pop r13
    pop r12
    pop rbx
    ret

global sys_write_file_all
; sys_write_file_all(const char *path, const uint8_t *data, uint64_t len) -> 0 or -1
sys_write_file_all:
    push rbx
    push r12
    push r13
    mov r12, rsi
    mov r13, rdx
    mov rsi, O_WRONLY | O_CREAT | O_TRUNC
    mov rdx, 0o644
    call sys_open
    test rax, rax
    js .fail
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    mov rdx, r13
    call sys_write_all
    mov r12, rax
    mov rdi, rbx
    call sys_close
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; TCP / Unix Domain Socket Connect Helpers
; ----------------------------------------------------------------------------
global tcp_connect_ipv4
; tcp_connect_ipv4(uint32_t ipv4_netorder, uint16_t port_hostorder) -> fd or -1
; Note: ipv4_netorder e.g. 0x0100007F for 127.0.0.1 (in memory: 7F 00 00 01)
tcp_connect_ipv4:
    push rbx
    push r12
    push r13
    sub rsp, 16             ; 3 pushes (24) + ret (8) + 16 = 48 (16-aligned)
    mov r12d, edi           ; ipv4 net order
    mov r13d, esi           ; port host order

    mov rdi, AF_INET
    mov rsi, SOCK_STREAM
    xor edx, edx
    call sys_socket
    test rax, rax
    js .fail
    mov rbx, rax

    ; Build sockaddr_in (16 bytes) at [rsp]
    mov qword [rsp], 0
    mov qword [rsp + 8], 0
    mov word [rsp + 0], AF_INET
    mov eax, r13d
    xchg al, ah             ; htons
    mov word [rsp + 2], ax
    mov dword [rsp + 4], r12d

    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 16
    call sys_connect
    test rax, rax
    js .fail_close

    ; Disable Nagle's algorithm (TCP_NODELAY=1) to eliminate 40ms delayed-ACK stalls
    mov dword [rsp], 1
    mov rdi, rbx
    mov esi, IPPROTO_TCP
    mov edx, TCP_NODELAY
    mov rcx, rsp
    mov r8d, 4
    call sys_setsockopt

    mov rax, rbx
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret
.fail_close:
    mov rdi, rbx
    call sys_close
.fail:
    mov rax, -1
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

global tcp_connect_unix
; tcp_connect_unix(const char *socket_path) -> fd or -1
tcp_connect_unix:
    push rbx
    push r12
    sub rsp, 120            ; 2 pushes (16) + 120 = 136 -> wait: entry rsp%16==8, +16+120 = 144 -> 16-aligned!
    mov r12, rdi

    mov rdi, AF_UNIX
    mov rsi, SOCK_STREAM
    xor edx, edx
    call sys_socket
    test rax, rax
    js .fail
    mov rbx, rax

    ; Zero sockaddr_un (110 bytes) at [rsp]
    mov rdi, rsp
    xor eax, eax
    mov ecx, 112 / 8
    rep stosq
    mov word [rsp], AF_UNIX

    ; Copy path (max 107 chars)
    lea rdi, [rsp + 2]
    mov rsi, r12
    mov rcx, 107
.cp:
    lodsb
    stosb
    test al, al
    jz .cp_done
    dec rcx
    jnz .cp
    mov byte [rdi], 0
.cp_done:
    mov rdi, rbx
    mov rsi, rsp
    mov rdx, 110
    call sys_connect
    test rax, rax
    js .fail_close

    mov rax, rbx
    add rsp, 120
    pop r12
    pop rbx
    ret
.fail_close:
    mov rdi, rbx
    call sys_close
.fail:
    mov rax, -1
    add rsp, 120
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Deterministic PRNG (wp_srand / wp_rand) — xorshift64*
; ----------------------------------------------------------------------------
global wp_srand
; wp_srand(uint64_t seed)
wp_srand:
    test rdi, rdi
    jnz .store
    mov rdi, 0x9E3779B97F4A7C15
.store:
    mov [g_rand_state], rdi
    ret

global wp_rand
; wp_rand(int64_t min, int64_t max) -> int64_t in [min, max]
wp_rand:
    mov rax, [g_rand_state]
    test rax, rax
    jnz .have_state
    push rdi
    push rsi
    sub rsp, 8
    call sys_time
    mov rcx, 0x9E3779B97F4A7C15
    xor rax, rcx
    mov [g_rand_state], rax
    add rsp, 8
    pop rsi
    pop rdi
.have_state:
    mov rcx, rax
    shr rcx, 12
    xor rax, rcx
    mov rcx, rax
    shl rcx, 25
    xor rax, rcx
    mov rcx, rax
    shr rcx, 27
    xor rax, rcx
    mov [g_rand_state], rax
    mov rcx, 0x2545F4914F6CDD1D
    imul rax, rcx
    shr rax, 1          ; positive 63-bit
    cmp rsi, rdi
    jle .ret_min
    sub rsi, rdi
    inc rsi             ; range = max - min + 1
    jz .full_range
    xor edx, edx
    div rsi             ; rdx = rax % range
    lea rax, [rdi + rdx]
    ret
.full_range:
    ret
.ret_min:
    mov rax, rdi
    ret

; ----------------------------------------------------------------------------
; Non-local Jump & Request Guard (allows wp_die / fatal exit without killing FCGI daemon)
; ----------------------------------------------------------------------------
global wp_setjmp
; wp_setjmp(void *jmpbuf) -> 0 on direct call, val from wp_longjmp on jump
wp_setjmp:
    mov [rdi + 0],  rbx
    mov [rdi + 8],  rbp
    mov [rdi + 16], r12
    mov [rdi + 24], r13
    mov [rdi + 32], r14
    mov [rdi + 40], r15
    lea rax, [rsp + 8]      ; caller's rsp after ret
    mov [rdi + 48], rax
    mov rax, [rsp]          ; return address
    mov [rdi + 56], rax
    xor eax, eax
    ret

global wp_longjmp
; wp_longjmp(void *jmpbuf, int64_t val) -> noreturn
wp_longjmp:
    mov rax, rsi
    test rax, rax
    jnz .nz
    mov rax, 1
.nz:
    mov rbx, [rdi + 0]
    mov rbp, [rdi + 8]
    mov r12, [rdi + 16]
    mov r13, [rdi + 24]
    mov r14, [rdi + 32]
    mov r15, [rdi + 40]
    mov rsp, [rdi + 48]
    jmp qword [rdi + 56]

global wp_request_guard
; wp_request_guard(void (*fn)(void *ctx), void *ctx) -> 0 if normal return, non-zero abort code if wp_die_abort called
wp_request_guard:
    push rbx
    push r12
    sub rsp, 8              ; 16-byte aligned
    mov rbx, rdi            ; fn
    mov r12, rsi            ; ctx
    mov qword [g_req_guard_active], 1
    lea rdi, [g_req_jmpbuf]
    call wp_setjmp
    test rax, rax
    jnz .aborted
    mov rdi, r12
    call rbx
    mov qword [g_req_guard_active], 0
    xor eax, eax
    add rsp, 8
    pop r12
    pop rbx
    ret
.aborted:
    mov qword [g_req_guard_active], 0
    add rsp, 8
    pop r12
    pop rbx
    ret

global wp_die_abort
; wp_die_abort(int64_t code) -> unwinds to wp_request_guard if active, else exits process
wp_die_abort:
    cmp qword [g_req_guard_active], 0
    je .exit_proc
    mov rsi, rdi
    test rsi, rsi
    jnz .do_jmp
    mov rsi, 1
.do_jmp:
    lea rdi, [g_req_jmpbuf]
    jmp wp_longjmp
.exit_proc:
    jmp sys_exit_group

; ----------------------------------------------------------------------------
; Linux io_uring Raw Syscall Wrappers (x86-64: 425, 426, 427)
; ----------------------------------------------------------------------------
global sys_io_uring_setup
; sys_io_uring_setup(uint32_t entries, void *params) -> ring_fd or -errno
sys_io_uring_setup:
    mov eax, SYS_io_uring_setup
    syscall
    ret

global sys_io_uring_enter
; sys_io_uring_enter(uint32_t fd, uint32_t to_submit, uint32_t min_complete, uint32_t flags, void *sig) -> n or -errno
sys_io_uring_enter:
    mov r10, rcx
    xor r9d, r9d
    mov eax, SYS_io_uring_enter
    syscall
    ret

global sys_io_uring_register
; sys_io_uring_register(uint32_t fd, uint32_t opcode, void *arg, uint32_t nr_args) -> 0 or -errno
sys_io_uring_register:
    mov r10, rcx
    mov eax, SYS_io_uring_register
    syscall
    ret
