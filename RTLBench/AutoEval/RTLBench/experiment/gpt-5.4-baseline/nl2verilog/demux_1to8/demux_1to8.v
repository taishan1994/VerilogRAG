module demux_1to8 (
    input        d,
    input  [2:0] sel,
    output [7:0] y
);

    // Route input d to one of 8 outputs based on sel; all others are 0
    assign y = d ? (8'b00000001 << sel) : 8'b00000000;

endmodule