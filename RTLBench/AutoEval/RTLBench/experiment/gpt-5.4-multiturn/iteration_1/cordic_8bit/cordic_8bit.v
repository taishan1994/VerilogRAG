module cordic_8bit (
    input            clk,
    input            rst,
    input      [7:0] z,
    output reg [7:0] sin,
    output reg [7:0] cos
);

    // 8-bit angle format:
    //   256 angle units = 360 degrees
    //   64  angle units = 90 degrees
    //
    // Output format:
    //   signed 8-bit two's complement
    //   approximately full-scale magnitude = 127

    // CORDIC gain compensation:
    // 127 * 0.6072529 ~= 77
    localparam signed [11:0] CORDIC_K = 12'sd77;

    // Internal working registers
    reg signed [11:0] x_work;
    reg signed [11:0] y_work;
    reg signed [11:0] x_next;
    reg signed [11:0] y_next;
    reg signed [9:0]  z_work;

    reg signed [11:0] cos_calc;
    reg signed [11:0] sin_calc;

    integer i;

    // Arctangent table in angle units where 256 = 360 degrees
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

    // Saturate 12-bit signed internal value to 8-bit signed output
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

    // Combinational CORDIC calculation for the current input angle.
    // Result is registered on the next rising clock edge.
    always @* begin
        // Default values
        x_work   = 12'sd0;
        y_work   = 12'sd0;
        z_work   = 10'sd0;
        cos_calc = 12'sd0;
        sin_calc = 12'sd0;

        // Quadrant pre-rotation:
        // Use the quadrant bits to select the starting axis vector.
        // The remaining 6 bits are the residual angle within the quadrant.
        case (z[7:6])
            2'b00: begin
                //   0 ..  90 deg
                x_work =  CORDIC_K;
                y_work =  12'sd0;
                z_work =  $signed({4'b0000, z[5:0]});
            end
            2'b01: begin
                //  90 .. 180 deg
                x_work =  12'sd0;
                y_work =  CORDIC_K;
                z_work =  $signed({4'b0000, z[5:0]});
            end
            2'b10: begin
                // 180 .. 270 deg
                x_work = -CORDIC_K;
                y_work =  12'sd0;
                z_work =  $signed({4'b0000, z[5:0]});
            end
            default: begin
                // 270 .. 360 deg
                x_work =  12'sd0;
                y_work = -CORDIC_K;
                z_work =  $signed({4'b0000, z[5:0]});
            end
        endcase

        // Eight CORDIC microrotations
        // Use strict sign test (> 0 / < 0) so exact axis angles remain exact.
        for (i = 0; i < 8; i = i + 1) begin
            if (z_work > 0) begin
                x_next = x_work - (y_work >>> i);
                y_next = y_work + (x_work >>> i);
                x_work = x_next;
                y_work = y_next;
                z_work = z_work - $signed(atan_lut(i[3:0]));
            end else if (z_work < 0) begin
                x_next = x_work + (y_work >>> i);
                y_next = y_work - (x_work >>> i);
                x_work = x_next;
                y_work = y_next;
                z_work = z_work + $signed(atan_lut(i[3:0]));
            end
        end

        cos_calc = x_work;
        sin_calc = y_work;
    end

    // Registered outputs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 8'd0;
            cos <= 8'd0;
        end else begin
            sin <= sat8(sin_calc);
            cos <= sat8(cos_calc);
        end
    end

endmodule