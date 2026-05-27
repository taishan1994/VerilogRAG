module decoder_2to4_en (
    input  [1:0] d,
    input        en,
    output [3:0] y
);

    // 2-to-4 decoder with active-high enable
    assign y[0] = en & ~d[1] & ~d[0];
    assign y[1] = en & ~d[1] &  d[0];
    assign y[2] = en &  d[1] & ~d[0];
    assign y[3] = en &  d[1] &  d[0];

endmodule