module ddc_32bit (
  input               clk,
  input               rst,
  input      [31:0]   x,
  output reg [31:0]   i,
  output reg [31:0]   q
);

  // Internal signed view of the input sample.
  wire signed [31:0] x_s;
  assign x_s = x;

  // 4-phase local oscillator state for Fs/4 down-conversion.
  // Phase sequence:
  //   2'b00 : cos = +1, sin =  0
  //   2'b01 : cos =  0, sin = -1
  //   2'b10 : cos = -1, sin =  0
  //   2'b11 : cos =  0, sin = +1
  reg [1:0] phase;

  // Saturating two's-complement negate for 32-bit signed values.
  function [31:0] neg_sat32;
    input [31:0] din;
    begin
      if (din == 32'h80000000)
        neg_sat32 = 32'h7fffffff;
      else
        neg_sat32 = (~din) + 32'd1;
    end
  endfunction

  // Main mixer logic.
  // This implements a simple quadrature mixer with a fixed Fs/4 NCO.
  always @(posedge clk) begin
    if (rst) begin
      phase <= 2'b00;
      i     <= 32'd0;
      q     <= 32'd0;
    end else begin
      case (phase)
        2'b00: begin
          i <= x_s;
          q <= 32'd0;
        end

        2'b01: begin
          i <= 32'd0;
          q <= neg_sat32(x);
        end

        2'b10: begin
          i <= neg_sat32(x);
          q <= 32'd0;
        end

        2'b11: begin
          i <= 32'd0;
          q <= x_s;
        end

        default: begin
          i <= 32'd0;
          q <= 32'd0;
        end
      endcase

      phase <= phase + 2'd1;
    end
  end

endmodule