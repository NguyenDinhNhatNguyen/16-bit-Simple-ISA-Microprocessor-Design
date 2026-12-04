// ---------------------------------------------------------------------------
// cpu16_pipeline - 5-stage pipelined CPU (pipeline/project.bdf)
//
//   IF  : PC, instruction ROM, PC + 1                      (PC.bdf, ONCHIP_ROM.v)
//   ID  : control unit, register file, stall detection     (IFREG.bdf, Stall.bdf)
//   EX  : ALU                                               (REGEX.bdf)
//   MEM : data memory, branch decision                      (EXMEM.bdf, branch.bdf)
//   WB  : write-back mux                                    (MEMWB.bdf)
//
// Hazards
//   data   : no forwarding; the hazard unit stalls IF/ID until the producer
//            has reached WB (the register file writes on the falling edge).
//   control: branches are resolved in MEM. When a branch is taken ("flush")
//            the PC loads the target, the EX controls are cleared at once,
//            the instruction in ID is turned into a bubble and the IF/ID
//            register shows a NOP for one cycle. Three instructions are lost.
// ---------------------------------------------------------------------------
`include "cpu16_defs.vh"

module cpu16_pipeline #(
    parameter ROM_FILE = "program.hex"
) (
    input  wire        clk,
    input  wire        rst,        // synchronous, active high (not in the schematic)
    output wire [7:0]  pc,
    output wire [15:0] if_instr,
    output wire        stall,
    output wire        flush,
    output wire [15:0] ex_alu_result,
    output wire        wb_reg_write,
    output wire [2:0]  wb_addr,
    output wire [15:0] wb_data
);
    // =====================================================================
    // IF
    // =====================================================================
    reg  [7:0] pc_q;
    wire [7:0] mem_branch_addr;
    assign pc = pc_q;

    instr_rom #(.INIT_FILE(ROM_FILE)) u_rom (.addr(pc_q), .instr(if_instr));

    wire [7:0] pc_next = flush ? mem_branch_addr : (pc_q + 8'd1);

    always @(posedge clk) begin
        if (rst)         pc_q <= 8'd0;
        else if (!stall) pc_q <= pc_next;
    end

    // =====================================================================
    // IF/ID
    // =====================================================================
    reg [15:0] ifid_instr;
    reg        ifid_flushed;   // a branch was taken last cycle

    always @(posedge clk) begin
        if (rst) begin
            ifid_instr   <= 16'd0;
            ifid_flushed <= 1'b0;
        end else begin
            if (!stall) ifid_instr <= if_instr;
            ifid_flushed <= flush;
        end
    end

    wire [15:0] id_instr = ifid_flushed ? `NOP_INSTR : ifid_instr;

    // =====================================================================
    // ID
    // =====================================================================
    wire [2:0]  id_ra  = id_instr[12:10];
    wire [2:0]  id_rb  = id_instr[9:7];
    wire [2:0]  id_rd  = id_instr[6:4];
    wire [15:0] id_imm = {9'd0, id_instr[6:0]};

    wire id_reg_write, id_reg_dst, id_ri, id_alu_src, id_mem_read, id_mem_write,
         id_mem_to_reg, id_branch, id_jump;
    wire [3:0] id_funct;

    control_unit u_ctrl (
        .opcode(id_instr[15:13]), .funct_in(id_instr[3:0]), .bubble(stall),
        .reg_write(id_reg_write), .reg_dst(id_reg_dst), .ri(id_ri),
        .alu_src(id_alu_src), .mem_read(id_mem_read), .mem_write(id_mem_write),
        .mem_to_reg(id_mem_to_reg), .branch(id_branch), .jump(id_jump),
        .alu_funct(id_funct)
    );

    wire [2:0] id_wa = id_ri ? id_ra : (id_reg_dst ? id_rd : id_rb);

    wire [15:0] id_rs_val, id_rt_val;
    regfile8x16 #(.WRITE_ON_NEGEDGE(1), .R0_ZERO(1)) u_rf (
        .clk(clk), .we(wb_reg_write), .wa(wb_addr), .wd(wb_data),
        .ra_a(id_ra), .ra_b(id_rb), .rd_a(id_rs_val), .rd_b(id_rt_val)
    );

    // =====================================================================
    // ID/EX
    // =====================================================================
    reg [15:0] idex_rs, idex_rt, idex_imm;
    reg [2:0]  idex_wa;
    reg [3:0]  idex_funct;
    reg        idex_reg_write, idex_ri, idex_alu_src, idex_mem_read,
               idex_mem_write, idex_mem_to_reg, idex_branch, idex_jump;

    always @(posedge clk) begin
        if (rst) begin
            idex_rs <= 16'd0; idex_rt <= 16'd0; idex_imm <= 16'd0;
            idex_wa <= 3'd0;  idex_funct <= 4'd0;
        end else begin
            idex_rs    <= id_rs_val;
            idex_rt    <= id_rt_val;
            idex_imm   <= id_imm;
            idex_wa    <= id_wa;
            idex_funct <= id_funct;
        end
    end

    // control bits: cleared by a flush (asynchronous clear in REGEX.bdf)
    always @(posedge clk) begin
        if (rst || flush) begin
            {idex_reg_write, idex_ri, idex_alu_src, idex_mem_read,
             idex_mem_write, idex_mem_to_reg, idex_branch, idex_jump} <= 8'd0;
        end else begin
            idex_reg_write  <= id_reg_write;
            idex_ri         <= id_ri;
            idex_alu_src    <= id_alu_src;
            idex_mem_read   <= id_mem_read;
            idex_mem_write  <= id_mem_write;
            idex_mem_to_reg <= id_mem_to_reg;
            idex_branch     <= id_branch;
            idex_jump       <= id_jump;
        end
    end

    // the asynchronous clear also hides the controls during the flush cycle
    wire ex_reg_write  = idex_reg_write  & ~flush;
    wire ex_ri         = idex_ri         & ~flush;
    wire ex_alu_src    = idex_alu_src    & ~flush;
    wire ex_mem_read   = idex_mem_read   & ~flush;
    wire ex_mem_write  = idex_mem_write  & ~flush;
    wire ex_mem_to_reg = idex_mem_to_reg & ~flush;
    wire ex_branch     = idex_branch     & ~flush;
    wire ex_jump       = idex_jump       & ~flush;

    // =====================================================================
    // EX
    // =====================================================================
    wire [15:0] ex_alu_b = ex_jump ? 16'd0 : (ex_alu_src ? idex_imm : idex_rt);
    wire        ex_zero;

    alu16 u_alu (.a(idex_rs), .b(ex_alu_b), .funct(idex_funct),
                 .y(ex_alu_result), .zero(ex_zero));

    // =====================================================================
    // EX/MEM
    // =====================================================================
    reg [15:0] exmem_alu, exmem_rs, exmem_imm;
    reg [2:0]  exmem_wa;
    reg [7:0]  exmem_branch_addr;
    reg        exmem_zero, exmem_reg_write, exmem_ri, exmem_mem_read,
               exmem_mem_write, exmem_mem_to_reg, exmem_branch, exmem_jump;

    always @(posedge clk) begin
        if (rst) begin
            exmem_alu <= 16'd0; exmem_rs <= 16'd0; exmem_imm <= 16'd0;
            exmem_wa <= 3'd0; exmem_branch_addr <= 8'd0; exmem_zero <= 1'b0;
            {exmem_reg_write, exmem_ri, exmem_mem_read, exmem_mem_write,
             exmem_mem_to_reg, exmem_branch, exmem_jump} <= 7'd0;
        end else begin
            exmem_alu         <= ex_alu_result;
            exmem_rs          <= idex_rs;
            exmem_imm         <= idex_imm;
            exmem_wa          <= idex_wa;
            exmem_branch_addr <= idex_imm[7:0];
            exmem_zero        <= ex_zero;
            exmem_reg_write   <= ex_reg_write;
            exmem_ri          <= ex_ri;
            exmem_mem_read    <= ex_mem_read;
            exmem_mem_write   <= ex_mem_write;
            exmem_mem_to_reg  <= ex_mem_to_reg;
            exmem_branch      <= ex_branch;
            exmem_jump        <= ex_jump;
        end
    end

    // =====================================================================
    // MEM
    // =====================================================================
    // BEQ: taken when rA == rB, BNEZ: taken when rA != 0
    assign flush           = exmem_branch & (exmem_jump ? ~exmem_zero : exmem_zero);
    assign mem_branch_addr = exmem_branch_addr;

    wire [15:0] mem_rdata;
    data_mem32x16 u_dmem (
        .clk(clk), .addr(exmem_imm[4:0]), .wdata(exmem_rs),
        .mem_read(exmem_mem_read), .mem_write(exmem_mem_write), .rdata(mem_rdata)
    );

    // =====================================================================
    // MEM/WB
    // =====================================================================
    reg [15:0] memwb_rdata, memwb_alu, memwb_imm;
    reg [2:0]  memwb_wa;
    reg        memwb_reg_write, memwb_ri, memwb_mem_to_reg;

    always @(posedge clk) begin
        if (rst) begin
            memwb_rdata <= 16'd0; memwb_alu <= 16'd0; memwb_imm <= 16'd0;
            memwb_wa <= 3'd0;
            {memwb_reg_write, memwb_ri, memwb_mem_to_reg} <= 3'd0;
        end else begin
            memwb_rdata      <= mem_rdata;
            memwb_alu        <= exmem_alu;
            memwb_imm        <= exmem_imm;
            memwb_wa         <= exmem_wa;
            memwb_reg_write  <= exmem_reg_write;
            memwb_ri         <= exmem_ri;
            memwb_mem_to_reg <= exmem_mem_to_reg;
        end
    end

    // =====================================================================
    // WB
    // =====================================================================
    assign wb_reg_write = memwb_reg_write;
    assign wb_addr      = memwb_wa;
    assign wb_data      = memwb_mem_to_reg ? memwb_rdata : (memwb_ri ? memwb_imm : memwb_alu);

    // =====================================================================
    // hazard detection
    // =====================================================================
    hazard_unit u_hazard (
        .ex_reg_write(ex_reg_write), .ex_wa(idex_wa),
        .mem_reg_write(exmem_reg_write), .mem_wa(exmem_wa),
        .id_ra(id_ra), .id_rb(id_rb), .stall(stall)
    );

    initial begin
        pc_q = 8'd0; ifid_instr = 16'd0; ifid_flushed = 1'b0;
        idex_rs = 16'd0; idex_rt = 16'd0; idex_imm = 16'd0; idex_wa = 3'd0; idex_funct = 4'd0;
        {idex_reg_write, idex_ri, idex_alu_src, idex_mem_read,
         idex_mem_write, idex_mem_to_reg, idex_branch, idex_jump} = 8'd0;
        exmem_alu = 16'd0; exmem_rs = 16'd0; exmem_imm = 16'd0; exmem_wa = 3'd0;
        exmem_branch_addr = 8'd0; exmem_zero = 1'b0;
        {exmem_reg_write, exmem_ri, exmem_mem_read, exmem_mem_write,
         exmem_mem_to_reg, exmem_branch, exmem_jump} = 7'd0;
        memwb_rdata = 16'd0; memwb_alu = 16'd0; memwb_imm = 16'd0; memwb_wa = 3'd0;
        {memwb_reg_write, memwb_ri, memwb_mem_to_reg} = 3'd0;
    end
endmodule
