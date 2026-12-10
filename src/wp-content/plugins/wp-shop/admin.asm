bits 64
default rel

%include "admin_internal.inc"
%include "wp-content/plugins/wp-shop/wp-shop.inc"

%macro HTML 1+
    section .rodata
    DEFSTR %%literal, %1
    section .text
    ECHO_LIT %%literal
%endmacro

%macro TR 1
    section .rodata
    DEFSTR %%text, %1
    section .text
    ECHO_E %%text
%endmacro

%macro TRANSLATE 1
    lea rdi, [%1]
    xor esi, esi
    call __
%endmacro

%macro FIELD 2
    mov rdi, %1
    lea rsi, [%2_bytes]
    call adm_arr_str
%endmacro

%macro ECHO_RESULT 0
    mov rdi, rax
    call http_echo
%endmacro

%macro ECHO_FIELD 2
    FIELD %1, %2
    ECHO_RESULT
%endmacro

%macro ECHO_ESCAPED 1
    mov rdi, rax
    mov esi, %1
    call wp_specialchars
    ECHO_RESULT
%endmacro

%macro ECHO_FIELD_ESC 3
    FIELD %1, %2
    ECHO_ESCAPED %3
%endmacro

%macro ECHO_OPTION 2
    lea rdi, [%1]
    call get_settings
    ECHO_ESCAPED %2
%endmacro

%macro AS_INT 0
    mov rdi, rax
    mov esi, 10
    call str_intval
%endmacro

%macro ECHO_MONEY 0
    mov rdi, rax
    call shop_money
    ECHO_RESULT
%endmacro

%macro COL_HEADING 1
    HTML `\t<th scope="col">`
    TR %1
    HTML `</th>\n`
%endmacro

section .rodata
DEFSTR plugin_file, "wp-shop.php"
DEFSTR shop_prefix, "wp-shop"
DEFSTR products_page, "wp-shop-products"
DEFSTR settings_page, "wp-shop-settings"
DEFSTR title_orders, "Shop Orders"
DEFSTR title_shop, "Shop"
DEFSTR title_products, "Shop Products"
DEFSTR title_settings, "Shop Settings"
DEFSTR menu_products, "Products"
DEFSTR menu_settings, "Settings"
DEFSTR empty, ""
DEFSTR alternate, ' class="alternate"'
DEFSTR selected_attr, ' selected="selected"'
DEFSTR order_date_format, "Y-m-d g:i a"
DEFSTR order_number_format, "Order #%d"
DEFSTR cheque, "cheque"
DEFSTR paypal, "paypal"
DEFSTR label_cheque, "Cheque"
DEFSTR label_paypal, "PayPal"
DEFSTR pm_test, "test"
DEFSTR label_test, "Test card"
DEFSTR one, "1"
DEFSTR zero, "0"

DEFSTR key_page, "page"
DEFSTR key_order, "order"
DEFSTR key_status, "status"
DEFSTR key_order_status, "order_status"
DEFSTR key_order_id, "order_id"
DEFSTR key_order_date, "order_date"
DEFSTR key_payment, "payment_method"
DEFSTR key_total, "total"
DEFSTR key_name, "customer_name"
DEFSTR key_email, "customer_email"
DEFSTR key_address, "customer_address"
DEFSTR key_note, "customer_note"
DEFSTR key_id, "ID"
DEFSTR key_title, "post_title"
DEFSTR key_post_status, "post_status"
DEFSTR key_price, "price"
DEFSTR key_stock, "stock"
DEFSTR key_sku, "sku"
DEFSTR post_status, "shop_status"
DEFSTR post_settings, "shop_settings"
DEFSTR opt_symbol, "shop_currency_symbol"
DEFSTR opt_code, "shop_currency_code"
DEFSTR opt_shipping, "shop_shipping"
DEFSTR opt_cart, "shop_cart_page"
DEFSTR opt_shop_page, "shop_shop_page"
DEFSTR key_image, "image"
DEFSTR opt_paypal, "shop_paypal_email"
DEFSTR opt_cheque, "shop_cheque_payable"
DEFSTR opt_test, "shop_test_gateway"

DEFSTR sql_orders, "SELECT * FROM %s %s ORDER BY order_id DESC LIMIT 50"
DEFSTR sql_where, "WHERE order_status = '%s'"
DEFSTR sql_status_count, "SELECT COUNT(*) FROM %s WHERE order_status = '%s'"
DEFSTR sql_order_update, "UPDATE %s SET order_status = '%s' WHERE order_id = %d"
DEFSTR sql_products, "SELECT p.ID, p.post_title, p.post_status, m.meta_value AS price FROM %s p, %s m WHERE m.post_id = p.ID AND m.meta_key = 'price' AND p.post_status IN ('publish', 'draft', 'private') ORDER BY p.post_title ASC, p.ID ASC"
DEFSTR sql_pages, "SELECT ID, post_title FROM %s WHERE post_status = 'static' ORDER BY menu_order ASC, post_title ASC"

DEFSTR order_table_attrs, ' width="100%" cellpadding="3" cellspacing="3"'
DEFSTR order_table_alternate, "alt"
DEFSTR digits_pattern, "/^[0-9]+$/"
DEFSTR nonzero_pattern, "/[1-9]/"
DEFSTR nonletters_pattern, "/[^A-Za-z]/"
DEFSTR newline_pattern, `/(\\r\\n|\\n\\r|\\r|\\n)/`
DEFSTR newline_replacement, "<br />$1"

section .text

; source: plugins/wp-shop.php:533
global shop_admin_menu
shop_admin_menu:
    push rbx
    call shop_install

    TRANSLATE title_orders
    mov rbx, rax
    TRANSLATE title_shop
    mov rdi, rbx
    mov rsi, rax
    mov edx, 8
    lea rcx, [plugin_file]
    lea r8, [shop_orders_page]
    call add_menu_page

    TRANSLATE title_products
    mov rbx, rax
    TRANSLATE menu_products
    lea rdi, [plugin_file]
    mov rsi, rbx
    mov rdx, rax
    mov ecx, 8
    lea r8, [products_page]
    lea r9, [shop_products_page]
    call add_submenu_page

    TRANSLATE title_settings
    mov rbx, rax
    TRANSLATE menu_settings
    lea rdi, [plugin_file]
    mov rsi, rbx
    mov rdx, rax
    mov ecx, 8
    lea r8, [settings_page]
    lea r9, [shop_settings_page]
    call add_submenu_page
    pop rbx
    ret

; source: plugins/wp-shop.php:540
global shop_admin_head
shop_admin_head:
    sub rsp, 8
    lea rdi, [key_page_bytes]
    call adm_get_str
    mov rdi, rax
    lea rsi, [shop_prefix]
    xor edx, edx
    call str_pos
    test rax, rax
    jnz .done
    HTML `\n<style type='text/css'>\n`, `\t.wrap .num { text-align: right; }\n`, `\t.shop-status-pending { color: #c60; }\n`, `\t.shop-status-paid { color: #393; }\n`, `\t.shop-status-shipped { color: #666; }\n`, `\t.shop-status-cancelled { color: #999; text-decoration: line-through; }\n\t</style>\n`
.done:
    add rsp, 8
    ret

; Return the matching canonical status or NULL.
shop_valid_status:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    call shop_statuses
    mov r12, rax
.next:
    mov r13, [r12]
    test r13, r13
    jz .done
    mov rdi, rbx
    mov rsi, r13
    call str_eq
    test rax, rax
    jnz .done
    add r12, 8
    jmp .next
.done:
    mov rax, r13
    pop r13
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:552
shop_orders_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov rdi, [g_GET]
    lea rsi, [key_order_bytes]
    call arr_get_cstr
    test rax, rax
    jz .list
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
    call shop_order_page
    jmp .done
.list:
    lea rdi, [key_status_bytes]
    call adm_get_str
    mov rdi, rax
    call shop_valid_status
    mov r12, rax
    lea rax, [empty]
    test r12, r12
    jz .select
    lea rdi, [sql_where]
    mov rsi, r12
    call adm_sprintf1
.select:
    mov rbx, rax
    call shop_orders_table
    mov r13, rax
    lea rdi, [sql_orders]
    mov rsi, r13
    mov rdx, rbx
    call adm_sprintf2
    mov rdi, rax
    xor esi, esi
    call wpdb_get_results
    mov [rsp], rax

    HTML `<div class="wrap">\n<h2>`
    TR "Orders"
    HTML `</h2>\n<p>`
    TR "Show:"
    HTML " "
    test r12, r12
    jnz .all_link
    HTML "<strong>"
    TR "All"
    HTML "</strong>"
    jmp .filters
.all_link:
    HTML '<a href="admin.php?page=wp-shop.php">'
    TR "All"
    HTML "</a>"
.filters:
    call shop_statuses
    mov rbx, rax
.filter:
    mov r14, [rbx]
    test r14, r14
    jz .after_filters
    lea rdi, [sql_status_count]
    mov rsi, r13
    mov rdx, r14
    call adm_sprintf2
    mov rdi, rax
    xor esi, esi
    xor edx, edx
    call wpdb_get_var
    mov r15, rax
    HTML " | "
    cmp r14, r12
    jne .filter_link
    HTML "<strong>"
    jmp .filter_label
.filter_link:
    HTML '<a href="admin.php?page=wp-shop.php&amp;status='
    mov rax, r14
    ECHO_RESULT
    HTML '">'
.filter_label:
    mov rdi, r14
    call shop_status_label
    ECHO_RESULT
    HTML " ("
    mov rax, r15
    ECHO_RESULT
    HTML ")"
    cmp r14, r12
    jne .close_link
    HTML "</strong>"
    jmp .next_filter
.close_link:
    HTML "</a>"
.next_filter:
    add rbx, 8
    jmp .filter
.after_filters:
    HTML `</p>\n`
    mov rax, [rsp]
    test rax, rax
    jz .no_orders
    mov r12, [rax + ARR_HEAD]
    test r12, r12
    jz .no_orders
    HTML `<table width="100%" cellpadding="3" cellspacing="3">\n\t<tr>\n`
    COL_HEADING "ID"
    COL_HEADING "Date"
    COL_HEADING "Customer"
    COL_HEADING "Payment"
    COL_HEADING "Total"
    COL_HEADING "Status"
    HTML `\t<th scope="col"></th>\n\t</tr>\n`
    xor r13d, r13d
.row:
    mov rax, [r12 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    mov rdi, r13
    call shop_open_list_row
    ECHO_FIELD rbx, key_order_id
    HTML "</th><td>"
    FIELD rbx, key_order_date
    mov rdi, rax
    call shop_order_date
    ECHO_RESULT
    HTML "</td><td>"
    ECHO_FIELD_ESC rbx, key_name, 0
    HTML "<br /><small>"
    ECHO_FIELD_ESC rbx, key_email, 0
    HTML "</small></td><td>"
    FIELD rbx, key_payment
    mov rdi, rax
    call shop_list_payment
    ECHO_RESULT
    HTML '</td><td class="num">'
    FIELD rbx, key_total
    AS_INT
    ECHO_MONEY
    HTML '</td><td class="shop-status-'
    FIELD rbx, key_order_status
    mov r14, rax
    ECHO_ESCAPED 0
    HTML '">'
    mov rdi, r14
    call shop_status_label
    ECHO_RESULT
    HTML '</td><td><a href="admin.php?page=wp-shop.php&amp;order='
    ECHO_FIELD rbx, key_order_id
    HTML '" class="edit">'
    TR "View"
    HTML "</a></td></tr>"
    inc r13
    mov r12, [r12 + ENTRY_NEXT]
    test r12, r12
    jnz .row
    HTML `\n</table>\n`
    jmp .close
.no_orders:
    HTML "<p>"
    TR "No orders found."
    HTML `</p>\n`
.close:
    HTML `</div>\n`
.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

shop_open_list_row:
    push rbx
    mov rbx, rdi
    HTML `\n\t<tr`
    test bl, 1
    jz .plain
    ECHO_LIT alternate
.plain:
    HTML '><th scope="row">'
    pop rbx
    ret

shop_order_date:
    push rbx
    mov rbx, rdi
    TRANSLATE order_date_format
    mov rdi, rax
    mov rsi, rbx
    mov edx, 1
    pop rbx
    jmp mysql2date

shop_list_payment:
    push rbx
    mov rbx, rdi
    lea rsi, [cheque]
    call str_eq
    test rax, rax
    jnz .cheque
    mov rdi, rbx
    lea rsi, [paypal]
    call str_eq
    test rax, rax
    jnz .paypal
    mov rdi, rbx
    lea rsi, [pm_test]
    call str_eq
    test rax, rax
    jnz .test
    mov rdi, rbx
    xor esi, esi
    pop rbx
    jmp wp_specialchars
.test:
    lea rdi, [label_test]
    jmp .translate
.cheque:
    lea rdi, [label_cheque]
    jmp .translate
.paypal:
    lea rdi, [label_paypal]
.translate:
    xor esi, esi
    pop rbx
    jmp __

; PHP 4 nl2br inserts one break before each newline sequence.
shop_echo_multiline:
    push rbx
    xor esi, esi
    call wp_specialchars
    mov rbx, rax
    lea rdi, [newline_pattern]
    call regex_compile
    mov rdi, rax
    lea rsi, [newline_replacement]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    pop rbx
    jmp http_echo

; source: plugins/wp-shop.php:615
shop_order_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    xor r13d, r13d
    mov rdi, [g_POST]
    lea rsi, [post_status_bytes]
    call adm_arr_isset
    test rax, rax
    jz .get_order
    call check_admin_referer
    lea rdi, [post_status_bytes]
    call adm_post_str
    mov rdi, rax
    call shop_valid_status
    test rax, rax
    jz .get_order
    mov r14, rax
    call shop_orders_table
    mov r15, rax
    mov rdi, r12
    call str_from_i64
    lea rdi, [sql_order_update]
    mov rsi, r15
    mov rdx, r14
    mov rcx, rax
    call adm_sprintf3
    mov rdi, rax
    call wpdb_query
    mov r13d, 1
.get_order:
    mov rdi, r12
    call shop_get_order
    test rax, rax
    jnz .found
    HTML '<div class="wrap"><p>'
    TR "Order not found."
    HTML `</p></div>\n`
    jmp .done
.found:
    mov rbx, rax
    test r13d, r13d
    jz .form
    HTML '<div class="updated"><p><strong>'
    TR "Order updated."
    HTML `</strong></p></div>\n`
.form:
    HTML `<div class="wrap">\n<h2>`
    TRANSLATE order_number_format
    mov r12, rax
    FIELD rbx, key_order_id
    mov rdi, r12
    mov rsi, rax
    call adm_echo_sprintf1
    HTML `</h2>\n<p><a href="admin.php?page=wp-shop.php">&laquo; `
    TR "Back to orders"
    HTML `</a></p>\n<form method="post" action="admin.php?page=wp-shop.php&amp;order=`
    ECHO_FIELD rbx, key_order_id
    HTML `">\n<fieldset class="options">\n<legend>`
    TR "Customer"
    HTML `</legend>\n<table width="100%" cellspacing="2" cellpadding="5" class="editform">\n<tr><th width="33%" scope="row">`
    TR "Name:"
    HTML "</th><td>"
    ECHO_FIELD_ESC rbx, key_name, 0
    HTML `</td></tr>\n<tr><th scope="row">`
    TR "E-mail:"
    HTML '</th><td><a href="mailto:'
    ECHO_FIELD_ESC rbx, key_email, 1
    HTML '">'
    ECHO_FIELD_ESC rbx, key_email, 0
    HTML `</a></td></tr>\n<tr><th scope="row" valign="top">`
    TR "Ship to:"
    HTML "</th><td>"
    FIELD rbx, key_address
    mov rdi, rax
    call shop_echo_multiline
    HTML `</td></tr>\n`

    FIELD rbx, key_note
    cmp qword [rax + STR_LEN], 0
    je .placed
    mov r12, rax
    HTML '<tr><th scope="row" valign="top">'
    TR "Note:"
    HTML "</th><td>"
    mov rdi, r12
    call shop_echo_multiline
    HTML `</td></tr>\n`
.placed:
    HTML '<tr><th scope="row">'
    TR "Placed:"
    HTML "</th><td>"
    FIELD rbx, key_order_date
    mov rdi, rax
    call shop_order_date
    ECHO_RESULT
    HTML `</td></tr>\n<tr><th scope="row">`
    TR "Payment:"
    HTML "</th><td>"
    FIELD rbx, key_payment
    mov rdi, rax
    lea rsi, [paypal]
    call str_eq
    test rax, rax
    jz .not_paypal
    ECHO_E label_paypal
    jmp .status
.not_paypal:
    FIELD rbx, key_payment
    mov rdi, rax
    lea rsi, [pm_test]
    call str_eq
    test rax, rax
    jz .cheque
    TR "Test card (no real money)"
    jmp .status
.cheque:
    TR "Cheque or money order"
.status:
    HTML `</td></tr>\n<tr><th scope="row">`
    TR "Status:"
    HTML `</th><td><select name="shop_status" id="shop_status">\n`
    FIELD rbx, key_order_status
    mov r14, rax
    call shop_statuses
    mov r12, rax
.status_option:
    mov r13, [r12]
    test r13, r13
    jz .items
    HTML `\t<option value="`
    mov rax, r13
    ECHO_RESULT
    HTML '"'
    mov rdi, r14
    mov rsi, r13
    call str_eq
    test rax, rax
    jz .status_label
    ECHO_LIT selected_attr
.status_label:
    HTML ">"
    mov rdi, r13
    call shop_status_label
    ECHO_RESULT
    HTML `</option>\n`
    add r12, 8
    jmp .status_option
.items:
    HTML `</select></td></tr>\n</table>\n</fieldset>\n<fieldset class="options">\n<legend>`
    TR "Items"
    HTML `</legend>\n`
    mov rdi, rbx
    lea rsi, [order_table_attrs]
    lea rdx, [order_table_alternate]
    call shop_render_items_table
    ECHO_RESULT
    HTML `</fieldset>\n<p class="submit"><input type="submit" name="Submit" value="`
    TR "Update Order"
    HTML ` &raquo;" /></p>\n</form>\n</div>\n`
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:670
shop_products_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea rdi, [sql_products]
    mov rsi, [g_wpdb + WPDB_POSTS]
    mov rdx, [g_wpdb + WPDB_POSTMETA]
    call adm_sprintf2
    mov rdi, rax
    xor esi, esi
    call wpdb_get_results
    mov r12, rax
    mov rdi, rax
    mov esi, SHOP_PRIME_ROWS
    call shop_prime             ; all rows' sku/stock/image in 2 queries

    HTML `<div class="wrap">\n<h2>`
    ECHO_E menu_products
    HTML `</h2>\n<p>`
    TR "A product is any post with a <code>price</code> custom field. Add <code>sku</code> and <code>stock</code> custom fields to show a stock code and track stock, and an <code>image</code> custom field (a picture&#8217;s URL, or a path such as <code>wp-content/uploads/shirt.png</code>) to show a picture. Only published posts can be bought."
    HTML ' <a href="post.php">'
    TR "Write a new product &raquo;"
    HTML `</a></p>\n`
    test r12, r12
    jz .no_products
    mov r12, [r12 + ARR_HEAD]
    test r12, r12
    jz .no_products
    HTML `<table width="100%" cellpadding="3" cellspacing="3">\n\t<tr>\n`
    COL_HEADING "ID"
    COL_HEADING "Picture"
    COL_HEADING "Title"
    COL_HEADING "SKU"
    COL_HEADING "Price"
    COL_HEADING "Stock"
    COL_HEADING "Status"
    HTML `\t<th scope="col"></th>\n\t</tr>\n`
    xor r13d, r13d
.row:
    mov rax, [r12 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    FIELD rbx, key_id
    mov r14, rax
    AS_INT
    mov r15, rax
    mov rdi, r15
    lea rsi, [key_stock]
    call shop_meta_raw
    mov rdi, rax
    xor esi, esi
    call str_trim
    push rax
    sub rsp, 8

    mov rdi, r13
    call shop_open_list_row
    mov rax, r14
    ECHO_RESULT
    HTML "</th><td>"
    mov rdi, r15
    lea rsi, [key_image]
    call shop_meta_raw
    mov rdi, rax
    call shop_image_url
    cmp qword [rax + STR_LEN], 0
    je .no_thumb
    push rax
    sub rsp, 8
    HTML '<img src="'
    add rsp, 8
    pop rax
    ECHO_ESCAPED 1
    HTML '" alt="" width="40" height="40" />'
    jmp .thumb_done
.no_thumb:
    HTML "&#8212;"
.thumb_done:
    HTML "</td><td>"
    ECHO_FIELD_ESC rbx, key_title, 0
    HTML "</td><td>"
    mov rdi, r15
    lea rsi, [key_sku]
    call shop_meta_raw
    ECHO_ESCAPED 0
    HTML '</td><td class="num">'
    FIELD rbx, key_price
    mov rdi, rax
    call shop_parse_cents
    ECHO_MONEY
    HTML '</td><td class="num">'
    add rsp, 8
    pop rdi
    call shop_echo_stock
    HTML "</td><td>"
    ECHO_FIELD_ESC rbx, key_post_status, 0
    HTML '</td><td><a href="post.php?action=edit&amp;post='
    mov rax, r14
    ECHO_RESULT
    HTML '" class="edit">'
    TR "Edit"
    HTML "</a></td></tr>"
    inc r13
    mov r12, [r12 + ENTRY_NEXT]
    test r12, r12
    jnz .row
    HTML `\n</table>\n`
    jmp .done
.no_products:
    HTML "<p>"
    TR "No products yet."
    HTML `</p>\n`
.done:
    HTML `</div>\n`
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

shop_echo_stock:
    push rbx
    mov rbx, rdi
    lea rdi, [digits_pattern]
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jnz .numeric
    HTML "&#8212;"
    jmp .done
.numeric:
    lea rdi, [nonzero_pattern]
    mov rsi, rbx
    xor edx, edx
    call regex_match_pat
    test rax, rax
    jz .sold_out
    mov rax, rbx
    ECHO_RESULT
    jmp .done
.sold_out:
    HTML "<strong>"
    TR "Sold out"
    HTML "</strong>"
.done:
    pop rbx
    ret

; <option> per page row, selected="selected" on the page whose ID == selected
; void shop_echo_page_options(PhpArray* pages, int64 selected)
shop_echo_page_options:
    push rbx
    push r12
    push r13
    push r15
    sub rsp, 8
    mov r13, rsi
    test rdi, rdi
    jz .done
    mov r12, [rdi + ARR_HEAD]
.page:
    test r12, r12
    jz .done
    mov rax, [r12 + ENTRY_VAL]
    mov rbx, [rax + ZVAL_VAL]
    FIELD rbx, key_id
    mov r15, rax
    HTML `\t<option value="`
    mov rax, r15
    ECHO_RESULT
    HTML '"'
    mov rax, r15
    AS_INT
    cmp rax, r13
    jne .page_title
    ECHO_LIT selected_attr
.page_title:
    HTML ">"
    ECHO_FIELD_ESC rbx, key_title, 0
    HTML `</option>\n`
    mov r12, [r12 + ENTRY_NEXT]
    jmp .page
.done:
    add rsp, 8
    pop r15
    pop r13
    pop r12
    pop rbx
    ret

; source: plugins/wp-shop.php:718
shop_settings_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    xor r15d, r15d
    mov rdi, [g_POST]
    lea rsi, [post_settings_bytes]
    call adm_arr_isset
    test rax, rax
    jz .get
    call check_admin_referer
    call shop_save_settings
    mov r15d, 1
.get:
    lea rdi, [sql_pages]
    mov rsi, [g_wpdb + WPDB_POSTS]
    call adm_sprintf1
    mov rdi, rax
    xor esi, esi
    call wpdb_get_results
    mov r12, rax

    lea rdi, [opt_cart]
    call get_settings
    AS_INT
    mov r13, rax
    lea rdi, [opt_shop_page]
    call get_settings
    AS_INT
    mov rbx, rax
    lea rdi, [opt_shipping]
    call get_settings
    AS_INT
    mov r14, rax
    test r15d, r15d
    jz .form
    HTML '<div class="updated"><p><strong>'
    TR "Options saved."
    HTML `</strong></p></div>\n`
.form:
    HTML `<div class="wrap">\n<h2>`
    ECHO_E title_settings
    HTML `</h2>\n<form method="post" action="admin.php?page=wp-shop-settings">\n<input type="hidden" name="shop_settings" value="1" />\n<fieldset class="options">\n<legend>`
    TR "Store"
    HTML `</legend>\n<table width="100%" cellspacing="2" cellpadding="5" class="editform">\n<tr>\n<th width="33%" scope="row">`
    TR "Shop page:"
    HTML `</th>\n<td><select name="shop_shop_page" id="shop_shop_page">\n<option value="0">`
    TR "&#8212; None &#8212;"
    HTML `</option>\n`
    mov rdi, r12
    mov rsi, rbx
    call shop_echo_page_options
    HTML `</select><br />\n`
    TR "Every product, with its picture and an Add to Cart button, appears below this page&#8217;s text."
    HTML `</td>\n</tr>\n<tr>\n<th scope="row">`
    TR "Cart page:"
    HTML `</th>\n<td><select name="shop_cart_page" id="shop_cart_page">\n<option value="0">`
    TR "&#8212; None &#8212;"
    HTML `</option>\n`
    mov rdi, r12
    mov rsi, r13
    call shop_echo_page_options
.store:
    HTML `</select><br />\n`
    TR "The cart and checkout appear below this page&#8217;s text."
    HTML `</td>\n</tr>\n<tr>\n<th scope="row">`
    TR "Currency symbol:"
    HTML `</th>\n<td><input name="shop_currency_symbol" type="text" id="shop_currency_symbol" value="`
    ECHO_OPTION opt_symbol, 1
    HTML `" size="5" /></td>\n</tr>\n<tr>\n<th scope="row">`
    TR "Currency code:"
    HTML `</th>\n<td><input name="shop_currency_code" type="text" id="shop_currency_code" value="`
    ECHO_OPTION opt_code, 1
    HTML '" size="5" /> '
    TR "Three letters, e.g. USD, GBP, EUR, AUD."
    HTML `</td>\n</tr>\n<tr>\n<th scope="row">`
    TR "Flat shipping per order:"
    HTML `</th>\n<td><input name="shop_shipping" type="text" id="shop_shipping" value="`
    mov rdi, r14
    call shop_cents_plain
    ECHO_RESULT
    HTML `" size="8" /></td>\n</tr>\n</table>\n</fieldset>\n<fieldset class="options">\n<legend>`
    TR "Payment"
    HTML `</legend>\n<table width="100%" cellspacing="2" cellpadding="5" class="editform">\n<tr>\n<th width="33%" scope="row">`
    TR "PayPal e-mail:"
    HTML `</th>\n<td><input name="shop_paypal_email" type="text" id="shop_paypal_email" value="`
    ECHO_OPTION opt_paypal, 1
    HTML `" size="40" /><br />\n`
    TR "Leave blank to turn off PayPal. Mark orders paid by hand once PayPal e-mails you."
    HTML `</td>\n</tr>\n<tr>\n<th scope="row" valign="top">`
    TR "Cheques payable to:"
    HTML `</th>\n<td><textarea name="shop_cheque_payable" id="shop_cheque_payable" cols="40" rows="4">`
    ECHO_OPTION opt_cheque, 0
    HTML `</textarea><br />\n`
    TR "Payee name and postal address. Leave blank to turn off cheques."
    HTML `</td>\n</tr>\n<tr>\n<th scope="row">`
    TR "Test gateway:"
    HTML `</th>\n<td><label for="shop_test_gateway"><input name="shop_test_gateway" type="checkbox" id="shop_test_gateway" value="1" `
    lea rdi, [opt_test]
    call get_settings
    mov rdi, rax
    lea rsi, [one]
    call str_eq
    test rax, rax
    jz .test_unchecked
    HTML ` checked="checked"`
.test_unchecked:
    HTML ` /> `
    TR "Accept test card payments"
    HTML `</label><br />\n`
    TR "For trying out the shop. Card 4242 4242 4242 4242 approves and marks the order paid; 4000 0000 0000 0002 declines. No money is taken and card numbers are never stored. Turn this off before you go live."
    HTML `</td>\n</tr>\n</table>\n</fieldset>\n<p class="submit"><input type="submit" name="Submit" value="`
    TR "Update Options"
    HTML ` &raquo;" /></p>\n</form>\n</div>\n`
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

%macro SAVE_SETTING 1
    lea rdi, [%1]
    mov rsi, rax
    call update_option_str
%endmacro

shop_save_settings:
    push rbx
    lea rdi, [opt_symbol_bytes]
    call shop_trim_post
    SAVE_SETTING opt_symbol

    lea rdi, [opt_code_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rbx, rax
    lea rdi, [nonletters_pattern]
    call regex_compile
    mov rdi, rax
    lea rsi, [empty]
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rdi, rax
    call str_toupper
    SAVE_SETTING opt_code

    lea rdi, [opt_shipping_bytes]
    call adm_post_str
    mov rdi, rax
    call shop_parse_cents
    mov rdi, rax
    call str_from_i64
    SAVE_SETTING opt_shipping

    mov rdi, [g_POST]
    lea rsi, [opt_cart_bytes]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
    call str_from_i64
    SAVE_SETTING opt_cart

    mov rdi, [g_POST]
    lea rsi, [opt_shop_page_bytes]
    call arr_get_cstr
    mov rdi, rax
    call zval_to_int
    mov rdi, rax
    call str_from_i64
    SAVE_SETTING opt_shop_page

    lea rdi, [opt_paypal_bytes]
    call shop_trim_post
    mov rbx, rax
    mov rdi, rax
    call is_email
    test rax, rax
    lea rax, [empty]
    cmovnz rax, rbx
    SAVE_SETTING opt_paypal

    lea rdi, [opt_cheque_bytes]
    call shop_trim_post
    SAVE_SETTING opt_cheque

    ; update_option('shop_test_gateway', isset($_POST['shop_test_gateway']) ? '1' : '0');
    mov rdi, [g_POST]
    lea rsi, [opt_test_bytes]
    call arr_get_cstr
    test rax, rax
    lea rax, [zero]
    lea rcx, [one]
    cmovnz rax, rcx
    SAVE_SETTING opt_test
    pop rbx
    ret

shop_trim_post:
    sub rsp, 8
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    add rsp, 8
    jmp str_trim
