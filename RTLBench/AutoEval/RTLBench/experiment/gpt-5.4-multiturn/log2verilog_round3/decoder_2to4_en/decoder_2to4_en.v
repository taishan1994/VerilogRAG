module decoder_2to4_en (
    input  wire [1:0] d,
    input  wire       en,
    output wire [3:0] y
);

    // 2-to-4 decoder with active-high enable
    // When en = 1, one-hot output is selected by d
    // When en = 0, all outputs are driven low
    assign y = en ? (4'b0001 << d) : 4'b0000;

endmodule