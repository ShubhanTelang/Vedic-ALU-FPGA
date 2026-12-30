`timescale 1ns/1ps

// ================================================================
// Timing Wrapper for 16-bit Vedic ALU
// ---------------------------------------------------------------
// Purpose:
//   Use this wrapper as the Vivado top module for post-synthesis /
//   post-implementation timing analysis.
//
// Timing structure:
//   input registers -> combinational Vedic ALU -> output registers
//
// This gives a clean register-to-register timing path through the
// ALU datapath. The ALU core remains combinational.
//
// Width mode:
//   2'b00 = 4-bit mode
//   2'b01 = 8-bit mode
//   2'b10 = 16-bit mode
//   2'b11 = 16-bit mode
// ================================================================

module Vedic_ALU_16bit_timing_wrapper (
    input  wire        clk,
    input  wire        reset,
    input  wire        start_in,
    input  wire [1:0]  width_mode_in,
    input  wire [3:0]  opcode_in,
    input  wire [15:0] operand_a_in,
    input  wire [15:0] operand_b_in,

    output reg  [31:0] result_out,
    output reg         valid_out,
    output reg         overflow_out,
    output reg         zero_flag_out
);

    // ------------------------------------------------------------
    // Registered inputs
    // ------------------------------------------------------------
    (* keep = "true" *) reg        start_reg;
    (* keep = "true" *) reg [1:0]  width_mode_reg;
    (* keep = "true" *) reg [3:0]  opcode_reg;
    (* keep = "true" *) reg [15:0] operand_a_reg;
    (* keep = "true" *) reg [15:0] operand_b_reg;

    wire [31:0] alu_result;
    wire        alu_valid;
    wire        alu_overflow;
    wire        alu_zero_flag;

    // ------------------------------------------------------------
    // Combinational Vedic ALU core
    // ------------------------------------------------------------
    (* dont_touch = "true" *)
    Vedic_ALU_16bit u_vedic_alu_16bit (
        .clk        (clk),              // kept only for core interface compatibility
        .reset      (reset),
        .start      (start_reg),
        .width_mode (width_mode_reg),
        .opcode     (opcode_reg),
        .operand_a  (operand_a_reg),
        .operand_b  (operand_b_reg),
        .result     (alu_result),
        .valid      (alu_valid),
        .overflow   (alu_overflow),
        .zero_flag  (alu_zero_flag)
    );

    // ------------------------------------------------------------
    // Input and output register stages
    // ------------------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            start_reg      <= 1'b0;
            width_mode_reg <= 2'b00;
            opcode_reg     <= 4'b0000;
            operand_a_reg  <= 16'h0000;
            operand_b_reg  <= 16'h0000;

            result_out     <= 32'h00000000;
            valid_out      <= 1'b0;
            overflow_out   <= 1'b0;
            zero_flag_out  <= 1'b0;
        end else begin
            // Capture new test inputs
            start_reg      <= start_in;
            width_mode_reg <= width_mode_in;
            opcode_reg     <= opcode_in;
            operand_a_reg  <= operand_a_in;
            operand_b_reg  <= operand_b_in;

            // Capture ALU outputs from the previous registered input set
            result_out     <= alu_result;
            valid_out      <= alu_valid;
            overflow_out   <= alu_overflow;
            zero_flag_out  <= alu_zero_flag;
        end
    end

endmodule
