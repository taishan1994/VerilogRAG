module mux_2to1_32bit (
    input  [31:0] d0,
    input  [31:0] d1,
    input         sel,
    output [31:0] y
);

    // 32-bit 2:1 multiplexer
    assign y = sel ? d1 : d0;

endmodule