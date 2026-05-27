module cordic_16bit (
    input             clk,
    input             rst,
    input      [15:0] z,
    output reg [15:0] sin,
    output reg [15:0] cos
);

    // ------------------------------------------------------------------------
    // 16-bit CORDIC sine/cosine generator
    //
    // Angle format:
    //   z is a 16-bit unsigned binary angle where:
    //     0x0000 =   0 degrees
    //     0x4000 =  90 degrees
    //     0x8000 = 180 degrees
    //     0xC000 = 270 degrees
    //
    // Output format:
    //   sin/cos are signed 16-bit values.
    //   The output magnitude is scaled to the CORDIC gain compensation constant:
    //     K * 2^13 ~= 0.607252935 * 8192 ~= 4974 = 16'h136E
    //
    // Architecture:
    //   16-stage pipelined rotation-mode CORDIC.
    //   Full 0..360 degree coverage is achieved by selecting the initial vector
    //   from the quadrant and rotating only within 0..90 degrees.
    // ------------------------------------------------------------------------

    // Pipeline registers
    reg signed [17:0] x_pipe [0:16];
    reg signed [17:0] y_pipe [0:16];
    reg signed [15:0] z_pipe [0:16];

    integer i;

    // K compensation constant scaled by 2^13
    localparam signed [17:0] CORDIC_K = 18'sd4974; // 16'h136E

    // Angle table in 16-bit binary-angle units (65536 counts per turn)
    function [15:0] atan_lut;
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

    // Saturate 18-bit signed value to 16-bit signed range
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
            // Select the initial vector from the quadrant so the residual angle
            // is always in the first quadrant (0..90 degrees), which is safely
            // inside the CORDIC convergence range.
            // ----------------------------------------------------------------
            case (z[15:14])
                2'b00: begin
                    //   0 ..  90 degrees
                    x_pipe[0] <=  CORDIC_K;
                    y_pipe[0] <=  18'sd0;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end
                2'b01: begin
                    //  90 .. 180 degrees
                    x_pipe[0] <=  18'sd0;
                    y_pipe[0] <=  CORDIC_K;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end
                2'b10: begin
                    // 180 .. 270 degrees
                    x_pipe[0] <= -CORDIC_K;
                    y_pipe[0] <=  18'sd0;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end
                default: begin
                    // 270 .. 360 degrees
                    x_pipe[0] <=  18'sd0;
                    y_pipe[0] <= -CORDIC_K;
                    z_pipe[0] <=  {2'b00, z[13:0]};
                end
            endcase

            // ----------------------------------------------------------------
            // 16 CORDIC iterations
            // ----------------------------------------------------------------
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