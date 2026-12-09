; ============================================================================
; src/a6_internal.inc — Intra-Module A6 Structs & Internal Declarations
; Owned exclusively by Agent A6.
; ============================================================================
%ifndef A6_INTERNAL_INC
%define A6_INTERNAL_INC

%define WP_IMPL_FEEDS_A6
%include "wp_api.inc"

; ----------------------------------------------------------------------------
; IXR Struct Layouts (wp-includes/class-IXR.php)
; ----------------------------------------------------------------------------
%define IXR_VAL_DATA          0     ; ZVal*
%define IXR_VAL_TYPE          8     ; Str* ("boolean","int","double","string","array","struct","date","base64")
%define IXR_VAL_SIZE          16

%define IXR_MSG_MESSAGE       0     ; Str*
%define IXR_MSG_TYPE          8     ; Str* ("methodCall" | "methodResponse" | "fault")
%define IXR_MSG_FAULT_CODE    16    ; int64_t
%define IXR_MSG_FAULT_STR     24    ; Str*
%define IXR_MSG_METHOD_NAME   32    ; Str*
%define IXR_MSG_PARAMS        40    ; PhpArray*
%define IXR_MSG_ARRAYSTRUCTS  48    ; PhpArray* (stack of PhpArray* zvals)
%define IXR_MSG_ARRAYTYPES    56    ; PhpArray* (stack of Str* "array"/"struct")
%define IXR_MSG_STRUCTNAMES   64    ; PhpArray* (stack of Str* member names)
%define IXR_MSG_CUR_TAG       72    ; Str*
%define IXR_MSG_CUR_CONTENTS  80    ; StrBuf*
%define IXR_MSG_PARSER        88    ; XmlParser*
%define IXR_MSG_SIZE          96

%define IXR_SRV_DATA          0     ; Str*
%define IXR_SRV_CALLBACKS     8     ; PhpArray* (method_name -> Z_INT fn_ptr)
%define IXR_SRV_MESSAGE       16    ; IXR_Message*
%define IXR_SRV_CAPABILITIES  24    ; PhpArray*
%define IXR_SRV_ERROR         32    ; ZVal* (IXR_Error* or NULL)
%define IXR_SRV_METHODS       40    ; PhpArray* (user methods before setCallbacks)
%define IXR_SRV_SIGNATURES    48    ; PhpArray* (for IXR_IntrospectionServer)
%define IXR_SRV_HELP          56    ; PhpArray* (for IXR_IntrospectionServer)
%define IXR_SRV_SIZE          64

%define IXR_REQ_METHOD        0     ; Str*
%define IXR_REQ_ARGS          8     ; PhpArray*
%define IXR_REQ_XML           16    ; Str*
%define IXR_REQ_SIZE          24

%define IXR_CLI_SERVER        0     ; Str*
%define IXR_CLI_PORT          8     ; int64_t
%define IXR_CLI_PATH          16    ; Str*
%define IXR_CLI_USERAGENT     24    ; Str*
%define IXR_CLI_RESPONSE      32    ; Str*
%define IXR_CLI_TIMEOUT       40    ; int64_t
%define IXR_CLI_VENDOR        48    ; Str*
%define IXR_CLI_MESSAGE       56    ; IXR_Message*
%define IXR_CLI_DEBUG         64    ; int64_t
%define IXR_CLI_ERROR         72    ; ZVal* (IXR_Error* or NULL)
%define IXR_CLI_CALLS         80    ; PhpArray* (for IXR_ClientMulticall)
%define IXR_CLI_SIZE          88

; ----------------------------------------------------------------------------
; POP3 Struct Layout (wp-includes/class-pop3.php)
; ----------------------------------------------------------------------------
%define POP3_ERROR            0     ; Str*
%define POP3_TIMEOUT          8     ; int64_t
%define POP3_COUNT            16    ; int64_t
%define POP3_BUFFER           24    ; int64_t
%define POP3_FP               32    ; int64_t (-1 if closed)
%define POP3_MAILSERVER       40    ; Str*
%define POP3_DEBUG            48    ; int64_t
%define POP3_BANNER           56    ; Str*
%define POP3_RFC1939          64    ; int64_t
%define POP3_ALLOWAPOP        72    ; int64_t
%define POP3_SIZE             80

; ----------------------------------------------------------------------------
; Intra-A6 Exports: feed-functions.asm
; ----------------------------------------------------------------------------
%ifndef A6_IMPL_FEED_FUNCS
extern rss_enclosure                ; void (void)
extern permalink_single_rss         ; void (Str* file_or_null)
extern comments_rss                 ; Str* (Str* filename_or_null)
extern a6_start_wp                  ; void (void)
extern a6_get_post_time             ; Str* (Str* fmt, int64_t gmt)
extern a6_get_comment_time          ; Str* (Str* fmt, int64_t gmt)
extern a6_escape_cdata              ; Str* (Str* s) — replaces "]]>" with "]]&gt;"
extern a6_arr_get_str               ; Str* (PhpArray* arr, const char* key) — returns "" if missing
extern a6_arr_get_int               ; int64_t (PhpArray* arr, const char* key) — returns 0 if missing
extern a6_get_settings_cstr         ; Str* (const char* key) — never NULL (returns "" if NULL)
extern a6_get_option_cstr           ; Str* (const char* key) — never NULL
extern a6_bloginfo_cstr             ; void (const char* key)
extern a6_bloginfo_rss_cstr         ; void (const char* key)
extern a6_get_bloginfo_cstr         ; Str* (const char* key)
extern a6_translate_cstr            ; Str* (const char* text)
extern a6_echo_translate_cstr       ; void (const char* text)
extern a6_apply_filter_str          ; Str* (const char* tag, Str* val)
extern a6_do_action_0               ; void (const char* tag)
extern a6_do_action_1_str           ; void (const char* tag, Str* arg)
extern a6_do_action_1_int           ; void (const char* tag, int64_t arg)
extern a6_send_xml_header           ; void (const char* prefix_cstr) — prefix + blog_charset
extern a6_resolve_ipv4              ; uint32_t (Str* host) — network byte order, 0 on failure
extern a6_sock_read_line            ; Str* (int64_t fd, int64_t max_len) — NULL on EOF/err
%endif

; ----------------------------------------------------------------------------
; Intra-A6 Exports: Feed Handlers
; ----------------------------------------------------------------------------
%ifndef A6_IMPL_WP_FEED
extern wp_feed_handler
%endif
%ifndef A6_IMPL_WP_RSS
extern wp_rss_handler
%endif
%ifndef A6_IMPL_WP_RSS2
extern wp_rss2_handler
%endif
%ifndef A6_IMPL_WP_COMMENTSRSS2
extern wp_commentsrss2_handler
%endif
%ifndef A6_IMPL_WP_ATOM
extern wp_atom_handler
%endif
%ifndef A6_IMPL_WP_RDF
extern wp_rdf_handler
%endif
%ifndef A6_IMPL_WP_LINKS_OPML
extern wp_links_opml_handler
%endif

; ----------------------------------------------------------------------------
; Intra-A6 Exports: class-IXR.asm
; ----------------------------------------------------------------------------
%ifndef A6_IMPL_IXR
extern IXR_Value_new                ; IXR_Value* (ZVal* data, Str* type_or_null)
extern IXR_Value_calculateType      ; Str* (IXR_Value* self)
extern IXR_Value_getXml             ; Str* (IXR_Value* self)
extern IXR_Value_isStruct           ; int64_t (PhpArray* arr)
extern IXR_Message_new              ; IXR_Message* (Str* message)
extern IXR_Message_parse            ; int64_t (IXR_Message* self)
extern IXR_Message_tag_open         ; void (void* ctx, Str* tag, PhpArray* attrs)
extern IXR_Message_cdata            ; void (void* ctx, Str* cdata)
extern IXR_Message_tag_close        ; void (void* ctx, Str* tag)
extern IXR_Server_new               ; IXR_Server* (PhpArray* callbacks, Str* data_or_null)
extern IXR_Server_init              ; IXR_Server* (PhpArray* callbacks) — setup without auto-serve
extern IXR_Server_serve             ; void (IXR_Server* self, Str* data_or_null)
extern IXR_Server_process           ; Str* (IXR_Server* self, Str* data) — returns full response XML (no exit)
extern IXR_Server_call              ; ZVal* (IXR_Server* self, Str* methodname, PhpArray* args)
extern IXR_Server_error             ; void (IXR_Server* self, ZVal* err_or_code, Str* msg_or_null)
extern IXR_Server_output            ; void (IXR_Server* self, Str* xml)
extern IXR_Server_hasMethod         ; int64_t (IXR_Server* self, Str* method)
extern IXR_Server_setCapabilities   ; void (IXR_Server* self)
extern IXR_Server_getCapabilities   ; ZVal* (IXR_Server* self, ZVal* args)
extern IXR_Server_setCallbacks      ; void (IXR_Server* self)
extern IXR_Server_listMethods       ; ZVal* (IXR_Server* self, ZVal* args)
extern IXR_Server_multiCall         ; ZVal* (IXR_Server* self, ZVal* methodcalls)
extern IXR_Request_new              ; IXR_Request* (Str* method, PhpArray* args)
extern IXR_Request_getLength        ; int64_t (IXR_Request* self)
extern IXR_Request_getXml           ; Str* (IXR_Request* self)
extern IXR_Client_new               ; IXR_Client* (Str* server, Str* path, int64_t port, int64_t timeout, Str* vendor)
extern IXR_Client_query             ; int64_t (IXR_Client* self, Str* method, PhpArray* args)
extern IXR_Client_getResponse       ; ZVal* (IXR_Client* self)
extern IXR_Client_isError           ; int64_t (IXR_Client* self)
extern IXR_Client_getErrorCode      ; int64_t (IXR_Client* self)
extern IXR_Client_getErrorMessage   ; Str* (IXR_Client* self)
extern IXR_Error_new                ; ZVal* (int64_t code, Str* message)
extern IXR_Error_is_error           ; int64_t (ZVal* v)
extern IXR_Error_getXml             ; Str* (ZVal* err)
extern IXR_Date_new                 ; ZVal* (Str* time_str_or_ts)
extern IXR_Date_is_date             ; int64_t (ZVal* v)
extern IXR_Date_getIso              ; Str* (ZVal* dt)
extern IXR_Date_getXml              ; Str* (ZVal* dt)
extern IXR_Date_getTimestamp        ; int64_t (ZVal* dt)
extern IXR_Base64_new               ; ZVal* (Str* data)
extern IXR_Base64_is_base64         ; int64_t (ZVal* v)
extern IXR_Base64_getXml            ; Str* (ZVal* b64)
extern IXR_IntrospectionServer_new  ; IXR_Server* (void)
extern IXR_ClientMulticall_new      ; IXR_Client* (Str* server, Str* path, int64_t port)
extern IXR_ClientMulticall_addCall  ; void (IXR_Client* self, Str* method, PhpArray* args)
extern IXR_ClientMulticall_query    ; int64_t (IXR_Client* self)
%endif

; ----------------------------------------------------------------------------
; Intra-A6 Exports: xmlrpc.asm, wp-login.asm, wp-register.asm, class-pop3.asm, wp-mail.asm
; ----------------------------------------------------------------------------
%ifndef A6_IMPL_XMLRPC
extern wp_xmlrpc_handler
extern wp_xmlrpc_server_init        ; IXR_Server* (void) — for unit testing
extern xmlrpc_sayHello              ; ZVal* (IXR_Server*, ZVal*)
extern xmlrpc_addTwoNumbers         ; ZVal* (IXR_Server*, ZVal*)
%endif

%ifndef A6_IMPL_LOGIN
extern wp_login_handler
%endif

%ifndef A6_IMPL_REGISTER
extern wp_register_handler
%endif

%ifndef A6_IMPL_POP3
extern POP3_new                     ; POP3* (Str* server, int64_t timeout)
extern POP3_update_timer            ; int64_t (POP3* self)
extern POP3_connect                 ; int64_t (POP3* self, Str* server, int64_t port)
extern POP3_noop                    ; int64_t (POP3* self)
extern POP3_user                    ; int64_t (POP3* self, Str* user)
extern POP3_pass                    ; int64_t (POP3* self, Str* pass)
extern POP3_apop                    ; int64_t (POP3* self, Str* login, Str* pass)
extern POP3_login                   ; int64_t (POP3* self, Str* login, Str* pass)
extern POP3_top                     ; PhpArray* (POP3* self, int64_t msgNum, int64_t numLines)
extern POP3_pop_list                ; ZVal* (POP3* self, Str* msgNum_or_null)
extern POP3_get                     ; PhpArray* (POP3* self, int64_t msgNum)
extern POP3_last                    ; ZVal* (POP3* self, Str* type_or_null)
extern POP3_reset                   ; int64_t (POP3* self)
extern POP3_send_cmd                ; Str* (POP3* self, Str* cmd)
extern POP3_quit                    ; int64_t (POP3* self)
extern POP3_popstat                 ; PhpArray* (POP3* self)
extern POP3_uidl                    ; ZVal* (POP3* self, Str* msgNum_or_null)
extern POP3_delete                  ; int64_t (POP3* self, int64_t msgNum)
extern POP3_is_ok                   ; int64_t (POP3* self, Str* cmd)
extern POP3_strip_clf               ; Str* (POP3* self, Str* text)
extern POP3_parse_banner            ; Str* (POP3* self, Str* server_text)
%endif

%ifndef A6_IMPL_MAIL
extern wp_mail_handler
%endif

%endif ; A6_INTERNAL_INC
