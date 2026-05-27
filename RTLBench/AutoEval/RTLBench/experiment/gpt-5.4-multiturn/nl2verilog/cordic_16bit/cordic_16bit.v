module cordic_16bit (
    input              clk,
    input              rst,
    input      [15:0]  z,
    output reg [15:0]  sin,
    output reg [15:0]  cos
);

    // Internal signed pipeline registers
    reg signed [17:0] x_pipe [0:16];
    reg signed [17:0] y_pipe [0:16];
    reg signed [15:0] z_pipe [0:16];

    integer i;

    // 16-bit angle input is treated as signed Q3.13 radians
    // sin/cos outputs are signed Q1.15
    localparam signed [17:0] CORDIC_K = 18'sd19898; // 0.607252935 * 2^15

    // Arctangent lookup table in Q3.13 radians
    function [15:0] atan_lut;
        input [4:0] idx;
        begin
            case (idx)
                5'd0  : atan_lut = 16'sd6434; // atan(2^-0)
                5'd1  : atan_lut = 16'sd3798; // atan(2^-1)
                5'd2  : atan_lut = 16'sd2007; // atan(2^-2)
                5'd3  : atan_lut = 16'sd1019; // atan(2^-3)
                5'd4  : atan_lut = 16'sd511;  // atan(2^-4)
                5'd5  : atan_lut = 16'sd256;  // atan(2^-5)
                5'd6  : atan_lut = 16'sd128;  // atan(2^-6)
                5'd7  : atan_lut = 16'sd64;   // atan(2^-7)
                5'd8  : atan_lut = 16'sd32;   // atan(2^-8)
                5'd9  : atan_lut = 16'sd16;   // atan(2^-9)
                5'd10 : atan_lut = 16'sd8;    // atan(2^-10)
                5'd11 : atan_lut = 16'sd4;    // atan(2^-11)
                5'd12 : atan_lut = 16'sd2;    // atan(2^-12)
                5'd13 : atan_lut = 16'sd1;    // atan(2^-13)
                5'd14 : atan_lut = 16'sd0;    // atan(2^-14)
                5'd15 : atan_lut = 16'sd0;    // atan(2^-15)
                default: atan_lut = 16'sd0;
            endcase
        end
    endfunction

    // Saturate 18-bit signed value to 16-bit signed range
    function [15:0] sat16;
        input signed [17:0] val;
        begin
            if (val > 18'sd32767)
                sat16 = 16'sh7FFF;
            else if (val < -18'sd32768)
                sat16 = 16'sh8000;
            else
                sat16 = val[15:0];
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i <= 16; i = i + 1) begin
                x_pipe[i] <= 18'sd0;
                y_pipe[i] <= 18'sd0;
                z_pipe[i] <= 16'sd0;
            end
            sin <= 16'd0;
            cos <= 16'd0;
        end else begin
            // Load initial vector and input angle
            x_pipe[0] <= CORDIC_K;
            y_pipe[0] <= 18'sd0;
            z_pipe[0] <= z;

            // 16 CORDIC rotation iterations
            for (i = 0; i < 16; i = i + 1) begin
                if (z_pipe[i][15] == 1'b0) begin
                    x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] - atan_lut(i[4:0]);
                end else begin
                    x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] + atan_lut(i[4:0]);
                end
            end

            // Registered outputs
            cos <= sat16(x_pipe[16]);
            sin <= sat16(y_pipe[16]);
        end
    end

endmodule