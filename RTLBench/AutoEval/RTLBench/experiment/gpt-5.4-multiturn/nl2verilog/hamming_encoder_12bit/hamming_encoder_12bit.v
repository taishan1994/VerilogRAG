module hamming_encoder_12bit (
    input  [7:0]  d,
    output [11:0] c
);

    // Hamming(12,8) bit placement (1-based positions):
    // Position:  1   2   3   4   5   6   7   8   9   10  11  12
    // Content : p1  p2  d0  p4  d1  d2  d3  p8  d4  d5  d6  d7

    // Parity bit generation for even parity
    wire p1, p2, p4, p8;

    assign p1 = d[0] ^ d[1] ^ d[3] ^ d[4] ^ d[6];
    assign p2 = d[0] ^ d[2] ^ d[3] ^ d[5] ^ d[6];
    assign p4 = d[1] ^ d[2] ^ d[3] ^ d[7];
    assign p8 = d[4] ^ d[5] ^ d[6] ^ d[7];

    // Encoded 12-bit Hamming code output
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