// ---------------------------------------------------------------------------
// cpu16_defs.vh - opcode and ALU function codes of the 16-bit Simple ISA
//
// Instruction format (16 bit):
//   [15:13] opcode
//   [12:10] rA   - read port A; destination of LW / LI
//   [9:7]   rB   - read port B; destination of ADDI / SUBI
//   [6:4]   rD   - destination of R-type
//   [3:0]   funct (R-type only)
//   [6:0]   imm7 (I-type, zero-extended to 16 bit)
// ---------------------------------------------------------------------------
`ifndef CPU16_DEFS_VH
`define CPU16_DEFS_VH

// opcodes
`define OP_RTYPE 3'b000   // rD = rA <funct> rB
`define OP_ADDI  3'b001   // rB = rA + imm7
`define OP_SUBI  3'b010   // rB = rA - imm7
`define OP_BEQ   3'b011   // if (rA == rB) PC = imm7
`define OP_LW    3'b100   // rA = DMEM[imm7[4:0]]
`define OP_SW    3'b101   // DMEM[imm7[4:0]] = rA
`define OP_BNEZ  3'b110   // if (rA != 0)  PC = imm7
`define OP_LI    3'b111   // rA = imm7

// ALU function codes (funct field of R-type)
`define ALU_ADD  4'h0
`define ALU_SUB  4'h1
`define ALU_INC  4'h2     // A + 1
`define ALU_DEC  4'h3     // A - 1
`define ALU_AND  4'h4
`define ALU_OR   4'h5
`define ALU_XOR  4'h6
`define ALU_NAND 4'h7
`define ALU_SHL1 4'h8     // shifts work on A only
`define ALU_SHR1 4'h9
`define ALU_SHL2 4'hA
`define ALU_SHR2 4'hB
`define ALU_SHL3 4'hC
`define ALU_SHR3 4'hD
`define ALU_MUL  4'hE     // low 16 bit of A * B
`define ALU_DIV  4'hF     // A / B (unsigned), A / 0 = 16'hFFFF

// value the IF/ID register shows after a flush: ADDI r0, r0, 0
`define NOP_INSTR 16'h2000

`endif
