# Assignment 2: Register and Memory Operations Analyzer

Source file: [`src/register_analyzer.asm`](src/register_analyzer.asm)

## A. Project Overview

This is a NASM x86-64 program that shows how the processor stores and changes data. It works as a set of small experiments that are observed in the SASM debugger. The program prints nothing: every result stays in a register or is saved to a variable.

The program has four parts:

1. **Registers**: loads values of different sizes and writes to parts of `RAX`, `RBX`, `RCX` and `RDX`.
2. **Addressing modes**: reads elements of an array using register, immediate, direct, indirect, based-indexed and displacement addressing.
3. **Processor flags**: runs three arithmetic operations and records `ZF`, `CF`, `SF` and `OF`.
4. **Bitwise operations**: applies `AND`, `OR`, `XOR` and `NOT` to 8-bit values.

Breakpoints were placed on lines 57, 58, 60, 62, 64, 75, 81, 92, 108, 110, 117, 124, 131, 136, 141, 146 and 149. The debugger stops *before* the highlighted line, so each screenshot shows the effect of the previous instruction. The screenshots were taken before the comments were removed from the source, so the line numbers in them are different; the instructions are the same.

## B. Register Organization

### General-purpose registers

General-purpose registers are small storage locations inside the processor used for calculations, addresses and counters. x86-64 has 16 of them: `RAX`, `RBX`, `RCX`, `RDX`, `RSI`, `RDI`, `RBP`, `RSP` and `R8`–`R15`. `RSP` and `RBP` belong to this group but normally have a fixed job on the stack.

Part 1 first loads the variables. The register size must match the variable size:

| Instruction | Size | Register after the instruction |
| --- | --- | --- |
| `mov rax, [value_a]` | 64 bits | `RAX = 100` (`0x64`) |
| `mov rbx, [value_b]` | 64 bits | `RBX = 250` (`0xFA`) |
| `mov rcx, [value_c]` | 64 bits | `RCX = 500` (`0x1F4`) |
| `mov al, [byte_data]` | 8 bits | `AL = 0x3A` |
| `mov dx, [word_data]` | 16 bits | `DX = 0x1234` |

`AL` is part of `RAX`, so loading `byte_data` replaces the lowest byte of `value_a`. That is why the screenshot shows `RAX = 0x3A` and not `0x64`.

![Registers after loading the variables](docs/screenshots/01-registers-loaded.jpg)

### Register sizes and relationships

The smaller names are not separate registers. They are names for the lower part of the same 64-bit register:

```text
bit 63                     32 31           16 15      8 7       0
+----------------------------+---------------+---------+---------+
|                            |               |   AH    |   AL    |
+----------------------------+---------------+---------+---------+
                                             |<------ AX ------->|
                             |<-------------- EAX -------------->|
|<------------------------------ RAX --------------------------->|
```

| 64 bits | 32 bits | 16 bits | Bits 8–15 | Bits 0–7 |
| --- | --- | --- | --- | --- |
| `RAX` | `EAX` | `AX` | `AH` | `AL` |
| `RBX` | `EBX` | `BX` | `BH` | `BL` |
| `RCX` | `ECX` | `CX` | `CH` | `CL` |
| `RDX` | `EDX` | `DX` | `DH` | `DL` |

After `mov rax, 0x123456789ABCDEF0`, the parts are `EAX = 0x9ABCDEF0`, `AX = 0xDEF0`, `AH = 0xDE` and `AL = 0xF0`:

![RAX and its parts](docs/screenshots/02-rax-initial.jpg)

Results of the partial writes:

| Step | `RAX` before | `RAX` after | Changed bits |
| --- | --- | --- | --- |
| `mov al, 0x55` | `0x123456789ABCDEF0` | `0x123456789ABCDE55` | 0–7 |
| `mov ax, 0x1122` | `0x123456789ABCDE55` | `0x123456789ABC1122` | 0–15 |
| `mov eax, 0xAABBCCDD` | `0x123456789ABC1122` | `0x00000000AABBCCDD` | 0–63 |

After writing `AL`:

![RAX after writing AL](docs/screenshots/03-rax-after-al.jpg)

After writing `AX`:

![RAX after writing AX](docs/screenshots/04-rax-after-ax.jpg)

After writing `EAX` (SASM does not show leading zeros, so the value appears as `0xaabbccdd`):

![RAX after writing EAX](docs/screenshots/05-rax-after-eax.jpg)

**Why does writing `EAX` clear the upper half of `RAX`?** In 64-bit mode the processor zero-extends every 32-bit result to 64 bits. This rule was part of the design of x86-64. Without it, each 32-bit instruction would have to keep the old upper half and would depend on the previous value of the register. Such dependencies make it harder for the processor to run instructions in parallel. Writes to 8-bit and 16-bit registers keep the older behaviour and leave the other bits unchanged.

The other registers follow the same rules. The program writes `BH`, `CX` and `EDX`, and gets `RBX = 0x111111111111AA11`, `RCX = 0x222222222222BBBB` and `RDX = 0x00000000CCCCCCCC`:

![Partial writes to RBX, RCX and RDX](docs/screenshots/06-rbx-rcx-rdx.jpg)

### Special-purpose registers

| Register | Purpose |
| --- | --- |
| `RIP` | Holds the address of the next instruction. It is changed by normal execution, jumps, calls and returns, not by `MOV`. |
| `RFLAGS` | Holds status bits such as `ZF`, `CF`, `SF` and `OF`, plus control bits. |
| `RSP` | Points to the top of the stack. `PUSH`, `POP`, `CALL` and `RET` change it. |
| `RBP` | Usually marks a fixed point in the stack frame of a function. |
| `CS` | Selects the code segment and determines the processor's privilege level and mode. |
| `DS` | Selects the data segment. Its base is treated as 0 in 64-bit mode. |
| `SS` | Selects the stack segment. Its base is also treated as 0 in 64-bit mode. |
| `ES` | An extra data segment, historically the destination of string instructions. Its base is treated as 0 in 64-bit mode. |

`RAX`, `RBX`, `RCX`, `RDX`, `RSI`, `RDI` and `R8`–`R15` are used for ordinary calculations. `RIP`, `RFLAGS` and the segment registers have special purposes. `RSP` and `RBP` can technically be used in arithmetic, but they are normally reserved for the stack. The program does not modify segment registers.

**How `RIP` changes.** After each instruction, `RIP` grows by the length of that instruction. x86-64 instructions have different lengths, so the step is not constant:

| `RIP` | Instruction at this address | Length |
| --- | --- | --- |
| `0x401508` | `mov rax, 0x123456789ABCDEF0` | 10 bytes |
| `0x401512` | `mov [rax_initial], rax` | 7 bytes |
| `0x401519` | `mov al, 0x55` | 2 bytes |
| `0x40151B` | `mov [rax_after_al], rax` | 7 bytes |

The values `0x401508`, `0x401512` and `0x40151B` are visible in the `rip` row of screenshots 1, 2 and 3.

**How `RSP` changes.** At the start of `main`, `RSP` was `0x60FE68`. After `push rbx` it became `0x60FE60`, because the stack grows downwards and one 64-bit value takes 8 bytes.

## C. Addressing Modes

### Register and immediate addressing

In NASM the destination is written first and the source second.

| Instruction | Destination | Source | Mode of the source |
| --- | --- | --- | --- |
| `mov rax, rbx` | `RAX` | `RBX` | register |
| `mov rcx, 100` | `RCX` | `100` | immediate |
| `mov rdx, 0x1234` | `RDX` | `0x1234` | immediate |

A register operand is read from a register, so its value can be different each time the instruction runs. An immediate operand is a constant stored inside the instruction itself. Neither source requires reading a variable from memory.

![Register and immediate addressing](docs/screenshots/07-register-immediate.jpg)

### Memory addressing

The general formula for a memory operand is:

```text
effective address = base + index * scale + displacement
```

- **Base**: a register with the starting address, here `RBX`.
- **Index**: a register with the element number, here `RCX`.
- **Scale**: 1, 2, 4 or 8. It is 8 here because each `dq` element takes 8 bytes.
- **Displacement**: a constant number of bytes added to the address.

In this run, `lea rbx, [numbers]` put the address `0x40302B` into `RBX`. `LEA` only calculates an address and does not read memory.

| Mode | Operand | Calculation | Element | Value | Saved in |
| --- | --- | --- | --- | --- | --- |
| Direct | `[numbers]` | `0x40302B` | `numbers[0]` | 10 | `direct_result` |
| Register indirect | `[rbx]` | `0x40302B` | `numbers[0]` | 10 | `indirect_result` |
| Based-indexed | `[rbx + rcx*8]`, `RCX = 2` | `0x40302B + 16 = 0x40303B` | `numbers[2]` | 30 | `indexed_third` |
| Based-indexed | `[rbx + rcx*8]`, `RCX = 3` | `0x40302B + 24 = 0x403043` | `numbers[3]` | 40 | `indexed_fourth` |
| Base + displacement | `[rbx + 8]` | `0x40302B + 8 = 0x403033` | `numbers[1]` | 20 | `disp_second` |
| Base + index + displacement | `[rbx + rcx*8 + 8]`, `RCX = 1` | `0x40302B + 8 + 8 = 0x40303B` | `numbers[2]` | 30 | `disp_third` |
| Base + index + displacement | `[rbx + rcx*8 + 16]`, `RCX = 2` | `0x40302B + 16 + 16 = 0x40304B` | `numbers[4]` | 50 | `disp_fifth` |

The source uses `default rel`, so NASM encodes a label such as `[numbers]` as a distance from `RIP`. In the source it is still direct addressing: the label alone identifies the address.

Based-indexed access with `RBX = 0x40302B` and `RCX = 2` gives `RAX = 30`:

![Based-indexed addressing](docs/screenshots/08-based-indexed.jpg)

The saved values in the SASM memory window at the end of the program:

![Results in memory, first part](docs/screenshots/16-memory-results-1.jpg)

![Results in memory, second part](docs/screenshots/17-memory-results-2.jpg)

## D. Processor Flags

| Flag | Meaning |
| --- | --- |
| `ZF` | Set to 1 when the result is zero. |
| `CF` | Set to 1 when an unsigned operation produces a carry or needs a borrow. |
| `SF` | A copy of the most significant bit of the result. |
| `OF` | Set to 1 when a signed result does not fit into the operand size. |

Values observed in SASM (it lists only the flags that are set):

| Operation | Result | ZF | CF | SF | OF | `eflags` in SASM |
| --- | --- | --- | --- | --- | --- | --- |
| `25-25` | `0` | 1 | 0 | 0 | 0 | `0x246 [ PF ZF IF ]` |
| `3-5` (16-bit) | `0xFFFE` | 0 | 1 | 1 | 0 | `0x293 [ CF AF SF IF ]` |
| `127+1` (8-bit) | `0x80` | 0 | 0 | 1 | 1 | `0xA92 [ AF SF IF OF ]` |

The program also saves each state with `PUSHFQ` into `zero_flags`, `borrow_flags` and `overflow_flags`. If the program is single-stepped, these copies can also contain the trap flag `TF` (bit 8), which the debugger uses. It does not affect the four flags studied here.

### Zero Flag: 25 - 25

All bits of the result are 0, so `ZF = 1`. No borrow was needed and the top bit is 0, so `CF`, `SF` and `OF` are 0.

![Flags after 25 - 25](docs/screenshots/09-flags-zero.jpg)

### Carry and Sign Flags: 3 - 5

As unsigned numbers, 3 is smaller than 5, so the subtraction borrows from beyond bit 15. The result wraps around: `65536 + 3 - 5 = 65534 = 0xFFFE`, and `CF = 1`.

`0xFFFE` is `1111 1111 1111 1110` in binary. Its most significant bit is 1, so `SF = 1`. Read as a signed number, the same bits mean -2, which is the correct signed answer. Therefore `OF = 0`.

![Flags after 3 - 5](docs/screenshots/10-flags-carry-sign.jpg)

### Overflow Flag: 127 + 1

A signed 8-bit number ranges from -128 to 127. The answer 128 is outside this range. The bits become `1000 0000` (`0x80`), which means -128 as a signed value. Two positive numbers gave a negative result, so `OF = 1` and `SF = 1`.

SASM shows `RAX = 0xFF80`. `AL` is the last byte, `0x80`. The `0xFF` above it is left in `AH` from the previous experiment, because `mov al, 127` changes only `AL`.

![Flags after 127 + 1](docs/screenshots/11-flags-overflow.jpg)

### Signed overflow and unsigned carry

The processor performs one addition and sets both flags. The program decides which one matters:

- `CF` describes the **unsigned** interpretation. `127 + 1 = 128` fits into 0–255, so `CF = 0`.
- `OF` describes the **signed** interpretation. 128 does not fit into -128–127, so `OF = 1`.

The `3 - 5` experiment is the opposite case: it is wrong as an unsigned result (`CF = 1`) but correct as a signed one (`OF = 0`). The combinations differ because each flag checks a different property of the same operation.

## E. Bitwise Operations

| Operation | Operand A | Operand B | Result |
| --- | --- | --- | --- |
| `AND` | `0x3C` | `0x0F` | `0x0C` |
| `OR` | `0x3C` | `0x0F` | `0x3F` |
| `XOR` | `0x3C` | `0x0F` | `0x33` |
| `NOT` | `0x3C` | | `0xC3` |

The same values in binary:

```text
bit number      7654 3210

A   = 0x3C      0011 1100
B   = 0x0F      0000 1111
-------------------------
AND = 0x0C      0000 1100
OR  = 0x3F      0011 1111
XOR = 0x33      0011 0011
NOT A = 0xC3    1100 0011
```

In the screenshots the result is the last byte of `RAX` (`AL`). The `0xFF` before it is again the old value of `AH`.

**AND** gives 1 only if both bits are 1. Bits 2 and 3 are set in both operands, so only they remain. `AND` is used to keep selected bits and clear the others.

![AND result](docs/screenshots/12-bitwise-and.jpg)

**OR** gives 1 if at least one bit is 1. Bits 0–5 are set in the result. `OR` is used to switch bits on.

![OR result](docs/screenshots/13-bitwise-or.jpg)

**XOR** gives 1 if the bits are different. The operands differ in bits 0, 1, 4 and 5. `XOR` is used to toggle bits, and `xor eax, eax` is a common way to set a register to zero.

![XOR result](docs/screenshots/14-bitwise-xor.jpg)

**NOT** has one operand and inverts every bit: each 0 becomes 1 and each 1 becomes 0.

![NOT result](docs/screenshots/15-bitwise-not.jpg)

**Flags.** `AND`, `OR` and `XOR` set `ZF`, `SF` and `PF` according to the result and always clear `CF` and `OF`. `NOT` is defined by the x86-64 architecture as an instruction that does not affect any flags: it only inverts bits and does not report anything about the result. The screenshots confirm this. `eflags` is `0x206` both before and after `NOT`, although the result `0xC3` has its top bit set. If `NOT` updated the flags, `SF` would be 1.

## F. Instructions to Compile and Run

**Environment:** Windows 64-bit and SASM with its bundled NASM (2.15.05), GCC and GDB. No other files are needed.

1. Open SASM. Open the settings window (**Настройки**) and, on the build tab, choose **NASM** and **x64**. The default options are used:
   - assembler: `-f win64 $SOURCE$ -l $LSTOUTPUT$ -o $PROGRAM.OBJ$`
   - linker: `$PROGRAM.OBJ$ $MACRO.OBJ$ -g -o $PROGRAM$ -m64`
2. Choose **File → Open** and select `src/register_analyzer.asm`.
3. Build with **Ctrl+F9** and run with **F9**. The log should report that the program was executed successfully. The output window stays empty.
4. To see the results, put breakpoints on the lines listed in section A (**F8**) and start the debugger with **F5**. Press **F5** again to go to the next breakpoint.
5. While debugging, turn on **Show registers** (**Ctrl+R**) and **Show memory** (**Ctrl+M**). In the memory window, add a variable name and choose its format and size: `q` for 64-bit results, `b` for the bitwise results.

![Successful run](docs/screenshots/18-successful-run.jpg)

## G. Reflection

This assignment showed that a register is one storage location with several names, and that the size used in an instruction decides what happens to the rest of it. The least obvious result was the difference between writing `AX` and writing `EAX`: the first keeps the upper bits of `RAX`, while the second clears them. The array experiments showed that all memory addressing modes are versions of one formula, base + index × scale + displacement. The processor works with bytes and knows nothing about array elements, so the programmer is responsible for the scale of 8.

The flags are important because conditional jumps depend on them, so comparisons, loops and `if` statements are all built on `RFLAGS`. The two subtraction and addition experiments also showed that the processor does not know whether a number is signed; it sets both `CF` and `OF`, and the program has to check the correct one. Bitwise operations are used in practice for permission masks, hardware registers, network addresses and compact storage of on/off options. The main difficulty was observing the state at the right moment: the debugger stops before the highlighted line, and a later arithmetic instruction can overwrite the flags. Leftover data in `AH` also made `RAX` look wrong until only `AL` was considered.
