module hamming_encoder_12bit (
    input  [7:0] d,
    output [11:0] c
);

    // Hamming(12,8) code bit placement:
    // c[0]  = parity bit for position 1
    // c[1]  = parity bit for position 2
    // c[2]  = data bit d[0] at position 3
    // c[3]  = parity bit for position 4
    // c[4]  = data bit d[1] at position 5
    // c[5]  = data bit d[2] at position 6
    // c[6]  = data bit d[3] at position 7
    // c[7]  = parity bit for position 8
    // c[8]  = data bit d[4] at position 9
    // c[9]  = data bit d[5] at position 10
    // c[10] = data bit d[6] at position 11
    // c[11] = data bit d[7] at position 12

    // Data bit assignments
    assign c[2]  = d[0];
    assign c[4]  = d[1];
    assign c[5]  = d[2];
    assign c[6]  = d[3];
    assign c[8]  = d[4];
    assign c[9]  = d[5];
    assign c[10] = d[6];
    assign c[11] = d[7];

    // Even parity bit assignments
    assign c[0] = d[0] ^ d[1] ^ d[3] ^ d[4] ^ d[6];
    assign c[1] = d[0] ^ d[2] ^ d[3] ^ d[5] ^ d[6];
    assign c[3] = d[1] ^ d[2] ^ d[3] ^ d[7];
    assign c[7] = d[4] ^ d[5] ^ d[6] ^ d[7];

endmodule