module demux_1to16 (
    input        d,
    input  [3:0] sel,
    output [15:0] y
);

    // 1-to-16 demultiplexer:
    // Routes input d to exactly one output bit selected by sel.
    // All other output bits remain 0.
    assign y = d ? (16'b0000_0000_0000_0001 << sel) : 16'b0000_0000_0000_0000;

endmodule