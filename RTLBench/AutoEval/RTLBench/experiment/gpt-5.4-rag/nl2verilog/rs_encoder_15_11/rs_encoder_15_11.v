module rs_encoder_15_11 (
    d,  // 11-bit input data
    c   // 15-bit systematic encoded output
);

    input  [10:0] d;
    output [14:0] c;

    // ----------------------------------------------------------------
    // RS(15,11) / cyclic systematic encoder
    // Implemented as a (15,11) systematic block encoder with
    // generator polynomial:
    //   g(x) = x^4 + x + 1
    //
    // Codeword format:
    //   c[14:4] = d[10:0]
    //   c[3:0]  = parity[3:0]
    // ----------------------------------------------------------------

    wire p0;
    wire p1;
    wire p2;
    wire p3;

    // Parity equations derived from polynomial division of d(x)*x^4 by g(x)
    assign p0 = d[0]  ^ d[3]  ^ d[4]  ^ d[6]  ^ d[8]  ^ d[9]  ^ d[10];
    assign p1 = d[0]  ^ d[1]  ^ d[3]  ^ d[5]  ^ d[6]  ^ d[7]  ^ d[8];
    assign p2 = d[1]  ^ d[2]  ^ d[4]  ^ d[6]  ^ d[7]  ^ d[8]  ^ d[9];
    assign p3 = d[2]  ^ d[3]  ^ d[5]  ^ d[7]  ^ d[8]  ^ d[9]  ^ d[10];

    // Systematic codeword output
    assign c[14:4] = d[10:0];
    assign c[3]    = p3;
    assign c[2]    = p2;
    assign c[1]    = p1;
    assign c[0]    = p0;

endmodule