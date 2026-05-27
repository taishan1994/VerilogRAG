module endian_conver (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] a,
    input  wire [3:0] b,
    output wire [3:0] c,
    output wire [3:0] d
);

    // Endianness conversion module for two 4-bit data inputs.
    //
    // For standalone 4-bit values, there is no smaller byte-oriented
    // reordering required at this interface, so the converted outputs
    // preserve the same bit ordering as the inputs.
    //
    // Reset forces the outputs to zero.
    //
    // Note:
    // clk is included to match the required interface, but this module
    // performs a purely combinational conversion.

    assign c = rst ? 4'b0000 : a;
    assign d = rst ? 4'b0000 : b;

endmodule