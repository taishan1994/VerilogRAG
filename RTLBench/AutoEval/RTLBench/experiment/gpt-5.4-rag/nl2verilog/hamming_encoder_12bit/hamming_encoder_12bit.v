module hamming_encoder_12bit (
    input  [7:0] d,
    output [11:0] c
);

    // Hamming(12,8) bit placement (1-based positions):
    // p1  p2  d0  p4  d1  d2  d3  p8  d4  d5  d6  d7
    // c[0] c[1] c[2] c[3] c[4] c[5] c[6] c[7] c[8] c[9] c[10] c[11]

    // Data bit assignments
    assign c[2]  = d[0];
    assign c[4]  = d[1];
    assign c[5]  = d[2];
    assign c[6]  = d[3];
    assign c[8]  = d[4];
    assign c[9]  = d[5];
    assign c[10] = d[6];
    assign c[11] = d[7];

    // Parity bit assignments for even parity
    assign c[0] = d[0] ^ d[1] ^ d[3] ^ d[4] ^ d[6];
    assign c[1] = d[0] ^ d[2] ^ d[3] ^ d[5] ^ d[6];
    assign c[3] = d[1] ^ d[2] ^ d[3] ^ d[7];
    assign c[7] = d[4] ^ d[5] ^ d[6] ^ d[7];

endmodule