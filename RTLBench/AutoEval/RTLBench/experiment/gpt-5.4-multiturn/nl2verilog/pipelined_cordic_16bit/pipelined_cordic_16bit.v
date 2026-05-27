module pipelined_cordic_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire [15:0]       z,
    output wire [15:0]       sin,
    output wire [15:0]       cos
);

    // 16-bit signed fixed-point formats:
    // angle z : Q3.13 radians
    // sin/cos : Q1.15

    localparam signed [15:0] CORDIC_K   = 16'sd19899;  // 0.607252935 * 2^15
    localparam signed [15:0] PI         = 16'sd25736;  // pi     * 2^13
    localparam signed [15:0] HALF_PI    = 16'sd12868;  // pi/2   * 2^13

    reg signed [15:0] x_pipe [0:16];
    reg signed [15:0] y_pipe [0:16];
    reg signed [15:0] z_pipe [0:16];
    reg               neg_pipe [0:16];

    integer i;

    // Arctangent lookup table in Q3.13 radians
    function [15:0] atan_const;
        input [4:0] idx;
        begin
            case (idx)
                5'd0 : atan_const = 16'sd6434; // atan(2^-0)
                5'd1 : atan_const = 16'sd3798; // atan(2^-1)
                5'd2 : atan_const = 16'sd2007; // atan(2^-2)
                5'd3 : atan_const = 16'sd1019; // atan(2^-3)
                5'd4 : atan_const = 16'sd511;  // atan(2^-4)
                5'd5 : atan_const = 16'sd256;  // atan(2^-5)
                5'd6 : atan_const = 16'sd128;  // atan(2^-6)
                5'd7 : atan_const = 16'sd64;   // atan(2^-7)
                5'd8 : atan_const = 16'sd32;   // atan(2^-8)
                5'd9 : atan_const = 16'sd16;   // atan(2^-9)
                5'd10: atan_const = 16'sd8;    // atan(2^-10)
                5'd11: atan_const = 16'sd4;    // atan(2^-11)
                5'd12: atan_const = 16'sd2;    // atan(2^-12)
                5'd13: atan_const = 16'sd1;    // atan(2^-13)
                5'd14: atan_const = 16'sd0;    // atan(2^-14)
                5'd15: atan_const = 16'sd0;    // atan(2^-15)
                default: atan_const = 16'sd0;
            endcase
        end
    endfunction

    // Pipeline registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i <= 16; i = i + 1) begin
                x_pipe[i]   <= 16'sd0;
                y_pipe[i]   <= 16'sd0;
                z_pipe[i]   <= 16'sd0;
                neg_pipe[i] <= 1'b0;
            end
        end else begin
            // Stage 0: angle normalization to [-pi/2, pi/2]
            // If angle is outside this range, rotate by +/-pi and negate final outputs.
            if ($signed(z) > HALF_PI) begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= 16'sd0;
                z_pipe[0]   <= $signed(z) - PI;
                neg_pipe[0] <= 1'b1;
            end else if ($signed(z) < -HALF_PI) begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= 16'sd0;
                z_pipe[0]   <= $signed(z) + PI;
                neg_pipe[0] <= 1'b1;
            end else begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= 16'sd0;
                z_pipe[0]   <= $signed(z);
                neg_pipe[0] <= 1'b0;
            end

            // CORDIC pipeline stages
            for (i = 0; i < 16; i = i + 1) begin
                neg_pipe[i+1] <= neg_pipe[i];

                if (z_pipe[i][15] == 1'b0) begin
                    x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] - $signed(atan_const(i[4:0]));
                end else begin
                    x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] + $signed(atan_const(i[4:0]));
                end
            end
        end
    end

    // Final quadrant correction
    assign cos = neg_pipe[16] ? $unsigned(-x_pipe[16]) : $unsigned(x_pipe[16]);
    assign sin = neg_pipe[16] ? $unsigned(-y_pipe[16]) : $unsigned(y_pipe[16]);

endmodule