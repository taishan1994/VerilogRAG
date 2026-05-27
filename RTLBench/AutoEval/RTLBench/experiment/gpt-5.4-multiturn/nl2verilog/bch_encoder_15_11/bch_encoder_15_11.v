// BCH(15,11) encoder
// Systematic cyclic encoder using generator polynomial:
// g(x) = x^4 + x + 1
// Codeword format: c[14:4] = d[10:0], c[3:0] = parity

module bch_encoder_15_11 (
    input  [10:0] d,
    output [14:0] c
);

    // Parity bits generated from polynomial division of x^4 * d(x) by g(x)
    wire p0, p1, p2, p3;

    assign p0 = d[10] ^ d[9]  ^ d[8]  ^ d[6] ^ d[4] ^ d[3] ^ d[0];
    assign p1 = d[8]  ^ d[7]  ^ d[6]  ^ d[5] ^ d[3] ^ d[1] ^ d[0];
    assign p2 = d[9]  ^ d[8]  ^ d[7]  ^ d[6] ^ d[4] ^ d[2] ^ d[1];
    assign p3 = d[10] ^ d[9]  ^ d[8]  ^ d[7] ^ d[5] ^ d[3] ^ d[2];

    // Systematic BCH codeword
    assign c = {d, p3, p2, p1, p0};

endmodule