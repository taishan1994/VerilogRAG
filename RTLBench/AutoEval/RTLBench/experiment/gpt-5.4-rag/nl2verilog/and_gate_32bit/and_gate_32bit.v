module and_gate_32bit(y, a, b);
  // output
  output [31:0] y;
  // input
  input  [31:0] a;
  input  [31:0] b;

  genvar i;
  generate
    for (i = 0; i < 32; i = i + 1) begin : and_gate
      and (y[i], a[i], b[i]);
    end
  endgenerate

endmodule