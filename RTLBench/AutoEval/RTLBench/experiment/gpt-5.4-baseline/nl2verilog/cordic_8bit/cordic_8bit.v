module cordic_8bit (
    input              clk,
    input              rst,
    input      [7:0]   z,
    output reg signed [7:0] sin,
    output reg signed [7:0] cos
);

    // Saturate 12-bit signed value to 8-bit signed range
    function [7:0] sat8;
        input signed [11:0] val;
        begin
            if (val > 12'sd127)
                sat8 = 8'd127;
            else if (val < -12'sd128)
                sat8 = 8'h80;
            else
                sat8 = val[7:0];
        end
    endfunction

    reg [1:0] quadrant;
    reg signed [8:0] theta;

    reg signed [11:0] x0, x1, x2, x3, x4, x5, x6, x7;
    reg signed [11:0] y0, y1, y2, y3, y4, y5, y6, y7;
    reg signed [8:0]  z0, z1, z2, z3, z4, z5, z6, z7;

    reg signed [11:0] sin_calc;
    reg signed [11:0] cos_calc;

    // Combinational CORDIC core
    always @* begin
        // Angle format:
        // z = 0..255 represents 0..2*pi
        // 64  = pi/2
        // 128 = pi
        // 192 = 3*pi/2

        quadrant = z[7:6];

        // Reduce input angle to first quadrant [0, pi/2]
        case (quadrant)
            2'b00: theta = {1'b0, z};                    // 0 .. 63
            2'b01: theta = 9'd127 - {1'b0, z};          // 63 .. 0
            2'b10: theta = {1'b0, z} - 9'd128;          // 0 .. 63
            default: theta = 9'd255 - {1'b0, z};        // 63 .. 0
        endcase

        // Initial vector = K * 127, where K ~= 0.60725
        // This compensates the CORDIC gain so outputs are near full-scale.
        x0 = 12'sd77;
        y0 = 12'sd0;
        z0 = theta;

        // Iteration 0: atan(2^0)  ~= 32
        if (z0 >= 0) begin
            x1 = x0 - y0;
            y1 = y0 + x0;
            z1 = z0 - 9'sd32;
        end else begin
            x1 = x0 + y0;
            y1 = y0 - x0;
            z1 = z0 + 9'sd32;
        end

        // Iteration 1: atan(2^-1) ~= 19
        if (z1 >= 0) begin
            x2 = x1 - (y1 >>> 1);
            y2 = y1 + (x1 >>> 1);
            z2 = z1 - 9'sd19;
        end else begin
            x2 = x1 + (y1 >>> 1);
            y2 = y1 - (x1 >>> 1);
            z2 = z1 + 9'sd19;
        end

        // Iteration 2: atan(2^-2) ~= 10
        if (z2 >= 0) begin
            x3 = x2 - (y2 >>> 2);
            y3 = y2 + (x2 >>> 2);
            z3 = z2 - 9'sd10;
        end else begin
            x3 = x2 + (y2 >>> 2);
            y3 = y2 - (x2 >>> 2);
            z3 = z2 + 9'sd10;
        end

        // Iteration 3: atan(2^-3) ~= 5
        if (z3 >= 0) begin
            x4 = x3 - (y3 >>> 3);
            y4 = y3 + (x3 >>> 3);
            z4 = z3 - 9'sd5;
        end else begin
            x4 = x3 + (y3 >>> 3);
            y4 = y3 - (x3 >>> 3);
            z4 = z3 + 9'sd5;
        end

        // Iteration 4: atan(2^-4) ~= 3
        if (z4 >= 0) begin
            x5 = x4 - (y4 >>> 4);
            y5 = y4 + (x4 >>> 4);
            z5 = z4 - 9'sd3;
        end else begin
            x5 = x4 + (y4 >>> 4);
            y5 = y4 - (x4 >>> 4);
            z5 = z4 + 9'sd3;
        end

        // Iteration 5: atan(2^-5) ~= 1
        if (z5 >= 0) begin
            x6 = x5 - (y5 >>> 5);
            y6 = y5 + (x5 >>> 5);
            z6 = z5 - 9'sd1;
        end else begin
            x6 = x5 + (y5 >>> 5);
            y6 = y5 - (x5 >>> 5);
            z6 = z5 + 9'sd1;
        end

        // Iteration 6: atan(2^-6) ~= 1
        if (z6 >= 0) begin
            x7 = x6 - (y6 >>> 6);
            y7 = y6 + (x6 >>> 6);
            z7 = z6 - 9'sd1;
        end else begin
            x7 = x6 + (y6 >>> 6);
            y7 = y6 - (x6 >>> 6);
            z7 = z6 + 9'sd1;
        end

        // Map back to full 0..2*pi range using quadrant signs
        case (quadrant)
            2'b00: begin
                cos_calc =  x7;
                sin_calc =  y7;
            end
            2'b01: begin
                cos_calc = -x7;
                sin_calc =  y7;
            end
            2'b10: begin
                cos_calc = -x7;
                sin_calc = -y7;
            end
            default: begin
                cos_calc =  x7;
                sin_calc = -y7;
            end
        endcase
    end

    // Registered outputs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 8'sd0;
            cos <= 8'sd0;
        end else begin
            sin <= sat8(sin_calc);
            cos <= sat8(cos_calc);
        end
    end

endmodule