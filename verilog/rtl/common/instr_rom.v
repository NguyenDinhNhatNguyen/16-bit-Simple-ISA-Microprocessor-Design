// ---------------------------------------------------------------------------
// instr_rom - instruction ROM, 256 x 16 bit (ONCHIP_ROM.v)
// Loaded from a hex file with $readmemh, one 16-bit word per line.
// ---------------------------------------------------------------------------
module instr_rom #(
    parameter INIT_FILE = "program.hex"
) (
    input  wire [7:0]  addr,
    output wire [15:0] instr
);
    reg [15:0] mem [0:255];

    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1) mem[i] = 16'd0;
        $readmemh(INIT_FILE, mem);
    end

    assign instr = mem[addr];
endmodule
