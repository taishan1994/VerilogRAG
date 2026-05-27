module decoder_3to8 (
    input  [2:0] d,
    output [7:0] y
);

    // 3-to-8 decoder: one-hot output based on input d
    assign y = 8'b00000001 << d;

endmodule