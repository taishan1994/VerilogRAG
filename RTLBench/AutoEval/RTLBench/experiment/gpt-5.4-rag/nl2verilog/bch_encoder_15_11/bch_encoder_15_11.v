module bch_encoder_15_11 (
    d,
    c
);

    // 11-bit input data word
    input  [10:0] d;

    // 15-bit systematic BCH(15,11) codeword
    // c[14:4] = original data
    // c[3:0]  = parity bits
    output [14:0] c;

    // Internal parity signals
    wire p0;
    wire p1;
    wire p2;
    wire p3;

    // ------------------------------------------------------------------------
    // BCH(15,11) encoder
    //
    // Systematic encoding based on generator polynomial:
    //   g(x) = x^4 + x + 1
    //
    // Data polynomial:
    //   d(x) = d[10]x^10 + d[9]x^9 + ... + d[1]x + d[0]
    //
    // Code polynomial:
    //   c(x) = d(x)*x^4 + remainder mod g(x)
    //
    // The resulting codeword is arranged as:
    //   c[14:4] = d[10:0]
    //   c[3:0]  = parity bits {p3,p2,p1,p0}
    // ------------------------------------------------------------------------

    assign p0 = d[0]  ^ d[3]  ^ d[4]  ^ d[6]  ^ d[8]  ^ d[9]  ^ d[10];
    assign p1 = d[0]  ^ d[1]  ^ d[3]  ^ d[5]  ^ d[6]  ^ d[7]  ^ d[8];
    assign p2 = d[1]  ^ d[2]  ^ d[4]  ^ d[6]  ^ d[7]  ^ d[8]  ^ d[9];
    assign p3 = d[2]  ^ d[3]  ^ d[5]  ^ d[7]  ^ d[8]  ^ d[9]  ^ d[10];

    // Systematic codeword assembly
    assign c = {d, p3, p2, p1, p0};

endmodule