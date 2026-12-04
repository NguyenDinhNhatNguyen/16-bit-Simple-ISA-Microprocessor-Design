// ---------------------------------------------------------------------------
// cpu16_single_cycle - single-cycle CPU (single_cycle/project.bdf)
//
// One instruction per clock. PC is 8 bit and counts instructions (not bytes).
// Branch target is the absolute address imm7.
// ---------------------------------------------------------------------------
`include "cpu16_defs.vh"

module cpu16_single_cycle #(
    parameter ROM_FILE = "program.hex"
) (
    input  wire        clk,
    input  wire        rst,        // synchronous, active high (not in the schematic)
    output wire [7:0]  pc,
    output wire [15:0] instr,
    output wire [15:0] alu_result,
    output wire        reg_write,
    output wire [2:0]  wb_addr,
    output wire [15:0] wb_data
);
    // ---------------- fetch ----------------
    reg  [7:0] pc_q;
    assign pc = pc_q;

    instr_rom #(.INIT_FILE(ROM_FILE)) u_rom (.addr(pc_q), .instr(instr));

    // ---------------- decode ----------------
    wire [2:0]  opcode = instr[15:13];
    wire [2:0]  ra     = instr[12:10];
    wire [2:0]  rb     = instr[9:7];
    wire [2:0]  rd     = instr[6:4];
    wire [15:0] imm    = {9'd0, instr[6:0]};   // SIGNEXTEND.bdf pads with zeros

    wire reg_dst, ri, alu_src, mem_read, mem_write, mem_to_reg, branch, jump;
    wire [3:0] alu_funct;

    control_unit u_ctrl (
        .opcode(opcode), .funct_in(instr[3:0]), .bubble(1'b0),
        .reg_write(reg_write), .reg_dst(reg_dst), .ri(ri), .alu_src(alu_src),
        .mem_read(mem_read), .mem_write(mem_write), .mem_to_reg(mem_to_reg),
        .branch(branch), .jump(jump), .alu_funct(alu_funct)
    );

    assign wb_addr = ri ? ra : (reg_dst ? rd : rb);

    wire [15:0] rs_val, rt_val;
    regfile8x16 #(.WRITE_ON_NEGEDGE(0), .R0_ZERO(0)) u_rf (
        .clk(clk), .we(reg_write), .wa(wb_addr), .wd(wb_data),
        .ra_a(ra), .ra_b(rb), .rd_a(rs_val), .rd_b(rt_val)
    );

    // ---------------- execute ----------------
    wire [15:0] alu_b = jump ? 16'd0 : (alu_src ? imm : rt_val);
    wire        zero;

    alu16 u_alu (.a(rs_val), .b(alu_b), .funct(alu_funct), .y(alu_result), .zero(zero));

    // BEQ: taken when rA == rB, BNEZ: taken when rA != 0
    wire branch_taken = branch & (jump ? ~zero : zero);

    // ---------------- memory ----------------
    wire [15:0] mem_rdata;
    data_mem32x16 u_dmem (
        .clk(clk), .addr(imm[4:0]), .wdata(rs_val),
        .mem_read(mem_read), .mem_write(mem_write), .rdata(mem_rdata)
    );

    // ---------------- write back ----------------
    assign wb_data = mem_to_reg ? mem_rdata : (ri ? imm : alu_result);

    // ---------------- next PC ----------------
    always @(posedge clk) begin
        if (rst)               pc_q <= 8'd0;
        else if (branch_taken) pc_q <= imm[7:0];
        else                   pc_q <= pc_q + 8'd1;
    end

    initial pc_q = 8'd0;
endmodule
