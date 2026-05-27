module decoder_4to16(y, d);
    // output
    output [15:0] y;
    // input
    input  [3:0] d;

    // 4-to-16 decoder:
    // y[d] is asserted high, all other bits are low.
    assign y = 16'b0000_0000_0000_0001 << d;

endmodule