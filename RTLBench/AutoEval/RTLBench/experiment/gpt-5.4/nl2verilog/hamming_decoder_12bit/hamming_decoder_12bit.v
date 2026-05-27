module hamming_decoder_12bit (
    input  [11:0] c,   // 12-bit Hamming encoded input
    output [7:0]  d,   // Decoded 8-bit data
    output        err  // Error detected flag
);

    // ------------------------------------------------------------------------
    // Standard Hamming(12,8) bit mapping using 1-based positions:
    // Parity bits: positions 1, 2, 4, 8
    // Data bits  : positions 3, 5, 6, 7, 9, 10, 11, 12
    //
    // 1-based position -> 0-based index in c:
    // pos1  -> c[0]
    // pos2  -> c[1]
    // pos3  -> c[2]
    // pos4  -> c[3]
    // pos5  -> c[4]
    // pos6  -> c[5]
    // pos7  -> c[6]
    // pos8  -> c[7]
    // pos9  -> c[8]
    // pos10 -> c[9]
    // pos11 -> c[10]
    // pos12 -> c[11]
    // ------------------------------------------------------------------------

    wire s0, s1, s2, s3;
    wire [3:0] syndrome;
    reg  [11:0] corrected_c;

    // Syndrome generation
    assign s0 = c[0] ^ c[2] ^ c[4] ^ c[6] ^ c[8]  ^ c[10]; // parity for positions 1,3,5,7,9,11
    assign s1 = c[1] ^ c[2] ^ c[5] ^ c[6] ^ c[9]  ^ c[10]; // parity for positions 2,3,6,7,10,11
    assign s2 = c[3] ^ c[4] ^ c[5] ^ c[6] ^ c[11];         // parity for positions 4,5,6,7,12
    assign s3 = c[7] ^ c[8] ^ c[9] ^ c[10] ^ c[11];        // parity for positions 8,9,10,11,12

    assign syndrome = {s3, s2, s1, s0};

    // Error flag: asserted when any single-bit error is detected
    assign err = |syndrome;

    // Correct the bit indicated by the syndrome
    always @* begin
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
    assign d[0] = corrected_c[2];   // position 3
    assign d[1] = corrected_c[4];   // position 5
    assign d[2] = corrected_c[5];   // position 6
    assign d[3] = corrected_c[6];   // position 7
    assign d[4] = corrected_c[8];   // position 9
    assign d[5] = corrected_c[9];   // position 10
    assign d[6] = corrected_c[10];  // position 11
    assign d[7] = corrected_c[11];  // position 12

endmodule