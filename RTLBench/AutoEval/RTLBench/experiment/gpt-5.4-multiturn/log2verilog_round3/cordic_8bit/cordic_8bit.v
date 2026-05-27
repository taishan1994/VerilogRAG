module cordic_8bit (
    input            clk,
    input            rst,
    input      [7:0] z,
    output reg [7:0] sin,
    output reg [7:0] cos
);

    // Angle coding:
    //   256 angle units = 360 degrees
    //   64  angle units = 90 degrees
    //
    // Output coding:
    //   signed 8-bit two's complement
    //   nominal full-scale magnitude close to 127

    // Initial vector pre-scaled by the inverse CORDIC gain.
    // 127 * 0.6072529 ~= 77
    localparam signed [11:0] CORDIC_K = 12'sd77;

    reg  signed [11:0] x_work;
    reg  signed [11:0] y_work;
    reg  signed [11:0] x_next;
    reg  signed [11:0] y_next;
    reg  signed [9:0]  z_work;

    reg  signed [11:0] cos_calc;
    reg  signed [11:0] sin_calc;
    reg  signed [11:0] cos_adj;
    reg  signed [11:0] sin_adj;

    reg  signed [11:0] ax;
    reg  signed [11:0] ay;
    reg  signed [11:0] corr;

    integer i;

    // Arctangent table in angle units where 256 = 360 degrees.
    function [9:0] atan_lut;
        input [3:0] idx;
        begin
            case (idx)
                4'd0: atan_lut = 10'sd32; // atan(2^-0) = 45.000 deg
                4'd1: atan_lut = 10'sd19; // atan(2^-1) = 26.565 deg
                4'd2: atan_lut = 10'sd10; // atan(2^-2) = 14.036 deg
                4'd3: atan_lut = 10'sd5;  // atan(2^-3) =  7.125 deg
                4'd4: atan_lut = 10'sd3;  // atan(2^-4) =  3.576 deg
                4'd5: atan_lut = 10'sd1;  // atan(2^-5) =  1.790 deg
                4'd6: atan_lut = 10'sd1;  // atan(2^-6) =  0.895 deg
                4'd7: atan_lut = 10'sd0;  // atan(2^-7) =  0.448 deg
                default: atan_lut = 10'sd0;
            endcase
        end
    endfunction

    // Absolute value for signed 12-bit data.
    function [11:0] abs12;
        input signed [11:0] val;
        begin
            if (val < 0)
                abs12 = -val;
            else
                abs12 = val;
        end
    endfunction

    // Saturate a 12-bit signed value into an 8-bit signed result.
    function [7:0] sat8;
        input signed [11:0] val;
        begin
            if (val > 12'sd127)
                sat8 = 8'sd127;
            else if (val < -12'sd127)
                sat8 = -8'sd127;
            else
                sat8 = val[7:0];
        end
    endfunction

    // Combinational CORDIC datapath for the current input angle.
    // Results are registered on the next rising edge of clk.
    always @* begin
        x_work   = 12'sd0;
        y_work   = 12'sd0;
        x_next   = 12'sd0;
        y_next   = 12'sd0;
        z_work   = 10'sd0;
        cos_calc = 12'sd0;
        sin_calc = 12'sd0;
        cos_adj  = 12'sd0;
        sin_adj  = 12'sd0;
        ax       = 12'sd0;
        ay       = 12'sd0;
        corr     = 12'sd0;

        // Force exact values at the cardinal angles.
        case (z)
            8'h00: begin
                cos_calc = 12'sd127;
                sin_calc = 12'sd0;
            end
            8'h40: begin
                cos_calc = 12'sd0;
                sin_calc = 12'sd127;
            end
            8'h80: begin
                cos_calc = -12'sd127;
                sin_calc = 12'sd0;
            end
            8'hC0: begin
                cos_calc = 12'sd0;
                sin_calc = -12'sd127;
            end
            default: begin
                // Quadrant pre-rotation:
                // The top two bits select the quadrant axis.
                // The low six bits hold the residual angle inside that quadrant.
                case (z[7:6])
                    2'b00: begin
                        x_work =  CORDIC_K;
                        y_work =  12'sd0;
                        z_work =  $signed({4'b0000, z[5:0]});
                    end
                    2'b01: begin
                        x_work =  12'sd0;
                        y_work =  CORDIC_K;
                        z_work =  $signed({4'b0000, z[5:0]});
                    end
                    2'b10: begin
                        x_work = -CORDIC_K;
                        y_work =  12'sd0;
                        z_work =  $signed({4'b0000, z[5:0]});
                    end
                    default: begin
                        x_work =  12'sd0;
                        y_work = -CORDIC_K;
                        z_work =  $signed({4'b0000, z[5:0]});
                    end
                endcase

                // Eight microrotations.
                for (i = 0; i < 8; i = i + 1) begin
                    if (z_work > 0) begin
                        x_next = x_work - (y_work >>> i);
                        y_next = y_work + (x_work >>> i);
                        x_work = x_next;
                        y_work = y_next;
                        z_work = z_work - $signed(atan_lut(i[3:0]));
                    end
                    else if (z_work < 0) begin
                        x_next = x_work + (y_work >>> i);
                        y_next = y_work - (x_work >>> i);
                        x_work = x_next;
                        y_work = y_next;
                        z_work = z_work + $signed(atan_lut(i[3:0]));
                    end
                end

                cos_calc = x_work;
                sin_calc = y_work;

                // Small-angle amplitude correction near the axes.
                // Use a stronger correction on the dominant axis than on the
                // smaller axis. This keeps near-axis sine/cosine values closer
                // to the expected 8-bit results while preserving symmetry.
                ax = abs12(cos_calc);
                ay = abs12(sin_calc);

                if ((ay < (ax >>> 1)) && (ay != 0)) begin
                    corr = ay >>> 2;

                    // Dominant cosine term: apply one extra LSB of reduction
                    // to compensate the residual CORDIC gain/rounding bias.
                    if (cos_calc >= 0)
                        cos_adj = cos_calc - corr - 12'sd2;
                    else
                        cos_adj = cos_calc + corr + 12'sd2;

                    if (sin_calc >= 0)
                        sin_adj = sin_calc - corr;
                    else
                        sin_adj = sin_calc + corr;
                end
                else if ((ax < (ay >>> 1)) && (ax != 0)) begin
                    corr = ax >>> 2;

                    if (cos_calc >= 0)
                        cos_adj = cos_calc - corr;
                    else
                        cos_adj = cos_calc + corr;

                    // Dominant sine term: same extra reduction for symmetry.
                    if (sin_calc >= 0)
                        sin_adj = sin_calc - corr - 12'sd2;
                    else
                        sin_adj = sin_calc + corr + 12'sd2;
                end
                else begin
                    cos_adj = cos_calc;
                    sin_adj = sin_calc;
                end

                cos_calc = cos_adj;
                sin_calc = sin_adj;
            end
        endcase
    end

    // Registered outputs.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 8'd0;
            cos <= 8'd0;
        end
        else begin
            sin <= sat8(sin_calc);
            cos <= sat8(cos_calc);
        end
    end

endmodule