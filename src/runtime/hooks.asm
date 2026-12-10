; ============================================================================
; hooks.asm — WPASM 1.5.2 Hook System (add/remove/apply_filters & actions)
; Exact priority-ordered ksort dispatch & deduplication matching functions.php
; ============================================================================
bits 64
default rel

%include "runtime.inc"

extern req_alloc
extern g_arena_req_gen
extern arr_new, arr_get_str, arr_set_str, arr_get_int, arr_set_int, arr_push, arr_ksort
extern zval_array, zval_int

; HookCallback struct (16 bytes, stored as raw pointer inside Z_INT ZVal)
%define HCB_FN              0
%define HCB_ARGS            8
%define HCB_SIZE            16

section .bss
align 8
g_wp_filter:     resq 1         ; PhpArray*: tag -> (PhpArray*: prio -> PhpArray* of HookCallback*)
g_wp_filter_gen: resq 1         ; g_arena_req_gen when g_wp_filter was allocated

section .text

global hooks_init
hooks_init:
    sub rsp, 8
    call arr_new
    mov [g_wp_filter], rax
    mov rcx, [g_arena_req_gen]
    mov [g_wp_filter_gen], rcx
    add rsp, 8
    ret

; Internal: ensure g_wp_filter initialized and valid for current arena generation
_ensure_hooks:
    cmp qword [g_wp_filter], 0
    je hooks_init
    mov rax, [g_arena_req_gen]
    cmp rax, [g_wp_filter_gen]
    jne hooks_init
    ret

; ============================================================================
; add_filter(const Str *tag, void *fn_ptr, int64_t priority, int64_t accepted_args) -> 1
; ============================================================================
global add_filter
add_filter:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                ; tag
    mov r13, rsi                ; fn_ptr
    mov r14, rdx                ; priority
    mov r15, rcx                ; accepted_args

    call _ensure_hooks
    cmp qword [g_wp_filter], 0
    je .done

    ; Get or create tag_map = g_wp_filter[tag]
    mov rdi, [g_wp_filter]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jnz .have_tag
    call arr_new
    test rax, rax
    jz .done
    mov rbx, rax
    mov rdi, rbx
    call zval_array
    test rax, rax
    jz .done
    mov rdi, [g_wp_filter]
    mov rsi, r12
    mov rdx, rax
    call arr_set_str
    jmp .get_prio
.have_tag:
    mov rbx, [rax + ZVAL_VAL]   ; rbx = tag_map (prio -> list)

.get_prio:
    mov rdi, rbx
    mov rsi, r14
    call arr_get_int
    test rax, rax
    jnz .have_list
    call arr_new
    test rax, rax
    jz .done
    sub rsp, 8
    push rax
    mov rdi, rax
    call zval_array
    test rax, rax
    jz .prio_oom
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    pop rbx                     ; rbx = list PhpArray*
    add rsp, 8
    jmp .add_cb
.prio_oom:
    pop rax
    add rsp, 8
    jmp .done
.have_list:
    mov rbx, [rax + ZVAL_VAL]
    ; Deduplicate fn_ptr at same (tag, priority) per WP 1.5.2 functions.php:942!
    mov r8, [rbx + ARR_HEAD]
.dup_chk:
    test r8, r8
    jz .add_cb
    mov r9, [r8 + ENTRY_VAL]
    mov r9, [r9 + ZVAL_VAL]     ; HookCallback*
    cmp [r9 + HCB_FN], r13
    je .done
    mov r8, [r8 + ENTRY_NEXT]
    jmp .dup_chk

.add_cb:
    mov rdi, HCB_SIZE
    call req_alloc
    test rax, rax
    jz .done
    mov [rax + HCB_FN], r13
    mov [rax + HCB_ARGS], r15
    mov rdi, rax
    call zval_int               ; wrap pointer in ZVal
    test rax, rax
    jz .done
    mov rdi, rbx
    mov rsi, rax
    call arr_push

.done:
    mov eax, 1
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; remove_filter(const Str *tag, void *fn_ptr, int64_t priority) -> 1
; ============================================================================
global remove_filter
remove_filter:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 24                 ; [0]=old_list, [8]=new_list, [16]=cur_entry (4 pushes+24+ret=64, 16-aligned!)
    mov r12, rdi                ; tag
    mov r13, rsi                ; fn_ptr
    mov r14, rdx                ; priority

    cmp qword [g_wp_filter], 0
    je .done
    mov rax, [g_arena_req_gen]
    cmp rax, [g_wp_filter_gen]
    jne .stale
    mov rdi, [g_wp_filter]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .done
    mov rbx, [rax + ZVAL_VAL]   ; tag_map

    mov rdi, rbx
    mov rsi, r14
    call arr_get_int
    test rax, rax
    jz .done
    mov r8, [rax + ZVAL_VAL]    ; old list

    ; Rebuild list without fn_ptr (matches WP 1.5.2 functions.php:958)
    mov [rsp + 0], r8
    call arr_new
    test rax, rax
    jz .done
    mov [rsp + 8], rax          ; new list
    mov r8, [rsp + 0]
    mov r9, [r8 + ARR_HEAD]
.loop:
    test r9, r9
    jz .replace
    mov r10, [r9 + ENTRY_VAL]
    mov r11, [r10 + ZVAL_VAL]   ; HookCallback*
    cmp [r11 + HCB_FN], r13
    je .skip
    mov [rsp + 16], r9
    mov rdi, [rsp + 8]          ; new list
    mov rsi, r10
    call arr_push
    mov r9, [rsp + 16]
.skip:
    mov r9, [r9 + ENTRY_NEXT]
    jmp .loop
.replace:
    mov rdi, [rsp + 8]          ; new list
    call zval_array
    test rax, rax
    jz .done
    mov rdi, rbx
    mov rsi, r14
    mov rdx, rax
    call arr_set_int
    jmp .done
.stale:
    mov qword [g_wp_filter], 0
.done:
    mov eax, 1
    add rsp, 24
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; apply_filters(const Str *tag, ZVal *val, ZVal **extra_args, int64_t extra_argc) -> ZVal*
; Dispatches registered callbacks in ascending numeric priority order.
; Callback signature (System V ABI):
;   accepted_args == 0: ZVal* fn()
;   accepted_args == 1: ZVal* fn(ZVal *val)
;   accepted_args == 2: ZVal* fn(ZVal *val, ZVal *extra0)
;   ... up to 6 args (rdi..r9).
; ============================================================================
global apply_filters
apply_filters:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [0]=extra_args, [8]=extra_argc
    mov r12, rdi                ; tag
    mov rbx, rsi                ; cur val
    mov [rsp + 0], rdx          ; extra_args
    mov [rsp + 8], rcx          ; extra_argc

    cmp qword [g_wp_filter], 0
    je .done
    mov rax, [g_arena_req_gen]
    cmp rax, [g_wp_filter_gen]
    jne .stale
    mov rdi, [g_wp_filter]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .done
    mov r13, [rax + ZVAL_VAL]   ; tag_map (prio -> list)
    mov rdi, r13
    call arr_ksort

    mov r14, [r13 + ARR_HEAD]   ; prio entry
.ploop:
    test r14, r14
    jz .done
    mov rax, [r14 + ENTRY_VAL]
    mov rax, [rax + ZVAL_VAL]   ; list PhpArray*
    mov r15, [rax + ARR_HEAD]   ; cb entry
.cloop:
    test r15, r15
    jz .pnext
    mov rax, [r15 + ENTRY_VAL]
    mov rax, [rax + ZVAL_VAL]   ; HookCallback*
    mov r10, [rax + HCB_FN]
    mov r11, [rax + HCB_ARGS]   ; accepted_args

    ; Populate rdi..r9: arg0=val(rbx), arg1..5=extra_args[0..4]
    xor edi, edi
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    cmp r11, 0
    jle .call_it
    mov rdi, rbx
    cmp r11, 1
    jle .call_it
    mov rax, [rsp + 0]          ; extra_args
    test rax, rax
    jz .call_it
    mov r12, [rsp + 8]          ; extra_argc
    cmp r12, 1
    jl .call_it
    mov rsi, [rax + 0]
    cmp r11, 2
    jle .call_it
    cmp r12, 2
    jl .call_it
    mov rdx, [rax + 8]
    cmp r11, 3
    jle .call_it
    cmp r12, 3
    jl .call_it
    mov rcx, [rax + 16]
    cmp r11, 4
    jle .call_it
    cmp r12, 4
    jl .call_it
    mov r8, [rax + 24]
    cmp r11, 5
    jle .call_it
    cmp r12, 5
    jl .call_it
    mov r9, [rax + 32]
.call_it:
    call r10
    mov rbx, rax
    mov r15, [r15 + ENTRY_NEXT]
    jmp .cloop
.pnext:
    mov r14, [r14 + ENTRY_NEXT]
    jmp .ploop

.stale:
    mov qword [g_wp_filter], 0
.done:
    mov rax, rbx
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

global add_action
add_action:
    jmp add_filter

global remove_action
remove_action:
    jmp remove_filter

global do_action
; do_action(const Str *tag, ZVal **args, int64_t argc)
do_action:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 16
    mov r12, rdi                ; tag
    mov r13, rsi                ; args
    mov r14, rdx                ; argc

    cmp qword [g_wp_filter], 0
    je .done
    mov rax, [g_arena_req_gen]
    cmp rax, [g_wp_filter_gen]
    jne .stale_act
    mov rdi, [g_wp_filter]
    mov rsi, r12
    call arr_get_str
    test rax, rax
    jz .done
    mov rbx, [rax + ZVAL_VAL]   ; tag_map
    mov rdi, rbx
    call arr_ksort

    mov r15, [rbx + ARR_HEAD]   ; prio entry
.ploop:
    test r15, r15
    jz .done
    mov rax, [r15 + ENTRY_VAL]
    mov rax, [rax + ZVAL_VAL]   ; list PhpArray*
    mov rbx, [rax + ARR_HEAD]   ; cb entry
.cloop:
    test rbx, rbx
    jz .pnext
    mov rax, [rbx + ENTRY_VAL]
    mov rax, [rax + ZVAL_VAL]   ; HookCallback*
    mov r10, [rax + HCB_FN]
    mov r11, [rax + HCB_ARGS]   ; accepted_args

    ; Populate rdi..r9 up to min(accepted_args, argc)
    xor edi, edi
    xor esi, esi
    xor edx, edx
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    test r13, r13
    jz .call_it
    cmp r11, 1
    jl .call_it
    cmp r14, 1
    jl .call_it
    mov rdi, [r13 + 0]
    cmp r11, 2
    jl .call_it
    cmp r14, 2
    jl .call_it
    mov rsi, [r13 + 8]
    cmp r11, 3
    jl .call_it
    cmp r14, 3
    jl .call_it
    mov rdx, [r13 + 16]
    cmp r11, 4
    jl .call_it
    cmp r14, 4
    jl .call_it
    mov rcx, [r13 + 24]
    cmp r11, 5
    jl .call_it
    cmp r14, 5
    jl .call_it
    mov r8, [r13 + 32]
    cmp r11, 6
    jl .call_it
    cmp r14, 6
    jl .call_it
    mov r9, [r13 + 40]
.call_it:
    call r10
    mov rbx, [rbx + ENTRY_NEXT]
    jmp .cloop
.pnext:
    mov r15, [r15 + ENTRY_NEXT]
    jmp .ploop
.stale_act:
    mov qword [g_wp_filter], 0
.done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

section .text
global hook_tag_exists
hook_tag_exists:
    mov rsi, rdi
    mov rdi, [g_wp_filter]
    test rdi, rdi
    jz .absent
    mov rax, [g_arena_req_gen]
    cmp rax, [g_wp_filter_gen]
    jne .absent
    jmp arr_get_str
.absent:
    xor eax, eax
    ret
