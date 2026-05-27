module bch_encoder_15_11 (
    input  [10:0] d,   // 11-bit input data
    output [14:0] c    // 15-bit systematic BCH(15,11) codeword
);

    // BCH(15,11) / Hamming(15,11) generator polynomial:
    // g(x) = x^4 + x + 1
    //
    // Systematic encoding:
    // c(x) = d(x)*x^4 + p(x)
    //
    // Bit mapping used in this module:
    //   d[10] is the MSB of the input message polynomial
    //   c[14:4] = d[10:0]
    //   c[3:0]  = parity bits (remainder of division by g(x))

    wire p3;
    wire p2;
    wire p1;
    wire p0;

    // Parity equations derived from:
    // remainder( d(x) * x^4 / (x^4 + x + 1) )
    assign p3 = d[10] ^ d[9] ^ d[8] ^ d[7] ^ d[5] ^ d[3] ^ d[2];
    assign p2 = d[9]  ^ d[8] ^ d[7] ^ d[6] ^ d[4] ^ d[2] ^ d[1];
    assign p1 = d[8]  ^ d[7] ^ d[6] ^ d[5] ^ d[3] ^ d[1] ^ d[0];
    assign p0 = d[10] ^ d[9] ^ d[8] ^ d[6] ^ d[4] ^ d[3] ^ d[0];

    // Systematic codeword output
    assign c = {d, p3, p2, p1, p0};

endmodule