module decoder_2to4(
    d,
    y
);

    // Input ports
    input  [1:0] d;

    // Output ports
    output [3:0] y;

    // 2-to-4 decoder logic
    assign y[0] = (~d[1]) & (~d[0]);
    assign y[1] = (~d[1]) & ( d[0]);
    assign y[2] = ( d[1]) & (~d[0]);
    assign y[3] = ( d[1]) & ( d[0]);

endmodule