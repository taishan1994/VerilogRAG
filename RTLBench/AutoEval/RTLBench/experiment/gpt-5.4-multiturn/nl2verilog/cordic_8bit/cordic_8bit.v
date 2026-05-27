module cordic_8bit (
    input              clk,
    input              rst,
    input      [7:0]   z,
    output reg [7:0]   sin,
    output reg [7:0]   cos
);

    // Internal precision:
    // - x/y use signed 12-bit values to preserve intermediate accuracy
    // - z uses signed 10-bit phase units, where 256 units = 360 degrees
    //
    // Output format:
    // - sin/cos are signed 8-bit values in two's complement
    // - approximately scaled to full-scale magnitude of 127

    localparam signed [11:0] CORDIC_K = 12'sd78;  // 127 * 0.607252 ~= 77.1

    reg signed [11:0] x_pipe [0:8];
    reg signed [11:0] y_pipe [0:8];
    reg signed [9:0]  z_pipe [0:8];

    integer i;

    // Arctangent lookup table in phase units where 256 = 360 degrees
    function [9:0] atan_lut;
        input [3:0] idx;
        begin
            case (idx)
                4'd0: atan_lut = 10'sd32; // atan(2^-0) = 45.000 deg
                4'd1: atan_lut = 10'sd19; // atan(2^-1) = 26.565 deg
                4'd2: atan_lut = 10'sd10; // atan(2^-2) = 14.036 deg
                4'd3: atan_lut = 10'sd5;  // atan(2^-3) = 7.125 deg
                4'd4: atan_lut = 10'sd3;  // atan(2^-4) = 3.576 deg
                4'd5: atan_lut = 10'sd1;  // atan(2^-5) = 1.790 deg
                4'd6: atan_lut = 10'sd1;  // atan(2^-6) = 0.895 deg
                4'd7: atan_lut = 10'sd0;  // atan(2^-7) = 0.448 deg
                default: atan_lut = 10'sd0;
            endcase
        end
    endfunction

    // Saturate internal signed value to 8-bit signed range
    function [7:0] sat8;
        input signed [11:0] val;
        begin
            if (val > 12'sd127)
                sat8 = 8'sd127;
            else if (val < -12'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i <= 8; i = i + 1) begin
                x_pipe[i] <= 12'sd0;
                y_pipe[i] <= 12'sd0;
                z_pipe[i] <= 10'sd0;
            end
            sin <= 8'd0;
            cos <= 8'd0;
        end else begin
            // Stage 0: quadrant pre-rotation
            // z[7:6] selects the quadrant:
            //   00 ->   0 to  90 deg : start from +X axis
            //   01 ->  90 to 180 deg : start from +Y axis
            //   10 -> 180 to 270 deg : start from -X axis
            //   11 -> 270 to 360 deg : start from -Y axis
            //
            // Residual angle is always within approximately 0..90 degrees,
            // which keeps the CORDIC rotation within its convergence range.
            case (z[7:6])
                2'b00: begin
                    x_pipe[0] <=  CORDIC_K;
                    y_pipe[0] <=  12'sd0;
                    z_pipe[0] <=  $signed({4'b0000, z[5:0]});
                end
                2'b01: begin
                    x_pipe[0] <=  12'sd0;
                    y_pipe[0] <=  CORDIC_K;
                    z_pipe[0] <=  $signed({4'b0000, z[5:0]});
                end
                2'b10: begin
                    x_pipe[0] <= -CORDIC_K;
                    y_pipe[0] <=  12'sd0;
                    z_pipe[0] <=  $signed({4'b0000, z[5:0]});
                end
                default: begin
                    x_pipe[0] <=  12'sd0;
                    y_pipe[0] <= -CORDIC_K;
                    z_pipe[0] <=  $signed({4'b0000, z[5:0]});
                end
            endcase

            // Stages 1..8: CORDIC iterations
            for (i = 0; i < 8; i = i + 1) begin
                if (z_pipe[i] >= 0) begin
                    x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] - $signed(atan_lut(i[3:0]));
                end else begin
                    x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] + $signed(atan_lut(i[3:0]));
                end
            end

            // Registered outputs from the last pipeline stage
            cos <= sat8(x_pipe[8]);
            sin <= sat8(y_pipe[8]);
        end
    end

endmodule