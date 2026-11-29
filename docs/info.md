## How it works

This ASIC is a custom 4-bit programmable microcontroller featuring an 8×8-bit internal program RAM, a 4-bit accumulator (`A`), a 3-bit program counter (`PC`), 4 digital sensor inputs (`ui_in[3:0]`), and 4 GPIO outputs (`uio_out[3:0]`) for controlling LEDs or robot motor drivers.

### Instruction Set (8-bit: `[7:4]` Opcode, `[3:0]` Immediate/Address)
- `0x00` `NOP`: No operation
- `0x1X` `LDI X`: Load immediate `X` into `A`
- `0x2X` `ADD X`: `A = A + X`
- `0x3X` `SUB X`: `A = A - X`
- `0x4X` `AND X`: `A = A & X`
- `0x5X` `XOR X`: `A = A ^ X`
- `0x60` `IN`: Read `ui_in[3:0]` into `A`
- `0x70` `OUT`: Write `A` to `uio_out[3:0]`
- `0x8X` `JMP X`: Jump to address `X`
- `0x9X` `JZ X`: Jump to address `X` if `A == 0`
- `0xAX` `JNZ X`: Jump to address `X` if `A != 0`
- `0xBX` `OUTI X`: Write immediate `X` directly to `uio_out[3:0]`

## How to test

1. Apply reset (`rst_n` LOW, then HIGH). A default program is pre-loaded that reads `ui_in[3:0]`, adds 1, and outputs the result to `uio_out[3:0]`.
2. To upload your own code, set `uio_in[7]` HIGH (Program Mode). Place an 8-bit instruction on `ui_in[7:0]` and pulse `uio_in[6]` HIGH then LOW to store it and increment `PC`.
3. Set `uio_in[7]` LOW to automatically reset `PC` to `0` and run your program.

## External hardware

Uses the Tiny Tapeout demo board's DIP switches and 7-segment display. Connect optional IR sensors to `ui_in[3:0]` and LEDs or a motor driver to `uio_out[3:0]`.
