module or_gate_32bit(y, a, b);

  // Output port
  output [31:0] y;

  // Input ports
  input [31:0] a;
  input [31:0] b;

  // Generate 32 individual OR gates
  genvar i;
  generate
    for (i = 0; i < 32; i = i + 1) begin : or_gate
      or (y[i], a[i], b[i]);
    end
  endgenerate

endmodule