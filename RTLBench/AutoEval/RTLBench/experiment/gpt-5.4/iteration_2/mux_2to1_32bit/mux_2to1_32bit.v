module mux_2to1_32bit (
    d0,
    d1,
    sel,
    y
);

    // Port declarations
    input  [31:0] d0;
    input  [31:0] d1;
    input         sel;
    output [31:0] y;

    // 32-bit 2:1 multiplexer
    // When sel = 0, y = d0
    // When sel = 1, y = d1
    assign y = (sel) ? d1 : d0;

endmodule