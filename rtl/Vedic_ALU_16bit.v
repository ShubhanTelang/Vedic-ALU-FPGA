`timescale 1ns/1ps

// ================================================================
// 16-bit Vedic-Mathematics-Inspired ALU
// Supports 4-bit, 8-bit and 16-bit operation through width_mode.
// width_mode = 2'b00 -> 4-bit operation
// width_mode = 2'b01 -> 8-bit operation
// width_mode = 2'b10/2'b11 -> 16-bit operation
//
// Result width is 32-bit because 16 x 16 multiplication produces
// a 32-bit product. Division result is {remainder, quotient}.
// ================================================================

module Vedic_ALU_16bit (
    input  wire        clk,        // kept for interface compatibility; datapath is combinational
    input  wire        reset,
    input  wire        start,
    input  wire [1:0]  width_mode, // 00=4-bit, 01=8-bit, 10/11=16-bit
    input  wire [3:0]  opcode,
    input  wire [15:0] operand_a,
    input  wire [15:0] operand_b,
    output wire [31:0] result,
    output wire        valid,
    output wire        overflow,
    output wire        zero_flag
);

    // ---------------- Opcode definitions ----------------
    localparam [3:0] OP_ADD  = 4'b0000;
    localparam [3:0] OP_SUB  = 4'b0001;
    localparam [3:0] OP_MUL  = 4'b0010;
    localparam [3:0] OP_DIV  = 4'b0011;
    localparam [3:0] OP_AND  = 4'b0100;
    localparam [3:0] OP_OR   = 4'b0101;
    localparam [3:0] OP_XOR  = 4'b0110;
    localparam [3:0] OP_XNOR = 4'b0111;
    localparam [3:0] OP_NOT  = 4'b1000;
    localparam [3:0] OP_NAND = 4'b1001;
    localparam [3:0] OP_NOR  = 4'b1010;
    localparam [3:0] OP_SHL  = 4'b1101;
    localparam [3:0] OP_SHR  = 4'b1110;
    localparam [3:0] OP_PASS = 4'b1111;

    // ============================================================
    // Basic combinational cells
    // ============================================================
    function [1:0] HA;
        input x, y;
        begin
            HA[0] = x ^ y;
            HA[1] = x & y;
        end
    endfunction

    function [1:0] FA;
        input x, y, z;
        begin
            FA[0] = x ^ y ^ z;
            FA[1] = (x & y) | (y & z) | (x & z);
        end
    endfunction

    // ============================================================
    // Ripple-carry adders made from full-adder logic.
    // Used for Sankalana-style addition and Nikhilam subtraction.
    // ============================================================
    function [4:0] vedic_add4;
        input [3:0] a, b;
        input       cin;
        reg [3:0] s;
        reg [4:0] c;
        integer i;
        reg [1:0] f;
        begin
            c[0] = cin;
            for (i = 0; i < 4; i = i + 1) begin
                f    = FA(a[i], b[i], c[i]);
                s[i] = f[0];
                c[i+1] = f[1];
            end
            vedic_add4 = {c[4], s};
        end
    endfunction

    function [8:0] vedic_add8;
        input [7:0] a, b;
        input       cin;
        reg [7:0] s;
        reg [8:0] c;
        integer i;
        reg [1:0] f;
        begin
            c[0] = cin;
            for (i = 0; i < 8; i = i + 1) begin
                f    = FA(a[i], b[i], c[i]);
                s[i] = f[0];
                c[i+1] = f[1];
            end
            vedic_add8 = {c[8], s};
        end
    endfunction

    function [16:0] vedic_add16;
        input [15:0] a, b;
        input        cin;
        reg [15:0] s;
        reg [16:0] c;
        integer i;
        reg [1:0] f;
        begin
            c[0] = cin;
            for (i = 0; i < 16; i = i + 1) begin
                f    = FA(a[i], b[i], c[i]);
                s[i] = f[0];
                c[i+1] = f[1];
            end
            vedic_add16 = {c[16], s};
        end
    endfunction

    function [17:0] vedic_add17;
        input [16:0] a, b;
        input        cin;
        reg [16:0] s;
        reg [17:0] c;
        integer i;
        reg [1:0] f;
        begin
            c[0] = cin;
            for (i = 0; i < 17; i = i + 1) begin
                f    = FA(a[i], b[i], c[i]);
                s[i] = f[0];
                c[i+1] = f[1];
            end
            vedic_add17 = {c[17], s};
        end
    endfunction

    function [32:0] vedic_add32;
        input [31:0] a, b;
        input        cin;
        reg [31:0] s;
        reg [32:0] c;
        integer i;
        reg [1:0] f;
        begin
            c[0] = cin;
            for (i = 0; i < 32; i = i + 1) begin
                f    = FA(a[i], b[i], c[i]);
                s[i] = f[0];
                c[i+1] = f[1];
            end
            vedic_add32 = {c[32], s};
        end
    endfunction

    function [4:0] vedic_sub4;
        input [3:0] a, b;
        begin
            vedic_sub4 = vedic_add4(a, ~b, 1'b1);
        end
    endfunction

    function [8:0] vedic_sub8;
        input [7:0] a, b;
        begin
            vedic_sub8 = vedic_add8(a, ~b, 1'b1);
        end
    endfunction

    function [16:0] vedic_sub16;
        input [15:0] a, b;
        begin
            vedic_sub16 = vedic_add16(a, ~b, 1'b1);
        end
    endfunction

    function [17:0] vedic_sub17;
        input [16:0] a, b;
        begin
            vedic_sub17 = vedic_add17(a, ~b, 1'b1);
        end
    endfunction

    // ============================================================
    // 4x4 Urdhva-Tiryagbhyam multiplier.
    // This is the base block for 8x8 and 16x16 recursive multipliers.
    // ============================================================
    function [7:0] vedic_mul4_urdhva;
        input [3:0] a, b;
        reg pp00, pp01, pp02, pp03;
        reg pp10, pp11, pp12, pp13;
        reg pp20, pp21, pp22, pp23;
        reg pp30, pp31, pp32, pp33;
        reg [1:0] h1, h2, h3;
        reg [1:0] f2a, f3a, f3b, f4a, f4b, f5a, f5b, f6a;
        reg [7:0] p;
        begin
            pp00 = a[0] & b[0]; pp01 = a[0] & b[1]; pp02 = a[0] & b[2]; pp03 = a[0] & b[3];
            pp10 = a[1] & b[0]; pp11 = a[1] & b[1]; pp12 = a[1] & b[2]; pp13 = a[1] & b[3];
            pp20 = a[2] & b[0]; pp21 = a[2] & b[1]; pp22 = a[2] & b[2]; pp23 = a[2] & b[3];
            pp30 = a[3] & b[0]; pp31 = a[3] & b[1]; pp32 = a[3] & b[2]; pp33 = a[3] & b[3];

            p[0] = pp00;

            h1   = HA(pp01, pp10);
            p[1] = h1[0];

            f2a  = FA(pp02, pp11, pp20);
            h2   = HA(f2a[0], h1[1]);
            p[2] = h2[0];

            f3a  = FA(pp03, pp12, pp21);
            f3b  = FA(pp30, f2a[1], h2[1]);
            h3   = HA(f3a[0], f3b[0]);
            p[3] = h3[0];

            f4a  = FA(pp13, pp22, pp31);
            f4b  = FA(f3a[1], f3b[1], h3[1]);
            h1   = HA(f4a[0], f4b[0]);
            p[4] = h1[0];

            f5a  = FA(pp23, pp32, f4a[1]);
            f5b  = FA(f4b[1], h1[1], f5a[0]);
            p[5] = f5b[0];

            f6a  = FA(pp33, f5a[1], f5b[1]);
            p[6] = f6a[0];
            p[7] = f6a[1];

            vedic_mul4_urdhva = p;
        end
    endfunction

    // 8x8 recursive Urdhva multiplier from four 4x4 blocks.
    function [15:0] vedic_mul8_urdhva;
        input [7:0] a, b;
        reg [7:0] p0, p1, p2, p3;
        reg [8:0] mid;
        reg [31:0] term0, term1, term2;
        reg [32:0] s1, s2;
        begin
            p0 = vedic_mul4_urdhva(a[3:0], b[3:0]);
            p1 = vedic_mul4_urdhva(a[7:4], b[3:0]);
            p2 = vedic_mul4_urdhva(a[3:0], b[7:4]);
            p3 = vedic_mul4_urdhva(a[7:4], b[7:4]);

            mid   = vedic_add8(p1, p2, 1'b0);
            term0 = {24'b0, p0};
            term1 = {19'b0, mid, 4'b0000};
            term2 = {16'b0, p3, 8'b00000000};

            s1 = vedic_add32(term0, term1, 1'b0);
            s2 = vedic_add32(s1[31:0], term2, 1'b0);
            vedic_mul8_urdhva = s2[15:0];
        end
    endfunction

    // 16x16 recursive Urdhva multiplier from four 8x8 blocks.
    function [31:0] vedic_mul16_urdhva;
        input [15:0] a, b;
        reg [15:0] p0, p1, p2, p3;
        reg [16:0] mid;
        reg [31:0] term0, term1, term2;
        reg [32:0] s1, s2;
        begin
            p0 = vedic_mul8_urdhva(a[7:0],  b[7:0]);
            p1 = vedic_mul8_urdhva(a[15:8], b[7:0]);
            p2 = vedic_mul8_urdhva(a[7:0],  b[15:8]);
            p3 = vedic_mul8_urdhva(a[15:8], b[15:8]);

            mid   = vedic_add16(p1, p2, 1'b0);
            term0 = {16'b0, p0};
            term1 = {7'b0000000, mid, 8'b00000000};
            term2 = {p3, 16'b0000000000000000};

            s1 = vedic_add32(term0, term1, 1'b0);
            s2 = vedic_add32(s1[31:0], term2, 1'b0);
            vedic_mul16_urdhva = s2[31:0];
        end
    endfunction

    // Comparator for 17-bit remainder >= divisor test. No >= operator in datapath.
    function ge17;
        input [16:0] a, b;
        reg gt;
        reg eq;
        integer i;
        begin
            gt = 1'b0;
            eq = 1'b1;
            for (i = 16; i >= 0; i = i - 1) begin
                if (eq && (a[i] ^ b[i])) begin
                    gt = a[i] & ~b[i];
                    eq = 1'b0;
                end
            end
            ge17 = gt | eq;
        end
    endfunction

    // 16-bit unrolled restoring divider, Paravartya-inspired.
    // Return = {remainder[15:0], quotient[15:0]}.
    function [31:0] vedic_div16_paravartya;
        input [15:0] dividend, divisor;
        reg [16:0] rem;
        reg [16:0] d17;
        reg [15:0] quot;
        reg [17:0] diff;
        integer i;
        begin
            rem  = 17'b0;
            d17  = {1'b0, divisor};
            quot = 16'b0;

            for (i = 15; i >= 0; i = i - 1) begin
                rem = {rem[15:0], dividend[i]};
                if (ge17(rem, d17)) begin
                    diff = vedic_sub17(rem, d17);
                    rem = diff[16:0];
                    quot[i] = 1'b1;
                end else begin
                    quot[i] = 1'b0;
                end
            end

            vedic_div16_paravartya = {rem[15:0], quot};
        end
    endfunction

    // ============================================================
    // Width masking
    // ============================================================
    reg [15:0] a_m;
    reg [15:0] b_m;

    always @(*) begin
        case (width_mode)
            2'b00: begin
                a_m = {12'b0, operand_a[3:0]};
                b_m = {12'b0, operand_b[3:0]};
            end
            2'b01: begin
                a_m = {8'b0, operand_a[7:0]};
                b_m = {8'b0, operand_b[7:0]};
            end
            default: begin
                a_m = operand_a;
                b_m = operand_b;
            end
        endcase
    end

    // Pre-computed arithmetic outputs
    wire [4:0]  add4_out  = vedic_add4(a_m[3:0],   b_m[3:0],   1'b0);
    wire [8:0]  add8_out  = vedic_add8(a_m[7:0],   b_m[7:0],   1'b0);
    wire [16:0] add16_out = vedic_add16(a_m[15:0], b_m[15:0], 1'b0);

    wire [4:0]  sub4_out  = vedic_sub4(a_m[3:0],   b_m[3:0]);
    wire [8:0]  sub8_out  = vedic_sub8(a_m[7:0],   b_m[7:0]);
    wire [16:0] sub16_out = vedic_sub16(a_m[15:0], b_m[15:0]);

    wire [31:0] mul16_out = vedic_mul16_urdhva(a_m, b_m);
    wire [31:0] div16_out = vedic_div16_paravartya(a_m, b_m);

    reg [31:0] result_comb;
    reg        overflow_comb;

    always @(*) begin
        result_comb   = 32'h00000000;
        overflow_comb = 1'b0;

        case (opcode)
            OP_ADD: begin
                case (width_mode)
                    2'b00: begin result_comb = {27'b0, add4_out};  overflow_comb = add4_out[4];  end
                    2'b01: begin result_comb = {23'b0, add8_out};  overflow_comb = add8_out[8];  end
                    default: begin result_comb = {15'b0, add16_out}; overflow_comb = add16_out[16]; end
                endcase
            end

            OP_SUB: begin
                case (width_mode)
                    2'b00: begin result_comb = {28'b0, sub4_out[3:0]};   overflow_comb = ~sub4_out[4];  end
                    2'b01: begin result_comb = {24'b0, sub8_out[7:0]};   overflow_comb = ~sub8_out[8];  end
                    default: begin result_comb = {16'b0, sub16_out[15:0]}; overflow_comb = ~sub16_out[16]; end
                endcase
            end

            OP_MUL: begin
                case (width_mode)
                    2'b00: begin
                        result_comb   = {24'b0, mul16_out[7:0]};
                        overflow_comb = |mul16_out[7:4];
                    end
                    2'b01: begin
                        result_comb   = {16'b0, mul16_out[15:0]};
                        overflow_comb = |mul16_out[15:8];
                    end
                    default: begin
                        result_comb   = mul16_out;
                        overflow_comb = |mul16_out[31:16];
                    end
                endcase
            end

            OP_DIV: begin
                if (b_m == 16'b0) begin
                    case (width_mode)
                        2'b00: result_comb = 32'h000000FF;
                        2'b01: result_comb = 32'h0000FFFF;
                        default: result_comb = 32'hFFFFFFFF;
                    endcase
                    overflow_comb = 1'b1;
                end else begin
                    case (width_mode)
                        2'b00: result_comb = {24'b0, div16_out[19:16], div16_out[3:0]};
                        2'b01: result_comb = {16'b0, div16_out[23:16], div16_out[7:0]};
                        default: result_comb = div16_out;
                    endcase
                    overflow_comb = 1'b0;
                end
            end

            OP_AND: begin
                result_comb = {16'b0, (a_m & b_m)};
            end
            OP_OR: begin
                result_comb = {16'b0, (a_m | b_m)};
            end
            OP_XOR: begin
                result_comb = {16'b0, (a_m ^ b_m)};
            end
            OP_XNOR: begin
                result_comb = {16'b0, ~(a_m ^ b_m)} & ((width_mode == 2'b00) ? 32'h0000000F :
                              ((width_mode == 2'b01) ? 32'h000000FF : 32'h0000FFFF));
            end
            OP_NOT: begin
                result_comb = {16'b0, ~a_m} & ((width_mode == 2'b00) ? 32'h0000000F :
                              ((width_mode == 2'b01) ? 32'h000000FF : 32'h0000FFFF));
            end
            OP_NAND: begin
                result_comb = {16'b0, ~(a_m & b_m)} & ((width_mode == 2'b00) ? 32'h0000000F :
                              ((width_mode == 2'b01) ? 32'h000000FF : 32'h0000FFFF));
            end
            OP_NOR: begin
                result_comb = {16'b0, ~(a_m | b_m)} & ((width_mode == 2'b00) ? 32'h0000000F :
                              ((width_mode == 2'b01) ? 32'h000000FF : 32'h0000FFFF));
            end

            OP_SHL: begin
                case (width_mode)
                    2'b00: begin result_comb = {27'b0, a_m[3:0], 1'b0};   overflow_comb = a_m[3];  end
                    2'b01: begin result_comb = {23'b0, a_m[7:0], 1'b0};   overflow_comb = a_m[7];  end
                    default: begin result_comb = {15'b0, a_m[15:0], 1'b0}; overflow_comb = a_m[15]; end
                endcase
            end

            OP_SHR: begin
                case (width_mode)
                    2'b00: result_comb = {28'b0, 1'b0, a_m[3:1]};
                    2'b01: result_comb = {24'b0, 1'b0, a_m[7:1]};
                    default: result_comb = {16'b0, 1'b0, a_m[15:1]};
                endcase
            end

            OP_PASS: begin
                result_comb = {16'b0, a_m};
            end

            default: begin
                result_comb   = 32'h00000000;
                overflow_comb = 1'b0;
            end
        endcase
    end

    assign result    = reset ? 32'h00000000 : result_comb;
    assign overflow  = reset ? 1'b0 : overflow_comb;
    assign zero_flag = reset ? 1'b0 : (result_comb == 32'h00000000);
    assign valid     = start & ~reset;

endmodule
