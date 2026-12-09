; ============================================================================
; src/wp-feed.asm — Feed Dispatcher
; Ported from reference/wp-patched/wp-feed.php
; ============================================================================
bits 64
default rel

%define A6_IMPL_WP_FEED
%include "a6_internal.inc"

section .rodata
s_pat_pad:          db "/^_+/", 0
s_feed:             db "feed", 0
s_rss2:             db "rss2", 0
s_atom:             db "atom", 0
s_rdf:              db "rdf", 0
s_rss:              db "rss", 0
s_comments_rss2:    db "comments-rss2", 0

section .text

; ============================================================================
; source: wp-feed.php:3
; void wp_feed_handler(void)
; ============================================================================
global wp_feed_handler
wp_feed_handler:
    push rbx
    push r12
    sub rsp, 8

    ; if (empty($doing_rss)) { $doing_rss = 1; require('wp-blog-header.php'); }
    cmp qword [g_doing_rss], 0
    jne .have_header
    mov qword [g_doing_rss], 1
    call wp_blog_header
.have_header:

    ; $feed = preg_replace('/^_+/', '', $feed);
    mov rbx, [g_feed]
    test rbx, rbx
    jnz .strip_pad
    call str_empty
    mov rbx, rax
    jmp .check_empty

.strip_pad:
    lea rdi, [s_pat_pad]
    call str_from_cstr
    mov rdi, rax
    call regex_compile
    test rax, rax
    jz .check_empty
    mov r12, rax
    call str_empty
    mov rdi, r12
    mov rsi, rax
    mov rdx, rbx
    xor ecx, ecx
    call regex_replace
    mov rbx, rax
    mov [g_feed], rbx

.check_empty:
    ; if ($feed == '' || $feed == 'feed') { $feed = 'rss2'; }
    cmp qword [rbx + STR_LEN], 0
    je .set_rss2
    lea rdi, [s_feed]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jz .check_single
.set_rss2:
    lea rdi, [s_rss2]
    call str_from_cstr
    mov rbx, rax
    mov [g_feed], rbx

.check_single:
    ; if ( is_single() || ($withcomments == 1) )
    xor edi, edi
    call is_single
    test rax, rax
    jnz .do_comments
    cmp qword [g_withcomments], 1
    je .do_comments

    ; switch ($feed)
    lea rdi, [s_atom]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_atom

    lea rdi, [s_rdf]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_rdf

    lea rdi, [s_rss]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_rss

    lea rdi, [s_rss2]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_rss2

    lea rdi, [s_comments_rss2]
    call str_from_cstr
    mov rdi, rbx
    mov rsi, rax
    call str_eq
    test eax, eax
    jnz .do_comments
    jmp .done

.do_atom:
    call wp_atom_handler
    jmp .done
.do_rdf:
    call wp_rdf_handler
    jmp .done
.do_rss:
    call wp_rss_handler
    jmp .done
.do_rss2:
    call wp_rss2_handler
    jmp .done
.do_comments:
    call wp_commentsrss2_handler

.done:
    add rsp, 8
    pop r12
    pop rbx
    ret
