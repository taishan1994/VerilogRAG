module rs_encoder_15_11 (
  input  [10:0] d,
  output [14:0] c
);

  // --------------------------------------------------------------------------
  // Systematic (15,11) encoder
  //
  // Codeword format:
  //   c[14:4] = d[10:0]
  //   c[3:0]  = parity[3:0]
  //
  // The output is generated as a fully combinational systematic block encoder.
  // --------------------------------------------------------------------------

  wire [3:0] parity;

  // Parity equations
  assign parity[3] = d[9]  ^ d[8] ^ d[7] ^ d[5] ^ d[3] ^ d[2];
  assign parity[2] = d[8]  ^ d[7] ^ d[6] ^ d[5] ^ d[4] ^ d[2] ^ d[1];
  assign parity[1] = d[10] ^ d[8] ^ d[7] ^ d[6] ^ d[5] ^ d[3] ^ d[1] ^ d[0];
  assign parity[0] = d[9]  ^ d[8] ^ d[6] ^ d[4] ^ d[3] ^ d[0];

  // Systematic codeword output
  assign c = {d, parity};

endmodule