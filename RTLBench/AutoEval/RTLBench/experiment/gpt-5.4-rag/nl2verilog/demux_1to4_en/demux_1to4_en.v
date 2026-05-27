module demux_1to4_en (
    input  wire       d,       // Data input
    input  wire [1:0] sel,     // 2-bit select input
    input  wire       en,      // Enable input
    output wire [3:0] y        // 4-bit demultiplexed outputs
);

    // Route input d to one of four outputs when enabled
    assign y[0] = en & d & (sel == 2'b00);
    assign y[1] = en & d & (sel == 2'b01);
    assign y[2] = en & d & (sel == 2'b10);
    assign y[3] = en & d & (sel == 2'b11);

endmodule