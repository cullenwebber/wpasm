%ifndef WP_SHOP_INC
%define WP_SHOP_INC 1

; SysV AMD64. Arguments below use rdi, rsi, rdx in order, return in rax.
; Str* values and array rows follow the runtime ABI and live for the request.
; Numeric inputs and outputs are signed 64-bit integers. Prices are cents.

%ifndef WP_SHOP_COMMON
extern wp_shop_boot                 ; void ()
extern shop_is_installed            ; bool ()
extern shop_install                 ; void ()
extern shop_parse_cents             ; int64 (Str* text)
extern shop_money                   ; Str* (int64 cents), escaped currency + grouped amount
extern shop_cents_plain             ; Str* (int64 cents), ungrouped amount
extern shop_status_label            ; Str* (Str* status), translated or escaped
extern shop_statuses                ; Str** (), four statuses in display order, NULL terminator
extern shop_orders_table            ; Str* ()
extern shop_items_table             ; Str* ()
extern shop_get_product             ; ShopProduct* (int64 id), NULL if unavailable
extern shop_prime                 ; void (PhpArray* list, int mode), batch-load posts + shop meta
extern shop_meta_raw              ; Str* (int64 id, Str* key), get_post_meta(id, key, true) from cache
extern shop_get_products            ; PhpArray* (), ZVal int = ShopProduct*, newest first
extern shop_image_url               ; Str* (Str* image_field), '' / full URL / siteurl-relative
extern shop_cart_url                ; Str* ()
extern shop_get_order               ; PhpArray* (int64 id), named wpdb OBJECT columns, or NULL
extern shop_get_order_items         ; PhpArray* (int64 id), array of named wpdb OBJECT rows
extern shop_render_items_table      ; Str* (PhpArray* order, Str* table_attrs, Str* alternate)
extern shop_receipt_url             ; Str* (int64 id)
%endif

; shop_prime modes
%define SHOP_PRIME_VALUES   0       ; values are post ids
%define SHOP_PRIME_KEYS     1       ; int keys are post ids (cart)
%define SHOP_PRIME_ROWS     2       ; values are post rows ($posts)

; ShopProduct
%define SHOP_PRODUCT_ID     0       ; int64
%define SHOP_PRODUCT_TITLE  8       ; Str*
%define SHOP_PRODUCT_PRICE  16      ; int64 cents
%define SHOP_PRODUCT_SKU    24      ; Str*
%define SHOP_PRODUCT_STOCK  32      ; int64, -1 when untracked
%define SHOP_PRODUCT_IMAGE  40      ; Str*, '' when none
%define SHOP_PRODUCT_SIZE   48

%endif
