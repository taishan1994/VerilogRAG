module decoder_4to16 (
    input  [3:0]  d,
    output [15:0] y
);

    // 4-to-16 decoder
    // One-hot output: y[d] = 1'b1, all others = 1'b0
    assign y = 16'b0000_0000_0000_0001 << d;

endmodule