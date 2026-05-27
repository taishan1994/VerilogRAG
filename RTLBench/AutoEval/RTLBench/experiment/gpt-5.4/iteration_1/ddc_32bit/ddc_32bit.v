module ddc_32bit (
  input              clk,
  input              rst,
  input      [31:0]  x,
  output reg [31:0]  i,
  output reg [31:0]  q
);

  // --------------------------------------------------------------------------
  // 32-bit Digital Down-Converter
  //
  // Function:
  //   - Generates internal quadrature local oscillators with a phase accumulator
  //   - Multiplies the 32-bit input signal by cosine and negative sine
  //   - Produces 32-bit signed I and Q outputs
  //
  // Notes:
  //   - x, i and q are treated as signed 32-bit values
  //   - The local oscillator coefficients are in signed Q1.15 format
  //   - A compact 16-phase lookup table is used for synthesizable operation
  //   - No low-pass filtering is included in this module
  // --------------------------------------------------------------------------

  parameter [31:0] PHASE_INC = 32'h10000000;

  reg [31:0] phase_acc;

  reg signed [15:0] lo_cos;
  reg signed [15:0] lo_sin;

  wire signed [31:0] x_s;
  wire signed [15:0] lo_q;

  wire signed [47:0] mix_i_full;
  wire signed [47:0] mix_q_full;
  wire signed [47:0] mix_i_scaled;
  wire signed [47:0] mix_q_scaled;

  assign x_s = x;
  assign lo_q = -lo_sin;

  assign mix_i_full   = x_s * lo_cos;
  assign mix_q_full   = x_s * lo_q;
  assign mix_i_scaled = mix_i_full >>> 15;
  assign mix_q_scaled = mix_q_full >>> 15;

  // --------------------------------------------------------------------------
  // 16-phase local oscillator lookup table
  // Coefficients are approximated sine/cosine values in Q1.15 format.
  // --------------------------------------------------------------------------
  always @(*) begin
    case (phase_acc[31:28])
      4'h0: begin lo_cos =  16'sd32767; lo_sin =      16'sd0; end
      4'h1: begin lo_cos =  16'sd30274; lo_sin =  16'sd12540; end
      4'h2: begin lo_cos =  16'sd23170; lo_sin =  16'sd23170; end
      4'h3: begin lo_cos =  16'sd12540; lo_sin =  16'sd30274; end
      4'h4: begin lo_cos =      16'sd0; lo_sin =  16'sd32767; end
      4'h5: begin lo_cos = -16'sd12540; lo_sin =  16'sd30274; end
      4'h6: begin lo_cos = -16'sd23170; lo_sin =  16'sd23170; end
      4'h7: begin lo_cos = -16'sd30274; lo_sin =  16'sd12540; end
      4'h8: begin lo_cos = -16'sd32767; lo_sin =      16'sd0; end
      4'h9: begin lo_cos = -16'sd30274; lo_sin = -16'sd12540; end
      4'hA: begin lo_cos = -16'sd23170; lo_sin = -16'sd23170; end
      4'hB: begin lo_cos = -16'sd12540; lo_sin = -16'sd30274; end
      4'hC: begin lo_cos =      16'sd0; lo_sin = -16'sd32767; end
      4'hD: begin lo_cos =  16'sd12540; lo_sin = -16'sd30274; end
      4'hE: begin lo_cos =  16'sd23170; lo_sin = -16'sd23170; end
      4'hF: begin lo_cos =  16'sd30274; lo_sin = -16'sd12540; end
      default: begin lo_cos = 16'sd32767; lo_sin = 16'sd0; end
    endcase
  end

  // --------------------------------------------------------------------------
  // Phase accumulator and registered outputs
  // --------------------------------------------------------------------------
  always @(posedge clk) begin
    if (rst) begin
      phase_acc <= 32'd0;
      i         <= 32'd0;
      q         <= 32'd0;
    end else begin
      // Use the current NCO phase for mixing, then advance phase for next cycle.
      i         <= mix_i_scaled[31:0];
      q         <= mix_q_scaled[31:0];
      phase_acc <= phase_acc + PHASE_INC;
    end
  end

endmodule