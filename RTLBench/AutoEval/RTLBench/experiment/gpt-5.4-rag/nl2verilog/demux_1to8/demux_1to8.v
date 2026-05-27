module demux_1to8 (
    input        d,
    input  [2:0] sel,
    output [7:0] y
);

    // 1:8 demultiplexer
    // Routes input d to one of the eight outputs based on sel.
    assign y[0] = d & ~sel[2] & ~sel[1] & ~sel[0];
    assign y[1] = d & ~sel[2] & ~sel[1] &  sel[0];
    assign y[2] = d & ~sel[2] &  sel[1] & ~sel[0];
    assign y[3] = d & ~sel[2] &  sel[1] &  sel[0];
    assign y[4] = d &  sel[2] & ~sel[1] & ~sel[0];
    assign y[5] = d &  sel[2] & ~sel[1] &  sel[0];
    assign y[6] = d &  sel[2] &  sel[1] & ~sel[0];
    assign y[7] = d &  sel[2] &  sel[1] &  sel[0];

endmodule