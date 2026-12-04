// ---------------------------------------------------------------------------
// control_unit - main decoder (ControlUnit.bdf) + ALU control (Alucontrol.bdf)
//
// reg_dst : write address = rD (instr[6:4])      - R-type
// ri      : write address = rA (instr[12:10]) and write-back takes imm7
//           (the schematic calls this RegDst1 / RI_Signal)
// Otherwise the write address is rB (instr[9:7]).
//
// bubble = 1 forces every control signal to 0 (used by the pipeline stall).
// ---------------------------------------------------------------------------
`include "cpu16_defs.vh"

module control_unit (
    input  wire [2:0] opcode,
    input  wire [3:0] funct_in,
    input  wire       bubble,
    output reg        reg_write,
    output reg        reg_dst,
    output reg        ri,
    output reg        alu_src,
    output reg        mem_read,
    output reg        mem_write,
    output reg        mem_to_reg,
    output reg        branch,
    output reg        jump,
    output reg  [3:0] alu_funct
);
    reg [1:0] alu_op;

    always @(*) begin
        {reg_write, reg_dst, ri, alu_src, mem_read, mem_write,
         mem_to_reg, branch, jump} = 9'b0;
        alu_op = 2'b00;
        case (opcode)
            `OP_RTYPE: begin reg_write = 1'b1; reg_dst = 1'b1; alu_op = 2'b10; end
            `OP_ADDI:  begin reg_write = 1'b1; alu_src = 1'b1; end
            `OP_SUBI:  begin reg_write = 1'b1; alu_src = 1'b1; alu_op = 2'b01; end
            `OP_BEQ:   begin branch = 1'b1; alu_op = 2'b01; end
            `OP_LW:    begin reg_write = 1'b1; ri = 1'b1; alu_src = 1'b1;
                             mem_read = 1'b1; mem_to_reg = 1'b1; end
            `OP_SW:    begin ri = 1'b1; alu_src = 1'b1; mem_write = 1'b1;
                             mem_to_reg = 1'b1; end
            `OP_BNEZ:  begin ri = 1'b1; alu_src = 1'b1; branch = 1'b1;
                             jump = 1'b1; alu_op = 2'b01; end
            default:   begin reg_write = 1'b1; ri = 1'b1; alu_src = 1'b1; end // LI
        endcase

        if (bubble) begin
            {reg_write, reg_dst, ri, alu_src, mem_read, mem_write,
             mem_to_reg, branch, jump} = 9'b0;
            alu_op = 2'b00;
        end

        // Alucontrol.bdf: ALUOp 1x -> funct field, 01 -> SUB, 00 -> ADD
        if (alu_op[1])      alu_funct = funct_in;
        else if (alu_op[0]) alu_funct = `ALU_SUB;
        else                alu_funct = `ALU_ADD;
    end
endmodule
