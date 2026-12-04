// ---------------------------------------------------------------------------
// tb_cpu16 - self-checking testbench for both CPU versions
//
// Parameters (override with iverilog -P tb_cpu16.NAME=value):
//   PIPELINE    1 = cpu16_pipeline, 0 = cpu16_single_cycle
//   ROM_FILE    program in hex (sw/asm16.py output)
//   EXPECT_FILE 40 hex words: r0..r7 then DMEM[0..31] (sw/iss16.py --expect)
//   CYCLES      clock cycles to run
//
// The program is expected to end in a "done: beq r0, r0, done" loop.
// ---------------------------------------------------------------------------
`timescale 1ns/1ps

module tb_cpu16;
    parameter PIPELINE    = 1;
    parameter ROM_FILE    = "../sw/programs/alu_test.hex";
    parameter EXPECT_FILE = "../sw/programs/alu_test.expect";
    parameter CYCLES      = 400;
    parameter TRACE       = 1;

    reg clk = 1'b0;
    reg rst = 1'b1;
    always #5 clk = ~clk;

    wire [7:0]  pc;
    wire        reg_write;
    wire [2:0]  wb_addr;
    wire [15:0] wb_data;
    wire        stall, flush;

    generate
        if (PIPELINE) begin : g_dut
            cpu16_pipeline #(.ROM_FILE(ROM_FILE)) dut (
                .clk(clk), .rst(rst), .pc(pc), .if_instr(),
                .stall(stall), .flush(flush), .ex_alu_result(),
                .wb_reg_write(reg_write), .wb_addr(wb_addr), .wb_data(wb_data)
            );
        end else begin : g_dut
            cpu16_single_cycle #(.ROM_FILE(ROM_FILE)) dut (
                .clk(clk), .rst(rst), .pc(pc), .instr(), .alu_result(),
                .reg_write(reg_write), .wb_addr(wb_addr), .wb_data(wb_data)
            );
            assign stall = 1'b0;
            assign flush = 1'b0;
        end
    endgenerate

    reg [15:0] expect_mem [0:39];
    integer cycle, i, errors, n_stall, n_flush;
    reg [15:0] got;

    // log register writes (pipeline writes on the falling edge, single-cycle on the rising edge)
    always @(posedge clk) begin
        if (!rst) begin
            if (stall) n_stall = n_stall + 1;
            if (flush) n_flush = n_flush + 1;
            if (TRACE && reg_write && (wb_addr != 3'd0 || !PIPELINE))
                $display("%6t  pc=%02h  r%0d <= %04h", $time, pc, wb_addr, wb_data);
        end
    end

    initial begin
        errors = 0; n_stall = 0; n_flush = 0;
        $readmemh(EXPECT_FILE, expect_mem);
        $display("--- %s, program %s", PIPELINE ? "pipeline" : "single-cycle", ROM_FILE);

        // reset is released before the first rising edge, like the
        // power-up state of the schematic
        #2 rst = 1'b0;
        for (cycle = 0; cycle < CYCLES; cycle = cycle + 1) @(posedge clk);
        #1;

        for (i = 0; i < 8; i = i + 1) begin
            got = g_dut.dut.u_rf.regs[i];
            if (got !== expect_mem[i]) begin
                $display("FAIL r%0d = %04h, expected %04h", i, got, expect_mem[i]);
                errors = errors + 1;
            end
        end
        for (i = 0; i < 32; i = i + 1) begin
            got = g_dut.dut.u_dmem.mem[i];
            if (got !== expect_mem[8 + i]) begin
                $display("FAIL DMEM[%0d] = %04h, expected %04h", i, got, expect_mem[8 + i]);
                errors = errors + 1;
            end
        end

        if (PIPELINE)
            $display("stall cycles: %0d, flush cycles: %0d", n_stall, n_flush);
        if (errors == 0) $display("PASS");
        else             $display("FAIL (%0d errors)", errors);
        $finish;
    end
endmodule
