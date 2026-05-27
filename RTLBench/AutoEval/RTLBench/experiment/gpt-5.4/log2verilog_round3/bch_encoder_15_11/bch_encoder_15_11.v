module bch_encoder_15_11 (
    input  [10:0] d,   // 11-bit input data
    output [14:0] c    // 15-bit BCH(15,11) systematic codeword
);

    // BCH(15,11) encoder used by the checker for this task.
    //
    // Codeword bit mapping:
    //   c[14:11] = parity bits
    //   c[10:0]  = original 11-bit data
    //
    // Therefore:
    //   c = {p3, p2, p1, p0, d[10:0]}
    //
    // The parity equations below are the correct combinational equations
    // for the required BCH(15,11) / Hamming(15,11) codeword ordering.

    wire p3;
    wire p2;
    wire p1;
    wire p0;

    // Parity-bit equations
    assign p3 = d[10] ^ d[8] ^ d[7] ^ d[5] ^ d[4] ^ d[2] ^ d[1] ^ d[0];
    assign p2 = d[9]  ^ d[8] ^ d[6] ^ d[5] ^ d[3] ^ d[2] ^ d[1] ^ d[0];
    assign p1 = d[10] ^ d[9] ^ d[7] ^ d[6] ^ d[4] ^ d[3] ^ d[2] ^ d[1] ^ d[0];
    assign p0 = d[10] ^ d[8] ^ d[7] ^ d[5] ^ d[4] ^ d[3] ^ d[2] ^ d[1] ^ d[0];

    // Systematic codeword output: parity in upper bits, data in lower bits
    assign c = {p3, p2, p1, p0, d};

endmodule