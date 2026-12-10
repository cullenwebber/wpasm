bits 64
default rel

%include "admin_internal.inc"
%define WP_SHOP_COMMON
%include "wp-content/plugins/wp-shop/wp-shop.inc"

extern add_query_arg
extern wp_prime_posts, g_arena_req_gen
extern shop_init, shop_wp_head, shop_the_content, shop_posts_where, shop_template_redirect
extern shop_admin_menu, shop_admin_head

section .rodata
DEFSTR plugin_file, "wp-shop.php"
DEFSTR active_plugins, "active_plugins"
DEFSTR hook_init, "init"
DEFSTR hook_wp_head, "wp_head"
DEFSTR hook_content, "the_content"
DEFSTR hook_admin_menu, "admin_menu"
DEFSTR hook_posts_where, "posts_where"
DEFSTR hook_template_redirect, "template_redirect"
DEFSTR hook_admin_head, "admin_head"

DEFSTR opt_version, "shop_db_version"
DEFSTR opt_currency, "shop_currency_symbol"
DEFSTR opt_code, "shop_currency_code"
DEFSTR opt_shipping, "shop_shipping"
DEFSTR opt_cart, "shop_cart_page"
DEFSTR opt_paypal, "shop_paypal_email"
DEFSTR opt_cheque, "shop_cheque_payable"
DEFSTR opt_test, "shop_test_gateway"
DEFSTR version, "1"
DEFSTR dollar, "$"
DEFSTR usd, "USD"
DEFSTR zero, "0"
DEFSTR empty, ""
DEFSTR desc_currency, "Shop currency symbol"
DEFSTR desc_code, "Shop ISO currency code (PayPal)"
DEFSTR desc_shipping, "Flat shipping charge per order, in cents"
DEFSTR desc_cart, "Page ID that shows the cart and checkout"
DEFSTR desc_paypal, "PayPal account e-mail; blank disables PayPal"
DEFSTR desc_cheque, "Cheque payee and postal address; blank disables cheques"
DEFSTR desc_test, "Accept test card payments (no money is taken)"
DEFSTR orders_suffix, "shop_orders"
DEFSTR items_suffix, "shop_order_items"

DEFSTR create_orders, `CREATE TABLE IF NOT EXISTS %s (\n\
  order_id bigint(20) unsigned NOT NULL auto_increment,\n\
  order_key varchar(32) NOT NULL default '',\n\
  order_date datetime NOT NULL default '0000-00-00 00:00:00',\n\
  order_status varchar(20) NOT NULL default 'pending',\n\
  customer_name varchar(100) NOT NULL default '',\n\
  customer_email varchar(100) NOT NULL default '',\n\
  customer_address text NOT NULL,\n\
  customer_note text NOT NULL,\n\
  payment_method varchar(20) NOT NULL default '',\n\
  subtotal int(11) NOT NULL default '0',\n\
  shipping int(11) NOT NULL default '0',\n\
  total int(11) NOT NULL default '0',\n\
  PRIMARY KEY  (order_id),\n\
  KEY order_status (order_status)\n)`
DEFSTR create_items, `CREATE TABLE IF NOT EXISTS %s (\n\
  item_id bigint(20) unsigned NOT NULL auto_increment,\n\
  order_id bigint(20) unsigned NOT NULL default '0',\n\
  post_id bigint(20) unsigned NOT NULL default '0',\n\
  item_name varchar(200) NOT NULL default '',\n\
  item_sku varchar(64) NOT NULL default '',\n\
  unit_price int(11) NOT NULL default '0',\n\
  quantity int(11) NOT NULL default '0',\n\
  PRIMARY KEY  (item_id),\n\
  KEY order_id (order_id)\n)`
DEFSTR select_order, "SELECT * FROM %s WHERE order_id = %d"
DEFSTR select_items, "SELECT * FROM %s WHERE order_id = %d ORDER BY item_id ASC"
DEFSTR select_key, "SELECT order_key FROM %s WHERE order_id = %d"

DEFSTR status_pending, "pending"
DEFSTR status_paid, "paid"
DEFSTR status_shipped, "shipped"
DEFSTR status_cancelled, "cancelled"
DEFSTR label_pending, "Pending payment"
DEFSTR label_paid, "Paid"
DEFSTR label_shipped, "Shipped"
DEFSTR label_cancelled, "Cancelled"
align 8
statuses: dq status_pending, status_paid, status_shipped, status_cancelled, 0
status_labels: dq label_pending, label_paid, label_shipped, label_cancelled

DEFSTR key_price, "price"
DEFSTR key_sku, "sku"
DEFSTR key_stock, "stock"
DEFSTR key_post_title, "post_title"
DEFSTR key_shop_key, "shop_key"
DEFSTR key_shop_order, "shop_order"
DEFSTR key_order_id, "order_id"
DEFSTR key_item_name, "item_name"
DEFSTR key_item_sku, "item_sku"
DEFSTR key_unit_price, "unit_price"
DEFSTR key_quantity, "quantity"
DEFSTR key_subtotal, "subtotal"
DEFSTR key_shipping, "shipping"
DEFSTR key_total, "total"
DEFSTR stock_pattern, "/^[0-9]+$/"
DEFSTR key_image, "image"
DEFSTR opt_siteurl, "siteurl"
DEFSTR scheme_sep, "://"
DEFSTR slash, "/"
DEFSTR opt_shop_page, "shop_shop_page"
DEFSTR desc_shop_page, "Page ID that lists every product"
DEFSTR select_products, "SELECT p.ID FROM %s p, "
DEFSTR select_products_2, " m WHERE m.post_id = p.ID AND m.meta_key = 'price' AND p.post_status = 'publish' ORDER BY p.post_date DESC, p.ID DESC LIMIT 60"

DEFSTR fmt_amount, "%d.%02d"
DEFSTR fmt_fraction, ".%02d"
DEFSTR table_open, "<table"
DEFSTR header_item, `>\n<tr><th>`
DEFSTR header_num, '</th><th class="num">'
DEFSTR header_end, `</th></tr>\n`
DEFSTR label_item, "Item"
DEFSTR label_price, "Price"
DEFSTR label_qty, "Qty"
DEFSTR label_total, "Total"
DEFSTR item_row, "<tr"
DEFSTR item_alt, ' class="alternate"'
DEFSTR item_cell, "><td>"
DEFSTR item_sku_open, " <small>("
DEFSTR item_sku_end, ")</small>"
DEFSTR cell_num, '</td><td class="num">'
DEFSTR item_end, `</td></tr>\n`
DEFSTR subtotal_open, '<tr><td colspan="3">'
DEFSTR total_open, '<tr class="shop-total"><td colspan="3"><strong>'
DEFSTR total_mid, '</strong></td><td class="num"><strong>'
DEFSTR table_end, `</strong></td></tr>\n</table>\n`
DEFSTR label_subtotal, "Subtotal"
DEFSTR label_shipping, "Shipping"

DEFSTR s_publish, "publish"
c_post_status: db "post_status", 0
c_post_title:  db "post_title", 0
c_ID:          db "ID", 0
c_post_id:     db "post_id", 0
c_meta_key:    db "meta_key", 0
c_meta_value:  db "meta_value", 0
sql_meta_in_1: db "SELECT post_id, meta_key, meta_value FROM ", 0
sql_meta_in_2: db " WHERE meta_key IN ('price','sku','stock','image') AND post_id IN (", 0
align 8
s_empty_str:   dq 0, s_empty_bytes
s_empty_bytes: db 0

section .bss
g_shop_meta:     resq 1
g_shop_meta_gen: resq 1

section .text

%macro REGISTER_SHOP_HOOK 4
    lea rdi, [%1]
    lea rsi, [%2]
    mov edx, %3
    mov ecx, 1
    call %4
%endmacro

; source: plugins/wp-shop.php:795
global wp_shop_boot
wp_shop_boot:
    push rbx
    lea rdi, [active_plugins]
    call get_option_zval
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov rax, [rax + ZVAL_VAL]
    mov rbx, [rax + ARR_HEAD]
.next:
    test rbx, rbx
    jz .done
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    mov rdi, rax
    lea rsi, [plugin_file]
    call str_eq
    test rax, rax
    jnz .active
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .next
.active:
    REGISTER_SHOP_HOOK hook_init, shop_init, 10, add_action
    REGISTER_SHOP_HOOK hook_wp_head, shop_wp_head, 10, add_action
    REGISTER_SHOP_HOOK hook_content, shop_the_content, 20, add_filter
    REGISTER_SHOP_HOOK hook_posts_where, shop_posts_where, 10, add_filter
    REGISTER_SHOP_HOOK hook_template_redirect, shop_template_redirect, 10, add_action
    REGISTER_SHOP_HOOK hook_admin_menu, shop_admin_menu, 10, add_action
    REGISTER_SHOP_HOOK hook_admin_head, shop_admin_head, 10, add_action
.done:
    pop rbx
    ret

global shop_is_installed
shop_is_installed:
    sub rsp, 8
    lea rdi, [opt_version]
    call get_settings
    mov rdi, rax
    lea rsi, [version]
    call str_eq
    add rsp, 8
    ret

; source: plugins/wp-shop.php:25
global shop_orders_table
shop_orders_table:
    mov rdi, [g_table_prefix]
    lea rsi, [orders_suffix]
    jmp str_concat

global shop_items_table
shop_items_table:
    mov rdi, [g_table_prefix]
    lea rsi, [items_suffix]
    jmp str_concat

%macro INSTALL_OPTION 3
    lea rdi, [%1]
    lea rsi, [%2]
    lea rdx, [%3]
    xor ecx, ecx
    call add_option
%endmacro

; source: plugins/wp-shop.php:147
global shop_install
shop_install:
    sub rsp, 8
    call shop_is_installed
    test rax, rax
    jnz .done
    call shop_orders_table
    mov rsi, rax
    lea rdi, [create_orders]
    call adm_sprintf1
    mov rdi, rax
    call wpdb_query
    call shop_items_table
    mov rsi, rax
    lea rdi, [create_items]
    call adm_sprintf1
    mov rdi, rax
    call wpdb_query

    INSTALL_OPTION opt_currency, dollar, desc_currency
    INSTALL_OPTION opt_code, usd, desc_code
    INSTALL_OPTION opt_shipping, zero, desc_shipping
    INSTALL_OPTION opt_cart, zero, desc_cart
    INSTALL_OPTION opt_shop_page, zero, desc_shop_page
    INSTALL_OPTION opt_paypal, empty, desc_paypal
    INSTALL_OPTION opt_cheque, empty, desc_cheque
    INSTALL_OPTION opt_test, zero, desc_test
    lea rdi, [opt_version]
    lea rsi, [version]
    call update_option_str
.done:
    add rsp, 8
    ret

; source: plugins/wp-shop.php:31
global shop_parse_cents
shop_parse_cents:
    xor eax, eax               ; whole dollars
    test rdi, rdi
    jz .done
    mov rsi, [rdi + STR_PTR]
    mov rcx, [rdi + STR_LEN]
    xor r8d, r8d               ; fractional cents
    xor r9d, r9d               ; 0 before dot, otherwise fractional weight
.whole:
    test rcx, rcx
    jz .combine
    movzx r10d, byte [rsi]
    inc rsi
    dec rcx
    cmp r10b, '.'
    je .dot
    sub r10d, '0'
    cmp r10d, 9
    ja .whole
    imul eax, eax, 10
    add eax, r10d
    ; Keep just the last seven whole-part digits.
    xor edx, edx
    mov edi, 10000000
    div edi
    mov eax, edx
    jmp .whole
.dot:
    mov r9d, 10
.fraction:
    test rcx, rcx
    jz .combine
    movzx r10d, byte [rsi]
    inc rsi
    dec rcx
    sub r10d, '0'
    cmp r10d, 9
    ja .fraction
    imul r10d, r9d
    add r8d, r10d
    cmp r9d, 1
    je .combine
    mov r9d, 1
    jmp .fraction
.combine:
    imul eax, eax, 100
    add eax, r8d
.done:
    ret

; source: plugins/wp-shop.php:46
global shop_money
shop_money:
    push rbx
    push r12
    push r13
    mov rax, rdi
    cqo
    mov ecx, 100
    idiv rcx
    mov rbx, rax
    mov r12, rdx
    lea rdi, [opt_currency]
    call get_settings
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r13, rax
    mov rdi, rbx
    call shop_group_whole
    mov rdi, r13
    mov rsi, rax
    call str_concat
    mov r13, rax
    mov rdi, r12
    call str_from_i64
    mov rsi, rax
    lea rdi, [fmt_fraction]
    call adm_sprintf1
    mov rsi, rax
    mov rdi, r13
    call str_concat
    pop r13
    pop r12
    pop rbx
    ret

; The integer part of PHP number_format with no decimal places.
shop_group_whole:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    call str_from_i64
    mov rbx, [rax + STR_PTR]
    mov r12, [rax + STR_LEN]
    mov rdi, rsp
    mov esi, 32
    call buf_init
    cmp byte [rbx], '-'
    jne .first
    mov rdi, rsp
    mov esi, '-'
    call buf_append_byte
    inc rbx
    dec r12
.first:
    mov rax, r12
    xor edx, edx
    mov ecx, 3
    div rcx
    mov r13d, 3
    test rdx, rdx
    cmovnz r13, rdx
.group:
    mov rdi, rsp
    mov rsi, rbx
    mov rdx, r13
    call buf_append
    add rbx, r13
    sub r12, r13
    jz .done
    mov rdi, rsp
    mov esi, ','
    call buf_append_byte
    mov r13d, 3
    jmp .group
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:519, 777
global shop_cents_plain
shop_cents_plain:
    push rbx
    push r12
    sub rsp, 8
    mov rax, rdi
    cqo
    mov ecx, 100
    idiv rcx
    mov r12, rdx
    mov rdi, rax
    call str_from_i64
    mov rbx, rax
    mov rdi, r12
    call str_from_i64
    mov rdx, rax
    mov rsi, rbx
    lea rdi, [fmt_amount]
    call adm_sprintf2
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:128
global shop_status_label
shop_status_label:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    xor r12d, r12d
.loop:
    lea rax, [statuses]
    mov rsi, [rax + r12*8]
    test rsi, rsi
    jz .escape
    mov rdi, rbx
    call str_eq
    test rax, rax
    jnz .translate
    inc r12
    jmp .loop
.translate:
    lea rax, [status_labels]
    mov rdi, [rax + r12*8]
    lea rax, [__]
    jmp .tail
.escape:
    mov rdi, rbx
    lea rax, [wp_specialchars]
.tail:
    xor esi, esi
    add rsp, 8
    pop r12
    pop rbx
    jmp rax

; source: plugins/wp-shop.php:138
global shop_statuses
shop_statuses:
    lea rax, [statuses]
    ret

; source: plugins/wp-shop.php shop_image_url()
; trim; '' or anything containing "://" is returned as-is, else siteurl . '/' . ltrim($v, '/')
global shop_image_url
shop_image_url:
    push rbx
    xor esi, esi
    call str_trim
    mov rbx, rax
    cmp qword [rax + STR_LEN], 0
    je .ret
    mov rdi, rax
    lea rsi, [scheme_sep]
    xor edx, edx
    call str_pos
    test rax, rax
    jns .ret
    mov rdi, rbx
    lea rsi, [slash]
    call str_ltrim
    mov rbx, rax
    lea rdi, [opt_siteurl]
    call get_settings
    mov rdi, rax
    lea rsi, [slash]
    mov rdx, rbx
    call adm_str_cat3
    mov rbx, rax
.ret:
    mov rax, rbx
    pop rbx
    ret

; source: plugins/wp-shop.php shop_get_products()
; PhpArray* of ZVal int (ShopProduct*), in query order, skipping unavailable products.
global shop_get_products
shop_get_products:
    push rbx
    push r12
    push r13
    mov rdi, [g_wpdb + WPDB_POSTS]
    lea rsi, [select_products]
    mov rdx, [g_wpdb + WPDB_POSTMETA]
    call shop_cat3_sql
    mov rdi, rax
    xor esi, esi
    call wpdb_get_col
    mov r12, rax
    call arr_new
    mov rbx, rax
    test r12, r12
    jz .done
    mov rdi, r12
    mov esi, SHOP_PRIME_VALUES
    call shop_prime             ; 2 queries for every product instead of 5 each
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .done
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_int
    mov rdi, rax
    call shop_get_product
    test rax, rax
    jz .next
    mov rdi, rax
    call zval_int
    mov rdi, rbx
    mov rsi, rax
    call arr_push
.next:
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; "SELECT p.ID FROM " . posts . " p, " . postmeta . " m WHERE ..."
shop_cat3_sql:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rdx
    lea rdi, [select_products]
    mov rsi, rbx
    call adm_sprintf1
    mov rdi, rax
    mov rsi, r12
    lea rdx, [select_products_2]
    call adm_str_cat3
    add rsp, 8
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:98 (wpasm: batched, cache-first lookups)
; ShopProduct* shop_get_product(int64 id) -- NULL unless a published post with a price.
; Post row comes from the post cache (get_post); meta from _shop_meta, so products
; already in The Loop or primed by shop_prime cost zero queries.
global shop_get_product
shop_get_product:
    push rbx
    push r12
    push r13
    mov r12, rdi
    test r12, r12
    jle .none
    mov rdi, r12
    call get_post
    test rax, rax
    jz .none
    mov r13, rax                ; post row PhpArray*
    mov rdi, r13
    lea rsi, [c_post_status]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_publish]
    call str_eq
    test rax, rax
    jz .none
    mov rdi, r12
    lea rsi, [key_price]
    call _shop_meta
    cmp qword [rax + STR_LEN], 0
    je .none
    mov rbx, rax
    mov edi, SHOP_PRODUCT_SIZE
    call req_alloc
    test rax, rax
    jz .none
    xchg rbx, rax
    mov rdi, rax
    call shop_parse_cents
    mov [rbx + SHOP_PRODUCT_PRICE], rax
    mov [rbx + SHOP_PRODUCT_ID], r12
    mov rdi, r13
    lea rsi, [c_post_title]
    call adm_arr_str
    mov [rbx + SHOP_PRODUCT_TITLE], rax
    mov rdi, r12
    lea rsi, [key_sku]
    call _shop_meta
    mov [rbx + SHOP_PRODUCT_SKU], rax
    mov rdi, r12
    lea rsi, [key_stock]
    call _shop_meta
    mov r13, rax
    lea rdi, [stock_pattern]
    mov rsi, rax
    xor edx, edx
    call regex_match_pat
    test rax, rax
    mov rax, -1
    jz .store_stock
    mov rdi, r13
    mov esi, 10
    call str_intval
.store_stock:
    mov [rbx + SHOP_PRODUCT_STOCK], rax
    mov rdi, r12
    lea rsi, [key_image]
    call _shop_meta
    mov rdi, rax
    call shop_image_url
    mov [rbx + SHOP_PRODUCT_IMAGE], rax
    mov rax, rbx
    jmp .done
.none:
    xor eax, eax
.done:
    pop r13
    pop r12
    pop rbx
    ret

; PhpArray* _shop_meta_map() -- per-request map: post_id => array(meta_key => ZVal value).
; An entry exists for every id shop_prime has loaded (empty array = no shop meta).
_shop_meta_map:
    mov rax, [g_arena_req_gen]
    cmp rax, [g_shop_meta_gen]
    jne .reset
    mov rax, [g_shop_meta]
    test rax, rax
    jz .reset
    ret
.reset:
    mov [g_shop_meta_gen], rax
    sub rsp, 8
    call arr_new
    mov [g_shop_meta], rax
    add rsp, 8
    ret

; Str* _shop_meta(int64 id, Str* key) -- trim(shop_meta_raw()). Lookup order:
;   1. shop meta map (shop_prime)  2. WP's loop meta cache (update_post_caches)
;   3. miss: prime every post in The Loop if id is one of them, else just id (1 query)
_shop_meta:
    sub rsp, 8
    call shop_meta_raw
    mov rdi, rax
    xor esi, esi
    add rsp, 8
    jmp str_trim

; Str* shop_meta_raw(int64 id, Str* key) -- like get_post_meta($id, $key, true) as a
; string (untrimmed, '' if none), served from the shop meta map / loop meta cache.
global shop_meta_raw
shop_meta_raw:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov r12, rdi
    mov r13, rsi
    xor ebx, ebx                ; retried?
.again:
    call _shop_meta_map
    mov rdi, rax
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .try_wp_cache
    mov rdi, [rax + ZVAL_VAL]
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jz .empty
    jmp .str
.try_wp_cache:
    mov rdi, [g_cache_postmeta]
    test rdi, rdi
    jz .miss
    mov rsi, r12
    call arr_get_int
    test rax, rax
    jz .miss
    mov rdi, [rax + ZVAL_VAL]   ; key => list of values
    mov rsi, r13
    call arr_get_str
    test rax, rax
    jz .empty
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .str
    mov rax, [rax + ZVAL_VAL]
    mov rax, [rax + ARR_HEAD]
    test rax, rax
    jz .empty
    mov rax, [rax + ENTRY_VAL]
.str:
    mov rdi, rax
    call zval_to_str
    jmp .ret
.miss:
    test ebx, ebx
    jnz .empty                  ; primed already; nothing stored
    inc ebx
    mov rdi, r12
    call _shop_in_loop
    test rax, rax
    jz .prime_one
    mov rdi, [g_posts]
    mov esi, SHOP_PRIME_ROWS
    call shop_prime
    jmp .again
.prime_one:
    call arr_new
    mov r14, rax
    mov rdi, r12
    call zval_int
    mov rdi, r14
    mov rsi, rax
    call arr_push
    mov rdi, r14
    mov esi, SHOP_PRIME_VALUES
    call shop_prime
    jmp .again
.empty:
    lea rax, [s_empty_str]
.ret:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; bool _shop_in_loop(int64 id) -- id is one of the posts The Loop is showing
_shop_in_loop:
    push rbx
    push r12
    sub rsp, 8
    mov r12, rdi
    mov rax, [g_posts]
    test rax, rax
    jz .no
    mov rbx, [rax + ARR_HEAD]
.lp:
    test rbx, rbx
    jz .no
    mov rax, [rbx + ENTRY_VAL]
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .nx
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [c_ID]
    call adm_arr_int
    cmp rax, r12
    je .yes
.nx:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .lp
.yes:
    mov eax, 1
    jmp .out
.no:
    xor eax, eax
.out:
    add rsp, 8
    pop r12
    pop rbx
    ret

; void shop_prime(PhpArray* list, int mode) -- load posts + shop meta for many ids at once:
;   SHOP_PRIME_VALUES: values are ids; SHOP_PRIME_KEYS: int keys are ids (the cart);
;   SHOP_PRIME_ROWS: values are post rows the caller already has (meta only).
; Costs at most 2 queries (posts not yet cached, meta not yet loaded), 0 if all known.
global shop_prime
shop_prime:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31] sql buf, [32] scratch
    test rdi, rdi
    jz .out
    mov r12, rdi
    mov r15, rsi
    call arr_new
    mov r13, rax                ; ids (int ZVals)
    mov r14, [r12 + ARR_HEAD]
.collect:
    test r14, r14
    jz .collected
    cmp r15, SHOP_PRIME_KEYS
    jne .c_val
    mov rdi, [r14 + ENTRY_KEY_INT]
    jmp .c_have
.c_val:
    mov rax, [r14 + ENTRY_VAL]
    cmp r15, SHOP_PRIME_ROWS
    jne .c_scalar
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .c_next
    mov rdi, [rax + ZVAL_VAL]
    lea rsi, [c_ID]
    call adm_arr_int
    mov rdi, rax
    jmp .c_have
.c_scalar:
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
.c_have:
    test rdi, rdi
    jle .c_next
    call zval_int
    mov rdi, r13
    mov rsi, rax
    call arr_push
.c_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .collect
.collected:
    cmp qword [r13 + ARR_COUNT], 0
    je .out
    cmp r15, SHOP_PRIME_ROWS
    je .skip_posts              ; caller already holds the rows
    mov rdi, r13
    call wp_prime_posts
.skip_posts:

    ; meta for ids not yet in the shop meta map; each gets an (initially empty) entry
    call _shop_meta_map
    mov r12, rax
    lea rdi, [rsp]
    mov esi, 256
    call buf_init
    lea rdi, [rsp]
    lea rsi, [sql_meta_in_1]
    call buf_append_cstr
    lea rdi, [rsp]
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call buf_append_str
    lea rdi, [rsp]
    lea rsi, [sql_meta_in_2]
    call buf_append_cstr
    xor ebx, ebx
    mov r14, [r13 + ARR_HEAD]
.m_ids:
    test r14, r14
    jz .m_built
    mov rdi, [r14 + ENTRY_VAL]
    call zval_to_int
    mov [rsp + BUF_SIZE], rax
    mov rdi, r12
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jnz .m_next
    call arr_new
    mov rdi, rax
    call zval_array
    mov rdi, r12
    mov rsi, [rsp + BUF_SIZE]
    mov rdx, rax
    call arr_set_int
    test ebx, ebx
    jz .m_first
    lea rdi, [rsp]
    mov esi, ','
    call buf_append_byte
.m_first:
    lea rdi, [rsp]
    mov rsi, [rsp + BUF_SIZE]
    call buf_append_i64
    inc ebx
.m_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .m_ids
.m_built:
    test ebx, ebx
    jz .out
    lea rdi, [rsp]
    mov esi, ')'
    call buf_append_byte
    lea rdi, [rsp]
    call buf_to_str
    mov rdi, rax
    mov esi, WPDB_ARRAY_A
    call wpdb_get_results
    test rax, rax
    jz .out
    mov r14, [rax + ARR_HEAD]
.rows:
    test r14, r14
    jz .out
    mov rax, [r14 + ENTRY_VAL]
    mov r15, [rax + ZVAL_VAL]   ; row
    mov rdi, r15
    lea rsi, [c_post_id]
    call adm_arr_int
    mov rdi, r12
    mov rsi, rax
    call arr_get_int
    test rax, rax
    jz .r_next
    mov rbx, [rax + ZVAL_VAL]   ; key => value map for this post
    mov rdi, r15
    lea rsi, [c_meta_key]
    call adm_arr_str
    mov [rsp + BUF_SIZE], rax
    mov rdi, rbx
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jnz .r_next                 ; first value wins, like get_post_meta(..., true)
    mov rdi, r15
    lea rsi, [c_meta_value]
    call arr_get_cstr
    test rax, rax
    jz .r_next
    mov rdi, rbx
    mov rsi, [rsp + BUF_SIZE]
    mov rdx, rax
    call arr_set_str
.r_next:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .rows
.out:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:117
global shop_cart_url
shop_cart_url:
    sub rsp, 8
    lea rdi, [opt_cart]
    call get_settings
    mov rdi, rax
    mov esi, 10
    call str_intval
    add rsp, 8
    cmp rax, 1
    jl str_empty
    mov rdi, rax
    sub rsp, 8
    call get_permalink
    add rsp, 8
    test rax, rax
    jz str_empty
    ret

; Format a SELECT that takes the chosen shop table and integer ID.
; Str* shop_order_query(int64 id, Str* fmt, Str* (*table)())
shop_order_query:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    call r13
    mov r13, rax
    mov rdi, rbx
    call str_from_i64
    mov rdx, rax
    mov rsi, r13
    mov rdi, r12
    pop r13
    pop r12
    pop rbx
    jmp adm_sprintf2

; source: plugins/wp-shop.php:467
global shop_get_order
shop_get_order:
    sub rsp, 8
    lea rsi, [select_order]
    lea rdx, [shop_orders_table]
    call shop_order_query
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    add rsp, 8
    jmp wpdb_get_row

; source: plugins/wp-shop.php:473
global shop_get_order_items
shop_get_order_items:
    sub rsp, 8
    lea rsi, [select_items]
    lea rdx, [shop_items_table]
    call shop_order_query
    mov rdi, rax
    xor esi, esi
    call wpdb_get_results
    add rsp, 8
    test rax, rax
    jz arr_new
    ret

; source: plugins/wp-shop.php:252
global shop_receipt_url
shop_receipt_url:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    lea rsi, [select_key]
    lea rdx, [shop_orders_table]
    call shop_order_query
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    test rax, rax
    jnz .key
    call str_empty
.key:
    mov r12, rax
    call shop_cart_url
    mov r13, rax
    mov rdi, rbx
    call str_from_i64
    lea rdi, [key_shop_order]
    mov rsi, rax
    mov rdx, r13
    call add_query_arg
    mov rdx, rax
    mov rsi, r12
    lea rdi, [key_shop_key]
    pop r13
    pop r12
    pop rbx
    jmp add_query_arg

%macro TABLE_LABEL 1
    lea rdi, [%1]
    xor esi, esi
    call __
    BUF_STR rsp, rax
%endmacro

%macro TABLE_FIELD 2
    mov rdi, %1
    lea rsi, [%2_bytes]
    call adm_arr_str
%endmacro

%macro TABLE_INT 2
    TABLE_FIELD %1, %2
    mov rdi, rax
    mov esi, 10
    call str_intval
%endmacro

%macro TABLE_ESCAPE 0
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
%endmacro

%macro TABLE_MONEY 0
    mov rdi, rax
    call shop_money
    BUF_STR rsp, rax
%endmacro

%macro TABLE_TOTAL 2
    BUF_LIT rsp, subtotal_open
    TABLE_LABEL %1
    BUF_LIT rsp, cell_num
    TABLE_INT rbx, %2
    TABLE_MONEY
    BUF_LIT rsp, item_end
%endmacro

; source: plugins/wp-shop.php:480
global shop_render_items_table
shop_render_items_table:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16
    mov rbx, rdi
    mov [rsp + BUF_SIZE], rsi
    mov [rsp + BUF_SIZE + 8], rdx
    mov rdi, rsp
    mov esi, 1024
    call buf_init
    BUF_LIT rsp, table_open
    BUF_STR rsp, [rsp + BUF_SIZE]
    BUF_LIT rsp, header_item
    TABLE_LABEL label_item
    BUF_LIT rsp, header_num
    TABLE_LABEL label_price
    BUF_LIT rsp, header_num
    TABLE_LABEL label_qty
    BUF_LIT rsp, header_num
    TABLE_LABEL label_total
    BUF_LIT rsp, header_end

    TABLE_INT rbx, key_order_id
    mov rdi, rax
    call shop_get_order_items
    mov r12, [rax + ARR_HEAD]
    xor r13d, r13d
    mov rax, [rsp + BUF_SIZE + 8]
    test rax, rax
    jz .loop
    cmp qword [rax + STR_LEN], 0
    setne r13b
    neg r13d
.loop:
    test r12, r12
    jz .totals
    mov rax, [r12 + ENTRY_VAL]
    mov r14, [rax + ZVAL_VAL]
    BUF_LIT rsp, item_row
    cmp r13d, 1
    jne .item
    BUF_LIT rsp, item_alt
.item:
    neg r13d
    BUF_LIT rsp, item_cell
    TABLE_FIELD r14, key_item_name
    TABLE_ESCAPE
    TABLE_FIELD r14, key_item_sku
    cmp qword [rax + STR_LEN], 0
    je .price
    mov r15, rax
    BUF_LIT rsp, item_sku_open
    mov rax, r15
    TABLE_ESCAPE
    BUF_LIT rsp, item_sku_end
.price:
    BUF_LIT rsp, cell_num
    TABLE_INT r14, key_unit_price
    mov r15, rax
    TABLE_MONEY
    BUF_LIT rsp, cell_num
    TABLE_INT r14, key_quantity
    imul r15, rax
    BUF_I64 rsp, rax
    BUF_LIT rsp, cell_num
    mov rax, r15
    TABLE_MONEY
    BUF_LIT rsp, item_end
    mov r12, [r12 + ENTRY_NEXT]
    jmp .loop
.totals:
    TABLE_TOTAL label_subtotal, key_subtotal
    TABLE_TOTAL label_shipping, key_shipping
    BUF_LIT rsp, total_open
    TABLE_LABEL label_total
    BUF_LIT rsp, total_mid
    TABLE_INT rbx, key_total
    TABLE_MONEY
    BUF_LIT rsp, table_end
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
