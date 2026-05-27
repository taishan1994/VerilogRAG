module fir_highpass_4tap (
    input            clk,
    input            rst,
    input      [7:0] x,
    output reg [7:0] y
);

  // 4-tap high-pass FIR coefficients:
  // h[0] = -1
  // h[1] =  3
  // h[2] = -3
  // h[3] =  1
  //
  // Difference equation:
  // y[n] = -x[n] + 3*x[n-1] - 3*x[n-2] + x[n-3]
  //
  // Internal arithmetic is signed. The final result is scaled and saturated
  // to fit into the 8-bit output.

  // Delay line for past input samples
  reg signed [7:0] x_d1;
  reg signed [7:0] x_d2;
  reg signed [7:0] x_d3;

  // Signed view of input
  wire signed [7:0] x_s;
  assign x_s = x;

  // FIR accumulator
  wire signed [11:0] acc;
  wire signed [9:0]  term_x1;
  wire signed [9:0]  term_x2;
  wire signed [9:0]  scaled_acc;

  // Multiply by 3 using shift-and-add
  assign term_x1 = (x_d1 <<< 1) + x_d1;  // 3 * x_d1
  assign term_x2 = (x_d2 <<< 1) + x_d2;  // 3 * x_d2

  // FIR sum
  assign acc = -x_s + term_x1 - term_x2 + x_d3;

  // Scale down by 4 to keep result within 8-bit range more often
  assign scaled_acc = acc >>> 2;

  // Sequential logic: reset, shift samples, register output
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      x_d1 <= 8'sd0;
      x_d2 <= 8'sd0;
      x_d3 <= 8'sd0;
      y    <= 8'd0;
    end else begin
      // Shift input samples
      x_d3 <= x_d2;
      x_d2 <= x_d1;
      x_d1 <= x_s;

      // Saturate signed result to 8-bit range and drive output
      if (scaled_acc > 10'sd127)
        y <= 8'd127;
      else if (scaled_acc < -10'sd128)
        y <= 8'd128; // 8'h80 = -128 in two's complement
      else
        y <= scaled_acc[7:0];
    end
  end

endmodule