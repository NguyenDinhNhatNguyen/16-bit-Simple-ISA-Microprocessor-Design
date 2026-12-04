// ---------------------------------------------------------------------------
// data_mem32x16 - 32 x 16-bit data memory (Dmem32X16.bdf)
//
// Write on the rising edge when mem_write = 1. Read is combinational and
// only drives the output while mem_read = 1 (the schematic uses tri-state
// buffers; here the output is 0 instead of Z).
// ---------------------------------------------------------------------------
module data_mem32x16 (
    input  wire        clk,
    input  wire [4:0]  addr,
    input  wire [15:0] wdata,
    input  wire        mem_read,
    input  wire        mem_write,
    output wire [15:0] rdata
);
    reg [15:0] mem [0:31];

    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) mem[i] = 16'd0;
    end

    always @(posedge clk) begin
        if (mem_write) mem[addr] <= wdata;
    end

    assign rdata = mem_read ? mem[addr] : 16'd0;
endmodule
