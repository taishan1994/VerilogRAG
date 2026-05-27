module cordic_16bit (
    input              clk,
    input              rst,
    input      [15:0]  z,
    output reg [15:0]  sin,
    output reg [15:0]  cos
);

    // ------------------------------------------------------------------------
    // 16-bit pipelined CORDIC sine/cosine generator
    //
    // Angle encoding (unsigned binary angle, 65536 counts/revolution):
    //   16'h0000 =   0 deg
    //   16'h4000 =  90 deg
    //   16'h8000 = 180 deg
    //   16'hC000 = 270 deg
    //
    // Output encoding:
    //   sin/cos are 16-bit signed values in two's-complement form.
    //   The required output amplitude is:
    //       K * 2^13 ~= 0.607252935 * 8192 ~= 4974 = 16'h136E
    //
    // Important scaling note:
    //   A CORDIC rotator has an inherent gain G ~= 1.64676.
    //   To make the final output amplitude equal to 4974, the initial vector
    //   must be pre-scaled by 4974 / G ~= 3021.
    //
    // Architecture:
    //   - 16-stage pipeline
    //   - Rotation mode
    //   - Full 0..360 degree support by quadrant-based initial vector selection
    // ------------------------------------------------------------------------

    integer i;

    // Pipeline registers
    reg signed [17:0] x_pipe [0:16];
    reg signed [17:0] y_pipe [0:16];
    reg signed [15:0] z_pipe [0:16];

    // Desired final full-scale magnitude = 4974 (16'h136E)
    // Initial value must be divided by the CORDIC gain.
    localparam signed [17:0] CORDIC_INIT = 18'sd3021;

    // Arctangent lookup table in 16-bit binary-angle units
    function signed [15:0] atan_lut;
        input [4:0] idx;
        begin
            case (idx)
                5'd0  : atan_lut = 16'sd8192; // atan(2^-0)
                5'd1  : atan_lut = 16'sd4836; // atan(2^-1)
                5'd2  : atan_lut = 16'sd2555; // atan(2^-2)
                5'd3  : atan_lut = 16'sd1297; // atan(2^-3)
                5'd4  : atan_lut = 16'sd651;  // atan(2^-4)
                5'd5  : atan_lut = 16'sd326;  // atan(2^-5)
                5'd6  : atan_lut = 16'sd163;  // atan(2^-6)
                5'd7  : atan_lut = 16'sd81;   // atan(2^-7)
                5'd8  : atan_lut = 16'sd41;   // atan(2^-8)
                5'd9  : atan_lut = 16'sd20;   // atan(2^-9)
                5'd10 : atan_lut = 16'sd10;   // atan(2^-10)
                5'd11 : atan_lut = 16'sd5;    // atan(2^-11)
                5'd12 : atan_lut = 16'sd3;    // atan(2^-12)
                5'd13 : atan_lut = 16'sd1;    // atan(2^-13)
                5'd14 : atan_lut = 16'sd1;    // atan(2^-14)
                5'd15 : atan_lut = 16'sd0;    // atan(2^-15)
                default: atan_lut = 16'sd0;
            endcase
        end
    endfunction

    // Saturate signed 18-bit value to signed 16-bit range
    function [15:0] sat16;
        input signed [17:0] val;
        begin
            if (val > 18'sd32767)
                sat16 = 16'h7FFF;
            else if (val < -18'sd32768)
                sat16 = 16'h8000;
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
            // ----------------------------------------------------------------
            // Stage 0:
            // Pick a quadrant base vector and use the lower 14 bits of z as the
            // residual rotation angle within that quadrant (0..90 degrees).
            // ----------------------------------------------------------------
            case (z[15:14])
                2'b00: begin
                    //   0 ..  90 degrees
                    x_pipe[0] <=  CORDIC_INIT;
                    y_pipe[0] <=  18'sd0;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end

                2'b01: begin
                    //  90 .. 180 degrees
                    x_pipe[0] <=  18'sd0;
                    y_pipe[0] <=  CORDIC_INIT;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end

                2'b10: begin
                    // 180 .. 270 degrees
                    x_pipe[0] <= -CORDIC_INIT;
                    y_pipe[0] <=  18'sd0;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end

                default: begin
                    // 270 .. 360 degrees
                    x_pipe[0] <=  18'sd0;
                    y_pipe[0] <= -CORDIC_INIT;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end
            endcase

            // ----------------------------------------------------------------
            // CORDIC pipeline stages
            // Each stage uses the previous cycle's register contents, so this
            // describes a true 16-stage pipeline.
            // ----------------------------------------------------------------
            for (i = 0; i < 16; i = i + 1) begin
                if (z_pipe[i][15] == 1'b0) begin
                    // Positive residual angle: rotate in positive direction
                    x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] - atan_lut(i[4:0]);
                end else begin
                    // Negative residual angle: rotate in negative direction
                    x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                    y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                    z_pipe[i+1] <= z_pipe[i] + atan_lut(i[4:0]);
                end
            end

            // Output registers
            cos <= sat16(x_pipe[16]);
            sin <= sat16(y_pipe[16]);
        end
    end

endmodule