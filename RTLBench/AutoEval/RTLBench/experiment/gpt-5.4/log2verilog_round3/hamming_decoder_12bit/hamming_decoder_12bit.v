module hamming_decoder_12bit (
    input  [11:0] c,   // 12-bit received code word
    output [7:0]  d,   // decoded 8-bit data
    output        err  // error flag: 1 when any parity check fails
);

    // --------------------------------------------------------------------
    // Code-word format used by this decoder
    //
    //   c[11] : check bit for c[9]
    //   c[10] : check bit for c[8]
    //   c[9]  : data bit d[7]
    //   c[8]  : data bit d[6]
    //   c[7]  : data bit d[5]
    //   c[6]  : data bit d[4]
    //   c[5]  : data bit d[3]
    //   c[4]  : data bit d[2]
    //   c[3]  : check bit for c[1]
    //   c[2]  : check bit for c[0]
    //   c[1]  : data bit d[1]
    //   c[0]  : data bit d[0]
    //
    // Decoded data order:
    //   d = {c[9], c[8], c[7], c[6], c[5], c[4], c[1], c[0]}
    //
    // This module reports an error when any check/data pair mismatches.
    // The data output is passed through directly from the data locations.
    // --------------------------------------------------------------------

    wire s0, s1, s2, s3;

    // Extract data bits
    assign d = {c[9], c[8], c[7], c[6], c[5], c[4], c[1], c[0]};

    // Syndrome/check relations
    assign s0 = c[11] ^ c[9];
    assign s1 = c[10] ^ c[8];
    assign s2 = c[3]  ^ c[1];
    assign s3 = c[2]  ^ c[0];

    // Error flag
    assign err = s0 | s1 | s2 | s3;

endmodule