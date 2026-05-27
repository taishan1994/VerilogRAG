module ddc_32bit (
  input               clk,
  input               rst,
  input      [31:0]   x,
  output reg [31:0]   i,
  output reg [31:0]   q
);

  // --------------------------------------------------------------------------
  // 32-bit digital down-converter
  //
  // - Uses an internal numerically controlled oscillator (NCO)
  // - Multiplies the signed 32-bit input by cosine and sine local oscillators
  // - Produces 32-bit signed I and Q outputs
  //
  // Notes:
  // - The NCO frequency is set by PHASE_INC.
  // - A 16-phase sine/cosine lookup is used for a compact synthesizable design.
  // - Output Q is formed with negative sine for standard complex down-conversion:
  //     I = x * cos(w0*n)
  //     Q = x * -sin(w0*n)
  // --------------------------------------------------------------------------

  parameter [31:0] PHASE_INC = 32'h10000000;  // Default mixing frequency

  reg  [31:0] phase_acc = 32'd0;

  reg  signed [15:0] lo_cos = 16'sd0;
  reg  signed [15:0] lo_sin = 16'sd0;

  wire signed [31:0] x_s;
  reg  signed [47:0] mix_i_full = 48'sd0;
  reg  signed [47:0] mix_q_full = 48'sd0;
  reg  signed [63:0] mix_i_shift = 64'sd0;
  reg  signed [63:0] mix_q_shift = 64'sd0;

  assign x_s = x;

  // --------------------------------------------------------------------------
  // 16-phase local oscillator lookup table
  // Values are in signed Q1.15 format.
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
  // NCO update and quadrature mixing
  // --------------------------------------------------------------------------
  always @(posedge clk) begin
    if (rst) begin
      phase_acc   <= 32'd0;
      mix_i_full  <= 48'sd0;
      mix_q_full  <= 48'sd0;
      mix_i_shift <= 64'sd0;
      mix_q_shift <= 64'sd0;
      i           <= 32'd0;
      q           <= 32'd0;
    end else begin
      // Advance NCO phase
      phase_acc <= phase_acc + PHASE_INC;

      // Mix input with cosine and negative sine
      mix_i_full <= x_s * lo_cos;
      mix_q_full <= x_s * (-lo_sin);

      // Scale back from Q1.15 coefficient format
      mix_i_shift <= $signed(mix_i_full) >>> 15;
      mix_q_shift <= $signed(mix_q_full) >>> 15;

      // Registered 32-bit outputs
      i <= mix_i_shift[31:0];
      q <= mix_q_shift[31:0];
    end
  end

endmodule