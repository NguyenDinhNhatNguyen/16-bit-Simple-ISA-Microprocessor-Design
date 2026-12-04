// ---------------------------------------------------------------------------
// hazard_unit - stall detection (Stall.bdf)
//
// The pipeline has no forwarding. When the instruction in ID reads a
// register that an older instruction in EX or MEM will still write, ID and
// IF are frozen and a bubble goes into EX. Register r0 never causes a stall.
// The WB stage needs no check: the register file writes on the falling edge.
//
// Note: the check is done for both read ports even when the instruction does
// not use rB (ADDI, LI, ...), which can add a few unneeded stalls.
// ---------------------------------------------------------------------------
module hazard_unit (
    input  wire       ex_reg_write,
    input  wire [2:0] ex_wa,
    input  wire       mem_reg_write,
    input  wire [2:0] mem_wa,
    input  wire [2:0] id_ra,
    input  wire [2:0] id_rb,
    output wire       stall
);
    wire ex_hit  = ex_reg_write  && (ex_wa  != 3'd0) && (ex_wa  == id_ra || ex_wa  == id_rb);
    wire mem_hit = mem_reg_write && (mem_wa != 3'd0) && (mem_wa == id_ra || mem_wa == id_rb);

    assign stall = ex_hit | mem_hit;
endmodule
