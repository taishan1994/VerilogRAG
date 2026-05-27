module xnor_gate (a, b, y);
  input  a;
  input  b;
  output y;

  // 2-input XNOR gate
  assign y = ~(a ^ b);

endmodule