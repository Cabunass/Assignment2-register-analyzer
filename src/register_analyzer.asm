; register_analyzer.asm
; Assignment 2: registers, addressing modes, processor flags, bitwise operations
; NASM, x86-64, Windows (SASM in x64 mode)
;
; The program prints nothing. Results are kept in memory and are inspected in
; the SASM debugger. "BP" comments mark the lines used as breakpoints: the
; debugger stops BEFORE the marked line, so it shows the effect of the line above.

default rel                         ; use RIP-relative addresses for labels

section .data
section .bss
section .text
global main

main:
    mov rbp, rsp                    ; for correct debugging in SASM
    push rbx                        ; RBX must be preserved for the caller

finish:
    pop rbx                         ; BP 17: all results are stored
    xor eax, eax                    ; return code 0
    ret
