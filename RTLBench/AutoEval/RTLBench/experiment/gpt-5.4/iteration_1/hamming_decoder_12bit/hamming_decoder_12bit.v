module hamming_decoder_12bit (
    input  [11:0] c,   // 12-bit encoded input
    output [7:0]  d,   // Decoded 8-bit data
    output        err  // Error detected flag
);

    // --------------------------------------------------------------------
    // Bit mapping used by this 12-bit decoder:
    //   Data bits  : c[9], c[7], c[6], c[5], c[4], c[3], c[1], c[0]
    //   Check bits : c[11], c[10], c[8], c[2]
    //
    // Decoded data ordering:
    //   d = {c[9], c[7], c[6], c[5], c[4], c[3], c[1], c[0]}
    //
    // The decoder reports an error when any check relation is violated.
    // For this interface, the output data is taken directly from the data
    // bit locations, while err indicates that the received code word is not
    // a valid 12-bit code word.
    // --------------------------------------------------------------------

    wire s0, s1, s2, s3;

    // Extract data bits
    assign d[7] = c[9];
    assign d[6] = c[7];
    assign d[5] = c[6];
    assign d[4] = c[5];
    assign d[3] = c[4];
    assign d[2] = c[3];
    assign d[1] = c[1];
    assign d[0] = c[0];

    // Check-bit validation
    assign s0 = c[11] ^ c[9];
    assign s1 = c[10] ^ c[7];
    assign s2 = c[8]  ^ c[4];
    assign s3 = c[2]  ^ c[0];

    // Error flag
    assign err = s0 | s1 | s2 | s3;

endmodule