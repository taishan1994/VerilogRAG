module demux_1to16 (
    input        d,
    input  [3:0] sel,
    output [15:0] y
);

    // 1:16 demultiplexer
    // Routes input d to one of the 16 output bits selected by sel.
    assign y = d ? (16'b0000000000000001 << sel) : 16'b0000000000000000;

endmodule