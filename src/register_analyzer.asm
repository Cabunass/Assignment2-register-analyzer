default rel

section .data
    value_a     dq 100
    value_b     dq 250
    value_c     dq 500
    byte_data   db 0x3A
    word_data   dw 0x1234

    numbers     dq 10, 20, 30, 40, 50

    bit_a       db 0x3C
    bit_b       db 0x0F

section .bss
    rax_initial     resq 1
    rax_after_al    resq 1
    rax_after_ax    resq 1
    rax_after_eax   resq 1

    direct_result   resq 1
    indirect_result resq 1
    indexed_third   resq 1
    indexed_fourth  resq 1
    disp_second     resq 1
    disp_third      resq 1
    disp_fifth      resq 1

    zero_result     resq 1
    zero_flags      resq 1
    borrow_result   resw 1
    borrow_flags    resq 1
    overflow_result resb 1
    overflow_flags  resq 1

    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1

section .text
global main

main:
    mov rbp, rsp
    push rbx

load_registers:
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    xor edx, edx
    mov al, [byte_data]
    mov dx, [word_data]

partial_rax:
    mov rax, 0x123456789ABCDEF0
    mov [rax_initial], rax
    mov al, 0x55
    mov [rax_after_al], rax
    mov ax, 0x1122
    mov [rax_after_ax], rax
    mov eax, 0xAABBCCDD
    mov [rax_after_eax], rax

partial_others:
    mov rbx, 0x1111111111111111
    mov rcx, 0x2222222222222222
    mov rdx, 0x3333333333333333
    mov bh, 0xAA
    mov cx, 0xBBBB
    mov edx, 0xCCCCCCCC

register_immediate:
    mov rbx, [value_b]
    mov rax, rbx
    mov rcx, 100
    mov rdx, 0x1234

direct_addressing:
    mov rax, [numbers]
    mov [direct_result], rax

indirect_addressing:
    lea rbx, [numbers]
    mov rax, [rbx]
    mov [indirect_result], rax

based_indexed_addressing:
    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [indexed_third], rax
    inc rcx
    mov rax, [rbx + rcx*8]
    mov [indexed_fourth], rax

displacement_addressing:
    mov rax, [rbx + 8]
    mov [disp_second], rax
    mov rcx, 1
    mov rax, [rbx + rcx*8 + 8]
    mov [disp_third], rax
    mov rcx, 2
    mov rax, [rbx + rcx*8 + 16]
    mov [disp_fifth], rax

zero_flag:
    mov rax, 25
    sub rax, 25
    mov [zero_result], rax
    pushfq
    pop qword [zero_flags]

carry_sign_flags:
    mov ax, 3
    sub ax, 5
    mov [borrow_result], ax
    pushfq
    pop qword [borrow_flags]

overflow_flag:
    mov al, 127
    add al, 1
    mov [overflow_result], al
    pushfq
    pop qword [overflow_flags]

bitwise_and:
    mov al, [bit_a]
    and al, [bit_b]
    mov [and_result], al

bitwise_or:
    mov al, [bit_a]
    or al, [bit_b]
    mov [or_result], al

bitwise_xor:
    mov al, [bit_a]
    xor al, [bit_b]
    mov [xor_result], al

bitwise_not:
    mov al, [bit_a]
    not al
    mov [not_result], al

finish:
    pop rbx
    xor eax, eax
    ret
