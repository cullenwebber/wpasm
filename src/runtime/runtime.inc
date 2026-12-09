; ============================================================================
; runtime.inc — WPASM 1.5.2 x86-64 Assembly Runtime Definitions (v1.0)
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
%ifndef WP_RUNTIME_INC
%define WP_RUNTIME_INC

; ----------------------------------------------------------------------------
; Linux x86-64 Syscall Numbers
; ----------------------------------------------------------------------------
%define SYS_read            0
%define SYS_write           1
%define SYS_open            2
%define SYS_close           3
%define SYS_stat            4
%define SYS_fstat           5
%define SYS_poll            7
%define SYS_writev          20
%define SYS_lseek           8
%define SYS_mmap            9
%define SYS_mprotect        10
%define SYS_munmap          11
%define SYS_rt_sigaction    13
%define SYS_rt_sigreturn    15
%define SYS_access          21
%define SYS_nanosleep       35
%define SYS_getpid          39
%define SYS_socket          41
%define SYS_connect         42
%define SYS_accept          43
%define SYS_sendto          44
%define SYS_recvfrom        45
%define SYS_shutdown        48
%define SYS_bind            49
%define SYS_listen          50
%define SYS_setsockopt      54
%define SYS_wait4           61
%define SYS_kill            62
%define SYS_fcntl           72
%define SYS_getcwd          79
%define SYS_chdir           80
%define SYS_rename          82
%define SYS_mkdir           83
%define SYS_unlink          87
%define SYS_chmod           90
%define SYS_gettimeofday    96
%define SYS_getdents64      217
%define SYS_clock_gettime   228
%define SYS_exit_group      231
%define SYS_epoll_wait      232
%define SYS_epoll_ctl       233
%define SYS_openat          257
%define SYS_epoll_create1   291
%define SYS_io_uring_setup      425
%define SYS_io_uring_enter      426
%define SYS_io_uring_register   427

; File flags & modes
%define O_RDONLY            0
%define O_WRONLY            1
%define O_RDWR              2
%define O_CREAT             64
%define O_TRUNC             512
%define O_APPEND            1024
%define O_NONBLOCK          2048
%define O_DIRECTORY         65536

%define SEEK_SET            0
%define SEEK_CUR            1
%define SEEK_END            2

%define F_OK                0
%define X_OK                1
%define W_OK                2
%define R_OK                4

; mmap / mprotect flags
%define PROT_NONE           0
%define PROT_READ           1
%define PROT_WRITE          2
%define PROT_EXEC           4
%define MAP_SHARED          1
%define MAP_PRIVATE         2
%define MAP_ANONYMOUS       32
%define MAP_FAILED          -1

; Socket constants
%define AF_UNIX             1
%define AF_INET             2
%define SOCK_STREAM         1
%define SOL_SOCKET          1
%define SO_REUSEADDR        2
%define SO_SNDBUF           7
%define SO_RCVBUF           8
%define SO_REUSEPORT        15
%define SO_RCVTIMEO         20
%define SO_SNDTIMEO         21
%define IPPROTO_TCP         6
%define TCP_NODELAY         1
%define TCP_QUICKACK        12

; Linux io_uring ABI constants (x86-64)
%define IORING_SETUP_SQPOLL         2
%define IORING_SETUP_COOP_TASKRUN   256
%define IORING_SETUP_SINGLE_ISSUER  4096
%define IORING_SETUP_DEFER_TASKRUN  8192
%define IORING_ENTER_GETEVENTS      1
%define IORING_OFF_SQ_RING          0
%define IORING_OFF_CQ_RING          0x08000000
%define IORING_OFF_SQES             0x10000000
%define IORING_OP_NOP               0
%define IORING_OP_WRITEV            2
%define IORING_OP_ACCEPT            13
%define IORING_OP_CLOSE             19
%define IORING_OP_SEND              26
%define IORING_OP_RECV              27
%define F_GETFL             3
%define F_SETFL             4
%define EPOLL_CTL_ADD       1
%define EPOLL_CTL_DEL       2
%define EPOLLIN             0x0001
%define EPOLLERR            0x0008
%define EPOLLHUP            0x0010
%define EPOLLRDHUP          0x2000

; Signals
%define SIGINT              2
%define SIGKILL             9
%define SIGPIPE             13
%define SIGTERM             15
%define SIG_IGN             1
%define SA_RESTORER         0x04000000

; Poll events
%define POLLIN              1
%define POLLOUT             4
%define POLLRDHUP           0x2000
%define IOV_MAX             1024

; Clock IDs
%define CLOCK_REALTIME      0
%define CLOCK_MONOTONIC     1

; Linux struct stat (x86-64, 144 bytes) key offsets
%define STAT_SIZE           144
%define STAT_ST_MODE        24      ; uint32_t
%define STAT_ST_SIZE        48      ; int64_t
%define STAT_ST_MTIME       88      ; int64_t
%define S_IFMT              0xF000
%define S_IFDIR             0x4000
%define S_IFREG             0x8000

; ----------------------------------------------------------------------------
; Error Codes (wp_errno)
; ----------------------------------------------------------------------------
%define WP_OK               0
%define WP_ERR_OOM          1
%define WP_ERR_IO           2
%define WP_ERR_SYSCALL      3
%define WP_ERR_REGEX        4
%define WP_ERR_MYSQL        5
%define WP_ERR_FCGI         6
%define WP_ERR_XML          7
%define WP_ERR_PARSE        8
%define WP_ERR_INVALID      9
%define WP_ERR_EOF          10

; ----------------------------------------------------------------------------
; Arena Allocator Struct (32 bytes)
;   +0  base        uint8_t*   base address from mmap
;   +8  capacity    uint64_t   usable bytes (guard page sits at base+capacity)
;   +16 pos         uint64_t   current bump offset
;   +24 high_water  uint64_t   peak bytes ever allocated
; ----------------------------------------------------------------------------
%define ARENA_BASE          0
%define ARENA_CAP           8
%define ARENA_POS           16
%define ARENA_HIGH          24
%define ARENA_SIZE          32

%define ARENA_DEFAULT_GLOBAL_CAP  (16 * 1024 * 1024)   ; 16 MiB
%define ARENA_DEFAULT_REQ_CAP     (32 * 1024 * 1024)   ; 32 MiB

; ----------------------------------------------------------------------------
; Binary-safe String Struct (16 bytes)
;   +0  len         uint64_t   exact byte length (may contain embedded NULs)
;   +8  ptr         uint8_t*   pointer to bytes; ptr[len] == 0 always
; ----------------------------------------------------------------------------
%define STR_LEN             0
%define STR_PTR             8
%define STR_SIZE            16

; ----------------------------------------------------------------------------
; Dynamic String Buffer Struct (32 bytes)
;   +0  len         uint64_t   current byte length
;   +8  ptr         uint8_t*   buffer pointer
;   +16 cap         uint64_t   allocated byte capacity (excl. NUL sentinel)
;   +24 arena       Arena*     backing arena
; ----------------------------------------------------------------------------
%define BUF_LEN             0
%define BUF_PTR             8
%define BUF_CAP             16
%define BUF_ARENA           24
%define BUF_SIZE            32

; str_pad constants
%define STR_PAD_RIGHT       0
%define STR_PAD_LEFT        1
%define STR_PAD_BOTH        2

; ----------------------------------------------------------------------------
; PHP ZVal Tagged Union (24 bytes)
;   +0  type        uint64_t   Z_NULL..Z_OBJ
;   +8  val         int64_t / double / Str* / PhpArray*
;   +16 extra       uint64_t   class_name Str* for Z_OBJ (0 otherwise)
; ----------------------------------------------------------------------------
%define Z_NULL              0
%define Z_BOOL              1
%define Z_INT               2
%define Z_FLOAT             3
%define Z_STR               4
%define Z_ARRAY             5
%define Z_OBJ               6

%define ZVAL_TYPE           0
%define ZVAL_VAL            8
%define ZVAL_EXTRA          16
%define ZVAL_SIZE           24

; ----------------------------------------------------------------------------
; PhpArrayEntry Struct (56 bytes)
;   +0  key_is_int  uint64_t   1 if integer key, 0 if string key
;   +8  key_int     int64_t    integer key value (when key_is_int==1)
;   +16 key_str     Str*       string key pointer (when key_is_int==0)
;   +24 hash        uint64_t   FNV-1a 64-bit hash of key
;   +32 val         ZVal*      pointer to value ZVal
;   +40 prev        Entry*     previous entry in insertion order
;   +48 next        Entry*     next entry in insertion order
;   +56 hash_next   Entry*     next entry in hash bucket chain
; ----------------------------------------------------------------------------
%define ENTRY_KEY_IS_INT    0
%define ENTRY_KEY_INT       8
%define ENTRY_KEY_STR       16
%define ENTRY_HASH          24
%define ENTRY_VAL           32
%define ENTRY_PREV          40
%define ENTRY_NEXT          48
%define ENTRY_HASH_NEXT     56
%define ENTRY_SIZE          64

; ----------------------------------------------------------------------------
; PhpArray Struct (64 bytes)
;   +0  count       uint64_t   number of entries
;   +8  bucket_cap  uint64_t   power-of-2 bucket count
;   +16 buckets     Entry**    hash bucket array
;   +24 head        Entry*     first entry in insertion order
;   +32 tail        Entry*     last entry in insertion order
;   +40 iter        Entry*     current iteration cursor
;   +48 next_int    int64_t    next auto-assigned integer key (starts at 0)
;   +56 arena       Arena*     backing arena
; ----------------------------------------------------------------------------
%define ARR_COUNT           0
%define ARR_BUCKET_CAP      8
%define ARR_BUCKETS         16
%define ARR_HEAD            24
%define ARR_TAIL            32
%define ARR_ITER            40
%define ARR_NEXT_INT        48
%define ARR_ARENA           56
%define ARR_SIZE            64

; ----------------------------------------------------------------------------
; Regex Constants & Structs
; ----------------------------------------------------------------------------
%define REGEX_FLAG_I        0x01    ; case-insensitive
%define REGEX_FLAG_S        0x02    ; DOTALL (. matches \n)
%define REGEX_FLAG_M        0x04    ; MULTILINE (^/$ match line boundaries)
%define REGEX_FLAG_U        0x08    ; UNGREEDY (invert greediness)
%define REGEX_FLAG_X        0x10    ; EXTENDED (ignore whitespace & # comments)

%define PREG_PATTERN_ORDER  1
%define PREG_SET_ORDER      2
%define PREG_SPLIT_NO_EMPTY       1
%define PREG_SPLIT_DELIM_CAPTURE  2

%define REGEX_MAX_GROUPS    32      ; group 0..31

; Compiled Regex Struct (112 bytes)
;   +0   code          uint64_t*  array of 8-byte instructions
;   +8   code_len      uint64_t   number of instructions
;   +16  classes       uint8_t*   pool of 32-byte character class bitmaps
;   +24  class_cnt     uint64_t   number of bitmaps
;   +32  num_groups    uint64_t   highest capturing group number (0..31)
;   +40  flags         uint64_t   REGEX_FLAG_* bitmask
;   +48  prog_cnt      uint64_t   clamped OP_PROGRESS slot count (0..32)
;   +56  start_mode    uint8_t    0=NONE, 1=BOS, 2=BOL, 3=LIT, 4=LIT_CI, 5=BITMAP
;   +57  start_byte    uint8_t    first byte for LIT/LIT_CI
;   +58  req_byte      uint8_t    mandatory byte anywhere in subject
;   +59  req_kind      uint8_t    0=none, 1=exact, 2=ascii_ci_letter
;   +60  pfx_len       uint8_t    leading literal prefix length (0..8)
;   +61  pfx_ci        uint8_t    0=exact prefix, 1=ascii ci prefix
;   +64  pfx_bytes     uint8_t[8] leading literal prefix bytes
;   +72  start_bitmap  uint8_t[32] 256-bit first-byte bitmap
%define REGEX_CODE          0
%define REGEX_CODE_LEN      8
%define REGEX_CLASSES       16
%define REGEX_CLASS_CNT     24
%define REGEX_NUM_GROUPS    32
%define REGEX_FLAGS         40
%define REGEX_PROG_CNT      48
%define REGEX_START_MODE    56
%define REGEX_START_BYTE    57
%define REGEX_REQ_BYTE      58
%define REGEX_REQ_KIND      59
%define REGEX_PFX_LEN       60
%define REGEX_PFX_CI        61
%define REGEX_PFX_BYTES     64
%define REGEX_START_BITMAP  72
%define REGEX_PRUNE_TAB     104     ; v1.2: SplitPrune* table (NULL if none), indexed by SPLIT aux-1
%define REGEX_SIZE          112

; ----------------------------------------------------------------------------
; Encoding Constants
; ----------------------------------------------------------------------------
%define ENT_NOQUOTES        0
%define ENT_COMPAT          2
%define ENT_QUOTES          3
%define HTML_SPECIALCHARS   0
%define HTML_ENTITIES       1

; ----------------------------------------------------------------------------
; MySQL 4.1 Client Structs
; ----------------------------------------------------------------------------
%define MYSQL_COM_QUIT      0x01
%define MYSQL_COM_INIT_DB   0x02
%define MYSQL_COM_QUERY     0x03
%define MYSQL_COM_PING      0x0E
%define MYSQL_RESULT_OK     1       ; non-NULL sentinel for successful DML/DDL query

; MysqlConn Struct (128 bytes)
%define MYCONN_FD           0       ; int64_t socket fd (-1 if closed)
%define MYCONN_SEQ          8       ; uint64_t packet sequence id
%define MYCONN_CAPS         16      ; uint64_t server capabilities
%define MYCONN_AFFECTED     24      ; int64_t affected_rows
%define MYCONN_INSERT_ID    32      ; uint64_t last insert_id
%define MYCONN_ERRNO        40      ; uint64_t last error code
%define MYCONN_ERROR        48      ; Str* last error message
%define MYCONN_STATUS       56      ; uint64_t server status flags
%define MYCONN_WARN         64      ; uint64_t warning count
%define MYCONN_PROTO        72      ; uint64_t protocol version
%define MYCONN_ARENA        80      ; Arena* (global/connection arena)
%define MYCONN_RBUF         88      ; uint8_t* read buffer (64 KiB)
%define MYCONN_RPOS         96      ; uint64_t read buf offset
%define MYCONN_RLEN         104     ; uint64_t read buf valid len
%define MYCONN_RCAP         112     ; uint64_t read buf capacity
%define MYCONN_SIZE         128

; MysqlField Struct (48 bytes)
%define MYFLD_TABLE         0       ; Str*
%define MYFLD_NAME          8       ; Str*
%define MYFLD_ORG_NAME      16      ; Str*
%define MYFLD_LENGTH        24      ; uint64_t
%define MYFLD_TYPE          32      ; uint64_t
%define MYFLD_FLAGS         40      ; uint64_t
%define MYFLD_SIZE          48

; MysqlResult Struct (48 bytes)
%define MYRES_NUM_FIELDS    0       ; uint64_t
%define MYRES_NUM_ROWS      8       ; uint64_t
%define MYRES_FIELDS        16      ; MysqlField* array
%define MYRES_ROWS          24      ; Str*** (rows[r][c] is Str* or NULL)
%define MYRES_CUR_ROW       32      ; uint64_t fetch cursor
%define MYRES_ARENA         40      ; Arena*
%define MYRES_SIZE          48

; ----------------------------------------------------------------------------
; FastCGI 1.0 Constants
; ----------------------------------------------------------------------------
%define FCGI_VERSION_1      1
%define FCGI_BEGIN_REQUEST  1
%define FCGI_ABORT_REQUEST  2
%define FCGI_END_REQUEST    3
%define FCGI_PARAMS         4
%define FCGI_STDIN          5
%define FCGI_STDOUT         6
%define FCGI_STDERR         7
%define FCGI_DATA           8
%define FCGI_GET_VALUES     9
%define FCGI_GET_VALUES_RES 10
%define FCGI_UNKNOWN_TYPE   11

%define FCGI_RESPONDER      1
%define FCGI_KEEP_CONN      1
%define FCGI_REQUEST_COMPLETE 0
%define FCGI_UNKNOWN_ROLE   3

; ----------------------------------------------------------------------------
; gettext .mo File Struct (64 bytes)
; ----------------------------------------------------------------------------
%define MO_DATA             0       ; uint8_t* raw file bytes
%define MO_LEN              8       ; uint64_t file length
%define MO_BIG_ENDIAN       16      ; uint64_t 0=LE, 1=BE
%define MO_COUNT            24      ; uint64_t number of strings
%define MO_ORIG_OFF         32      ; uint64_t offset of originals table
%define MO_TRANS_OFF        40      ; uint64_t offset of translations table
%define MO_NPLURALS         48      ; uint64_t parsed nplurals (default 2)
%define MO_PLURAL_EXPR      56      ; Str* plural expression string
%define MO_SIZE             64

; ----------------------------------------------------------------------------
; XML Parser Struct (96 bytes)
; ----------------------------------------------------------------------------
%define XML_START_CB        0       ; void (*)(void* ctx, Str* name, PhpArray* attrs)
%define XML_END_CB          8       ; void (*)(void* ctx, Str* name)
%define XML_CDATA_CB        16      ; void (*)(void* ctx, Str* data)
%define XML_USER_DATA       24      ; void* ctx
%define XML_ERROR_CODE      32      ; uint64_t (0 = none)
%define XML_LINE            40      ; uint64_t 1-based line
%define XML_COL             48      ; uint64_t 1-based column
%define XML_CASE_FOLD       56      ; uint64_t 1 = uppercase tag/attr names (PHP default)
%define XML_SIZE            64

; ----------------------------------------------------------------------------
; Request Guard / Non-local Jump Buffer (64 bytes) for wp_die / exit
;   +0  rbx, +8 rbp, +16 r12, +24 r13, +32 r14, +40 r15, +48 rsp, +56 rip
; ----------------------------------------------------------------------------
%define JMPBUF_SIZE         64

%endif ; WP_RUNTIME_INC
