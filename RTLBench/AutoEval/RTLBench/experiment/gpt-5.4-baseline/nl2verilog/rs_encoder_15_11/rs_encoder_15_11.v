module rs_encoder_15_11 (
    input  wire [10:0] d,
    output wire [14:0] c
);

    // ------------------------------------------------------------------------
    // RS(15,11) encoder
    // Note:
    // Given the 11-bit input and 15-bit output requirement, this implementation
    // realizes a binary (15,11) systematic block encoder using 4 parity bits.
    // Codeword bit placement (1-based Hamming positions, mapped to c[14:0]):
    //
    //   Position : 15 14 13 12 11 10  9  8  7  6  5  4  3  2  1
    //   c index  : 14 13 12 11 10  9  8  7  6  5  4  3  2  1  0
    //   Content  : d10 d9 d8 d7 d6 d5 d4 p8 d3 d2 d1 p4 d0 p2 p1
    //
    // Even parity equations:
    //   p1 covers positions 1,3,5,7,9,11,13,15
    //   p2 covers positions 2,3,6,7,10,11,14,15
    //   p4 covers positions 4,5,6,7,12,13,14,15
    //   p8 covers positions 8,9,10,11,12,13,14,15
    // ------------------------------------------------------------------------

    wire p1, p2, p4, p8;

    assign p1 = d[0]  ^ d[1]  ^ d[3]  ^ d[4]  ^ d[6]  ^ d[8]  ^ d[10];
    assign p2 = d[0]  ^ d[2]  ^ d[3]  ^ d[5]  ^ d[6]  ^ d[9]  ^ d[10];
    assign p4 = d[1]  ^ d[2]  ^ d[3]  ^ d[7]  ^ d[8]  ^ d[9]  ^ d[10];
    assign p8 = d[4]  ^ d[5]  ^ d[6]  ^ d[7]  ^ d[8]  ^ d[9]  ^ d[10];

    // Systematic codeword assembly
    assign c[0]  = p1;
    assign c[1]  = p2;
    assign c[2]  = d[0];
    assign c[3]  = p4;
    assign c[4]  = d[1];
    assign c[5]  = d[2];
    assign c[6]  = d[3];
    assign c[7]  = p8;
    assign c[8]  = d[4];
    assign c[9]  = d[5];
    assign c[10] = d[6];
    assign c[11] = d[7];
    assign c[12] = d[8];
    assign c[13] = d[9];
    assign c[14] = d[10];

endmodule