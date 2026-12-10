; ============================================================================
; src/wp-content/plugins/wp-shop/front.asm — WP Shop Front End
; Port of plugins/wp-shop.php front-end hooks, cart cookie, checkout & receipt
; System V AMD64 ABI | NASM 64-bit | Linux raw syscalls (no libc)
; ============================================================================
bits 64
default rel

%include "admin_internal.inc"
%include "wp-content/plugins/wp-shop/wp-shop.inc"

extern g_arena_req_gen
extern add_query_arg

; Cart line struct (16 bytes, req-allocated)
%define CART_LINE_PROD      0       ; ShopProduct*
%define CART_LINE_QTY       8       ; int64_t
%define CART_LINE_SIZE      16

section .bss
align 8
g_shop_req_gen:      resq 1
g_shop_errors:       resq 1         ; PhpArray* of ZVal(Str*)
g_shop_form_name:    resq 1         ; Str*
g_shop_form_email:   resq 1         ; Str*
g_shop_form_address: resq 1         ; Str*
g_shop_form_note:    resq 1         ; Str*
g_shop_form_payment: resq 1         ; Str*
g_shop_form_card:    resq 1         ; Str* (test gateway; never stored)
g_shop_in_template:  resq 1         ; 1 while the product template runs the_content

section .rodata

; Keys, actions, options, fields
DEFSTR s_empty,              ""
DEFSTR s_space,              " "
DEFSTR s_pipe,               "|"
DEFSTR s_colon,              ":"
DEFSTR s_cookie_pfx,         "wp-shop-cart_"
DEFSTR s_shop_action,        "shop_action"
DEFSTR s_act_add,            "add"
DEFSTR s_act_update,         "update"
DEFSTR s_act_empty,          "empty"
DEFSTR s_act_checkout,       "checkout"
DEFSTR s_shop_product,       "shop_product"
DEFSTR s_shop_qty,           "shop_qty"
DEFSTR s_shop_qty_pfx,       "shop_qty_"
DEFSTR s_shop_remove_pfx,    "shop_remove_"
DEFSTR s_shop_msg,           "shop_msg"
DEFSTR s_msg_added,          "added"
DEFSTR s_msg_updated,        "updated"
DEFSTR s_msg_emptied,        "emptied"
DEFSTR s_shop_name,          "shop_name"
DEFSTR s_shop_email,         "shop_email"
DEFSTR s_shop_address,       "shop_address"
DEFSTR s_shop_note,          "shop_note"
DEFSTR s_shop_payment,       "shop_payment"
DEFSTR s_shop_order,         "shop_order"
DEFSTR s_shop_key,           "shop_key"
DEFSTR s_opt_shipping,       "shop_shipping"
DEFSTR s_opt_cart_page,      "shop_cart_page"
DEFSTR s_opt_paypal_email,   "shop_paypal_email"
DEFSTR s_opt_cheque_payable, "shop_cheque_payable"
DEFSTR s_opt_currency_code,  "shop_currency_code"
DEFSTR s_opt_date_format,    "date_format"
DEFSTR s_opt_blogname,       "blogname"
DEFSTR s_mysql,              "mysql"
DEFSTR s_cheque,             "cheque"
DEFSTR s_paypal,             "paypal"
DEFSTR s_pending,            "pending"
DEFSTR s_paid,               "paid"
DEFSTR s_test,               "test"
DEFSTR s_one,                "1"
DEFSTR s_shop_card,          "shop_card"
DEFSTR s_opt_test_gateway,   "shop_test_gateway"
DEFSTR s_card_ok,            "4242424242424242"
DEFSTR s_card_decline,       "4000000000000002"
DEFSTR s_card_ok_disp,       "4242 4242 4242 4242"
DEFSTR s_card_decline_disp,  "4000 0000 0000 0002"
DEFSTR s_ID,                 "ID"
DEFSTR s_col_order_id,       "order_id"
DEFSTR s_col_order_key,      "order_key"
DEFSTR s_col_order_date,     "order_date"
DEFSTR s_col_order_status,   "order_status"
DEFSTR s_col_customer_name,  "customer_name"
DEFSTR s_col_payment_method, "payment_method"
DEFSTR s_col_total,          "total"
DEFSTR s_table_class_cart,   ' class="shop-cart"'
DEFSTR s_br_tag,             "<br />"

; Translated strings
DEFSTR t_cart_empty,         "Your cart is empty."
DEFSTR t_enter_name,         "Please enter your name."
DEFSTR t_enter_email,        "Please enter a valid e-mail address."
DEFSTR t_enter_address,      "Please enter a shipping address."
DEFSTR t_choose_payment,     "Please choose a payment method."
DEFSTR t_item_unavailable,   "An item in your cart is no longer available."
DEFSTR t_stock_low,          "Sorry, only %1$d of &#8220;%2$s&#8221; left in stock."
DEFSTR t_cheque_label,       "Cheque or money order"
DEFSTR t_paypal_label,       "PayPal"
DEFSTR t_test_label,         "Test card (no real money)"
DEFSTR t_card_declined,      "Your test card was declined."
DEFSTR t_card_enter_fmt,     "Please enter a test card number: %s approves, %s declines."
DEFSTR t_card_label,         "Test card number (only for &#8220;Test card&#8221;; try 4242 4242 4242 4242)"
DEFSTR t_test_approved,      "Test payment approved. No real money was taken."
DEFSTR t_sku_fmt,            "SKU: %s"
DEFSTR t_sold_out,           "Sold out"
DEFSTR t_in_stock_fmt,       "%d in stock"
DEFSTR t_qty,                "Qty"
DEFSTR t_add_to_cart,        "Add to Cart &raquo;"
DEFSTR t_view_cart_fmt,      "View cart (%d)"
DEFSTR t_msg_added,          "Item added to your cart."
DEFSTR t_msg_updated,        "Cart updated."
DEFSTR t_msg_emptied,        "Your cart is now empty."
DEFSTR t_order_problem,      "There was a problem with your order:"
DEFSTR t_your_cart,          "Your Cart"
DEFSTR t_item,               "Item"
DEFSTR t_price,              "Price"
DEFSTR t_total,              "Total"
DEFSTR t_remove,             "Remove"
DEFSTR t_subtotal,           "Subtotal"
DEFSTR t_shipping,           "Shipping"
DEFSTR t_update_cart,        "Update Cart"
DEFSTR t_empty_cart,         "Empty Cart"
DEFSTR t_checkout,           "Checkout"
DEFSTR t_not_accepting,      "This shop is not accepting orders right now."
DEFSTR t_name_req,           "Name (required)"
DEFSTR t_mail_req,           "Mail (required)"
DEFSTR t_addr_req,           "Shipping address (required)"
DEFSTR t_note,               "Note"
DEFSTR t_pay_by,             "Pay by:"
DEFSTR t_place_order,        "Place Order &raquo;"
DEFSTR t_order_not_found,    "Sorry, that order could not be found."
DEFSTR t_order_num_fmt,      "Order #%d"
DEFSTR t_thanks_fmt,         "Thank you, %s. Your order was received on %s."
DEFSTR t_status_fmt,         "Status: <strong>%s</strong>"
DEFSTR t_paypal_item_fmt,    "%s order #%d"
DEFSTR t_pay_paypal,         "Pay with PayPal &raquo;"
DEFSTR t_cheque_instr_fmt,   "Please send a cheque or money order for <strong>%1$s</strong>, quoting order #%2$d, to:"

; SQL fragments (exact PHP text & order)
DEFSTR sql_ins_order_1,      "INSERT INTO "
DEFSTR sql_ins_order_2,      " (order_date, order_status, customer_name, customer_email, customer_address, customer_note, payment_method, subtotal, shipping, total) VALUES ('"
DEFSTR sql_ins_order_3,      "', '"
DEFSTR sql_quote_comma_q,    "', '"
DEFSTR sql_quote_comma,      "', "
DEFSTR sql_comma_sp,         ", "
DEFSTR sql_close_paren,      ")"
DEFSTR sql_upd_key_1,        "UPDATE "
DEFSTR sql_upd_key_2,        " SET order_key = '"
DEFSTR sql_upd_key_3,        "' WHERE order_id = "
DEFSTR sql_ins_item_1,       "INSERT INTO "
DEFSTR sql_ins_item_2,       " (order_id, post_id, item_name, item_sku, unit_price, quantity) VALUES ("
DEFSTR sql_comma_quote,      ", '"
DEFSTR sql_upd_stock_1,      "UPDATE "
DEFSTR sql_upd_stock_2,      " SET meta_value = '"
DEFSTR sql_upd_stock_3,      "' WHERE post_id = "
DEFSTR sql_upd_stock_4,      " AND meta_key = 'stock'"

; wp_head inline CSS (exact PHP lines 333-343)
DEFSTR s_wp_head_css,        10, "<style type='text/css'>", 10, \
    9, ".shop-buy { margin: 10px 0; padding: 5px 10px; border: 1px solid #ddd; background: #f7f7f7; }", 10, \
    9, ".shop-buy .shop-price { font-size: 1.3em; font-weight: bold; }", 10, \
    9, "table.shop-cart { width: 100%; border-collapse: collapse; margin: 10px 0; }", 10, \
    9, "table.shop-cart th { text-align: left; border-bottom: 1px solid #ccc; padding: 3px; }", 10, \
    9, "table.shop-cart td { border-bottom: 1px solid #eee; padding: 3px; }", 10, \
    9, "table.shop-cart .num { text-align: right; }", 10, \
    9, "table.shop-cart tr.shop-total td { font-weight: bold; border-bottom: none; }", 10, \
    9, ".shop-msg { padding: 5px 10px; border: 1px solid #c00; background: #fee; }", 10, \
    9, ".shop-ok { padding: 5px 10px; border: 1px solid #9c6; background: #efc; }", 10, \
    9, ".shop-buy img.shop-image { float: right; margin: 0 0 5px 10px; border: 1px solid #ddd; padding: 2px; background: #fff; }", 10, \
    9, ".shop-grid { margin: 10px 0; }", 10, \
    9, ".shop-item { float: left; width: 140px; margin: 0 10px 15px 0; text-align: center; }", 10, \
    9, ".shop-item img.shop-thumb, .shop-item .shop-noimg { display: block; margin: 0 auto 5px; border: 1px solid #ddd; padding: 2px; background: #fff; }", 10, \
    9, ".shop-item .shop-noimg { width: 130px; height: 130px; line-height: 130px; color: #999; background: #f4f4f4; }", 10, \
    9, ".shop-item h4 { margin: 0 0 3px; font-size: 1.1em; }", 10, \
    9, ".shop-item p { margin: 0; }", 10, \
    9, ".shop-clear { clear: both; height: 0; overflow: hidden; }", 10, \
    9, ".shop-crumbs { font-size: 0.9em; color: #777; margin: 25px 0 5px; }", 10, \
    9, ".shop-product-main { margin: 10px 0 20px; }", 10, \
    9, ".shop-product-image { float: left; margin: 0 15px 10px 0; border: 1px solid #ddd; padding: 3px; background: #fff; }", 10, \
    9, ".shop-product-info .shop-price { font-size: 1.6em; font-weight: bold; margin: 0 0 5px; }", 10, \
    9, ".shop-product-info p { margin: 0 0 8px; }", 10, \
    9, ".shop-description { border-top: 1px solid #eee; padding-top: 5px; }", 10, \
    9, "</style>", 10

; HTML fragments — Buy box
DEFSTR h_buy_open,           10, '<div class="shop-buy">', 10
DEFSTR h_buy_1,              '<form method="post" action="'
DEFSTR h_nl,                 10
DEFSTR h_buy_2,              '">', 10, '<p><span class="shop-price">'
DEFSTR h_buy_span_end,       "</span>"
DEFSTR h_buy_sku_1,          " <small>"
DEFSTR h_buy_sku_2,          "</small>"
DEFSTR h_buy_sold_1,         "<br />", 10, "<strong>"
DEFSTR h_buy_sold_2,         "</strong></p>", 10
DEFSTR h_buy_stk_1,          "<br />", 10, "<small>"
DEFSTR h_buy_stk_2,          "</small>"
DEFSTR h_buy_form_1,         '</p>', 10, '<p><input type="hidden" name="shop_action" value="add" />', 10, '<input type="hidden" name="shop_product" value="'
DEFSTR h_buy_form_2,         '" />', 10, '<label for="shop_qty_'
DEFSTR h_buy_form_3,         '"><small>'
DEFSTR h_buy_form_4,         '</small></label> <input type="text" name="shop_qty" id="shop_qty_'
DEFSTR h_buy_form_5,         '" value="1" size="3" />', 10, '<input type="submit" name="submit" value="'
DEFSTR h_buy_form_6,         '" /></p>', 10
DEFSTR h_buy_view_1,         '<p><small><a href="'
DEFSTR h_buy_view_2,         '">'
DEFSTR h_buy_view_3,         '</a></small></p>', 10
DEFSTR h_buy_end,            "</form>", 10
DEFSTR h_clear,              '<div class="shop-clear"></div>', 10
DEFSTR h_div_end,            "</div>", 10

; HTML fragments — images & shop page grid
DEFSTR h_img_1,              '<img src="'
DEFSTR h_img_2,              '" alt="'
DEFSTR h_img_3,              '" width="'
DEFSTR h_img_4,              '" height="'
DEFSTR h_img_5,              '" class="'
DEFSTR h_img_6,              '" />'
DEFSTR s_cls_image,          "shop-image"
DEFSTR s_cls_product_image,  "shop-product-image"
DEFSTR s_classic,            "classic"
DEFSTR s_post_password,      "post_password"
DEFSTR s_post_content,       "post_content"
DEFSTR s_the_content,        "the_content"
DEFSTR s_script_name,        "SCRIPT_NAME"
DEFSTR s_php_self,           "PHP_SELF"
DEFSTR s_wp_admin_slash,     "wp-admin/"
DEFSTR sql_not_product_1,    " AND ID NOT IN (SELECT post_id FROM "
DEFSTR sql_not_product_2,    " WHERE meta_key = 'price')"
DEFSTR t_shop,               "Shop"
DEFSTR t_description,        "Description"
DEFSTR h_tpl_content_open,   10, 9, '<div id="content" class="narrowcolumn">', 10
DEFSTR h_tpl_content_close,  10, 9, "</div>", 10, 10
DEFSTR h_tpl_post_1,         10, '<div class="post shop-product" id="post-'
DEFSTR h_tpl_post_2,         '">', 10
DEFSTR h_tpl_crumb_1,        '<p class="shop-crumbs"><a href="'
DEFSTR h_tpl_crumb_2,        '">'
DEFSTR h_tpl_crumb_3,        '</a> &raquo; '
DEFSTR h_tpl_h2_1,           "<h2>"
DEFSTR h_tpl_h2_2,           "</h2>", 10, '<div class="shop-product-main">', 10
DEFSTR h_tpl_info_1,         '<div class="shop-product-info">', 10, '<p class="shop-price">'
DEFSTR h_tpl_small_1,        "<p><small>"
DEFSTR h_tpl_small_2,        "</small></p>", 10
DEFSTR h_tpl_info_end,       "</div>", 10, '<div class="shop-clear"></div>', 10, "</div>", 10
DEFSTR h_tpl_desc_1,         "<h3>"
DEFSTR h_tpl_desc_2,         "</h3>", 10, '<div class="shop-description">', 10
DEFSTR h_tpl_end,            "</div>", 10, "</div>", 10
DEFSTR h_tpl_form_1,         '<form method="post" action="'
DEFSTR h_tpl_form_2,         '">', 10, '<p><input type="hidden" name="shop_action" value="add" />', 10, '<input type="hidden" name="shop_product" value="'
DEFSTR s_cls_thumb,          "shop-thumb"
DEFSTR s_opt_shop_page,      "shop_shop_page"
DEFSTR t_nothing_for_sale,   "There is nothing for sale yet."
DEFSTR t_no_picture,         "No picture"
DEFSTR h_sp_view_1,          '<p><a href="'
DEFSTR h_sp_view_2,          '">'
DEFSTR h_sp_view_3,          ' &raquo;</a></p>', 10
DEFSTR h_grid_open,          '<div class="shop-grid">', 10
DEFSTR h_item_1,             '<div class="shop-item">', 10, '<a href="'
DEFSTR h_item_2,             '">'
DEFSTR h_noimg_1,            '<span class="shop-noimg">'
DEFSTR h_noimg_2,            '</span>'
DEFSTR h_item_3,             '</a>', 10, '<h4><a href="'
DEFSTR h_item_4,             '">'
DEFSTR h_item_5,             '</a></h4>', 10, '<p><span class="shop-price">'
DEFSTR h_item_6,             '</span></p>', 10
DEFSTR h_item_sold_1,        '<p><strong>'
DEFSTR h_item_sold_2,        '</strong></p>', 10
DEFSTR h_item_form_1,        '<form method="post" action="'
DEFSTR h_item_form_2,        '">', 10, '<p><input type="hidden" name="shop_action" value="add" />', 10, '<input type="hidden" name="shop_product" value="'
DEFSTR h_item_form_3,        '" />', 10, '<input type="hidden" name="shop_qty" value="1" />', 10, '<input type="submit" name="submit" value="'
DEFSTR h_item_form_4,        '" /></p>', 10, '</form>', 10
DEFSTR h_grid_close,         '<div class="shop-clear"></div>', 10, '</div>', 10, '</div>', 10

; HTML fragments — Cart page
DEFSTR h_shop_open,          10, '<div class="shop">', 10
DEFSTR h_shop_close,         "</div>", 10
DEFSTR h_ok_1,               '<p class="shop-ok">'
DEFSTR h_p_end,              "</p>", 10
DEFSTR h_err_1,              '<div class="shop-msg">', 10, "<p><strong>"
DEFSTR h_err_2,              "</strong></p>", 10, "<ul>", 10
DEFSTR h_li_1,               "<li>"
DEFSTR h_li_2,               "</li>", 10
DEFSTR h_err_end,            "</ul>", 10, "</div>", 10
DEFSTR h_h3_1,               "<h3>"
DEFSTR h_h3_2,               "</h3>", 10
DEFSTR h_p_1,                "<p>"
DEFSTR h_empty_end,          "</p>", 10, "</div>", 10
DEFSTR h_upd_form_1,         '<form method="post" action="'
DEFSTR h_upd_form_2,         '">', 10, '<input type="hidden" name="shop_action" value="update" />', 10
DEFSTR h_cart_tbl_1,         '<table class="shop-cart">', 10, "<tr><th>"
DEFSTR h_th_num,             '</th><th class="num">'
DEFSTR h_th_plain,           "</th><th>"
DEFSTR h_tr_th_end,          "</th></tr>", 10
DEFSTR h_row_1,              '<tr><td><a href="'
DEFSTR h_row_2,              '">'
DEFSTR h_row_3,              '</a></td><td class="num">'
DEFSTR h_row_4,              '</td><td class="num"><input type="text" name="shop_qty_'
DEFSTR h_row_5,              '" value="'
DEFSTR h_row_6,              '" size="3" /></td><td class="num">'
DEFSTR h_row_7,              '</td><td><input type="checkbox" name="shop_remove_'
DEFSTR h_row_8,              '" value="1" /></td></tr>', 10
DEFSTR h_tot_1,              '<tr><td colspan="3">'
DEFSTR h_tot_2,              '</td><td class="num">'
DEFSTR h_tot_3,              "</td><td></td></tr>", 10
DEFSTR h_grand_1,            '<tr class="shop-total"><td colspan="3">'
DEFSTR h_grand_3,            "</td><td></td></tr>", 10, "</table>", 10
DEFSTR h_upd_btn_1,          '<p><input type="submit" name="submit" value="'
DEFSTR h_upd_btn_2,          '" /></p>', 10, "</form>", 10
DEFSTR h_emp_form_2,         '">', 10, '<p><input type="hidden" name="shop_action" value="empty" /><input type="submit" name="submit" value="'
DEFSTR h_emp_form_3,         '" /></p>', 10, "</form>", 10

; HTML fragments — Checkout form
DEFSTR h_chk_form_1,         '<form method="post" action="'
DEFSTR h_chk_form_2,         '" id="shopform">', 10, '<input type="hidden" name="shop_action" value="checkout" />', 10
DEFSTR h_chk_name_1,         '<p><input type="text" name="shop_name" id="shop_name" value="'
DEFSTR h_chk_name_2,         '" size="22" tabindex="1" />', 10, '<label for="shop_name"><small>'
DEFSTR h_chk_lbl_end,        "</small></label></p>", 10
DEFSTR h_chk_email_1,        '<p><input type="text" name="shop_email" id="shop_email" value="'
DEFSTR h_chk_email_2,        '" size="22" tabindex="2" />', 10, '<label for="shop_email"><small>'
DEFSTR h_chk_addr_1,         '<p><label for="shop_address"><small>'
DEFSTR h_chk_addr_2,         '</small></label><br />', 10, '<textarea name="shop_address" id="shop_address" cols="40" rows="4" tabindex="3">'
DEFSTR h_chk_ta_end,         "</textarea></p>", 10
DEFSTR h_chk_note_1,         '<p><label for="shop_note"><small>'
DEFSTR h_chk_note_2,         '</small></label><br />', 10, '<textarea name="shop_note" id="shop_note" cols="40" rows="2" tabindex="4">'
DEFSTR h_chk_pay_1,          "<p><small>"
DEFSTR h_chk_pay_2,          "</small><br />", 10
DEFSTR h_radio_1,            '<label><input type="radio" name="shop_payment" value="'
DEFSTR h_radio_2,            '" tabindex="'
DEFSTR h_radio_checked,      ' checked="checked"'
DEFSTR h_radio_3,            " /> "
DEFSTR h_radio_4,            "</label><br />", 10
DEFSTR h_chk_pay_end,        '</p>', 10
DEFSTR h_chk_card_1,         '<p><input type="text" name="shop_card" id="shop_card" value="'
DEFSTR h_chk_card_2,         '" size="22" tabindex="'
DEFSTR h_chk_card_3,         '" />', 10, '<label for="shop_card"><small>'
DEFSTR h_chk_sub_1,          '<p><input name="submit" type="submit" id="shop_submit" tabindex="'
DEFSTR h_chk_sub_2,          '" value="'
DEFSTR h_chk_sub_3,          '" /></p>', 10, "</form>", 10

; HTML fragments — Receipt
DEFSTR h_rcpt_nf_1,          10, '<div class="shop">', 10, '<p class="shop-msg">'
DEFSTR h_rcpt_nf_2,          "</p>", 10, "</div>", 10
DEFSTR h_br_inline,          "<br />"
DEFSTR h_pp_1,               '<form method="post" action="https://www.paypal.com/cgi-bin/webscr">', 10, \
                             '<input type="hidden" name="cmd" value="_xclick" />', 10, \
                             '<input type="hidden" name="business" value="'
DEFSTR h_pp_2,               '" />', 10, '<input type="hidden" name="item_name" value="'
DEFSTR h_pp_3,               '" />', 10, '<input type="hidden" name="invoice" value="'
DEFSTR h_pp_4,               '" />', 10, '<input type="hidden" name="amount" value="'
DEFSTR h_pp_5,               '" />', 10, '<input type="hidden" name="currency_code" value="'
DEFSTR h_pp_6,               '" />', 10, '<input type="hidden" name="no_shipping" value="1" />', 10, \
                             '<input type="hidden" name="return" value="'
DEFSTR h_pp_7,               '" />', 10, '<p><input type="submit" name="submit" value="'
DEFSTR h_pp_8,               '" /></p>', 10, "</form>", 10

section .text

; Helper macro: append translated DEFSTR (%2) to StrBuf* (%1)
%macro BUF_TR 2
    lea rdi, [%2]
    xor esi, esi
    call __
    BUF_STR %1, rax
%endmacro

; ============================================================================
; Internal: _shop_ensure_req_state(void)
; Resets per-request globals when g_arena_req_gen advances.
; ============================================================================
_shop_ensure_req_state:
    mov rax, [g_arena_req_gen]
    cmp rax, [g_shop_req_gen]
    jne .reset
    cmp qword [g_shop_errors], 0
    je .reset
    ret
.reset:
    sub rsp, 8
    mov [g_shop_req_gen], rax
    call arr_new
    mov [g_shop_errors], rax
    lea rax, [s_empty]
    mov [g_shop_form_name], rax
    mov [g_shop_form_email], rax
    mov [g_shop_form_address], rax
    mov [g_shop_form_note], rax
    mov [g_shop_form_payment], rax
    mov [g_shop_form_card], rax
    add rsp, 8
    ret

; ============================================================================
; Internal: _shop_push_error(Str* msg)
; ============================================================================
_shop_push_error:
    sub rsp, 8
    call zval_str
    mov rdi, [g_shop_errors]
    mov rsi, rax
    call arr_push
    add rsp, 8
    ret

; ============================================================================
; Internal: _shop_push_error_tr(Str* literal_str)
; ============================================================================
_shop_push_error_tr:
    sub rsp, 8
    xor esi, esi
    call __
    mov rdi, rax
    call _shop_push_error
    add rsp, 8
    ret

; ============================================================================
; Internal: _shop_nl2br(Str* s) -> Str*
; PHP 4.4 nl2br: inserts "<br />" before \r\n, \n\r, \n, or \r.
; ============================================================================
_shop_nl2br:
    test rdi, rdi
    jz .ret_empty
    cmp qword [rdi + STR_LEN], 0
    je .ret_same
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]

    mov rdi, rsp
    lea rsi, [r13 + 32]
    call buf_init

    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx eax, byte [r12 + rbx]
    cmp al, 10
    je .is_lf
    cmp al, 13
    je .is_cr
    mov rdi, rsp
    mov esi, eax
    call buf_append_byte
    inc rbx
    jmp .loop

.is_lf:
    BUF_LIT rsp, s_br_tag
    mov rdi, rsp
    mov esi, 10
    call buf_append_byte
    inc rbx
    cmp rbx, r13
    jae .done
    cmp byte [r12 + rbx], 13
    jne .loop
    mov rdi, rsp
    mov esi, 13
    call buf_append_byte
    inc rbx
    jmp .loop

.is_cr:
    BUF_LIT rsp, s_br_tag
    mov rdi, rsp
    mov esi, 13
    call buf_append_byte
    inc rbx
    cmp rbx, r13
    jae .done
    cmp byte [r12 + rbx], 10
    jne .loop
    mov rdi, rsp
    mov esi, 10
    call buf_append_byte
    inc rbx
    jmp .loop

.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret
.ret_same:
    mov rax, rdi
    ret
.ret_empty:
    lea rax, [s_empty]
    ret

; ============================================================================
; Internal: _shop_strip_card(Str* s) -> Str*
; preg_replace('/[ -]/', '', $s)
; ============================================================================
_shop_strip_card:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, [rdi + STR_PTR]
    mov r13, [rdi + STR_LEN]
    mov rdi, rsp
    lea rsi, [r13 + 1]
    call buf_init
    xor ebx, ebx
.loop:
    cmp rbx, r13
    jae .done
    movzx esi, byte [r12 + rbx]
    inc rbx
    cmp esi, ' '
    je .loop
    cmp esi, '-'
    je .loop
    mov rdi, rsp
    call buf_append_byte
    jmp .loop
.done:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:52
; Str* shop_cookie_name(void)
; ============================================================================
shop_cookie_name:
    lea rdi, [s_cookie_pfx]
    mov rsi, [g_cookiehash]
    test rsi, rsi
    jnz .cat
    lea rsi, [s_empty]
.cat:
    jmp str_concat

; ============================================================================
; source: plugins/wp-shop.php:57
; PhpArray* shop_get_cart(void)
; Returns array(post_id => qty) in cookie order; max 50 entries; qty 1..99.
; ============================================================================
shop_get_cart:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16                 ; [0]=cart

    call arr_new
    mov [rsp], rax
    call shop_cookie_name
    mov rdi, [g_COOKIE]
    test rdi, rdi
    jz .done
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .done
    mov rbx, rax
    mov rdi, rbx
    call zval_to_bool
    test rax, rax
    jz .done

    mov rdi, rbx
    call zval_to_str
    mov rdi, rax
    call str_stripslashes
    lea rdi, [s_pipe]
    mov rsi, rax
    xor edx, edx
    call str_explode
    test rax, rax
    jz .done
    mov r12, [rax + ARR_HEAD]

.pair_loop:
    test r12, r12
    jz .done
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_str
    lea rdi, [s_colon]
    mov rsi, rax
    xor edx, edx
    call str_explode
    test rax, rax
    jz .next_pair
    mov r13, rax
    mov rdi, r13
    call arr_count
    cmp rax, 2
    jne .next_pair

    ; id = intval($bits[0])
    mov rdi, r13
    xor esi, esi
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov r14, rax

    ; qty = intval($bits[1])
    mov rdi, r13
    mov esi, 1
    call arr_get_int
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov r15, rax

    cmp r14, 1
    jl .next_pair
    cmp r15, 1
    jl .next_pair
    cmp r15, 99
    jle .store
    mov r15, 99
.store:
    mov rdi, r15
    call zval_int
    mov rdi, [rsp]
    mov rsi, r14
    mov rdx, rax
    call arr_set_int

    mov rdi, [rsp]
    call arr_count
    cmp rax, 50
    jge .done

.next_pair:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .pair_loop

.done:
    mov rax, [rsp]
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:80
; void shop_set_cart(PhpArray* cart)
; ============================================================================
shop_set_cart:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov r12, rdi                ; cart

    mov rdi, rsp
    mov esi, 128
    call buf_init

    xor r13d, r13d              ; pair count
    test r12, r12
    jz .emit
    mov rbx, [r12 + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .emit
    test r13, r13
    jz .no_pipe
    mov rdi, rsp
    mov esi, '|'
    call buf_append_byte
.no_pipe:
    ; key (int)
    cmp qword [rbx + ENTRY_KEY_IS_INT], 0
    je .str_key
    mov rsi, [rbx + ENTRY_KEY_INT]
    jmp .app_key
.str_key:
    mov rdi, [rbx + ENTRY_KEY_STR]
    mov esi, 10
    call str_intval
    mov rsi, rax
.app_key:
    mov rdi, rsp
    call buf_append_i64
    mov rdi, rsp
    mov esi, ':'
    call buf_append_byte
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_int
    mov rdi, rsp
    mov rsi, rax
    call buf_append_i64
    inc r13
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop

.emit:
    call shop_cookie_name
    mov r12, rax                ; cookie name
    call rt_time
    mov rbx, rax                ; now
    test r13, r13
    jz .clear

    mov rdi, rsp
    call buf_to_str
    mov rsi, rax                ; val = "id:qty|..."
    lea rdx, [rbx + 2592000]    ; expire = time() + 2592000
    jmp .do_cookie

.clear:
    lea rsi, [s_space]          ; val = " "
    mov rdx, rbx
    sub rdx, 31536000           ; expire = time() - 31536000

.do_cookie:
    mov rdi, r12
    mov rcx, [g_cookiepath]
    xor r8d, r8d
    xor r9d, r9d
    call http_setcookie

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:90
; int64_t shop_cart_count(PhpArray* cart)
; ============================================================================
shop_cart_count:
    push rbx
    push r12
    sub rsp, 8
    xor r12d, r12d
    test rdi, rdi
    jz .done
    mov rbx, [rdi + ARR_HEAD]
.loop:
    test rbx, rbx
    jz .done
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_int
    add r12, rax
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .loop
.done:
    mov rax, r12
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:124
; Str* shop_order_key(int64_t order_id, Str* email, Str* date)
; ============================================================================
shop_order_key:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi                ; order_id
    mov r12, rsi                ; email
    mov r13, rdx                ; date

    mov rdi, rsp
    mov esi, 128
    call buf_init
    BUF_I64 rsp, rbx
    mov rdi, rsp
    mov esi, '|'
    call buf_append_byte
    BUF_STR rsp, r12
    mov rdi, rsp
    mov esi, '|'
    call buf_append_byte
    BUF_STR rsp, r13

    mov rdi, rsp
    call buf_to_str
    mov rdi, [rax + STR_PTR]
    mov rsi, [rax + STR_LEN]
    call md5_hex

    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:319
; PhpArray* shop_payment_methods(void)
; Enabled payment methods, in display order.
; ============================================================================
global shop_payment_methods
shop_payment_methods:
    push rbx
    call arr_new
    mov rbx, rax

    ; Cheque
    lea rdi, [s_opt_cheque_payable_bytes]
    call adm_opt_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .chk_paypal
    lea rdi, [t_cheque_label]
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [s_cheque]
    mov rdx, rax
    call arr_set_str

.chk_paypal:
    lea rdi, [s_opt_paypal_email_bytes]
    call adm_opt_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .done
    lea rdi, [t_paypal_label]
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [s_paypal]
    mov rdx, rax
    call arr_set_str

.done:
    ; if ( '1' == get_settings('shop_test_gateway') ) $m['test'] = __('Test card (no real money)');
    lea rdi, [s_opt_test_gateway_bytes]
    call adm_opt_str
    mov rdi, rax
    lea rsi, [s_one]
    call str_eq
    test rax, rax
    jz .ret
    lea rdi, [t_test_label]
    xor esi, esi
    call __
    mov rdi, rax
    call zval_str
    mov rdi, rbx
    lea rsi, [s_test]
    mov rdx, rax
    call arr_set_str
.ret:
    mov rax, rbx
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:195
; void shop_init(void)
; Hooked on 'init' action (priority 10). Handles POST shop_action.
; ============================================================================
global shop_init
shop_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32]=cart, [40]=back

    call _shop_ensure_req_state

    ; if ( empty($_POST['shop_action']) ) return;
    mov rdi, [g_POST]
    test rdi, rdi
    jz .done
    lea rsi, [s_shop_action_bytes]
    call arr_get_cstr
    test rax, rax
    jz .done
    mov r12, rax
    mov rdi, r12
    call zval_to_bool
    test rax, rax
    jz .done
    mov rdi, r12
    call zval_to_str
    mov r12, rax                ; action Str*

    ; if ( get_settings('shop_db_version') != SHOP_DB_VERSION ) return;
    call shop_is_installed
    test rax, rax
    jz .done

    call shop_get_cart
    mov [rsp + 32], rax         ; $cart
    call shop_cart_url
    mov [rsp + 40], rax         ; $back

    ; case 'add':
    mov rdi, r12
    lea rsi, [s_act_add]
    call str_eq
    test rax, rax
    jnz .do_add

    ; case 'update':
    mov rdi, r12
    lea rsi, [s_act_update]
    call str_eq
    test rax, rax
    jnz .do_update

    ; case 'empty':
    mov rdi, r12
    lea rsi, [s_act_empty]
    call str_eq
    test rax, rax
    jnz .do_empty

    ; case 'checkout':
    mov rdi, r12
    lea rsi, [s_act_checkout]
    call str_eq
    test rax, rax
    jnz .do_checkout
    jmp .done

.do_add:
    lea rdi, [s_shop_product_bytes]
    call adm_post_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov r13, rax                ; prod_id
    mov rdi, r13
    call shop_get_product
    mov rbx, rax                ; $product (or NULL)

    lea rdi, [s_shop_qty_bytes]
    call adm_post_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov r14, rax                ; $qty

    test rbx, rbx
    jz .add_redir
    cmp r14, 0
    jle .add_redir

    mov r15, [rbx + SHOP_PRODUCT_ID]
    mov rdi, [rsp + 32]         ; $cart
    mov rsi, r15
    call arr_get_int
    xor ecx, ecx
    test rax, rax
    jz .add_calc
    mov rdi, rax
    call zval_to_int
    mov rcx, rax                ; $have
.add_calc:
    ; min(99, have + qty), overflow-safe since qty > 0 and have >= 0
    cmp r14, 99
    jge .add_cap99
    add r14, rcx
    cmp r14, 99
    jle .add_set
.add_cap99:
    mov r14, 99
.add_set:
    mov rdi, r14
    call zval_int
    mov rdi, [rsp + 32]
    mov rsi, r15
    mov rdx, rax
    call arr_set_int
    mov rdi, [rsp + 32]
    call shop_set_cart

.add_redir:
    mov rdx, [rsp + 40]         ; $back
    cmp qword [rdx + STR_LEN], 0
    jne .add_go
    mov rdi, r13
    call get_permalink
    test rax, rax
    jnz .add_got_perm
    lea rax, [s_empty]
.add_got_perm:
    mov rdx, rax
.add_go:
    lea rdi, [s_shop_msg]
    lea rsi, [s_msg_added]
    call add_query_arg
    mov rdi, rax
    call adm_redirect
    jmp .done

.do_update:
    call arr_new
    mov r13, rax                ; $new
    mov rax, [rsp + 32]
    mov rbx, [rax + ARR_HEAD]
.upd_loop:
    test rbx, rbx
    jz .upd_done
    mov r14, [rbx + ENTRY_KEY_INT] ; $id
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_int
    mov r15, rax                ; default $q = $qty

    ; field = 'shop_qty_' . $id
    mov rdi, rsp
    mov esi, 32
    call buf_init
    BUF_LIT rsp, s_shop_qty_pfx
    BUF_I64 rsp, r14
    mov rdi, rsp
    call buf_to_str
    mov rdi, [g_POST]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .upd_chk_rem
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .upd_chk_rem
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov r15, rax

.upd_chk_rem:
    ; if ( isset($_POST['shop_remove_' . $id]) ) $q = 0;
    mov rdi, rsp
    mov esi, 32
    call buf_init
    BUF_LIT rsp, s_shop_remove_pfx
    BUF_I64 rsp, r14
    mov rdi, rsp
    call buf_to_str
    mov rdi, [g_POST]
    mov rsi, rax
    call arr_get_str
    test rax, rax
    jz .upd_clamp
    cmp qword [rax + ZVAL_TYPE], Z_NULL
    je .upd_clamp
    xor r15d, r15d

.upd_clamp:
    cmp r15, 99
    jle .upd_pos
    mov r15, 99
.upd_pos:
    cmp r15, 0
    jle .upd_next
    mov rdi, r15
    call zval_int
    mov rdi, r13
    mov rsi, r14
    mov rdx, rax
    call arr_set_int

.upd_next:
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .upd_loop

.upd_done:
    mov rdi, r13
    call shop_set_cart
    lea rdi, [s_shop_msg]
    lea rsi, [s_msg_updated]
    mov rdx, [rsp + 40]
    call add_query_arg
    mov rdi, rax
    call adm_redirect
    jmp .done

.do_empty:
    call arr_new
    mov rdi, rax
    call shop_set_cart
    lea rdi, [s_shop_msg]
    lea rsi, [s_msg_emptied]
    mov rdx, [rsp + 40]
    call add_query_arg
    mov rdi, rax
    call adm_redirect
    jmp .done

.do_checkout:
    mov rdi, [rsp + 32]
    call shop_place_order
    test rax, rax
    jz .done
    mov r13, rax                ; $order_id
    call arr_new
    mov rdi, rax
    call shop_set_cart
    mov rdi, r13
    call shop_receipt_url
    mov rdi, rax
    call adm_redirect

.done:
    add rsp, BUF_SIZE + 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:260
; int64_t shop_place_order(PhpArray* cart)
; Validates checkout form & writes order/items/stock. Returns order_id or 0.
; ============================================================================
shop_place_order:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=cart, [40]=lines, [48]=subtotal,
    ;        [56]=shipping, [64]=total, [72]=date, [80]=orders_tbl,
    ;        [88]=items_tbl, [96]=order_id, [104]=sprintf_arg0, [112]=sprintf_arg1
    sub rsp, 128
    mov [rsp + 32], rdi

    ; Populate sticky form values
    lea rdi, [s_shop_name_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_shop_form_name], rax

    lea rdi, [s_shop_email_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_shop_form_email], rax

    lea rdi, [s_shop_address_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_shop_form_address], rax

    lea rdi, [s_shop_note_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_shop_form_note], rax

    lea rdi, [s_shop_payment_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov [g_shop_form_payment], rax

    lea rdi, [s_shop_card_bytes]
    call adm_post_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rax
    xor esi, esi
    call str_trim
    mov [g_shop_form_card], rax

    ; Validation in exact PHP order
    mov rdi, [rsp + 32]
    call arr_count
    test rax, rax
    jnz .v_name
    lea rdi, [t_cart_empty]
    call _shop_push_error_tr

.v_name:
    mov rax, [g_shop_form_name]
    cmp qword [rax + STR_LEN], 0
    jne .v_email
    lea rdi, [t_enter_name]
    call _shop_push_error_tr

.v_email:
    mov rdi, [g_shop_form_email]
    call is_email
    test rax, rax
    jnz .v_address
    lea rdi, [t_enter_email]
    call _shop_push_error_tr

.v_address:
    mov rax, [g_shop_form_address]
    cmp qword [rax + STR_LEN], 0
    jne .v_payment
    lea rdi, [t_enter_address]
    call _shop_push_error_tr

.v_payment:
    call shop_payment_methods
    mov rdi, rax
    mov rsi, [g_shop_form_payment]
    call arr_isset_str
    test rax, rax
    jnz .v_card
    lea rdi, [t_choose_payment]
    call _shop_push_error_tr

.v_card:
    ; $status = 'pending'; test gateway may approve (paid) or add an error.
    lea rax, [s_pending]
    mov [rsp + 120], rax
    mov rdi, [g_shop_form_payment]
    lea rsi, [s_test]
    call str_eq
    test rax, rax
    jz .v_cart
    call shop_payment_methods
    mov rdi, rax
    lea rsi, [s_test]
    call arr_isset_str
    test rax, rax
    jz .v_cart
    mov rdi, [g_shop_form_card]
    call _shop_strip_card
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_card_ok]
    call str_eq
    test rax, rax
    jz .card_not_ok
    lea rax, [s_paid]
    mov [rsp + 120], rax
    jmp .v_cart
.card_not_ok:
    mov rdi, rbx
    lea rsi, [s_card_decline]
    call str_eq
    test rax, rax
    jz .card_unknown
    lea rdi, [t_card_declined]
    call _shop_push_error_tr
    jmp .v_cart
.card_unknown:
    lea rdi, [t_card_enter_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [s_card_ok_disp]
    lea rdx, [s_card_decline_disp]
    call adm_sprintf2
    mov rdi, rax
    call _shop_push_error

.v_cart:
    call arr_new
    mov [rsp + 40], rax         ; $lines
    mov qword [rsp + 48], 0     ; $subtotal = 0

    mov rdi, [rsp + 32]
    mov esi, SHOP_PRIME_KEYS
    call shop_prime             ; whole cart in 2 queries
    mov rax, [rsp + 32]
    mov r12, [rax + ARR_HEAD]
.cart_loop:
    test r12, r12
    jz .chk_errors
    mov r13, [r12 + ENTRY_KEY_INT] ; $id
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_int
    mov r14, rax                ; $qty

    mov rdi, r13
    call shop_get_product
    test rax, rax
    jnz .have_prod
    lea rdi, [t_item_unavailable]
    call _shop_push_error_tr
    jmp .cart_next

.have_prod:
    mov r15, rax                ; ShopProduct*
    mov rax, [r15 + SHOP_PRODUCT_STOCK]
    cmp rax, 0
    jl .add_line
    cmp r14, rax
    jle .add_line

    ; Sorry, only %1$d of &#8220;%2$s&#8221; left in stock.
    mov rdi, rax
    call zval_int
    mov [rsp + 104], rax
    mov rdi, [r15 + SHOP_PRODUCT_TITLE]
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call zval_str
    mov [rsp + 112], rax
    lea rdi, [t_stock_low]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp + 104]
    mov edx, 2
    call rt_sprintf
    mov rdi, rax
    call _shop_push_error

.add_line:
    mov edi, CART_LINE_SIZE
    call req_alloc
    mov [rax + CART_LINE_PROD], r15
    mov [rax + CART_LINE_QTY], r14
    mov rdi, rax
    call zval_int
    mov rdi, [rsp + 40]
    mov rsi, rax
    call arr_push

    mov rax, [r15 + SHOP_PRODUCT_PRICE]
    imul rax, r14
    add [rsp + 48], rax

.cart_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .cart_loop

.chk_errors:
    mov rdi, [g_shop_errors]
    call arr_count
    test rax, rax
    jnz .ret_zero

    ; Compute shipping, total, date, table names
    lea rdi, [s_opt_shipping_bytes]
    call adm_opt_int
    mov [rsp + 56], rax         ; $shipping
    add rax, [rsp + 48]
    mov [rsp + 64], rax         ; $total

    lea rdi, [s_mysql]
    xor esi, esi
    call current_time
    mov [rsp + 72], rax         ; $date

    call shop_orders_table
    mov [rsp + 80], rax         ; $orders
    call shop_items_table
    mov [rsp + 88], rax         ; $items

    ; INSERT INTO $orders ...
    mov rdi, rsp
    mov esi, 512
    call buf_init
    BUF_LIT rsp, sql_ins_order_1
    BUF_STR rsp, [rsp + 80]
    BUF_LIT rsp, sql_ins_order_2
    BUF_STR rsp, [rsp + 72]
    BUF_LIT rsp, sql_ins_order_3
    BUF_STR rsp, [rsp + 120]
    BUF_LIT rsp, sql_quote_comma_q
    BUF_ESC rsp, [g_shop_form_name]
    BUF_LIT rsp, sql_quote_comma_q
    BUF_ESC rsp, [g_shop_form_email]
    BUF_LIT rsp, sql_quote_comma_q
    BUF_ESC rsp, [g_shop_form_address]
    BUF_LIT rsp, sql_quote_comma_q
    BUF_ESC rsp, [g_shop_form_note]
    BUF_LIT rsp, sql_quote_comma_q
    BUF_ESC rsp, [g_shop_form_payment]
    BUF_LIT rsp, sql_quote_comma
    BUF_I64 rsp, [rsp + 48]
    BUF_LIT rsp, sql_comma_sp
    BUF_I64 rsp, [rsp + 56]
    BUF_LIT rsp, sql_comma_sp
    BUF_I64 rsp, [rsp + 64]
    BUF_LIT rsp, sql_close_paren
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; $order_id = intval($wpdb->insert_id);
    mov rbx, [g_wpdb + WPDB_INSERT_ID]
    mov [rsp + 96], rbx

    ; $key = shop_order_key($order_id, $shop_form['email'], $date);
    mov rdi, rbx
    mov rsi, [g_shop_form_email]
    mov rdx, [rsp + 72]
    call shop_order_key
    mov r12, rax

    ; UPDATE $orders SET order_key = '$key' WHERE order_id = $order_id
    mov rdi, rsp
    mov esi, 128
    call buf_init
    BUF_LIT rsp, sql_upd_key_1
    BUF_STR rsp, [rsp + 80]
    BUF_LIT rsp, sql_upd_key_2
    BUF_STR rsp, r12
    BUF_LIT rsp, sql_upd_key_3
    BUF_I64 rsp, rbx
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; foreach ( $lines as $line )
    mov rax, [rsp + 40]
    mov r12, [rax + ARR_HEAD]
.ins_items:
    test r12, r12
    jz .ret_id
    mov rax, [r12 + ENTRY_VAL]
    mov r13, [rax + ZVAL_VAL]   ; CartLine*
    mov r14, [r13 + CART_LINE_PROD] ; ShopProduct*
    mov r15, [r13 + CART_LINE_QTY]  ; qty

    mov rdi, rsp
    mov esi, 256
    call buf_init
    BUF_LIT rsp, sql_ins_item_1
    BUF_STR rsp, [rsp + 88]
    BUF_LIT rsp, sql_ins_item_2
    BUF_I64 rsp, [rsp + 96]
    BUF_LIT rsp, sql_comma_sp
    BUF_I64 rsp, [r14 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, sql_comma_quote
    BUF_ESC rsp, [r14 + SHOP_PRODUCT_TITLE]
    BUF_LIT rsp, sql_quote_comma_q
    BUF_ESC rsp, [r14 + SHOP_PRODUCT_SKU]
    BUF_LIT rsp, sql_quote_comma
    BUF_I64 rsp, [r14 + SHOP_PRODUCT_PRICE]
    BUF_LIT rsp, sql_comma_sp
    BUF_I64 rsp, r15
    BUF_LIT rsp, sql_close_paren
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

    ; if ( $line['stock'] >= 0 ) decrement postmeta
    mov rbx, [r14 + SHOP_PRODUCT_STOCK]
    cmp rbx, 0
    jl .next_item
    sub rbx, r15
    mov rdi, rsp
    mov esi, 128
    call buf_init
    BUF_LIT rsp, sql_upd_stock_1
    BUF_STR rsp, [g_wpdb + WPDB_POSTMETA]
    BUF_LIT rsp, sql_upd_stock_2
    BUF_I64 rsp, rbx
    BUF_LIT rsp, sql_upd_stock_3
    BUF_I64 rsp, [r14 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, sql_upd_stock_4
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call wpdb_query

.next_item:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .ins_items

.ret_id:
    mov rax, [rsp + 96]
    jmp .out
.ret_zero:
    xor eax, eax
.out:
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:332
; void shop_wp_head(void)
; ============================================================================
global shop_wp_head
shop_wp_head:
    sub rsp, 8
    ECHO_LIT s_wp_head_css
    add rsp, 8
    ret

; ============================================================================
; source: plugins/wp-shop.php:346
; ZVal* shop_the_content(ZVal* content_zv)
; Hooked on 'the_content' filter (priority 20, 1 arg).
; ============================================================================
global shop_the_content
shop_the_content:
    push rbx
    push r12
    push r13
    mov r12, rdi                ; content ZVal*

    call _shop_ensure_req_state

    call is_feed
    test rax, rax
    jnz .passthrough

    cmp qword [g_shop_in_template], 0
    jne .passthrough

    mov rdi, [g_post]
    test rdi, rdi
    jz .passthrough
    lea rsi, [s_ID_bytes]
    call adm_arr_isset
    test rax, rax
    jz .passthrough

    mov rdi, [g_post]
    lea rsi, [s_ID_bytes]
    call adm_arr_int
    mov r13, rax                ; $post->ID

    call shop_is_installed
    test rax, rax
    jz .passthrough

    lea rdi, [s_opt_cart_page_bytes]
    call adm_opt_int
    cmp r13, rax
    jne .chk_product

    call shop_render_cart_page
    mov rbx, rax
    jmp .append

.chk_product:
    lea rdi, [s_opt_shop_page_bytes]
    call adm_opt_int
    cmp r13, rax
    jne .chk_buy_box
    call shop_render_shop_page
    mov rbx, rax
    jmp .append

.chk_buy_box:
    mov rdi, r13
    call shop_get_product
    test rax, rax
    jz .passthrough
    mov rdi, rax
    call shop_render_buy_box
    mov rbx, rax

.append:
    mov rdi, r12
    call zval_to_str
    mov rdi, rax
    mov rsi, rbx
    call str_concat
    mov rdi, rax
    call zval_str
    pop r13
    pop r12
    pop rbx
    ret

.passthrough:
    mov rax, r12
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:360
; Str* shop_render_buy_box(ShopProduct* product)
; ============================================================================
shop_render_buy_box:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE + 16      ; [0..31]=buf, [32]=cart
    mov r12, rdi                ; ShopProduct*

    call shop_get_cart
    mov [rsp + 32], rax

    mov rdi, rsp
    mov esi, 512
    call buf_init

    BUF_LIT rsp, h_buy_open
    mov rax, [r12 + SHOP_PRODUCT_IMAGE]
    cmp qword [rax + STR_LEN], 0
    je .no_image
    mov rdi, r12
    mov esi, 150
    lea rdx, [s_cls_image]
    call _shop_image_tag
    BUF_STR rsp, rax
    BUF_LIT rsp, h_nl
.no_image:
    BUF_LIT rsp, h_buy_1
    mov rdi, [r12 + SHOP_PRODUCT_ID]
    call get_permalink
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_2
    mov rdi, [r12 + SHOP_PRODUCT_PRICE]
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_span_end

    ; Optional SKU
    mov rax, [r12 + SHOP_PRODUCT_SKU]
    test rax, rax
    jz .chk_stock
    cmp qword [rax + STR_LEN], 0
    je .chk_stock
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rbx, rax
    BUF_LIT rsp, h_buy_sku_1
    lea rdi, [t_sku_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_sku_2

.chk_stock:
    mov r13, [r12 + SHOP_PRODUCT_STOCK]
    test r13, r13
    jnz .not_sold_out
    BUF_LIT rsp, h_buy_sold_1
    BUF_TR rsp, t_sold_out
    BUF_LIT rsp, h_buy_sold_2
    jmp .view_cart

.not_sold_out:
    cmp r13, 0
    jle .add_form
    BUF_LIT rsp, h_buy_stk_1
    mov rdi, r13
    call str_from_i64
    mov rbx, rax
    lea rdi, [t_in_stock_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_stk_2

.add_form:
    BUF_LIT rsp, h_buy_form_1
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_buy_form_2
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_buy_form_3
    BUF_TR rsp, t_qty
    BUF_LIT rsp, h_buy_form_4
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_buy_form_5
    BUF_TR rsp, t_add_to_cart
    BUF_LIT rsp, h_buy_form_6

.view_cart:
    mov rdi, [rsp + 32]
    call shop_cart_count
    mov r13, rax
    call shop_cart_url
    mov rbx, rax
    test r13, r13
    jz .finish
    cmp qword [rbx + STR_LEN], 0
    je .finish
    BUF_LIT rsp, h_buy_view_1
    mov rdi, rbx
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_view_2
    mov rdi, r13
    call str_from_i64
    mov rbx, rax
    lea rdi, [t_view_cart_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_view_3

.finish:
    BUF_LIT rsp, h_buy_end
    mov rax, [r12 + SHOP_PRODUCT_IMAGE]
    cmp qword [rax + STR_LEN], 0
    je .no_clear
    BUF_LIT rsp, h_clear
.no_clear:
    BUF_LIT rsp, h_div_end
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE + 16
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php shop_posts_where()
; ZVal* shop_posts_where(ZVal* where) — keep products out of the blog
; ============================================================================
global shop_posts_where
shop_posts_where:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    call shop_is_installed
    test rax, rax
    jz .keep
    xor edi, edi
    call is_single
    test rax, rax
    jnz .keep
    xor edi, edi
    call is_page
    test rax, rax
    jnz .keep
    ; strstr($_SERVER['PHP_SELF'], 'wp-admin/')
    mov rdi, [g_SERVER]
    lea rsi, [s_php_self_bytes]
    call adm_arr_str
    mov r12, rax
    cmp qword [rax + STR_LEN], 0
    jne .have_self
    mov rdi, [g_SERVER]
    lea rsi, [s_script_name_bytes]
    call adm_arr_str
    mov r12, rax
.have_self:
    mov rdi, r12
    lea rsi, [s_wp_admin_slash]
    xor edx, edx
    call str_pos
    test rax, rax
    jns .keep
    mov rdi, rbx
    call zval_to_str
    mov rdi, rax
    lea rsi, [sql_not_product_1]
    call str_concat
    mov rdi, rax
    mov rsi, [g_wpdb + WPDB_POSTMETA]
    call str_concat
    mov rdi, rax
    lea rsi, [sql_not_product_2]
    call str_concat
    mov rdi, rax
    call zval_str
    jmp .ret
.keep:
    mov rax, rbx
.ret:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php shop_template_redirect()
; void shop_template_redirect(void) — products get their own page layout
; ============================================================================
global shop_template_redirect
shop_template_redirect:
    push rbx
    push r12
    sub rsp, 8
    xor edi, edi
    call is_single
    test rax, rax
    jz .done
    call is_feed
    test rax, rax
    jnz .done
    call is_trackback
    test rax, rax
    jnz .done
    mov rdi, [g_posts]
    test rdi, rdi
    jz .done
    call arr_count
    cmp rax, 1
    jne .done
    call shop_is_installed
    test rax, rax
    jz .done
    mov rdi, [g_posts]
    xor esi, esi
    call arr_get_int
    test rax, rax
    jz .done
    cmp qword [rax + ZVAL_TYPE], Z_ARRAY
    jne .done
    mov r12, [rax + ZVAL_VAL]   ; $posts[0]
    mov rdi, r12
    lea rsi, [s_post_password_bytes]
    call adm_arr_str
    cmp qword [rax + STR_LEN], 0
    jne .done
    mov rdi, r12
    lea rsi, [s_ID_bytes]
    call adm_arr_int
    mov rdi, rax
    call shop_get_product
    test rax, rax
    jz .done
    mov rdi, rax
    mov rsi, r12
    call shop_render_product_template
    xor edi, edi
    call wp_die_abort
.done:
    add rsp, 8
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php shop_render_product_template()
; void shop_render_product_template(ShopProduct* p, PhpArray* post)
; ============================================================================
shop_render_product_template:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE
    mov r12, rdi                ; product
    mov r13, rsi                ; post row
    call get_template
    xor r14d, r14d
    test rax, rax
    jz .hdr
    mov rdi, rax
    lea rsi, [s_classic]
    call str_eq
    mov r14, rax                ; $classic
.hdr:
    call get_header
    test r14, r14
    jnz .body
    ECHO_LIT h_tpl_content_open
.body:
    mov rdi, rsp
    mov esi, 2048
    call buf_init
    BUF_LIT rsp, h_tpl_post_1
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_tpl_post_2

    lea rdi, [s_opt_shop_page_bytes]
    call adm_opt_int
    test rax, rax
    jle .no_crumbs
    mov rdi, rax
    call get_permalink
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rbx, rax
    BUF_LIT rsp, h_tpl_crumb_1
    BUF_STR rsp, rbx
    BUF_LIT rsp, h_tpl_crumb_2
    BUF_TR rsp, t_shop
    BUF_LIT rsp, h_tpl_crumb_3
    mov rdi, [r12 + SHOP_PRODUCT_TITLE]
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_p_end
.no_crumbs:
    BUF_LIT rsp, h_tpl_h2_1
    mov rdi, [r12 + SHOP_PRODUCT_TITLE]
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_tpl_h2_2

    mov rax, [r12 + SHOP_PRODUCT_IMAGE]
    cmp qword [rax + STR_LEN], 0
    je .no_img
    mov rdi, r12
    mov esi, 200
    lea rdx, [s_cls_product_image]
    call _shop_image_tag
    BUF_STR rsp, rax
    BUF_LIT rsp, h_nl
.no_img:
    BUF_LIT rsp, h_tpl_info_1
    mov rdi, [r12 + SHOP_PRODUCT_PRICE]
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_p_end

    ; SKU
    mov rax, [r12 + SHOP_PRODUCT_SKU]
    cmp qword [rax + STR_LEN], 0
    je .no_sku
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rbx, rax
    lea rdi, [t_sku_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    mov rbx, rax
    BUF_LIT rsp, h_tpl_small_1
    BUF_STR rsp, rbx
    BUF_LIT rsp, h_tpl_small_2
.no_sku:
    mov r15, [r12 + SHOP_PRODUCT_STOCK]
    test r15, r15
    jnz .in_stock
    BUF_LIT rsp, h_item_sold_1
    BUF_TR rsp, t_sold_out
    BUF_LIT rsp, h_item_sold_2
    jmp .view_cart
.in_stock:
    cmp r15, 0
    jle .form
    mov rdi, r15
    call str_from_i64
    mov rbx, rax
    lea rdi, [t_in_stock_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    mov rbx, rax
    BUF_LIT rsp, h_tpl_small_1
    BUF_STR rsp, rbx
    BUF_LIT rsp, h_tpl_small_2
.form:
    mov rdi, [r12 + SHOP_PRODUCT_ID]
    call get_permalink
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rbx, rax
    BUF_LIT rsp, h_tpl_form_1
    BUF_STR rsp, rbx
    BUF_LIT rsp, h_tpl_form_2
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_buy_form_2
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_buy_form_3
    BUF_TR rsp, t_qty
    BUF_LIT rsp, h_buy_form_4
    BUF_I64 rsp, [r12 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_buy_form_5
    BUF_TR rsp, t_add_to_cart
    BUF_LIT rsp, h_buy_form_6
    BUF_LIT rsp, h_buy_end
.view_cart:
    call shop_get_cart
    mov rdi, rax
    call shop_cart_count
    mov r15, rax
    call shop_cart_url
    mov rbx, rax
    test r15, r15
    jz .info_end
    cmp qword [rbx + STR_LEN], 0
    je .info_end
    BUF_LIT rsp, h_buy_view_1
    mov rdi, rbx
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_view_2
    mov rdi, r15
    call str_from_i64
    mov rbx, rax
    lea rdi, [t_view_cart_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_buy_view_3
.info_end:
    BUF_LIT rsp, h_tpl_info_end
    BUF_LIT rsp, h_tpl_desc_1
    BUF_TR rsp, t_description
    BUF_LIT rsp, h_tpl_desc_2
    mov rdi, rsp
    call buf_to_str
    mov rdi, rax
    call adm_echo_s

    ; echo apply_filters('the_content', $post->post_content) with the buy box suppressed
    mov qword [g_shop_in_template], 1
    mov rdi, r13
    lea rsi, [s_post_content_bytes]
    call adm_arr_str
    mov rdi, rax
    call zval_str
    mov rbx, rax
    lea rdi, [s_the_content]
    mov rsi, rbx
    xor edx, edx
    xor ecx, ecx
    call apply_filters
    mov rdi, rax
    call zval_to_str
    mov rdi, rax
    call adm_echo_s
    mov qword [g_shop_in_template], 0

    ECHO_LIT h_tpl_end
    test r14, r14
    jnz .footer
    ECHO_LIT h_tpl_content_close
    call get_sidebar
.footer:
    call get_footer
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php shop_image_tag()
; Str* _shop_image_tag(ShopProduct* p, int64 size, Str* class)
; ============================================================================
_shop_image_tag:
    push rbx
    push r12
    push r13
    sub rsp, BUF_SIZE
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov rdi, rsp
    mov esi, 256
    call buf_init
    BUF_LIT rsp, h_img_1
    mov rdi, [rbx + SHOP_PRODUCT_IMAGE]
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_img_2
    mov rdi, [rbx + SHOP_PRODUCT_TITLE]
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_img_3
    BUF_I64 rsp, r12
    BUF_LIT rsp, h_img_4
    BUF_I64 rsp, r12
    BUF_LIT rsp, h_img_5
    BUF_STR rsp, r13
    BUF_LIT rsp, h_img_6
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php shop_render_shop_page()
; Str* shop_render_shop_page(void)
; ============================================================================
shop_render_shop_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE           ; [0..31]=buf
    call shop_get_products
    mov r12, rax
    mov rdi, rsp
    mov esi, 4096
    call buf_init
    BUF_LIT rsp, h_shop_open

    mov rdi, r12
    call arr_count
    test rax, rax
    jnz .have_products
    BUF_LIT rsp, h_p_1
    BUF_TR rsp, t_nothing_for_sale
    BUF_LIT rsp, h_empty_end
    jmp .finish

.have_products:
    call shop_get_cart
    mov rdi, rax
    call shop_cart_count
    mov r13, rax
    call shop_cart_url
    mov rbx, rax
    test r13, r13
    jz .grid
    cmp qword [rbx + STR_LEN], 0
    je .grid
    BUF_LIT rsp, h_sp_view_1
    mov rdi, rbx
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_sp_view_2
    mov rdi, r13
    call str_from_i64
    mov rbx, rax
    lea rdi, [t_view_cart_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, rbx
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_sp_view_3

.grid:
    BUF_LIT rsp, h_grid_open
    mov r13, [r12 + ARR_HEAD]
.loop:
    test r13, r13
    jz .grid_done
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_int
    mov r14, rax                ; ShopProduct*
    mov rdi, [r14 + SHOP_PRODUCT_ID]
    call get_permalink
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r15, rax                ; $link

    BUF_LIT rsp, h_item_1
    BUF_STR rsp, r15
    BUF_LIT rsp, h_item_2
    mov rax, [r14 + SHOP_PRODUCT_IMAGE]
    cmp qword [rax + STR_LEN], 0
    je .noimg
    mov rdi, r14
    mov esi, 130
    lea rdx, [s_cls_thumb]
    call _shop_image_tag
    BUF_STR rsp, rax
    jmp .after_img
.noimg:
    BUF_LIT rsp, h_noimg_1
    BUF_TR rsp, t_no_picture
    BUF_LIT rsp, h_noimg_2
.after_img:
    BUF_LIT rsp, h_item_3
    BUF_STR rsp, r15
    BUF_LIT rsp, h_item_4
    mov rdi, [r14 + SHOP_PRODUCT_TITLE]
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_item_5
    mov rdi, [r14 + SHOP_PRODUCT_PRICE]
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_item_6

    cmp qword [r14 + SHOP_PRODUCT_STOCK], 0
    jne .form
    BUF_LIT rsp, h_item_sold_1
    BUF_TR rsp, t_sold_out
    BUF_LIT rsp, h_item_sold_2
    jmp .item_end
.form:
    BUF_LIT rsp, h_item_form_1
    BUF_STR rsp, r15
    BUF_LIT rsp, h_item_form_2
    BUF_I64 rsp, [r14 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_item_form_3
    BUF_TR rsp, t_add_to_cart
    BUF_LIT rsp, h_item_form_4
.item_end:
    BUF_LIT rsp, h_div_end
    mov r13, [r13 + ENTRY_NEXT]
    jmp .loop

.grid_done:
    BUF_LIT rsp, h_grid_close

.finish:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:380
; Str* shop_render_cart_page(void)
; ============================================================================
shop_render_cart_page:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=cart, [40]=url, [48]=lines, [56]=subtotal
    sub rsp, BUF_SIZE + 32

    ; if ( isset($_GET['shop_order']) ) return shop_render_receipt(...)
    mov rdi, [g_GET]
    lea rsi, [s_shop_order_bytes]
    call adm_arr_isset
    test rax, rax
    jz .not_receipt
    lea rdi, [s_shop_order_bytes]
    call adm_get_str
    mov rdi, rax
    mov esi, 10
    call str_intval
    mov rbx, rax
    lea rdi, [s_shop_key_bytes]
    call adm_get_str
    mov rdi, rax
    call str_stripslashes
    mov rdi, rbx
    mov rsi, rax
    call shop_render_receipt
    jmp .done

.not_receipt:
    call shop_get_cart
    mov [rsp + 32], rax         ; $cart
    call shop_cart_url
    mov [rsp + 40], rax         ; $url

    mov rdi, rsp
    mov esi, 1024
    call buf_init
    BUF_LIT rsp, h_shop_open

    ; Status message from ?shop_msg=
    lea rdi, [s_shop_msg_bytes]
    call adm_get_str
    mov rbx, rax
    mov rdi, rbx
    lea rsi, [s_msg_added]
    call str_eq
    test rax, rax
    jnz .msg_added
    mov rdi, rbx
    lea rsi, [s_msg_updated]
    call str_eq
    test rax, rax
    jnz .msg_updated
    mov rdi, rbx
    lea rsi, [s_msg_emptied]
    call str_eq
    test rax, rax
    jz .do_errors
    BUF_LIT rsp, h_ok_1
    BUF_TR rsp, t_msg_emptied
    BUF_LIT rsp, h_p_end
    jmp .do_errors
.msg_added:
    BUF_LIT rsp, h_ok_1
    BUF_TR rsp, t_msg_added
    BUF_LIT rsp, h_p_end
    jmp .do_errors
.msg_updated:
    BUF_LIT rsp, h_ok_1
    BUF_TR rsp, t_msg_updated
    BUF_LIT rsp, h_p_end

.do_errors:
    mov rdi, [g_shop_errors]
    call arr_count
    test rax, rax
    jz .build_lines
    BUF_LIT rsp, h_err_1
    BUF_TR rsp, t_order_problem
    BUF_LIT rsp, h_err_2
    mov rax, [g_shop_errors]
    mov rbx, [rax + ARR_HEAD]
.err_loop:
    test rbx, rbx
    jz .err_done
    BUF_LIT rsp, h_li_1
    mov rdi, [rbx + ENTRY_VAL]
    call zval_to_str
    BUF_STR rsp, rax
    BUF_LIT rsp, h_li_2
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .err_loop
.err_done:
    BUF_LIT rsp, h_err_end

.build_lines:
    call arr_new
    mov [rsp + 48], rax         ; $lines
    mov qword [rsp + 56], 0     ; $subtotal = 0
    mov rdi, [rsp + 32]
    mov esi, SHOP_PRIME_KEYS
    call shop_prime             ; whole cart in 2 queries
    mov rax, [rsp + 32]
    mov r12, [rax + ARR_HEAD]
.line_loop:
    test r12, r12
    jz .render_cart
    mov rdi, [r12 + ENTRY_KEY_INT]
    call shop_get_product
    test rax, rax
    jz .line_next
    mov r13, rax                ; ShopProduct*
    mov rdi, [r12 + ENTRY_VAL]
    call zval_to_int
    mov r14, rax                ; qty
    mov edi, CART_LINE_SIZE
    call req_alloc
    mov [rax + CART_LINE_PROD], r13
    mov [rax + CART_LINE_QTY], r14
    mov rdi, rax
    call zval_int
    mov rdi, [rsp + 48]
    mov rsi, rax
    call arr_push
    mov rax, [r13 + SHOP_PRODUCT_PRICE]
    imul rax, r14
    add [rsp + 56], rax
.line_next:
    mov r12, [r12 + ENTRY_NEXT]
    jmp .line_loop

.render_cart:
    BUF_LIT rsp, h_h3_1
    BUF_TR rsp, t_your_cart
    BUF_LIT rsp, h_h3_2

    mov rdi, [rsp + 48]
    call arr_count
    test rax, rax
    jnz .has_items
    BUF_LIT rsp, h_p_1
    BUF_TR rsp, t_cart_empty
    BUF_LIT rsp, h_empty_end
    mov rdi, rsp
    call buf_to_str
    jmp .done

.has_items:
    mov rdi, [rsp + 40]
    xor esi, esi
    call wp_specialchars
    mov r15, rax                ; escaped $url

    BUF_LIT rsp, h_upd_form_1
    BUF_STR rsp, r15
    BUF_LIT rsp, h_upd_form_2
    BUF_LIT rsp, h_cart_tbl_1
    BUF_TR rsp, t_item
    BUF_LIT rsp, h_th_num
    BUF_TR rsp, t_price
    BUF_LIT rsp, h_th_num
    BUF_TR rsp, t_qty
    BUF_LIT rsp, h_th_num
    BUF_TR rsp, t_total
    BUF_LIT rsp, h_th_plain
    BUF_TR rsp, t_remove
    BUF_LIT rsp, h_tr_th_end

    mov rax, [rsp + 48]
    mov r12, [rax + ARR_HEAD]
.row_loop:
    test r12, r12
    jz .rows_done
    mov rax, [r12 + ENTRY_VAL]
    mov rax, [rax + ZVAL_VAL]   ; CartLine*
    mov r13, [rax + CART_LINE_PROD]
    mov r14, [rax + CART_LINE_QTY]

    BUF_LIT rsp, h_row_1
    mov rdi, [r13 + SHOP_PRODUCT_ID]
    call get_permalink
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_row_2
    mov rdi, [r13 + SHOP_PRODUCT_TITLE]
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_row_3
    mov rdi, [r13 + SHOP_PRODUCT_PRICE]
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_row_4
    BUF_I64 rsp, [r13 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_row_5
    BUF_I64 rsp, r14
    BUF_LIT rsp, h_row_6
    mov rdi, [r13 + SHOP_PRODUCT_PRICE]
    imul rdi, r14
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_row_7
    BUF_I64 rsp, [r13 + SHOP_PRODUCT_ID]
    BUF_LIT rsp, h_row_8

    mov r12, [r12 + ENTRY_NEXT]
    jmp .row_loop

.rows_done:
    lea rdi, [s_opt_shipping_bytes]
    call adm_opt_int
    mov rbx, rax                ; $shipping

    ; Subtotal
    BUF_LIT rsp, h_tot_1
    BUF_TR rsp, t_subtotal
    BUF_LIT rsp, h_tot_2
    mov rdi, [rsp + 56]
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_tot_3

    ; Shipping
    BUF_LIT rsp, h_tot_1
    BUF_TR rsp, t_shipping
    BUF_LIT rsp, h_tot_2
    mov rdi, rbx
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_tot_3

    ; Total
    BUF_LIT rsp, h_grand_1
    BUF_TR rsp, t_total
    BUF_LIT rsp, h_tot_2
    mov rdi, [rsp + 56]
    add rdi, rbx
    call shop_money
    BUF_STR rsp, rax
    BUF_LIT rsp, h_grand_3

    ; Update Cart button & close update form
    BUF_LIT rsp, h_upd_btn_1
    BUF_TR rsp, t_update_cart
    BUF_LIT rsp, h_upd_btn_2

    ; Empty Cart form
    BUF_LIT rsp, h_upd_form_1
    BUF_STR rsp, r15
    BUF_LIT rsp, h_emp_form_2
    BUF_TR rsp, t_empty_cart
    BUF_LIT rsp, h_emp_form_3

    ; Checkout form
    call shop_render_checkout_form
    BUF_STR rsp, rax
    BUF_LIT rsp, h_shop_close
    mov rdi, rsp
    call buf_to_str

.done:
    add rsp, BUF_SIZE + 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:442
; Str* shop_render_checkout_form(void)
; ============================================================================
shop_render_checkout_form:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, BUF_SIZE

    call shop_payment_methods
    mov r12, rax

    mov rdi, rsp
    mov esi, 1024
    call buf_init

    BUF_LIT rsp, h_h3_1
    BUF_TR rsp, t_checkout
    BUF_LIT rsp, h_h3_2

    mov rdi, r12
    call arr_count
    test rax, rax
    jnz .has_methods
    BUF_LIT rsp, h_p_1
    BUF_TR rsp, t_not_accepting
    BUF_LIT rsp, h_p_end
    jmp .finish

.has_methods:
    BUF_LIT rsp, h_chk_form_1
    call shop_cart_url
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_chk_form_2

    ; Name (quotes = 1)
    BUF_LIT rsp, h_chk_name_1
    mov rdi, [g_shop_form_name]
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_chk_name_2
    BUF_TR rsp, t_name_req
    BUF_LIT rsp, h_chk_lbl_end

    ; Email (quotes = 1)
    BUF_LIT rsp, h_chk_email_1
    mov rdi, [g_shop_form_email]
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_chk_email_2
    BUF_TR rsp, t_mail_req
    BUF_LIT rsp, h_chk_lbl_end

    ; Address (quotes = 0)
    BUF_LIT rsp, h_chk_addr_1
    BUF_TR rsp, t_addr_req
    BUF_LIT rsp, h_chk_addr_2
    mov rdi, [g_shop_form_address]
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_chk_ta_end

    ; Note (quotes = 0)
    BUF_LIT rsp, h_chk_note_1
    BUF_TR rsp, t_note
    BUF_LIT rsp, h_chk_note_2
    mov rdi, [g_shop_form_note]
    xor esi, esi
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_chk_ta_end

    ; Payment methods
    BUF_LIT rsp, h_chk_pay_1
    BUF_TR rsp, t_pay_by
    BUF_LIT rsp, h_chk_pay_2

    mov r13, [r12 + ARR_HEAD]
    mov r14d, 1                 ; $first = true
    mov r15d, 5                 ; $tab = 5
.pay_loop:
    test r13, r13
    jz .pay_done
    mov rbx, [r13 + ENTRY_KEY_STR]

    BUF_LIT rsp, h_radio_1
    BUF_STR rsp, rbx
    BUF_LIT rsp, h_radio_2
    BUF_I64 rsp, r15
    mov rdi, rsp
    mov esi, '"'
    call buf_append_byte

    ; checked = (payment == key) || (payment == '' && first)
    mov rdi, [g_shop_form_payment]
    mov rsi, rbx
    call str_eq
    test rax, rax
    jnz .emit_checked
    mov rax, [g_shop_form_payment]
    cmp qword [rax + STR_LEN], 0
    jne .after_checked
    test r14, r14
    jz .after_checked
.emit_checked:
    BUF_LIT rsp, h_radio_checked
.after_checked:
    BUF_LIT rsp, h_radio_3
    mov rdi, [r13 + ENTRY_VAL]
    call zval_to_str
    BUF_STR rsp, rax
    BUF_LIT rsp, h_radio_4

    xor r14d, r14d
    inc r15
    mov r13, [r13 + ENTRY_NEXT]
    jmp .pay_loop

.pay_done:
    BUF_LIT rsp, h_chk_pay_end
    mov rdi, r12
    lea rsi, [s_test]
    call arr_isset_str
    test rax, rax
    jz .no_card
    BUF_LIT rsp, h_chk_card_1
    mov rdi, [g_shop_form_card]
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax
    BUF_LIT rsp, h_chk_card_2
    BUF_I64 rsp, r15
    BUF_LIT rsp, h_chk_card_3
    BUF_TR rsp, t_card_label
    BUF_LIT rsp, h_chk_lbl_end
    inc r15
.no_card:
    BUF_LIT rsp, h_chk_sub_1
    BUF_I64 rsp, r15
    BUF_LIT rsp, h_chk_sub_2
    BUF_TR rsp, t_place_order
    BUF_LIT rsp, h_chk_sub_3

.finish:
    mov rdi, rsp
    call buf_to_str
    add rsp, BUF_SIZE
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; source: plugins/wp-shop.php:497
; Str* shop_render_receipt(int64_t order_id, Str* key)
; ============================================================================
shop_render_receipt:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=StrBuf, [32]=order, [40]=order_id_int, [48]=total_int, [56]=arg0, [64]=arg1
    sub rsp, BUF_SIZE + 48
    mov r12, rsi                ; $key

    call shop_get_order
    test rax, rax
    jz .not_found
    mov [rsp + 32], rax         ; $order

    test r12, r12
    jz .not_found
    cmp qword [r12 + STR_LEN], 0
    je .not_found
    mov rdi, rax
    lea rsi, [s_col_order_key_bytes]
    call adm_arr_str
    mov rdi, r12
    mov rsi, rax
    call str_eq
    test rax, rax
    jz .not_found

    mov rbx, [rsp + 32]         ; $order
    mov rdi, rbx
    lea rsi, [s_col_order_id_bytes]
    call adm_arr_int
    mov [rsp + 40], rax         ; $order->order_id

    mov rdi, rbx
    lea rsi, [s_col_total_bytes]
    call adm_arr_int
    mov [rsp + 48], rax         ; $order->total

    mov rdi, rsp
    mov esi, 1024
    call buf_init

    BUF_LIT rsp, h_shop_open

    ; <h3>Order #%d</h3>\n
    BUF_LIT rsp, h_h3_1
    mov rdi, [rsp + 40]
    call str_from_i64
    mov r13, rax
    lea rdi, [t_order_num_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_h3_2

    ; <p>Thank you, %s. Your order was received on %s.<br />Status: <strong>%s</strong></p>\n
    BUF_LIT rsp, h_p_1
    mov rdi, rbx
    lea rsi, [s_col_customer_name_bytes]
    call adm_arr_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov r13, rax                ; escaped name

    lea rdi, [s_opt_date_format_bytes]
    call adm_opt_str
    mov r14, rax                ; date_format
    mov rdi, rbx
    lea rsi, [s_col_order_date_bytes]
    call adm_arr_str
    mov rdi, r14
    mov rsi, rax
    mov edx, 1                  ; translate = true
    call mysql2date
    test rax, rax
    jnz .have_date
    lea rax, [s_empty]
.have_date:
    mov r14, rax

    lea rdi, [t_thanks_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    mov rdx, r14
    call adm_sprintf2
    BUF_STR rsp, rax

    BUF_LIT rsp, h_br_inline

    mov rdi, rbx
    lea rsi, [s_col_order_status_bytes]
    call adm_arr_str
    mov r15, rax                ; $order->order_status
    mov rdi, r15
    call shop_status_label
    mov r13, rax
    lea rdi, [t_status_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    call adm_sprintf1
    BUF_STR rsp, rax
    BUF_LIT rsp, h_p_end

    ; Items table
    mov rdi, rbx
    lea rsi, [s_table_class_cart]
    lea rdx, [s_empty]
    call shop_render_items_table
    BUF_STR rsp, rax

    ; Test gateway approval note
    mov rdi, rbx
    lea rsi, [s_col_payment_method_bytes]
    call adm_arr_str
    mov rdi, rax
    lea rsi, [s_test]
    call str_eq
    test rax, rax
    jz .after_test_note
    mov rdi, r15
    lea rsi, [s_paid]
    call str_eq
    test rax, rax
    jz .after_test_note
    BUF_LIT rsp, h_ok_1
    BUF_TR rsp, t_test_approved
    BUF_LIT rsp, h_p_end
.after_test_note:

    ; Payment instructions when pending
    mov rdi, r15
    lea rsi, [s_pending]
    call str_eq
    test rax, rax
    jz .finish

    mov rdi, rbx
    lea rsi, [s_col_payment_method_bytes]
    call adm_arr_str
    mov r14, rax                ; $order->payment_method

    mov rdi, r14
    lea rsi, [s_paypal]
    call str_eq
    test rax, rax
    jz .chk_cheque

    lea rdi, [s_opt_paypal_email_bytes]
    call adm_opt_str
    mov rdi, rax
    xor esi, esi
    call str_trim
    cmp qword [rax + STR_LEN], 0
    je .finish

    ; PayPal _xclick form
    mov rdi, [rsp + 40]
    call shop_receipt_url
    mov r12, rax                ; $return

    BUF_LIT rsp, h_pp_1
    lea rdi, [s_opt_paypal_email_bytes]
    call adm_opt_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax

    BUF_LIT rsp, h_pp_2
    lea rdi, [s_opt_blogname_bytes]
    call adm_opt_str
    mov r13, rax
    mov rdi, [rsp + 40]
    call str_from_i64
    mov r14, rax
    lea rdi, [t_paypal_item_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    mov rsi, r13
    mov rdx, r14
    call adm_sprintf2
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax

    BUF_LIT rsp, h_pp_3
    BUF_I64 rsp, [rsp + 40]

    BUF_LIT rsp, h_pp_4
    mov rdi, [rsp + 48]
    call shop_cents_plain
    BUF_STR rsp, rax

    BUF_LIT rsp, h_pp_5
    lea rdi, [s_opt_currency_code_bytes]
    call adm_opt_str
    mov rdi, rax
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax

    BUF_LIT rsp, h_pp_6
    mov rdi, r12
    mov esi, 1
    call wp_specialchars
    BUF_STR rsp, rax

    BUF_LIT rsp, h_pp_7
    BUF_TR rsp, t_pay_paypal
    BUF_LIT rsp, h_pp_8
    jmp .finish

.chk_cheque:
    mov rdi, r14
    lea rsi, [s_cheque]
    call str_eq
    test rax, rax
    jz .finish

    ; Cheque instructions
    BUF_LIT rsp, h_p_1
    mov rdi, [rsp + 48]
    call shop_money
    mov rdi, rax
    call zval_str
    mov [rsp + 56], rax
    mov rdi, [rsp + 40]
    call zval_int
    mov [rsp + 64], rax
    lea rdi, [t_cheque_instr_fmt]
    xor esi, esi
    call __
    mov rdi, rax
    lea rsi, [rsp + 56]
    mov edx, 2
    call rt_sprintf
    BUF_STR rsp, rax
    BUF_LIT rsp, h_p_end

    BUF_LIT rsp, h_p_1
    lea rdi, [s_opt_cheque_payable_bytes]
    call adm_opt_str
    mov rdi, rax
    xor esi, esi
    call wp_specialchars
    mov rdi, rax
    call _shop_nl2br
    BUF_STR rsp, rax
    BUF_LIT rsp, h_p_end

.finish:
    BUF_LIT rsp, h_shop_close
    mov rdi, rsp
    call buf_to_str
    jmp .out

.not_found:
    mov rdi, rsp
    mov esi, 128
    call buf_init
    BUF_LIT rsp, h_rcpt_nf_1
    BUF_TR rsp, t_order_not_found
    BUF_LIT rsp, h_rcpt_nf_2
    mov rdi, rsp
    call buf_to_str

.out:
    add rsp, BUF_SIZE + 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
