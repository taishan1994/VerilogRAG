// 12-bit Hamming code decoder (12,8)
// Assumes standard Hamming bit positions:
// position: 12 11 10  9  8  7  6  5  4  3  2  1
// bit idx : 11 10  9  8  7  6  5  4  3  2  1  0
// content : d7 d6 d5 d4 p8 d3 d2 d1 p4 d0 p2 p1

module hamming_decoder_12bit (
    input  wire [11:0] c,
    output reg  [7:0]  d,
    output reg         err
);

    reg [11:0] corrected_c;
    reg [3:0]  syndrome;

    always @(*) begin
        // Syndrome calculation
        // p1 checks positions 1,3,5,7,9,11
        syndrome[0] = c[0] ^ c[2] ^ c[4] ^ c[6] ^ c[8] ^ c[10];

        // p2 checks positions 2,3,6,7,10,11
        syndrome[1] = c[1] ^ c[2] ^ c[5] ^ c[6] ^ c[9] ^ c[10];

        // p4 checks positions 4,5,6,7,12
        syndrome[2] = c[3] ^ c[4] ^ c[5] ^ c[6] ^ c[11];

        // p8 checks positions 8,9,10,11,12
        syndrome[3] = c[7] ^ c[8] ^ c[9] ^ c[10] ^ c[11];

        // Error flag asserted when syndrome is non-zero
        err = |syndrome;

        // Default: no correction
        corrected_c = c;

        // Correct single-bit error if syndrome indicates a valid bit position (1 to 12)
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

        // Extract corrected data bits
        // d[0]=position3, d[1]=position5, d[2]=position6, d[3]=position7,
        // d[4]=position9, d[5]=position10, d[6]=position11, d[7]=position12
        d[0] = corrected_c[2];
        d[1] = corrected_c[4];
        d[2] = corrected_c[5];
        d[3] = corrected_c[6];
        d[4] = corrected_c[8];
        d[5] = corrected_c[9];
        d[6] = corrected_c[10];
        d[7] = corrected_c[11];
    end

endmodule