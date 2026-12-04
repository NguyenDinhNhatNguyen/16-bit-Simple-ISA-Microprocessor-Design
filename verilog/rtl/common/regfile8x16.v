// ---------------------------------------------------------------------------
// regfile8x16 - 8 x 16-bit register file (registerfile8x16.bdf)
//
// Two asynchronous read ports, one write port.
//   WRITE_ON_NEGEDGE = 1 : write on the falling edge (pipeline version). The
//                          value written in WB is then visible to ID in the
//                          same cycle, so no WB->ID hazard is needed.
//   R0_ZERO          = 1 : r0 always reads 0 (pipeline version ties its
//                          input to GND).
// The single-cycle schematic uses WRITE_ON_NEGEDGE = 0, R0_ZERO = 0.
// ---------------------------------------------------------------------------
module regfile8x16 #(
    parameter WRITE_ON_NEGEDGE = 0,
    parameter R0_ZERO          = 0
) (
    input  wire        clk,
    input  wire        we,
    input  wire [2:0]  wa,
    input  wire [15:0] wd,
    input  wire [2:0]  ra_a,
    input  wire [2:0]  ra_b,
    output wire [15:0] rd_a,
    output wire [15:0] rd_b
);
    reg [15:0] regs [0:7];

    integer i;
    initial begin
        for (i = 0; i < 8; i = i + 1) regs[i] = 16'd0;
    end

    wire do_write = we && !(R0_ZERO && wa == 3'd0);

    generate
        if (WRITE_ON_NEGEDGE) begin : g_negedge
            always @(negedge clk) if (do_write) regs[wa] <= wd;
        end else begin : g_posedge
            always @(posedge clk) if (do_write) regs[wa] <= wd;
        end
    endgenerate

    assign rd_a = regs[ra_a];
    assign rd_b = regs[ra_b];
endmodule
