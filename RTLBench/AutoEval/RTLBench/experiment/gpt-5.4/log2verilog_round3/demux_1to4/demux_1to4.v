module demux_1to4 (
    input        d,
    input  [1:0] sel,
    output [3:0] y
);

    // 1:4 demultiplexer
    assign y[0] = d & ~sel[1] & ~sel[0];
    assign y[1] = d & ~sel[1] &  sel[0];
    assign y[2] = d &  sel[1] & ~sel[0];
    assign y[3] = d &  sel[1] &  sel[0];

endmodule