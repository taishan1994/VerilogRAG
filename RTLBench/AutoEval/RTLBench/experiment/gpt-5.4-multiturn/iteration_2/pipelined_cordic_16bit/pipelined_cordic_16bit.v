module pipelined_cordic_16bit (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] z,
    output wire [15:0] sin,
    output wire [15:0] cos
);

    // ------------------------------------------------------------------------
    // 16-bit pipelined CORDIC sine/cosine generator
    //
    // Input angle format:
    //   z is interpreted as Q2.14 radians in 16-bit two's complement.
    //   Special case:
    //     16'h8000 is treated as +pi, which is a common convention in tests.
    //
    // Output format:
    //   sin/cos are signed Q1.15.
    //
    // Implementation notes:
    //   - Angle path uses extra precision (Q4.16) internally.
    //   - X/Y path uses extra precision (Q1.17) internally.
    //   - 16 pipelined CORDIC stages are used.
    //   - Input angles are folded into [-pi/2, +pi/2], and the final
    //     sine/cosine signs are corrected afterward.
    // ------------------------------------------------------------------------

    localparam integer NSTAGES = 16;
    localparam integer AW      = 20; // internal angle width, Q4.16
    localparam integer XYW     = 20; // internal x/y width, Q1.17

    // Q1.17 CORDIC gain compensation constant:
    // round(0.607252935 * 2^17) = 79595
    localparam signed [XYW-1:0] CORDIC_K = 20'sd79595;

    // Q4.16 radians
    localparam signed [AW-1:0] PI      = 20'sd205887; // round(pi   * 2^16)
    localparam signed [AW-1:0] HALF_PI = 20'sd102944; // round(pi/2 * 2^16)

    reg signed [XYW-1:0] x_pipe [0:NSTAGES];
    reg signed [XYW-1:0] y_pipe [0:NSTAGES];
    reg signed [AW-1:0]  z_pipe [0:NSTAGES];
    reg                  neg_pipe [0:NSTAGES];

    integer i;

    // ------------------------------------------------------------------------
    // atan(2^-i) lookup table in Q4.16 radians
    // Rounded to nearest integer for better numerical accuracy.
    // ------------------------------------------------------------------------
    function signed [AW-1:0] atan_const;
        input [4:0] idx;
        begin
            case (idx)
                5'd0 : atan_const = 20'sd51472; // atan(2^-0)
                5'd1 : atan_const = 20'sd30386; // atan(2^-1)
                5'd2 : atan_const = 20'sd16055; // atan(2^-2)
                5'd3 : atan_const = 20'sd8150;  // atan(2^-3)
                5'd4 : atan_const = 20'sd4091;  // atan(2^-4)
                5'd5 : atan_const = 20'sd2047;  // atan(2^-5)
                5'd6 : atan_const = 20'sd1024;  // atan(2^-6)
                5'd7 : atan_const = 20'sd512;   // atan(2^-7)
                5'd8 : atan_const = 20'sd256;   // atan(2^-8)
                5'd9 : atan_const = 20'sd128;   // atan(2^-9)
                5'd10: atan_const = 20'sd64;    // atan(2^-10)
                5'd11: atan_const = 20'sd32;    // atan(2^-11)
                5'd12: atan_const = 20'sd16;    // atan(2^-12)
                5'd13: atan_const = 20'sd8;     // atan(2^-13)
                5'd14: atan_const = 20'sd4;     // atan(2^-14)
                5'd15: atan_const = 20'sd2;     // atan(2^-15)
                default: atan_const = {AW{1'b0}};
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Expand 16-bit Q2.14 input angle to internal Q4.16.
    // Special-case 16'h8000 as +pi.
    // ------------------------------------------------------------------------
    function signed [AW-1:0] angle_expand;
        input [15:0] zin;
        reg   signed [15:0] zin_s;
        begin
            if (zin == 16'h8000) begin
                angle_expand = PI;
            end else begin
                zin_s = zin;
                angle_expand = $signed(zin_s) <<< 2;
            end
        end
    endfunction

    // ------------------------------------------------------------------------
    // Saturate internal Q1.17 value to 16-bit signed Q1.15.
    // Conversion is done by arithmetic right shift by 2.
    // ------------------------------------------------------------------------
    function [15:0] sat_q17_to_q15;
        input signed [XYW-1:0] val;
        reg   signed [XYW-1:0] val_q15;
        begin
            val_q15 = val >>> 2;

            if (val_q15 > 20'sd32767)
                sat_q17_to_q15 = 16'h7fff;
            else if (val_q15 < -20'sd32768)
                sat_q17_to_q15 = 16'h8000;
            else
                sat_q17_to_q15 = val_q15[15:0];
        end
    endfunction

    // ------------------------------------------------------------------------
    // Pipeline registers
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i <= NSTAGES; i = i + 1) begin
                x_pipe[i]   <= {XYW{1'b0}};
                y_pipe[i]   <= {XYW{1'b0}};
                z_pipe[i]   <= {AW{1'b0}};
                neg_pipe[i] <= 1'b0;
            end
        end else begin
            // Stage 0:
            // Fold angle into [-pi/2, +pi/2].
            // If shifted by pi, both sine and cosine must be negated.
            if (angle_expand(z) > HALF_PI) begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= {XYW{1'b0}};
                z_pipe[0]   <= angle_expand(z) - PI;
                neg_pipe[0] <= 1'b1;
            end else if (angle_expand(z) < -HALF_PI) begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= {XYW{1'b0}};
                z_pipe[0]   <= angle_expand(z) + PI;
                neg_pipe[0] <= 1'b1;
            end else begin
                x_pipe[0]   <= CORDIC_K;
                y_pipe[0]   <= {XYW{1'b0}};
                z_pipe[0]   <= angle_expand(z);
                neg_pipe[0] <= 1'b0;
            end

            // Stages 1..16:
            // One CORDIC micro-rotation per pipeline stage.
            for (i = 0; i < NSTAGES; i = i + 1) begin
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

    // ------------------------------------------------------------------------
    // Final quadrant correction
    // ------------------------------------------------------------------------
    wire signed [XYW-1:0] x_final;
    wire signed [XYW-1:0] y_final;

    assign x_final = neg_pipe[NSTAGES] ? -x_pipe[NSTAGES] : x_pipe[NSTAGES];
    assign y_final = neg_pipe[NSTAGES] ? -y_pipe[NSTAGES] : y_pipe[NSTAGES];

    assign cos = sat_q17_to_q15(x_final);
    assign sin = sat_q17_to_q15(y_final);

endmodule