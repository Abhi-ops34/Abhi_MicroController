/*
 * Copyright (c) 2026 Abhigyan Bhat
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_mini_mcu (
    input  wire [7:0] ui_in,    // Program Mode: 8-bit instruction | Run Mode: ui_in[3:0] = 4 Sensor Inputs
    output wire [7:0] uo_out,   // 7-segment display (uo[6:0]) + Program Mode LED (uo[7])
    input  wire [7:0] uio_in,   // uio_in[7] = Program Mode, uio_in[6] = Write Pulse
    output wire [7:0] uio_out,  // uio_out[3:0] = 4 GPIO / Motor Driver Outputs
    output wire [7:0] uio_oe,   // 0=input, 1=output
    input  wire       ena,      // always 1 when powered
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // Control signals
  wire prog_mode = uio_in[7]; // 1 = Program RAM, 0 = Run CPU
  wire prog_we   = uio_in[6]; // Rising edge writes ui_in to RAM[PC]

  // Internal CPU state
  reg [7:0] ram [0:7];        // 8 x 8-bit Program RAM
  reg [2:0] pc;               // 3-bit Program Counter
  reg [3:0] acc;              // 4-bit Accumulator
  reg [3:0] out_reg;          // 4-bit Output Port
  reg       prog_we_prev;
  reg       prog_mode_prev;

  wire [7:0] instr = ram[pc];
  wire [3:0] op    = instr[7:4];
  wire [3:0] imm   = instr[3:0];

  always @(posedge clk) begin
    if (!rst_n) begin
      pc             <= 3'd0;
      acc            <= 4'd0;
      out_reg        <= 4'd0;
      prog_we_prev   <= 1'b0;
      prog_mode_prev <= 1'b0;
      // Default built-in program: reads sensors, adds 1, outputs to GPIO, loops
      ram[0] <= 8'h60; // IN
      ram[1] <= 8'h21; // ADD 1
      ram[2] <= 8'h70; // OUT
      ram[3] <= 8'h80; // JMP 0
      ram[4] <= 8'h00; // NOP
      ram[5] <= 8'h00; // NOP
      ram[6] <= 8'h00; // NOP
      ram[7] <= 8'h00; // NOP
    end else begin
      prog_we_prev   <= prog_we;
      prog_mode_prev <= prog_mode;

      if (prog_mode) begin
        // Program Mode: write instruction on rising edge of prog_we
        if (prog_we && !prog_we_prev) begin
          ram[pc] <= ui_in;
          pc      <= pc + 3'd1;
        end
      end else if (prog_mode_prev) begin
        // Switched from Program Mode to Run Mode: start execution at address 0
        pc <= 3'd0;
      end else begin
        // Run Mode: fetch & execute
        pc <= pc + 3'd1;
        case (op)
          4'h1: acc     <= imm;                       // LDI
          4'h2: acc     <= acc + imm;                 // ADD
          4'h3: acc     <= acc - imm;                 // SUB
          4'h4: acc     <= acc & imm;                 // AND
          4'h5: acc     <= acc ^ imm;                 // XOR
          4'h6: acc     <= ui_in[3:0];                // IN (read sensors)
          4'h7: out_reg <= acc;                       // OUT (write GPIO)
          4'h8: pc      <= imm[2:0];                  // JMP
          4'h9: if (acc == 4'd0) pc <= imm[2:0];      // JZ
          4'hA: if (acc != 4'd0) pc <= imm[2:0];      // JNZ
          4'hB: out_reg <= imm;                       // OUTI
          default: ;                                  // NOP
        endcase
      end
    end
  end

  // Hex 7-segment decoder: shows PC in Program Mode, Accumulator in Run Mode
  wire [3:0] disp_val = prog_mode ? {1'b0, pc} : acc;
  reg  [6:0] seg;
  always @(*) begin
    case (disp_val)
      4'h0: seg = 7'b0111111;
      4'h1: seg = 7'b0000110;
      4'h2: seg = 7'b1011011;
      4'h3: seg = 7'b1001111;
      4'h4: seg = 7'b1100110;
      4'h5: seg = 7'b1101101;
      4'h6: seg = 7'b1111101;
      4'h7: seg = 7'b0000111;
      4'h8: seg = 7'b1111111;
      4'h9: seg = 7'b1101111;
      4'hA: seg = 7'b1110111;
      4'hB: seg = 7'b1111100;
      4'hC: seg = 7'b0111001;
      4'hD: seg = 7'b1011110;
      4'hE: seg = 7'b1111001;
      4'hF: seg = 7'b1110001;
    endcase
  end

  assign uo_out  = {prog_mode, seg};
  assign uio_out = {4'b0000, out_reg};
  assign uio_oe  = 8'b0000_1111; // uio[3:0] = outputs, uio[7:4] = inputs

  wire _unused = &{ena, uio_in[5:0], 1'b0};

endmodule
