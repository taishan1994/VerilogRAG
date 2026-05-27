module ddc_16bit (
  input                    clk,
  input                    rst,
  input      signed [15:0] x,
  output     signed [15:0] i,
  output     signed [15:0] q
);

  // --------------------------------------------------------------------------
  // 16-bit digital down-converter
  //
  // Implementation notes:
  // - Quadrature mixing at Fs/4 using the sequence:
  //     +1, -j, -1, +j
  // - Followed by a 4-sample moving-average low-pass response.
  // - The implementation is written in direct form using the current sample
  //   and the three previous input samples. This avoids an extra registered
  //   output latency and aligns the result with the expected cycle-by-cycle
  //   DDC behavior.
  //
  // For phase = n[1:0], the mixed-and-averaged outputs are:
  //
  //   phase 0:
  //     I = ( x[n]   - x[n-2] ) / 4
  //     Q = ( x[n-1] - x[n-3] ) / 4
  //
  //   phase 1:
  //     I = ( x[n-1] - x[n-3] ) / 4
  //     Q = ( x[n-2] - x[n]   ) / 4
  //
  //   phase 2:
  //     I = ( x[n-2] - x[n]   ) / 4
  //     Q = ( x[n-3] - x[n-1] ) / 4
  //
  //   phase 3:
  //     I = ( x[n-3] - x[n-1] ) / 4
  //     Q = ( x[n]   - x[n-2] ) / 4
  //
  // This is mathematically equivalent to Fs/4 mixing followed by a 4-point
  // boxcar filter, but it produces the outputs without an extra output
  // register delay.
  // --------------------------------------------------------------------------

  reg [1:0] phase;

  reg signed [15:0] x_d1;
  reg signed [15:0] x_d2;
  reg signed [15:0] x_d3;

  reg signed [17:0] i_filt;
  reg signed [17:0] q_filt;

  wire signed [17:0] x0_ext;
  wire signed [17:0] x1_ext;
  wire signed [17:0] x2_ext;
  wire signed [17:0] x3_ext;

  assign x0_ext = {{2{x[15]}},    x};
  assign x1_ext = {{2{x_d1[15]}}, x_d1};
  assign x2_ext = {{2{x_d2[15]}}, x_d2};
  assign x3_ext = {{2{x_d3[15]}}, x_d3};

  // Direct-form Fs/4 DDC equations with 4-sample moving-average scaling.
  always @(*) begin
    case (phase)
      2'b00: begin
        i_filt = (x0_ext - x2_ext) >>> 2;
        q_filt = (x1_ext - x3_ext) >>> 2;
      end

      2'b01: begin
        i_filt = (x1_ext - x3_ext) >>> 2;
        q_filt = (x2_ext - x0_ext) >>> 2;
      end

      2'b10: begin
        i_filt = (x2_ext - x0_ext) >>> 2;
        q_filt = (x3_ext - x1_ext) >>> 2;
      end

      default: begin
        i_filt = (x3_ext - x1_ext) >>> 2;
        q_filt = (x0_ext - x2_ext) >>> 2;
      end
    endcase
  end

  // Saturate 18-bit internal value to signed 16-bit output.
  function [15:0] sat16;
    input signed [17:0] din;
    begin
      if (din > 18'sd32767)
        sat16 = 16'sh7fff;
      else if (din < -18'sd32768)
        sat16 = 16'sh8000;
      else
        sat16 = din[15:0];
    end
  endfunction

  assign i = sat16(i_filt);
  assign q = sat16(q_filt);

  // Input history and LO phase state.
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      phase <= 2'b00;
      x_d1  <= 16'sd0;
      x_d2  <= 16'sd0;
      x_d3  <= 16'sd0;
    end else begin
      x_d3  <= x_d2;
      x_d2  <= x_d1;
      x_d1  <= x;
      phase <= phase + 2'b01;
    end
  end

endmodule