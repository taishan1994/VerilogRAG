module demux_1to4_en (
    input  wire       d,       // Data input
    input  wire [1:0] sel,     // 2-bit select input
    input  wire       en,      // Enable input
    output wire [3:0] y        // 4-bit demultiplexed outputs
);

    // When enabled, route input d to one of the four outputs based on sel.
    // All non-selected outputs remain 0.
    assign y[0] = en & d & (~sel[1]) & (~sel[0]);
    assign y[1] = en & d & (~sel[1]) &   sel[0];
    assign y[2] = en & d &   sel[1]  & (~sel[0]);
    assign y[3] = en & d &   sel[1]  &   sel[0];

endmodule