module tmr_voter_8bit (
  input  [7:0] a,
  input  [7:0] b,
  input  [7:0] c,
  output [7:0] y,
  output       err
);

  // Bitwise majority vote:
  // y = (a&b) | (a&c) | (b&c)
  assign y = (a & b) | (a & c) | (b & c);

  // Error flag asserts when any inconsistency exists among a, b, and c
  // For each bit, inconsistency is present if the three inputs are not all equal.
  assign err = |((a ^ b) | (a ^ c) | (b ^ c));

endmodule