module decoder_3to8(y, d);
    // output
    output [7:0] y;
    // input
    input  [2:0] d;

    // 3-to-8 decoder
    assign y = 8'b00000001 << d;

endmodule