module bch_encoder_15_11 (
    input  [10:0] d,
    output [14:0] c
);

    // BCH(15,11) / Hamming(15,11) systematic encoder
    // Generator polynomial: g(x) = x^4 + x + 1
    //
    // Codeword format:
    //   c[14:4] = d[10:0]
    //   c[3:0]  = parity bits = remainder of d(x)*x^4 divided by g(x)

    wire p3, p2, p1, p0;

    assign p3 = d[10] ^ d[9] ^ d[8] ^ d[7] ^ d[5] ^ d[3] ^ d[2];
    assign p2 = d[9]  ^ d[8] ^ d[7] ^ d[6] ^ d[4] ^ d[2] ^ d[1];
    assign p1 = d[8]  ^ d[7] ^ d[6] ^ d[5] ^ d[3] ^ d[1] ^ d[0];
    assign p0 = d[10] ^ d[9] ^ d[8] ^ d[6] ^ d[4] ^ d[3] ^ d[0];

    assign c = {d, p3, p2, p1, p0};

endmodule