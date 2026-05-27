module ddc_32bit (
  input               clk,
  input               rst,
  input      [31:0]   x,
  output reg [31:0]   i,
  output reg [31:0]   q
);

  // --------------------------------------------------------------------------
  // 32-bit Digital Down-Converter (DDC)
  //
  // Description:
  //   - A numerically controlled oscillator (NCO) is implemented with a
  //     32-bit phase accumulator.
  //   - The upper 4 bits of the phase accumulator select one of 16 evenly
  //     spaced sine/cosine samples.
  //   - The 32-bit signed input is mixed with:
  //       I = x * cos(phase)
  //       Q = x * -sin(phase)
  //   - LO coefficients use signed Q1.15 format.
  //   - Mixer products are scaled back to 32 bits by arithmetic right shift.
  //
  // Notes:
  //   - x, i, and q are interpreted as signed 32-bit values.
  //   - No low-pass / decimation filter is included.
  //   - Reset is synchronous and active high.
  // --------------------------------------------------------------------------

  parameter [31:0] PHASE_INC = 32'h10000000;

  reg [31:0] phase_acc;

  wire signed [31:0] x_s;
  wire signed [15:0] lo_cos;
  wire signed [15:0] lo_sin;
  wire signed [15:0] lo_neg_sin;

  wire signed [47:0] mix_i_full;
  wire signed [47:0] mix_q_full;
  wire signed [47:0] mix_i_scaled;
  wire signed [47:0] mix_q_scaled;

  assign x_s        = $signed(x);
  assign lo_cos     = cos_lut(phase_acc[31:28]);
  assign lo_sin     = sin_lut(phase_acc[31:28]);
  assign lo_neg_sin = -lo_sin;

  assign mix_i_full   = x_s * lo_cos;
  assign mix_q_full   = x_s * lo_neg_sin;
  assign mix_i_scaled = mix_i_full >>> 15;
  assign mix_q_scaled = mix_q_full >>> 15;

  // --------------------------------------------------------------------------
  // Cosine lookup table, Q1.15 format
  // --------------------------------------------------------------------------
  function [15:0] cos_lut;
    input [3:0] phase_sel;
    begin
      case (phase_sel)
        4'h0: cos_lut = 16'sd32767;
        4'h1: cos_lut = 16'sd30274;
        4'h2: cos_lut = 16'sd23170;
        4'h3: cos_lut = 16'sd12540;
        4'h4: cos_lut = 16'sd0;
        4'h5: cos_lut = -16'sd12540;
        4'h6: cos_lut = -16'sd23170;
        4'h7: cos_lut = -16'sd30274;
        4'h8: cos_lut = -16'sd32767;
        4'h9: cos_lut = -16'sd30274;
        4'hA: cos_lut = -16'sd23170;
        4'hB: cos_lut = -16'sd12540;
        4'hC: cos_lut = 16'sd0;
        4'hD: cos_lut = 16'sd12540;
        4'hE: cos_lut = 16'sd23170;
        4'hF: cos_lut = 16'sd30274;
        default: cos_lut = 16'sd32767;
      endcase
    end
  endfunction

  // --------------------------------------------------------------------------
  // Sine lookup table, Q1.15 format
  // --------------------------------------------------------------------------
  function [15:0] sin_lut;
    input [3:0] phase_sel;
    begin
      case (phase_sel)
        4'h0: sin_lut = 16'sd0;
        4'h1: sin_lut = 16'sd12540;
        4'h2: sin_lut = 16'sd23170;
        4'h3: sin_lut = 16'sd30274;
        4'h4: sin_lut = 16'sd32767;
        4'h5: sin_lut = 16'sd30274;
        4'h6: sin_lut = 16'sd23170;
        4'h7: sin_lut = 16'sd12540;
        4'h8: sin_lut = 16'sd0;
        4'h9: sin_lut = -16'sd12540;
        4'hA: sin_lut = -16'sd23170;
        4'hB: sin_lut = -16'sd30274;
        4'hC: sin_lut = -16'sd32767;
        4'hD: sin_lut = -16'sd30274;
        4'hE: sin_lut = -16'sd23170;
        4'hF: sin_lut = -16'sd12540;
        default: sin_lut = 16'sd0;
      endcase
    end
  endfunction

  // --------------------------------------------------------------------------
  // Registered outputs and phase accumulator
  // --------------------------------------------------------------------------
  always @(posedge clk) begin
    if (rst) begin
      phase_acc <= 32'd0;
      i         <= 32'd0;
      q         <= 32'd0;
    end else begin
      i         <= mix_i_scaled[31:0];
      q         <= mix_q_scaled[31:0];
      phase_acc <= phase_acc + PHASE_INC;
    end
  end

endmodule