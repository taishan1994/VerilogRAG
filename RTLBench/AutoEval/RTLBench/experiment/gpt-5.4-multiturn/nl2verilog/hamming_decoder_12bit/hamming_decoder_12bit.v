module hamming_decoder_12bit (
    input  [11:0] c,
    output [7:0]  d,
    output        err
);

    // Hamming(12,8) bit position mapping (1-based):
    // p1  -> c[0]   (position 1)
    // p2  -> c[1]   (position 2)
    // d0  -> c[2]   (position 3)
    // p4  -> c[3]   (position 4)
    // d1  -> c[4]   (position 5)
    // d2  -> c[5]   (position 6)
    // d3  -> c[6]   (position 7)
    // p8  -> c[7]   (position 8)
    // d4  -> c[8]   (position 9)
    // d5  -> c[9]   (position 10)
    // d6  -> c[10]  (position 11)
    // d7  -> c[11]  (position 12)

    wire s0, s1, s2, s3;
    wire [3:0] syndrome;
    wire [11:0] corrected_c;

    // Syndrome calculation for even-parity Hamming code
    assign s0 = c[0] ^ c[2] ^ c[4] ^ c[6] ^ c[8]  ^ c[10];
    assign s1 = c[1] ^ c[2] ^ c[5] ^ c[6] ^ c[9]  ^ c[10];
    assign s2 = c[3] ^ c[4] ^ c[5] ^ c[6] ^ c[11];
    assign s3 = c[7] ^ c[8] ^ c[9] ^ c[10] ^ c[11];

    assign syndrome = {s3, s2, s1, s0};

    // Error flag asserted when a single-bit error is detected
    assign err = |syndrome;

    // Correct the bit indicated by the syndrome (positions 1 to 12)
    assign corrected_c =
        (syndrome == 4'd1)  ? (c ^ 12'b000000000001) :
        (syndrome == 4'd2)  ? (c ^ 12'b000000000010) :
        (syndrome == 4'd3)  ? (c ^ 12'b000000000100) :
        (syndrome == 4'd4)  ? (c ^ 12'b000000001000) :
        (syndrome == 4'd5)  ? (c ^ 12'b000000010000) :
        (syndrome == 4'd6)  ? (c ^ 12'b000000100000) :
        (syndrome == 4'd7)  ? (c ^ 12'b000001000000) :
        (syndrome == 4'd8)  ? (c ^ 12'b000010000000) :
        (syndrome == 4'd9)  ? (c ^ 12'b000100000000) :
        (syndrome == 4'd10) ? (c ^ 12'b001000000000) :
        (syndrome == 4'd11) ? (c ^ 12'b010000000000) :
        (syndrome == 4'd12) ? (c ^ 12'b100000000000) :
                              c;

    // Extract corrected data bits
    assign d = {
        corrected_c[11], // d7
        corrected_c[10], // d6
        corrected_c[9],  // d5
        corrected_c[8],  // d4
        corrected_c[6],  // d3
        corrected_c[5],  // d2
        corrected_c[4],  // d1
        corrected_c[2]   // d0
    };

endmodule