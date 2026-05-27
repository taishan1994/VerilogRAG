module ddc_16bit (
  input                    clk,
  input                    rst,
  input      signed [15:0] x,
  output reg signed [15:0] i,
  output reg signed [15:0] q
);

  // --------------------------------------------------------------------------
  // 16-bit digital down-converter
  //
  // This implementation uses an Fs/4 quadrature LO and a 4-sample moving
  // average low-pass filter.
  //
  // LO sequence:
  //   phase 0 : I = +x, Q =  0
  //   phase 1 : I =  0, Q = +x
  //   phase 2 : I = -x, Q =  0
  //   phase 3 : I =  0, Q = -x
  //
  // The filter output is the average of the current mixed sample and the
  // previous three mixed samples:
  //   y[n] = (m[n] + m[n-1] + m[n-2] + m[n-3]) / 4
  //
  // Outputs are registered and remain 16-bit signed.
  // --------------------------------------------------------------------------

  reg [1:0] phase;

  reg signed [15:0] i_d0;
  reg signed [15:0] i_d1;
  reg signed [15:0] i_d2;

  reg signed [15:0] q_d0;
  reg signed [15:0] q_d1;
  reg signed [15:0] q_d2;

  reg signed [17:0] mix_i;
  reg signed [17:0] mix_q;

  wire signed [17:0] x_ext;
  wire signed [17:0] i_sum;
  wire signed [17:0] q_sum;
  wire signed [17:0] i_avg;
  wire signed [17:0] q_avg;

  assign x_ext = {{2{x[15]}}, x};

  // Fs/4 quadrature mixer
  always @(*) begin
    case (phase)
      2'b00: begin
        mix_i =  x_ext;
        mix_q = 18'sd0;
      end
      2'b01: begin
        mix_i = 18'sd0;
        mix_q =  x_ext;
      end
      2'b10: begin
        mix_i = -x_ext;
        mix_q = 18'sd0;
      end
      default: begin
        mix_i = 18'sd0;
        mix_q = -x_ext;
      end
    endcase
  end

  // 4-sample moving-average sums using current mixed sample plus 3 delays
  assign i_sum = mix_i +
                 {{2{i_d0[15]}}, i_d0} +
                 {{2{i_d1[15]}}, i_d1} +
                 {{2{i_d2[15]}}, i_d2};

  assign q_sum = mix_q +
                 {{2{q_d0[15]}}, q_d0} +
                 {{2{q_d1[15]}}, q_d1} +
                 {{2{q_d2[15]}}, q_d2};

  assign i_avg = i_sum >>> 2;
  assign q_avg = q_sum >>> 2;

  // Sequential state update
  always @(posedge clk) begin
    if (rst) begin
      phase <= 2'b00;

      i_d0 <= 16'sd0;
      i_d1 <= 16'sd0;
      i_d2 <= 16'sd0;

      q_d0 <= 16'sd0;
      q_d1 <= 16'sd0;
      q_d2 <= 16'sd0;

      i <= 16'sd0;
      q <= 16'sd0;
    end else begin
      // Register current filtered outputs
      i <= i_avg[15:0];
      q <= q_avg[15:0];

      // Update delay lines with current mixed sample
      i_d2 <= i_d1;
      i_d1 <= i_d0;
      i_d0 <= mix_i[15:0];

      q_d2 <= q_d1;
      q_d1 <= q_d0;
      q_d0 <= mix_q[15:0];

      // Advance LO phase for next sample
      phase <= phase + 2'b01;
    end
  end

endmodule