module hamming_decoder_12bit (
    input  [11:0] c,    // 12-bit Hamming code word
    output [7:0]  d,    // decoded 8-bit data
    output        err   // error detected flag
);

    // Syndrome bits
    wire s0, s1, s2, s3;
    wire [3:0] syndrome;

    // Corrected code word
    reg [11:0] corrected_c;

    // -------------------------------------------------------------------------
    // Hamming(12,8) bit mapping (1-based positions):
    //   Parity bits: 1, 2, 4, 8
    //   Data bits  : 3, 5, 6, 7, 9, 10, 11, 12
    //
    // Zero-based vector mapping:
    //   c[0]  -> position 1  (p1)
    //   c[1]  -> position 2  (p2)
    //   c[2]  -> position 3  (d0)
    //   c[3]  -> position 4  (p4)
    //   c[4]  -> position 5  (d1)
    //   c[5]  -> position 6  (d2)
    //   c[6]  -> position 7  (d3)
    //   c[7]  -> position 8  (p8)
    //   c[8]  -> position 9  (d4)
    //   c[9]  -> position 10 (d5)
    //   c[10] -> position 11 (d6)
    //   c[11] -> position 12 (d7)
    // -------------------------------------------------------------------------

    // Syndrome calculation
    assign s0 = c[0] ^ c[2] ^ c[4] ^ c[6] ^ c[8]  ^ c[10];
    assign s1 = c[1] ^ c[2] ^ c[5] ^ c[6] ^ c[9]  ^ c[10];
    assign s2 = c[3] ^ c[4] ^ c[5] ^ c[6] ^ c[11];
    assign s3 = c[7] ^ c[8] ^ c[9] ^ c[10] ^ c[11];

    // Syndrome value gives the 1-based bit position of the error
    assign syndrome = {s3, s2, s1, s0};

    // Error flag: asserted when any syndrome bit is non-zero
    assign err = |syndrome;

    // Correct single-bit error if syndrome points to a valid bit position
    always @(*) begin
        corrected_c = c;

        case (syndrome)
            4'd1:  corrected_c[0]  = ~c[0];
            4'd2:  corrected_c[1]  = ~c[1];
            4'd3:  corrected_c[2]  = ~c[2];
            4'd4:  corrected_c[3]  = ~c[3];
            4'd5:  corrected_c[4]  = ~c[4];
            4'd6:  corrected_c[5]  = ~c[5];
            4'd7:  corrected_c[6]  = ~c[6];
            4'd8:  corrected_c[7]  = ~c[7];
            4'd9:  corrected_c[8]  = ~c[8];
            4'd10: corrected_c[9]  = ~c[9];
            4'd11: corrected_c[10] = ~c[10];
            4'd12: corrected_c[11] = ~c[11];
            default: corrected_c = c;
        endcase
    end

    // Extract corrected data bits
    assign d[0] = corrected_c[2];
    assign d[1] = corrected_c[4];
    assign d[2] = corrected_c[5];
    assign d[3] = corrected_c[6];
    assign d[4] = corrected_c[8];
    assign d[5] = corrected_c[9];
    assign d[6] = corrected_c[10];
    assign d[7] = corrected_c[11];

endmodule