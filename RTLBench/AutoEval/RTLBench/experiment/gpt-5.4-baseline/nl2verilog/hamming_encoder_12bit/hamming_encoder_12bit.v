// 12-bit Hamming(12,8) encoder
// Bit placement (1-based Hamming positions):
// Position:  1   2   3   4   5   6   7   8   9   10  11  12
// Content : p1  p2 d0  p4 d1  d2  d3  p8 d4  d5  d6  d7
//
// Output mapping to c[11:0]:
// c[0]  = position 1  = p1
// c[1]  = position 2  = p2
// c[2]  = position 3  = d[0]
// c[3]  = position 4  = p4
// c[4]  = position 5  = d[1]
// c[5]  = position 6  = d[2]
// c[6]  = position 7  = d[3]
// c[7]  = position 8  = p8
// c[8]  = position 9  = d[4]
// c[9]  = position 10 = d[5]
// c[10] = position 11 = d[6]
// c[11] = position 12 = d[7]

module hamming_encoder_12bit (
    input  [7:0]  d,
    output [11:0] c
);

    // Parity bit calculations for even parity
    wire p1;
    wire p2;
    wire p4;
    wire p8;

    assign p1 = d[0] ^ d[1] ^ d[3] ^ d[4] ^ d[6];
    assign p2 = d[0] ^ d[2] ^ d[3] ^ d[5] ^ d[6];
    assign p4 = d[1] ^ d[2] ^ d[3] ^ d[7];
    assign p8 = d[4] ^ d[5] ^ d[6] ^ d[7];

    // Assemble 12-bit Hamming codeword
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

endmodule