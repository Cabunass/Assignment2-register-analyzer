# Assignment2-register-analyzer

## A. Project Overview
This project implements `register_analyzer.asm` in NASM x86-64 using SASM to inspect how general-purpose and special-purpose registers behave, how memory operands are addressed, how arithmetic instructions update `RFLAGS`, and how 8-bit bitwise operations manipulate individual bits.

## B. Register Organization

### Register Relationships Experiment (`RAX`)
Initial value: `RAX = 0x123456789ABCDEF0`
- `EAX = 0x9ABCDEF0`, `AX = 0xDEF0`, `AH = 0xDE`, `AL = 0xF0`
- After `mov al, 0x55`: `RAX = 0x123456789ABCDE55` (only bits 0–7 change)
- After `mov ax, 0x1122`: `RAX = 0x123456789ABC1122` (only bits 0–15 change)
- After `mov eax, 0xAABBCCDD`: `RAX = 0x00000000AABBCCDD` (upper 32 bits are cleared)

**Why writing to `EAX` clears the upper 32 bits of `RAX`:**
In x86-64 architecture, 32-bit register writes are automatically zero-extended to 64 bits to simplify out-of-order CPU execution and avoid false dependencies on the previous upper 32 bits. By contrast, 8-bit (`AL`, `AH`) and 16-bit (`AX`) writes preserve the upper bits for legacy compatibility.

### Special-Purpose Registers
| Register | Purpose |
| --- | --- |
| `RIP` | Instruction Pointer — holds the memory address of the next instruction to execute; increments after each instruction or jumps on control-flow changes. |
| `RFLAGS` | Processor Flags — stores status bits (`ZF`, `CF`, `SF`, `OF`, etc.) updated by arithmetic and logical instructions. |
| `RSP` | Stack Pointer — points to the top of the current stack frame. |
| `RBP` | Base Pointer — optional frame pointer used to reference local variables and parameters on the stack. |
| `CS`, `DS`, `SS`, `ES` | Segment Registers (Code, Data, Stack, Extra) — legacy segmentation registers managed by the OS in 64-bit flat mode; not modified directly in user code. |

General-purpose registers (`RAX`, `RBX`, `RCX`, `RDX`) are used for arithmetic, data movement, indexing, and I/O, while the registers above manage execution flow, stack frames, status flags, and memory segmentation.

## C. Addressing Modes
- **Register Addressing (`mov rax, rbx`):** Both operands are CPU registers. Source = `rbx`, Destination = `rax`.
- **Immediate Addressing (`mov rcx, 100`, `mov rdx, 0x1234`):** Source is a constant encoded directly in the instruction (`100`, `0x1234`). Destination = `rcx`, `rdx`.
- **Direct Memory Addressing (`mov rax, [numbers]`):** Accesses memory directly using the variable's label address.
- **Register Indirect Addressing (`lea rbx, [numbers]`, `mov rdx, [rbx]`):** Uses `LEA` to load the address into a register, then dereferences it with `[rbx]`.
- **Based-Indexed Addressing (`mov rax, [rbx + rcx*8]`):** Combines a base address (`rbx`), an index (`rcx`), and a scale (`8` bytes per `dq`).
- **Displacement and Indexed Addressing (`[numbers + 8]`, `[numbers + 16]`, `[rbx + rcx*8 + 0]`):** Effective address formula:
  `Effective Address = Base + (Index × Scale) + Displacement`

*(Insert screenshots demonstrating memory addresses and retrieved values in SASM here.)*

## D. Processor Flags

| Operation | Result | ZF | CF | SF | OF |
| --- | --- | --- | --- | --- | --- |
| `25 - 25` (64-bit) | `0` | 1 | 0 | 0 | 0 |
| `3 - 5` (16-bit) | `0xFFFE` | 0 | 1 | 1 | 0 |
| `127 + 1` (8-bit) | `0x80` | 0 | 0 | 1 | 1 |

- **ZF (Zero Flag):** Set to `1` when the result is zero (`25 - 25 = 0`).
- **CF (Carry Flag):** Set to `1` on unsigned carry/borrow (`3 - 5` requires a borrow).
- **SF (Sign Flag):** Copies the most significant bit (MSB) of the result (`0xFFFE` and `0x80` both have MSB = `1`).
- **OF (Overflow Flag):** Set to `1` on signed two's-complement overflow (`127 + 1` exceeds `+127` in signed 8-bit and wraps to `-128` / `0x80`).
- **Signed Overflow vs. Unsigned Carry:** `CF` detects out-of-range results for **unsigned** integers, whereas `OF` detects sign errors for **signed** integers.

## E. Bitwise Operations

| Operation | Operand A | Operand B | Result (Hex) | Operand A (Bin) | Operand B (Bin) | Result (Bin) |
| --- | --- | --- | --- | --- | --- | --- |
| `AND` | `0x3C` | `0x0F` | `0x0C` | `0011 1100` | `0000 1111` | `0000 1100` |
| `OR` | `0x3C` | `0x0F` | `0x3F` | `0011 1100` | `0000 1111` | `0011 1111` |
| `XOR` | `0x3C` | `0x0F` | `0x33` | `0011 1100` | `0000 1111` | `0011 0011` |
| `NOT` | `0x3C` | — | `0xC3` | `0011 1100` | — | `1100 0011` |

- **AND:** Outputs `1` only where both bits are `1` (bits 2 and 3 remain set).
- **OR:** Outputs `1` where either bit is `1` (bits 0–5 are set).
- **XOR:** Outputs `1` where bits differ (bits 0, 1, 4, and 5 differ).
- **NOT:** Inverts every bit (`0` → `1`, `1` → `0`). `NOT` does **not** modify `RFLAGS` by design in x86-64 so bit-mask inversion doesn't disrupt prior comparison flags.

## F. Instructions to Compile and Run
1. Install **SASM** (SimpleASM) with **NASM** backend.
2. Open **Settings → Build** and select **x86-64** mode with **NASM**.
3. Open `src/register_analyzer.asm`.
4. Press **F9** (or click Build and Run) to assemble and execute, or **F5** to launch the debugger and step through breakpoints on the `nop` lines.

## G. Reflection
Working on this assignment showed me how x86-64 sub-registers share physical storage and why 32-bit writes zero-extend to 64 bits. Implementing direct, indirect, based-indexed, and displacement addressing made it clear how arrays are traversed in memory by scaling the index by the element size (8 bytes for `dq`).

Observing `RFLAGS` immediately after `SUB` and `ADD` highlighted the difference between unsigned borrows (`CF`) and signed overflow (`OF`), while the bitwise experiments showed how `AND`, `OR`, `XOR`, and `NOT` handle bit masking and toggling at the hardware level. The main challenge was placing breakpoints carefully before later instructions could overwrite the flags I wanted to inspect.
