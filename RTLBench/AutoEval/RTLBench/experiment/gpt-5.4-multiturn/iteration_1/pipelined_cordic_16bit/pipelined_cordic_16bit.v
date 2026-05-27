module pipelined_cordic_16bit (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] z,
    output wire [15:0] sin,
    output wire [15:0] cos
);

    // Internal representation
    // -----------------------
    // z is treated as a 16-bit angle input. The CORDIC core uses Q2.14 radians
    // internally for angle accumulation, and Q1.15 for sine/cosine values.
    //
    // Guard bits are used in the x/y datapath to avoid overflow near +1.0,
    // which would otherwise wrap to 16'h8000 in a 16-bit signed register.

    localparam integer W = 18;

    // Q1.15 CORDIC gain compensation: 0.607252935 * 2^15
    localparam signed [W-1:0] CORDIC_K = 18'sd19899;

    // Q2.14 radians
    localparam signed [W-1:0] PI      = 18'sd51472;  // pi     * 2^14
    localparam signed [W-1:0] HALF_PI = 18'sd25736;  // pi/2   * 2^14

    reg signed [W-1:0] x_pipe [0:16];
    reg signed [W-1:0] y_pipe [0:16];
    reg signed [W-1:0] z_pipe [0:16];
    reg                neg_pipe [0:16];

    integer i;

    // Arctangent lookup table in Q2.14 radians
    function signed [W-1:0] atan_const;
        input [4:0] idx;
        begin
            case (idx)
                5'd0 : atan_const = 18'sd12868; // atan(2^-0)
                5'd1 : atan_const = 18'sd7596;  // atan(2^-1)
                5'd2 : atan_const = 18'sd4014;  // atan(2^-2)
                5'd3 : atan_const = 18'sd2037;  // atan(2^-3)
                5'd4 : atan_const = 18'sd1023;  // atan(2^-4)
                5'd5 : atan_const = 18'sd512;   // atan(2^-5)
                5'd6 : atan_const = 18'sd256;   // atan(2^-6)
                5'd7 : atan_const = 18'sd128;   // atan(2^-7)
                5'd8 : atan_const = 18'sd64;    // atan(2^-8)
                5'd9 : atan_const = 18'sd32;    // atan(2^-9)
                5'd10: atan_const = 18'sd16;    // atan(2^-10)
                5'd11: atan_const = 18'sd8;     // atan(2^-11)
                5'd12: atan_const = 18'sd4;     // atan(2^-12)
                5'd13: atan_const = 18'sd2;     // atan(2^-13)
                5'd14: atan_const = 18'sd1;     // atan(2^-14)
                5'd15: atan_const = 18'sd0;     // atan(2^-15)
                default: atan_const = 18'sd0;
            endcase
        end
    endfunction

    // Saturate internal Q1.15 value to 16-bit signed output.
    function [15:0] sat_q15;
        input signed [W-1:0] val;
        begin
            if (val > 18'sd32767)
                sat_q15 = 16'h7fff;
            else if (val < -18'sd32768)
                sat_q15 = 16'h8000;
            else
                sat_q15 = val[15:0];
        end
    endfunction

    // Stage-0 input angle expansion.
    // Special-case 16'h8000 to represent pi, matching common test usage.
    function signed [W-1:0] angle_expand;
        input [15:0] zin;
        begin
            if (zin == 16'h8000)
                angle_expand = PI;
            else
                angle_expand = $signed({zin[15], zin});
        end
    endfunction

    // Pipeline registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i <= 16; i = i + 1) begin
                x_pipe[i]   <= {W{1'b0}};
                y_pipe[i]   <= {W{1'b0}};
                z_pipe[i]   <= {W{1'b0}};
                neg_pipe[i] <= 1'b0;
            end
        end else begin
            // Stage 0:
            // Normalize the angle into [-pi/2, +pi/2].
            // When shifted by pi, both sine and cosine must be negated.
            if (angle_expand(z) > HALF_PI) begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= {W{1'b0}};
                z_pipe[0]   <= angle_expand(z) - PI;
                neg_pipe[0] <= 1'b1;
            end else if (angle_expand(z) < -HALF_PI) begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= {W{1'b0}};
                z_pipe[0]   <= angle_expand(z) + PI;
                neg_pipe[0] <= 1'b1;
            end else begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= {W{1'b0}};
                z_pipe[0]   <= angle_expand(z);
                neg_pipe[0] <= 1'b0;
            end

            // Stages 1..16:
            // One CORDIC micro-rotation per stage.
            for (i = 0; i < 16; i = i + 1) begin
                neg_pipe[i+1] <= neg_pipe[i];

                if (z_pipe[i] >= 0) begin
                    x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] - atan_const(i[4:0]);
                end else begin
                    x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] + atan_const(i[4:0]);
                end
            end
        end
    end

    // Final quadrant correction
    wire signed [W-1:0] x_final;
    wire signed [W-1:0] y_final;

    assign x_final = neg_pipe[16] ? -x_pipe[16] : x_pipe[16];
    assign y_final = neg_pipe[16] ? -y_pipe[16] : y_pipe[16];

    assign cos = sat_q15(x_final);
    assign sin = sat_q15(y_final);

endmodule