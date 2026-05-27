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
    // Input:
    //   z    : signed 16-bit Q2.14 angle in radians
    //          Special case: 16'h8000 is interpreted as +pi
    //
    // Output:
    //   sin  : signed 16-bit Q1.15
    //   cos  : signed 16-bit Q1.15
    //
    // Notes:
    //   * The input angle is first folded into [-pi/2, +pi/2]
    //   * A sign-correction bit is carried through the pipeline
    //   * 16 CORDIC iterations are fully pipelined
    //   * Internal precision is wider than 16 bits to reduce quantization error
    // ------------------------------------------------------------------------

    localparam integer NSTAGES = 16;

    // Internal formats:
    //   angle: Q4.20  -> 24 bits
    //   x/y  : Q2.21  -> 24 bits
    localparam integer AW  = 24;
    localparam integer XYW = 24;

    // CORDIC gain compensation constant K in Q2.21:
    // round(0.6072529350088813 * 2^21) = 1273502
    localparam signed [XYW-1:0] CORDIC_K = 24'sd1273502;

    // Constants in Q4.20 radians
    localparam signed [AW-1:0] PI      = 24'sd3294199;
    localparam signed [AW-1:0] HALF_PI = 24'sd1647100;

    // Pipeline registers
    reg signed [XYW-1:0] x_pipe [0:NSTAGES];
    reg signed [XYW-1:0] y_pipe [0:NSTAGES];
    reg signed [AW-1:0]  z_pipe [0:NSTAGES];
    reg                  neg_pipe [0:NSTAGES];

    integer i;

    // ------------------------------------------------------------------------
    // atan(2^-i) table in Q4.20 radians
    // ------------------------------------------------------------------------
    function signed [AW-1:0] atan_const;
        input [4:0] idx;
        begin
            case (idx)
                5'd0 : atan_const = 24'sd823551; // atan(2^-0)
                5'd1 : atan_const = 24'sd486170; // atan(2^-1)
                5'd2 : atan_const = 24'sd256879; // atan(2^-2)
                5'd3 : atan_const = 24'sd130396; // atan(2^-3)
                5'd4 : atan_const = 24'sd65452;  // atan(2^-4)
                5'd5 : atan_const = 24'sd32757;  // atan(2^-5)
                5'd6 : atan_const = 24'sd16382;  // atan(2^-6)
                5'd7 : atan_const = 24'sd8192;   // atan(2^-7)
                5'd8 : atan_const = 24'sd4096;   // atan(2^-8)
                5'd9 : atan_const = 24'sd2048;   // atan(2^-9)
                5'd10: atan_const = 24'sd1024;   // atan(2^-10)
                5'd11: atan_const = 24'sd512;    // atan(2^-11)
                5'd12: atan_const = 24'sd256;    // atan(2^-12)
                5'd13: atan_const = 24'sd128;    // atan(2^-13)
                5'd14: atan_const = 24'sd64;     // atan(2^-14)
                5'd15: atan_const = 24'sd32;     // atan(2^-15)
                default: atan_const = {AW{1'b0}};
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Expand 16-bit Q2.14 input angle to internal Q4.20
    // Special case: 16'h8000 is treated as +pi
    // ------------------------------------------------------------------------
    function signed [AW-1:0] angle_expand;
        input [15:0] zin;
        reg signed [15:0] zin_s;
        begin
            if (zin == 16'h8000) begin
                angle_expand = PI;
            end else begin
                zin_s = zin;
                angle_expand = $signed(zin_s) <<< 6;
            end
        end
    endfunction

    // ------------------------------------------------------------------------
    // Convert internal Q2.21 value to output Q1.15 with rounding and saturation
    // ------------------------------------------------------------------------
    function [15:0] sat_q21_to_q15;
        input signed [XYW-1:0] val;
        reg   signed [XYW-1:0] rounded_q15;
        reg   signed [XYW-1:0] abs_val;
        begin
            // Round to nearest, symmetric for positive/negative values.
            if (val >= 0)
                rounded_q15 = (val + 24'sd32) >>> 6;
            else begin
                abs_val      = -val;
                rounded_q15  = -((abs_val + 24'sd32) >>> 6);
            end

            // Saturate to signed 16-bit range.
            if (rounded_q15 > 24'sd32767)
                sat_q21_to_q15 = 16'h7fff;
            else if (rounded_q15 < -24'sd32768)
                sat_q21_to_q15 = 16'h8000;
            else
                sat_q21_to_q15 = rounded_q15[15:0];
        end
    endfunction

    // ------------------------------------------------------------------------
    // Pipeline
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
            // Stage 0: fold angle into [-pi/2, +pi/2]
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

            // CORDIC stages 1..16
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

    assign cos = sat_q21_to_q15(x_final);
    assign sin = sat_q21_to_q15(y_final);

endmodule