// rs_encoder_15_11
// (15,11) systematic binary cyclic encoder
//
// Input : d[10:0]  -> 11-bit message
// Output: c[14:0]  -> 15-bit codeword {data, parity}
//
// This is a binary cyclic (15,11) encoder with 4 parity bits.
// The generator polynomial is:
//
//   g(x) = x^4 + x + 1
//
// The codeword is systematic:
//   c(x) = d(x) * x^4 + remainder
//   c    = {d, parity}
//
// Note:
// The original implementation used a different generator polynomial,
// which caused functional mismatches in simulation.

module rs_encoder_15_11 (
    input  [10:0] d,
    output [14:0] c
);

    // Parity bits (remainder of d(x)*x^4 divided by g(x) over GF(2))
    wire p3, p2, p1, p0;

    assign p3 = d[10] ^ d[9]  ^ d[8]  ^ d[7] ^ d[5] ^ d[3] ^ d[2];
    assign p2 = d[9]  ^ d[8]  ^ d[7]  ^ d[6] ^ d[4] ^ d[2] ^ d[1];
    assign p1 = d[8]  ^ d[7]  ^ d[6]  ^ d[5] ^ d[3] ^ d[1] ^ d[0];
    assign p0 = d[10] ^ d[9]  ^ d[8]  ^ d[6] ^ d[4] ^ d[3] ^ d[0];

    // Systematic codeword: message followed by 4-bit parity
    assign c = {d, p3, p2, p1, p0};

endmodule