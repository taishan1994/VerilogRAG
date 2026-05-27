module decoder_4to16 (
    input  wire [3:0]  d,
    output wire [15:0] y
);

    // 4-to-16 decoder:
    // Exactly one output bit is asserted high based on the 4-bit input value.
    assign y = 16'b0000_0000_0000_0001 << d;

endmodule