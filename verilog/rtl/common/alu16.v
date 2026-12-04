// ---------------------------------------------------------------------------
// alu16 - 16-bit ALU (alu.bdf)
//
// Built like the schematic: four sub-units and a mux tree on funct[3:2].
//   funct = 00xx  arithmetic unit  (au.bdf)       ADD SUB INC DEC
//   funct = 01xx  logic unit       (lu.bdf)       AND OR  XOR NAND
//   funct = 10xx  shift by 1 or 2  (Shift_1_2.bdf) SHL1 SHR1 SHL2 SHR2
//   funct = 110x  shift by 3       (Shift3.bdf)   SHL3 SHR3
//   funct = 111x  MUL / DIV        (Mul.bdf, DIV.bdf)
//
// zero comes from the arithmetic unit only (check_zero.bdf is wired to the
// AU output), so BEQ / BNEZ work because the control unit selects SUB.
// ---------------------------------------------------------------------------
`include "cpu16_defs.vh"

module alu16 (
    input  wire [15:0] a,
    input  wire [15:0] b,
    input  wire [3:0]  funct,
    output reg  [15:0] y,
    output wire        zero
);
    // arithmetic unit
    reg [15:0] au_y;
    always @(*) begin
        case (funct[1:0])
            2'b00: au_y = a + b;
            2'b01: au_y = a - b;
            2'b10: au_y = a + 16'd1;
            default: au_y = a - 16'd1;
        endcase
    end
    assign zero = (au_y == 16'd0);

    // logic unit
    reg [15:0] lu_y;
    always @(*) begin
        case (funct[1:0])
            2'b00: lu_y = a & b;
            2'b01: lu_y = a | b;
            2'b10: lu_y = a ^ b;
            default: lu_y = ~(a & b);
        endcase
    end

    // shifters (operate on A only, logical)
    reg [15:0] sh_y;
    always @(*) begin
        case (funct[1:0])
            2'b00: sh_y = a << 1;
            2'b01: sh_y = a >> 1;
            2'b10: sh_y = a << 2;
            default: sh_y = a >> 2;
        endcase
    end
    wire [15:0] sh3_y = funct[0] ? (a >> 3) : (a << 3);

    // multiplier / divider
    wire [31:0] product  = a * b;
    wire [15:0] quotient = (b == 16'd0) ? 16'hFFFF : (a / b);
    wire [15:0] md_y     = funct[0] ? quotient : product[15:0];

    always @(*) begin
        case (funct[3:2])
            2'b00: y = au_y;
            2'b01: y = lu_y;
            2'b10: y = sh_y;
            default: y = funct[1] ? md_y : sh3_y;
        endcase
    end
endmodule
