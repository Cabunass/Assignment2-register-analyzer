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

section .bss
    ; Part 1: RAX after each partial write
    rax_initial     resq 1
    rax_after_al    resq 1
    rax_after_ax    resq 1
    rax_after_eax   resq 1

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

finish:
    pop rbx                         ; BP 17: all results are stored
    xor eax, eax                    ; return code 0
    ret
