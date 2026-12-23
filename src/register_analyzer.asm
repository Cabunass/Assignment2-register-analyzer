; register_analyzer.asm
; Assignment 2: registers, addressing modes, processor flags, bitwise operations
; NASM, x86-64, Windows (SASM in x64 mode)
;
; The program prints nothing. Results are kept in memory and are inspected in
; the SASM debugger. "BP" comments mark the lines used as breakpoints: the
; debugger stops BEFORE the marked line, so it shows the effect of the line above.

default rel                         ; use RIP-relative addresses for labels

section .data
    ; Part 1: values of different sizes
    value_a     dq 100
    value_b     dq 250
    value_c     dq 500
    byte_data   db 0x3A
    word_data   dw 0x1234

    ; Part 2: array of five 64-bit integers (8 bytes each)
    numbers     dq 10, 20, 30, 40, 50

    ; Part 4: operands for the bitwise operations
    bit_a       db 0x3C             ; 0011 1100b
    bit_b       db 0x0F             ; 0000 1111b

section .bss
    ; Part 1: RAX after each partial write
    rax_initial     resq 1
    rax_after_al    resq 1
    rax_after_ax    resq 1
    rax_after_eax   resq 1

    ; Part 2: values read from the array
    direct_result   resq 1          ; numbers[0], direct
    indirect_result resq 1          ; numbers[0], register indirect
    indexed_third   resq 1          ; numbers[2], base + index * scale
    indexed_fourth  resq 1          ; numbers[3], base + index * scale
    disp_second     resq 1          ; numbers[1], base + displacement
    disp_third      resq 1          ; numbers[2], base + index * scale + displacement
    disp_fifth      resq 1          ; numbers[4], base + index * scale + displacement

    ; Part 3: results and a copy of RFLAGS for every experiment
    zero_result     resq 1
    zero_flags      resq 1
    borrow_result   resw 1
    borrow_flags    resq 1
    overflow_result resb 1
    overflow_flags  resq 1

    ; Part 4: results of the bitwise operations
    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1

section .text
global main

main:
    mov rbp, rsp                    ; for correct debugging in SASM
    push rbx                        ; RBX must be preserved for the caller

; ---------------------------------------------------------------------------
; 1. REGISTER OPERATIONS
; ---------------------------------------------------------------------------

; Task 1: load variables into registers of matching size
load_registers:
    mov rax, [value_a]              ; RAX = 100 (0x64)
    mov rbx, [value_b]              ; RBX = 250 (0xFA)
    mov rcx, [value_c]              ; RCX = 500 (0x1F4)
    xor edx, edx                    ; clear RDX so that only DX is non-zero below
    mov al, [byte_data]             ; AL = 0x3A, replaces the low byte of RAX (0x64)
    mov dx, [word_data]             ; DX = 0x1234, DH = 0x12, DL = 0x34

; Task 2: writing to a part of RAX
partial_rax:
    mov rax, 0x123456789ABCDEF0     ; BP 1: registers loaded by Task 1
    mov [rax_initial], rax          ; BP 2: EAX=9ABCDEF0 AX=DEF0 AH=DE AL=F0
    mov al, 0x55                    ; changes bits 0-7 only
    mov [rax_after_al], rax         ; BP 3: RAX = 0x123456789ABCDE55
    mov ax, 0x1122                  ; changes bits 0-15 only
    mov [rax_after_ax], rax         ; BP 4: RAX = 0x123456789ABC1122
    mov eax, 0xAABBCCDD             ; writes bits 0-31 and clears bits 32-63
    mov [rax_after_eax], rax        ; BP 5: RAX = 0x00000000AABBCCDD

; The same rules hold for RBX, RCX and RDX
partial_others:
    mov rbx, 0x1111111111111111
    mov rcx, 0x2222222222222222
    mov rdx, 0x3333333333333333
    mov bh, 0xAA                    ; RBX = 0x111111111111AA11 (bits 8-15)
    mov cx, 0xBBBB                  ; RCX = 0x222222222222BBBB (bits 0-15)
    mov edx, 0xCCCCCCCC             ; RDX = 0x00000000CCCCCCCC (upper half cleared)

; ---------------------------------------------------------------------------
; 2. ADDRESSING MODES
; ---------------------------------------------------------------------------

; Part A: register and immediate operands (destination first, source second)
register_immediate:
    mov rbx, [value_b]              ; BP 6: RBX, RCX, RDX after partial writes
    mov rax, rbx                    ; register addressing: RAX = RBX = 250
    mov rcx, 100                    ; immediate addressing: RCX = 100
    mov rdx, 0x1234                 ; immediate addressing: RDX = 0x1234

; Task 1: direct addressing, the address is given by the label
direct_addressing:
    mov rax, [numbers]              ; BP 7: RAX=250 RCX=100 RDX=0x1234
    mov [direct_result], rax        ; 10

; Task 2: register indirect addressing, the address is held in RBX
indirect_addressing:
    lea rbx, [numbers]              ; RBX = address of numbers, memory is not read
    mov rax, [rbx]                  ; RAX = numbers[0]
    mov [indirect_result], rax      ; 10

; Task 3: based-indexed addressing, address = base + index * 8
based_indexed_addressing:
    mov rcx, 2                      ; index 2
    mov rax, [rbx + rcx*8]          ; RAX = numbers[2]
    mov [indexed_third], rax        ; BP 8: RAX = 30
    inc rcx                         ; index 3
    mov rax, [rbx + rcx*8]          ; RAX = numbers[3]
    mov [indexed_fourth], rax       ; 40

; Task 4: displacement, alone and combined with an index
displacement_addressing:
    mov rax, [rbx + 8]              ; base + 8 = numbers[1]
    mov [disp_second], rax          ; 20
    mov rcx, 1
    mov rax, [rbx + rcx*8 + 8]      ; base + 1*8 + 8 = base + 16 = numbers[2]
    mov [disp_third], rax           ; 30
    mov rcx, 2
    mov rax, [rbx + rcx*8 + 16]     ; base + 2*8 + 16 = base + 32 = numbers[4]
    mov [disp_fifth], rax           ; 50

; ---------------------------------------------------------------------------
; 3. PROCESSOR FLAGS
; MOV, PUSHFQ and POP to memory do not change the arithmetic flags, so the
; flags can be saved after the result has been stored.
; ---------------------------------------------------------------------------

; Part A: 25 - 25 = 0
zero_flag:
    mov rax, 25                     ; BP 9: all array values are stored
    sub rax, 25
    mov [zero_result], rax          ; BP 10: RAX=0, ZF=1 CF=0 SF=0 OF=0
    pushfq
    pop qword [zero_flags]

; Parts B and C: 3 - 5 in 16 bits
carry_sign_flags:
    mov ax, 3
    sub ax, 5
    mov [borrow_result], ax         ; BP 11: AX=0xFFFE, ZF=0 CF=1 SF=1 OF=0
    pushfq
    pop qword [borrow_flags]

; Part D: 127 + 1 in 8 bits
overflow_flag:
    mov al, 127
    add al, 1
    mov [overflow_result], al       ; BP 12: AL=0x80, ZF=0 CF=0 SF=1 OF=1
    pushfq
    pop qword [overflow_flags]

; ---------------------------------------------------------------------------
; 4. BITWISE OPERATIONS
; ---------------------------------------------------------------------------

bitwise_and:
    mov al, [bit_a]
    and al, [bit_b]                 ; 1 only where both bits are 1
    mov [and_result], al            ; BP 13: AL = 0x0C

bitwise_or:
    mov al, [bit_a]
    or al, [bit_b]                  ; 1 where at least one bit is 1
    mov [or_result], al             ; BP 14: AL = 0x3F

bitwise_xor:
    mov al, [bit_a]
    xor al, [bit_b]                 ; 1 where the bits differ
    mov [xor_result], al            ; BP 15: AL = 0x33

bitwise_not:
    mov al, [bit_a]
    not al                          ; inverts every bit, flags stay unchanged
    mov [not_result], al            ; BP 16: AL = 0xC3

finish:
    pop rbx                         ; BP 17: all results are stored
    xor eax, eax                    ; return code 0
    ret
