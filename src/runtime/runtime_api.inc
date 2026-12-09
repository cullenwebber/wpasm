; ============================================================================
; runtime_api.inc — External Symbol Declarations for WP 1.5.2 Runtime (v1.0)
; Include this in any module calling runtime functions.
; ============================================================================
%ifndef WP_RUNTIME_API_INC
%define WP_RUNTIME_API_INC

%include "runtime.inc"

; --- sys.asm ---
extern wp_errno
extern sys_open, sys_read, sys_write, sys_close
extern sys_stat, sys_fstat, sys_lseek, sys_access
extern sys_unlink, sys_rename, sys_mkdir, sys_chmod
extern sys_getdents64, sys_getcwd, sys_chdir
extern sys_mmap, sys_munmap, sys_mprotect
extern sys_socket, sys_connect, sys_bind, sys_listen, sys_accept, sys_setsockopt
extern sys_poll, sys_read_exact, sys_write_all, sys_writev_all
extern sys_io_uring_setup, sys_io_uring_enter, sys_io_uring_register
extern sys_time, sys_time_mono, sys_gettimeofday, sys_clock_gettime, sys_nanosleep
extern sys_getpid, sys_fork, sys_wait4, sys_kill, sys_exit_group
extern sys_ignore_sigpipe, sys_install_shutdown_handlers, g_shutdown_flag
extern sys_read_file_all, sys_write_file_all
extern tcp_connect_ipv4, tcp_connect_unix
extern wp_srand, wp_rand
extern wp_setjmp, wp_longjmp, wp_request_guard, wp_die_abort

; --- arena.asm ---
extern g_arena_global, g_arena_req
extern arena_init, arena_alloc, arena_alloc_aligned, arena_calloc
extern arena_reset, arena_destroy, arena_used
extern req_alloc, req_calloc, global_alloc, global_calloc
extern rt_memcpy, rt_memmove, rt_memset, rt_memcmp, rt_memchr, rt_strlen

; --- buf.asm ---
extern buf_init, buf_init_arena, buf_reserve
extern buf_append, buf_append_str, buf_append_cstr, buf_append_byte
extern buf_append_i64, buf_append_u64, buf_append_hex_u64
extern buf_clear, buf_to_str

; --- str.asm ---
extern str_new, str_from_cstr, str_from_arena, str_empty, str_clone, str_concat
extern str_eq, str_ieq, str_cmp, str_casecmp
extern str_pos, str_rpos, str_ipos, str_strstr, str_istr
extern str_substr, str_trim, str_ltrim, str_rtrim
extern str_tolower, str_toupper
extern str_replace, str_tr, str_tr_array, str_repeat, str_pad
extern str_explode, str_implode
extern str_addslashes, str_stripslashes, str_strip_tags
extern str_intval, str_is_numeric, str_base_convert, str_dechex, str_hexdec
extern str_ord, str_chr, str_from_i64
extern str_dirname, str_basename

; --- array.asm ---
extern zval_null, zval_bool, zval_int, zval_float, zval_str, zval_array, zval_obj
extern zval_to_bool, zval_to_int, zval_to_str, zval_eq
extern php_key_canonicalize
extern arr_new, arr_new_arena, arr_new_cap, arr_clone
extern arr_set_str, arr_set_int, arr_set_cstr, arr_push
extern arr_get_str, arr_get_int, arr_get_cstr
extern arr_isset_str, arr_isset_int, arr_key_exists_str, arr_key_exists_int
extern arr_unset_str, arr_unset_int
extern arr_count, arr_keys, arr_values
extern arr_merge, arr_slice, arr_shift, arr_pop, arr_unshift
extern arr_unique, arr_reverse, arr_in_array, arr_search
extern arr_sort, arr_ksort, arr_natcasesort, arr_uksort
extern arr_diff, arr_flip, arr_change_key_case
extern arr_iter_reset, arr_iter_next
extern php_serialize, php_unserialize

; --- regex.asm ---
extern regex_compile, regex_compile_raw
extern regex_match, regex_match_pat, regex_match_all
extern regex_replace, regex_replace_cb, regex_split, regex_quote
extern ereg_match, ereg_split

; --- crypto.asm ---
extern md5_raw, md5_hex, sha1_raw, sha1_hex

; --- encode.asm ---
extern base64_encode, base64_decode
extern urlencode, urldecode, rawurlencode, rawurldecode
extern htmlspecialchars, htmlentities, get_html_translation_table
extern parse_url
extern rt_uniqid, rt_version_compare, rt_unpack_u32_le, rt_unpack_u32_be, rt_gzinflate

; --- fmt.asm ---
extern rt_sprintf, rt_number_format

; --- date.asm ---
extern rt_time, rt_microtime, rt_gmdate, rt_date
extern rt_gmmktime, rt_mktime, rt_strtotime

; --- mysql.asm ---
extern mysql_connect, mysql_select_db, mysql_query, mysql_ping, mysql_is_alive, mysql_close
extern mysql_fetch_row, mysql_fetch_assoc, mysql_fetch_array
extern mysql_num_rows, mysql_num_fields, mysql_fetch_field, mysql_data_seek
extern mysql_affected_rows, mysql_insert_id, mysql_errno, mysql_error
extern mysql_escape_string
extern mysql_encode_lenenc, mysql_decode_lenenc
extern mysql_scramble_41, mysql_scramble_old
extern mysql_parse_handshake_buf, mysql_parse_resultset_buf

; --- http.asm ---
extern g_SERVER, g_GET, g_POST, g_COOKIE, g_REQUEST, g_FILES
extern http_init_request, http_parse_str, http_parse_cookies, http_parse_multipart
extern http_resp_init, http_header, http_setcookie
extern http_write, http_echo, http_echo_cstr
extern ob_start, ob_get_contents, ob_end_clean, ob_end_flush
extern http_build_cgi_response, http_build_cgi_headers, http_get_status_code
extern http_build_http11_headers, http_resp_is_cacheable

; --- fcgi.asm ---
extern fcgi_parse_nvpairs, fcgi_encode_record, fcgi_encode_end_request
extern fcgi_listen_tcp, fcgi_listen_unix, fcgi_serve_loop

; --- turbo.asm, gzip.asm & http_server.asm ---
extern g_turbo_shm
extern turbo_init, turbo_invalidate, turbo_hash, turbo_is_cacheable_uri
extern turbo_lookup_http, turbo_lookup_fcgi, turbo_store
extern rt_gzip_compress
extern http_listen_tcp, http_serve_loop

; --- gettext.asm ---
extern mo_load_buf, mo_load_file, mo_translate, mo_ngettext, mo_eval_plural

; --- hooks.asm ---
extern hooks_init, add_filter, remove_filter, apply_filters
extern add_action, remove_action, do_action

; --- xml.asm ---
extern xml_parser_create, xml_set_element_handler, xml_set_character_data_handler
extern xml_set_user_data, xml_set_case_folding, xml_parse
extern xml_get_error_code, xml_get_current_line_number, xml_get_current_column_number

%endif ; WP_RUNTIME_API_INC
