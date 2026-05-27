module pipelined_cordic_16bit (
    input              clk,
    input              rst,
    input      [15:0]  z,
    output     [15:0]  sin,
    output     [15:0]  cos
);

    // ------------------------------------------------------------------------
    // 16-bit pipelined CORDIC
    //
    // Angle format:
    //   z is interpreted as a signed 16-bit binary angle where:
    //     -32768 -> -pi radians
    //      16384 -> +pi/2
    //      32767 -> just below +pi
    //
    // Output format:
    //   sin/cos are signed Q1.15 values:
    //      0x7FFF ~= +0.99997
    //      0x8000 =  -1.0
    //
    // Internal scaling:
    //   Initial x is pre-scaled by the CORDIC gain inverse K ~= 0.607252935
    //   so final outputs are directly in Q1.15.
    // ------------------------------------------------------------------------

    localparam signed [17:0] CORDIC_K = 18'sd19899;   // round(0.607252935 * 32768)
    localparam signed [15:0] ANG_90   = 16'sd16384;   // +pi/2 in signed binary angle

    // Pipeline registers
    reg signed [17:0] x_pipe [0:16];
    reg signed [17:0] y_pipe [0:16];
    reg signed [15:0] z_pipe [0:16];

    // ------------------------------------------------------------------------
    // Arctangent lookup table in signed binary-angle units
    // atan(2^-i) * 65536 / (2*pi)
    // ------------------------------------------------------------------------
    function [15:0] atan_const;
        input integer idx;
        begin
            case (idx)
                0  : atan_const = 16'sd8192;
                1  : atan_const = 16'sd4836;
                2  : atan_const = 16'sd2555;
                3  : atan_const = 16'sd1297;
                4  : atan_const = 16'sd651;
                5  : atan_const = 16'sd326;
                6  : atan_const = 16'sd163;
                7  : atan_const = 16'sd81;
                8  : atan_const = 16'sd41;
                9  : atan_const = 16'sd20;
                10 : atan_const = 16'sd10;
                11 : atan_const = 16'sd5;
                12 : atan_const = 16'sd3;
                13 : atan_const = 16'sd1;
                14 : atan_const = 16'sd1;
                15 : atan_const = 16'sd0;
                default: atan_const = 16'sd0;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Saturate internal 18-bit signed result to 16-bit signed output
    // ------------------------------------------------------------------------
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

    // ------------------------------------------------------------------------
    // Stage 0: pre-rotate to keep residual angle within approximately [-pi/2, pi/2]
    // This ensures proper CORDIC convergence over the full signed input range.
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_pipe[0] <= 18'sd0;
            y_pipe[0] <= 18'sd0;
            z_pipe[0] <= 16'sd0;
        end else begin
            if ($signed(z) > ANG_90) begin
                // +90 deg pre-rotation
                x_pipe[0] <= 18'sd0;
                y_pipe[0] <= CORDIC_K;
                z_pipe[0] <= $signed(z) - ANG_90;
            end else if ($signed(z) < -ANG_90) begin
                // -90 deg pre-rotation
                x_pipe[0] <= 18'sd0;
                y_pipe[0] <= -CORDIC_K;
                z_pipe[0] <= $signed(z) + ANG_90;
            end else begin
                // No pre-rotation
                x_pipe[0] <= CORDIC_K;
                y_pipe[0] <= 18'sd0;
                z_pipe[0] <= $signed(z);
            end
        end
    end

    // ------------------------------------------------------------------------
    // 16 pipelined CORDIC stages
    // ------------------------------------------------------------------------
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : cordic_stages
            always @(posedge clk or posedge rst) begin
                if (rst) begin
                    x_pipe[i+1] <= 18'sd0;
                    y_pipe[i+1] <= 18'sd0;
                    z_pipe[i+1] <= 16'sd0;
                end else begin
                    if (z_pipe[i][15] == 1'b0) begin
                        // Rotate negatively
                        x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                        y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                        z_pipe[i+1] <= z_pipe[i] - $signed(atan_const(i));
                    end else begin
                        // Rotate positively
                        x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                        y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                        z_pipe[i+1] <= z_pipe[i] + $signed(atan_const(i));
                    end
                end
            end
        end
    endgenerate

    // Final registered pipeline outputs
    assign cos = sat16(x_pipe[16]);
    assign sin = sat16(y_pipe[16]);

endmodule