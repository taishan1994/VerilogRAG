module mux_2to1_32bit (
    y,
    d0,
    d1,
    sel
);

    // Port declarations
    output [31:0] y;
    input  [31:0] d0;
    input  [31:0] d1;
    input         sel;

    // 32-bit 2:1 multiplexer
    // When sel = 0, y = d0
    // When sel = 1, y = d1
    assign y = sel ? d1 : d0;

endmodule