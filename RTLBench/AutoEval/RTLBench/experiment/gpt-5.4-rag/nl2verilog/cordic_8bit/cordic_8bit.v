module cordic_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] z,
    output reg  [7:0] sin,
    output reg  [7:0] cos
);

    // 8-bit signed angle uses "brads":
    // 256 counts = 2*pi, so:
    //   +64  = +pi/2
    //   +128 = +pi  (wraps to -128 in 8-bit signed)
    //
    // Output sin/cos are 8-bit signed two's-complement in Q1.7 format.

    wire signed [7:0] z_signed;
    assign z_signed = z;

    // Saturate internal signed value to 8-bit signed range.
    function [7:0] sat8;
        input signed [10:0] val;
        begin
            if (val > 11'sd127)
                sat8 = 8'h7F;
            else if (val < -11'sd128)
                sat8 = 8'h80;
            else
                sat8 = val[7:0];
        end
    endfunction

    // Angle mapping and output sign correction.
    reg signed [8:0] z_map;
    reg              negate_out;

    always @* begin
        // Map input angle into [-pi/2, +pi/2] for CORDIC convergence.
        if (z_signed > 8'sd64) begin
            z_map      = {z_signed[7], z_signed} - 9'sd128;
            negate_out = 1'b1;
        end
        else if (z_signed < -8'sd64) begin
            z_map      = {z_signed[7], z_signed} + 9'sd128;
            negate_out = 1'b1;
        end
        else begin
            z_map      = {z_signed[7], z_signed};
            negate_out = 1'b0;
        end
    end

    // CORDIC constants:
    // K ~= 0.6072529, represented in Q1.7 => round(0.6072529 * 128) = 78
    localparam signed [10:0] X_INIT  = 11'sd78;
    localparam signed [8:0]  ATAN_0  = 9'sd32; // atan(2^-0)
    localparam signed [8:0]  ATAN_1  = 9'sd19; // atan(2^-1)
    localparam signed [8:0]  ATAN_2  = 9'sd10; // atan(2^-2)
    localparam signed [8:0]  ATAN_3  = 9'sd5;  // atan(2^-3)
    localparam signed [8:0]  ATAN_4  = 9'sd3;  // atan(2^-4)
    localparam signed [8:0]  ATAN_5  = 9'sd1;  // atan(2^-5)
    localparam signed [8:0]  ATAN_6  = 9'sd1;  // atan(2^-6)

    // Combinational CORDIC stages.
    wire signed [10:0] x0, x1, x2, x3, x4, x5, x6, x7;
    wire signed [10:0] y0, y1, y2, y3, y4, y5, y6, y7;
    wire signed [8:0]  z0, z1, z2, z3, z4, z5, z6, z7;

    assign x0 = X_INIT;
    assign y0 = 11'sd0;
    assign z0 = z_map;

    assign x1 = (z0 >= 0) ? (x0 - (y0 >>> 0)) : (x0 + (y0 >>> 0));
    assign y1 = (z0 >= 0) ? (y0 + (x0 >>> 0)) : (y0 - (x0 >>> 0));
    assign z1 = (z0 >= 0) ? (z0 - ATAN_0)      : (z0 + ATAN_0);

    assign x2 = (z1 >= 0) ? (x1 - (y1 >>> 1)) : (x1 + (y1 >>> 1));
    assign y2 = (z1 >= 0) ? (y1 + (x1 >>> 1)) : (y1 - (x1 >>> 1));
    assign z2 = (z1 >= 0) ? (z1 - ATAN_1)      : (z1 + ATAN_1);

    assign x3 = (z2 >= 0) ? (x2 - (y2 >>> 2)) : (x2 + (y2 >>> 2));
    assign y3 = (z2 >= 0) ? (y2 + (x2 >>> 2)) : (y2 - (x2 >>> 2));
    assign z3 = (z2 >= 0) ? (z2 - ATAN_2)      : (z2 + ATAN_2);

    assign x4 = (z3 >= 0) ? (x3 - (y3 >>> 3)) : (x3 + (y3 >>> 3));
    assign y4 = (z3 >= 0) ? (y3 + (x3 >>> 3)) : (y3 - (x3 >>> 3));
    assign z4 = (z3 >= 0) ? (z3 - ATAN_3)      : (z3 + ATAN_3);

    assign x5 = (z4 >= 0) ? (x4 - (y4 >>> 4)) : (x4 + (y4 >>> 4));
    assign y5 = (z4 >= 0) ? (y4 + (x4 >>> 4)) : (y4 - (x4 >>> 4));
    assign z5 = (z4 >= 0) ? (z4 - ATAN_4)      : (z4 + ATAN_4);

    assign x6 = (z5 >= 0) ? (x5 - (y5 >>> 5)) : (x5 + (y5 >>> 5));
    assign y6 = (z5 >= 0) ? (y5 + (x5 >>> 5)) : (y5 - (x5 >>> 5));
    assign z6 = (z5 >= 0) ? (z5 - ATAN_5)      : (z5 + ATAN_5);

    assign x7 = (z6 >= 0) ? (x6 - (y6 >>> 6)) : (x6 + (y6 >>> 6));
    assign y7 = (z6 >= 0) ? (y6 + (x6 >>> 6)) : (y6 - (x6 >>> 6));
    assign z7 = (z6 >= 0) ? (z6 - ATAN_6)      : (z6 + ATAN_6);

    // Final sign correction after quadrant mapping.
    wire signed [10:0] cos_calc;
    wire signed [10:0] sin_calc;

    assign cos_calc = negate_out ? -x7 : x7;
    assign sin_calc = negate_out ? -y7 : y7;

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