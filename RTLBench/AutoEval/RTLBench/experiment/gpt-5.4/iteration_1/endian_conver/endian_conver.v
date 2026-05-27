module endian_conver (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] a,
    input  wire [3:0] b,
    output wire [3:0] c,
    output wire [3:0] d
);

// Endianness conversion for 4-bit inputs:
// Each input is already 4 bits wide, so the converted outputs preserve
// the original nibble ordering.
// When reset is asserted, outputs are cleared to 0.
// clk is kept in the interface as required by the specification.

assign c = rst ? 4'b0000 : a;
assign d = rst ? 4'b0000 : b;

endmodule