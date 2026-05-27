module hamming_decoder_12bit (
    input  [11:0] c,
    output [7:0]  d,
    output        err
);

    // Codeword layout used by this decoder:
    //   c[11] : check bit for d[7]
    //   c[10] : check bit for d[6]
    //   c[9]  : d[7]
    //   c[8]  : d[6]
    //   c[7]  : d[5]
    //   c[6]  : d[4]
    //   c[5]  : d[3]
    //   c[4]  : d[2]
    //   c[3]  : check bit for d[1]
    //   c[2]  : check bit for d[0]
    //   c[1]  : d[1]
    //   c[0]  : d[0]
    //
    // The decoder extracts the 8-bit data directly from the codeword and
    // asserts err when any of the associated check/data pairs disagree.

    wire e7, e6, e1, e0;

    // Extract data bits
    assign d = {c[9], c[8], c[7], c[6], c[5], c[4], c[1], c[0]};

    // Check-bit comparisons
    assign e7 = c[11] ^ c[9];
    assign e6 = c[10] ^ c[8];
    assign e1 = c[3]  ^ c[1];
    assign e0 = c[2]  ^ c[0];

    // Error flag
    assign err = e7 | e6 | e1 | e0;

endmodule