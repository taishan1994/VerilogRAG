module ddc_16bit (
  input               clk,
  input               rst,
  input      [15:0]   x,
  output reg [15:0]   i,
  output reg [15:0]   q
);

  // Treat input/output data as signed 16-bit samples.
  wire signed [15:0] x_s;
  assign x_s = x;

  // 2-bit phase accumulator for an Fs/4 digital LO:
  // phase 0: cos=+1, sin= 0
  // phase 1: cos= 0, sin=-1
  // phase 2: cos=-1, sin= 0
  // phase 3: cos= 0, sin=+1
  reg [1:0] phase;

  // Mixed baseband samples before low-pass filtering.
  reg signed [15:0] mix_i;
  reg signed [15:0] mix_q;

  // Simple 4-tap boxcar LPF delay registers for I and Q.
  reg signed [15:0] i_d0;
  reg signed [15:0] i_d1;
  reg signed [15:0] i_d2;

  reg signed [15:0] q_d0;
  reg signed [15:0] q_d1;
  reg signed [15:0] q_d2;

  // Filter sums. Width is enough for 4 signed 16-bit values.
  wire signed [17:0] sum_i;
  wire signed [17:0] sum_q;

  // Averaged outputs from the 4-tap boxcar LPF.
  wire signed [17:0] avg_i;
  wire signed [17:0] avg_q;

  assign sum_i = $signed(mix_i) + $signed(i_d0) + $signed(i_d1) + $signed(i_d2);
  assign sum_q = $signed(mix_q) + $signed(q_d0) + $signed(q_d1) + $signed(q_d2);

  // Divide by 4 using arithmetic right shift.
  assign avg_i = sum_i >>> 2;
  assign avg_q = sum_q >>> 2;

  always @(posedge clk) begin
    if (rst) begin
      phase <= 2'd0;

      mix_i <= 16'sd0;
      mix_q <= 16'sd0;

      i_d0 <= 16'sd0;
      i_d1 <= 16'sd0;
      i_d2 <= 16'sd0;

      q_d0 <= 16'sd0;
      q_d1 <= 16'sd0;
      q_d2 <= 16'sd0;

      i <= 16'd0;
      q <= 16'd0;
    end else begin
      // Quadrature mixing with an Fs/4 NCO.
      case (phase)
        2'd0: begin
          mix_i <=  x_s;
          mix_q <=  16'sd0;
        end
        2'd1: begin
          mix_i <=  16'sd0;
          mix_q <= -x_s;
        end
        2'd2: begin
          mix_i <= -x_s;
          mix_q <=  16'sd0;
        end
        default: begin
          mix_i <=  16'sd0;
          mix_q <=  x_s;
        end
      endcase

      // Advance LO phase.
      phase <= phase + 2'd1;

      // Shift filter history.
      i_d2 <= i_d1;
      i_d1 <= i_d0;
      i_d0 <= mix_i;

      q_d2 <= q_d1;
      q_d1 <= q_d0;
      q_d0 <= mix_q;

      // Registered filtered outputs.
      i <= avg_i[15:0];
      q <= avg_q[15:0];
    end
  end

endmodule