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
  // Architecture:
  //   1) Fs/4 quadrature mixer
  //   2) 4-sample moving-average low-pass filter
  //   3) Registered 16-bit I/Q outputs
  //
  // Mixer sequence for exp(-j*pi*n/2):
  //   phase 0 : +1      -> I = +x, Q =  0
  //   phase 1 : -j      -> I =  0, Q = -x
  //   phase 2 : -1      -> I = -x, Q =  0
  //   phase 3 : +j      -> I =  0, Q = +x
  //
  // The moving-average filter is:
  //   y[n] = (m[n] + m[n-1] + m[n-2] + m[n-3]) / 4
  //
  // Notes:
  // - Internal mixed data and filter delay lines are kept at 18 bits to avoid
  //   truncation before filtering.
  // - Outputs are saturated to signed 16-bit range.
  // --------------------------------------------------------------------------

  reg [1:0] phase;

  reg signed [17:0] i_d0;
  reg signed [17:0] i_d1;
  reg signed [17:0] i_d2;

  reg signed [17:0] q_d0;
  reg signed [17:0] q_d1;
  reg signed [17:0] q_d2;

  reg signed [17:0] mix_i;
  reg signed [17:0] mix_q;

  wire signed [17:0] x_ext;
  wire signed [19:0] i_sum;
  wire signed [19:0] q_sum;
  wire signed [19:0] i_avg;
  wire signed [19:0] q_avg;

  assign x_ext = {{2{x[15]}}, x};

  // Fs/4 quadrature mixer.
  // Q sign is chosen for down-conversion by exp(-j*pi*n/2).
  always @(*) begin
    case (phase)
      2'b00: begin
        mix_i =  x_ext;
        mix_q = 18'sd0;
      end
      2'b01: begin
        mix_i = 18'sd0;
        mix_q = -x_ext;
      end
      2'b10: begin
        mix_i = -x_ext;
        mix_q = 18'sd0;
      end
      default: begin
        mix_i = 18'sd0;
        mix_q =  x_ext;
      end
    endcase
  end

  // 4-sample moving-average filter sums.
  assign i_sum = {{2{mix_i[17]}}, mix_i} +
                 {{2{i_d0[17]}}, i_d0} +
                 {{2{i_d1[17]}}, i_d1} +
                 {{2{i_d2[17]}}, i_d2};

  assign q_sum = {{2{mix_q[17]}}, mix_q} +
                 {{2{q_d0[17]}}, q_d0} +
                 {{2{q_d1[17]}}, q_d1} +
                 {{2{q_d2[17]}}, q_d2};

  assign i_avg = i_sum >>> 2;
  assign q_avg = q_sum >>> 2;

  // Saturate 20-bit filtered value to signed 16-bit output.
  function [15:0] sat16;
    input signed [19:0] din;
    begin
      if (din > 20'sd32767)
        sat16 = 16'sh7fff;
      else if (din < -20'sd32768)
        sat16 = 16'sh8000;
      else
        sat16 = din[15:0];
    end
  endfunction

  // Sequential state update.
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      phase <= 2'b00;

      i_d0 <= 18'sd0;
      i_d1 <= 18'sd0;
      i_d2 <= 18'sd0;

      q_d0 <= 18'sd0;
      q_d1 <= 18'sd0;
      q_d2 <= 18'sd0;

      i <= 16'sd0;
      q <= 16'sd0;
    end else begin
      // Register filtered outputs.
      i <= sat16(i_avg);
      q <= sat16(q_avg);

      // Update filter delay lines with current mixed samples.
      i_d2 <= i_d1;
      i_d1 <= i_d0;
      i_d0 <= mix_i;

      q_d2 <= q_d1;
      q_d1 <= q_d0;
      q_d0 <= mix_q;

      // Advance quadrature LO phase.
      phase <= phase + 2'b01;
    end
  end

endmodule