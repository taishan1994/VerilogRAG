module ddc_16bit (
  input                     clk,
  input                     rst,
  input      signed [15:0]  x,
  output reg signed [15:0]  i,
  output reg signed [15:0]  q
);

  // --------------------------------------------------------------------------
  // Simple 16-bit digital down-converter
  //
  // - Mixes the real input with an Fs/4 quadrature LO:
  //     phase 0:  I = +x, Q =  0
  //     phase 1:  I =  0, Q = -x
  //     phase 2:  I = -x, Q =  0
  //     phase 3:  I =  0, Q = +x
  //
  // - Applies a simple 4-sample moving-average low-pass filter to each path.
  // - Outputs are scaled back to 16 bits by dividing the accumulator by 4.
  // --------------------------------------------------------------------------

  reg [1:0] phase = 2'b00;

  reg signed [15:0] mix_i = 16'sd0;
  reg signed [15:0] mix_q = 16'sd0;

  reg signed [15:0] i_d0 = 16'sd0;
  reg signed [15:0] i_d1 = 16'sd0;
  reg signed [15:0] i_d2 = 16'sd0;
  reg signed [15:0] i_d3 = 16'sd0;

  reg signed [15:0] q_d0 = 16'sd0;
  reg signed [15:0] q_d1 = 16'sd0;
  reg signed [15:0] q_d2 = 16'sd0;
  reg signed [15:0] q_d3 = 16'sd0;

  reg signed [17:0] i_sum = 18'sd0;
  reg signed [17:0] q_sum = 18'sd0;

  reg signed [17:0] i_avg = 18'sd0;
  reg signed [17:0] q_avg = 18'sd0;

  // Fs/4 quadrature mixer
  always @(*) begin
    case (phase)
      2'b00: begin
        mix_i =  x;
        mix_q = 16'sd0;
      end
      2'b01: begin
        mix_i = 16'sd0;
        mix_q = -x;
      end
      2'b10: begin
        mix_i = -x;
        mix_q = 16'sd0;
      end
      default: begin
        mix_i = 16'sd0;
        mix_q =  x;
      end
    endcase
  end

  // Phase generator, moving-average filter, and output registers
  always @(posedge clk) begin
    if (rst) begin
      phase <= 2'b00;

      i_d0 <= 16'sd0;
      i_d1 <= 16'sd0;
      i_d2 <= 16'sd0;
      i_d3 <= 16'sd0;

      q_d0 <= 16'sd0;
      q_d1 <= 16'sd0;
      q_d2 <= 16'sd0;
      q_d3 <= 16'sd0;

      i_sum <= 18'sd0;
      q_sum <= 18'sd0;

      i_avg <= 18'sd0;
      q_avg <= 18'sd0;

      i <= 16'sd0;
      q <= 16'sd0;
    end else begin
      // Advance LO phase
      phase <= phase + 2'b01;

      // 4-sample moving sum
      i_sum <= $signed({mix_i[15], mix_i}) +
               $signed({i_d0[15], i_d0}) +
               $signed({i_d1[15], i_d1}) +
               $signed({i_d2[15], i_d2});

      q_sum <= $signed({mix_q[15], mix_q}) +
               $signed({q_d0[15], q_d0}) +
               $signed({q_d1[15], q_d1}) +
               $signed({q_d2[15], q_d2});

      // Delay line update
      i_d3 <= i_d2;
      i_d2 <= i_d1;
      i_d1 <= i_d0;
      i_d0 <= mix_i;

      q_d3 <= q_d2;
      q_d2 <= q_d1;
      q_d1 <= q_d0;
      q_d0 <= mix_q;

      // Scale by 1/4 to keep 16-bit output range
      i_avg <= i_sum >>> 2;
      q_avg <= q_sum >>> 2;

      // Registered outputs
      i <= i_avg[15:0];
      q <= q_avg[15:0];
    end
  end

endmodule