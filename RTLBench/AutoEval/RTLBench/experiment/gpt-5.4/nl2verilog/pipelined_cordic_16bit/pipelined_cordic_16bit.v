module pipelined_cordic_16bit (
    clk,
    rst,
    z,
    sin,
    cos
);

    input  wire        clk;
    input  wire        rst;
    input  wire [15:0] z;
    output wire [15:0] sin;
    output wire [15:0] cos;

    // Internal fixed-point format:
    // x/y  : signed Q1.15-ish datapath with extra guard bits (18-bit total)
    // angle: 16-bit binary angle representation over 0 to 2*pi
    //
    // CORDIC gain compensation constant:
    // K ~= 0.607252935 * 32768 = 19898
    localparam signed [17:0] CORDIC_K = 18'sd19898;

    // Stage-0 registered inputs after quadrant pre-rotation
    reg signed [17:0] x0;
    reg signed [17:0] y0;
    reg signed [15:0] z0;

    // Pipeline interconnect
    wire signed [17:0] x1,  y1;
    wire signed [15:0] z1;

    wire signed [17:0] x2,  y2;
    wire signed [15:0] z2;

    wire signed [17:0] x3,  y3;
    wire signed [15:0] z3;

    wire signed [17:0] x4,  y4;
    wire signed [15:0] z4;

    wire signed [17:0] x5,  y5;
    wire signed [15:0] z5;

    wire signed [17:0] x6,  y6;
    wire signed [15:0] z6;

    wire signed [17:0] x7,  y7;
    wire signed [15:0] z7;

    wire signed [17:0] x8,  y8;
    wire signed [15:0] z8;

    wire signed [17:0] x9,  y9;
    wire signed [15:0] z9;

    wire signed [17:0] x10, y10;
    wire signed [15:0] z10;

    wire signed [17:0] x11, y11;
    wire signed [15:0] z11;

    wire signed [17:0] x12, y12;
    wire signed [15:0] z12;

    wire signed [17:0] x13, y13;
    wire signed [15:0] z13;

    wire signed [17:0] x14, y14;
    wire signed [15:0] z14;

    wire signed [17:0] x15, y15;
    wire signed [15:0] z15;

    wire signed [17:0] x16, y16;
    wire signed [15:0] z16;

    // Quadrant pre-rotation:
    // z is treated as a full-turn binary angle:
    //   0x0000 = 0 deg
    //   0x4000 = 90 deg
    //   0x8000 = 180 deg
    //   0xC000 = 270 deg
    //
    // This maps the residual angle into approximately 0..90 degrees
    // and selects a corresponding starting vector.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x0 <= 18'sd0;
            y0 <= 18'sd0;
            z0 <= 16'sd0;
        end else begin
            case (z[15:14])
                2'b00: begin
                    //   0 to  90 deg
                    x0 <=  CORDIC_K;
                    y0 <=  18'sd0;
                    z0 <=  $signed(z);
                end

                2'b01: begin
                    //  90 to 180 deg
                    x0 <=  18'sd0;
                    y0 <=  CORDIC_K;
                    z0 <=  $signed(z - 16'd16384);
                end

                2'b10: begin
                    // 180 to 270 deg
                    x0 <= -CORDIC_K;
                    y0 <=  18'sd0;
                    z0 <=  $signed(z - 16'd32768);
                end

                default: begin
                    // 270 to 360 deg
                    x0 <=  18'sd0;
                    y0 <= -CORDIC_K;
                    z0 <=  $signed(z - 16'd49152);
                end
            endcase
        end
    end

    // 16 pipelined CORDIC stages
    cordic_stage_16bit #(.SHIFT(0),  .ANGLE(16'sd8192)) u_stage0  (.clk(clk), .rst(rst), .x_in(x0),  .y_in(y0),  .z_in(z0),  .x_out(x1),  .y_out(y1),  .z_out(z1));
    cordic_stage_16bit #(.SHIFT(1),  .ANGLE(16'sd4836)) u_stage1  (.clk(clk), .rst(rst), .x_in(x1),  .y_in(y1),  .z_in(z1),  .x_out(x2),  .y_out(y2),  .z_out(z2));
    cordic_stage_16bit #(.SHIFT(2),  .ANGLE(16'sd2555)) u_stage2  (.clk(clk), .rst(rst), .x_in(x2),  .y_in(y2),  .z_in(z2),  .x_out(x3),  .y_out(y3),  .z_out(z3));
    cordic_stage_16bit #(.SHIFT(3),  .ANGLE(16'sd1297)) u_stage3  (.clk(clk), .rst(rst), .x_in(x3),  .y_in(y3),  .z_in(z3),  .x_out(x4),  .y_out(y4),  .z_out(z4));
    cordic_stage_16bit #(.SHIFT(4),  .ANGLE(16'sd651))  u_stage4  (.clk(clk), .rst(rst), .x_in(x4),  .y_in(y4),  .z_in(z4),  .x_out(x5),  .y_out(y5),  .z_out(z5));
    cordic_stage_16bit #(.SHIFT(5),  .ANGLE(16'sd326))  u_stage5  (.clk(clk), .rst(rst), .x_in(x5),  .y_in(y5),  .z_in(z5),  .x_out(x6),  .y_out(y6),  .z_out(z6));
    cordic_stage_16bit #(.SHIFT(6),  .ANGLE(16'sd163))  u_stage6  (.clk(clk), .rst(rst), .x_in(x6),  .y_in(y6),  .z_in(z6),  .x_out(x7),  .y_out(y7),  .z_out(z7));
    cordic_stage_16bit #(.SHIFT(7),  .ANGLE(16'sd81))   u_stage7  (.clk(clk), .rst(rst), .x_in(x7),  .y_in(y7),  .z_in(z7),  .x_out(x8),  .y_out(y8),  .z_out(z8));
    cordic_stage_16bit #(.SHIFT(8),  .ANGLE(16'sd41))   u_stage8  (.clk(clk), .rst(rst), .x_in(x8),  .y_in(y8),  .z_in(z8),  .x_out(x9),  .y_out(y9),  .z_out(z9));
    cordic_stage_16bit #(.SHIFT(9),  .ANGLE(16'sd20))   u_stage9  (.clk(clk), .rst(rst), .x_in(x9),  .y_in(y9),  .z_in(z9),  .x_out(x10), .y_out(y10), .z_out(z10));
    cordic_stage_16bit #(.SHIFT(10), .ANGLE(16'sd10))   u_stage10 (.clk(clk), .rst(rst), .x_in(x10), .y_in(y10), .z_in(z10), .x_out(x11), .y_out(y11), .z_out(z11));
    cordic_stage_16bit #(.SHIFT(11), .ANGLE(16'sd5))    u_stage11 (.clk(clk), .rst(rst), .x_in(x11), .y_in(y11), .z_in(z11), .x_out(x12), .y_out(y12), .z_out(z12));
    cordic_stage_16bit #(.SHIFT(12), .ANGLE(16'sd3))    u_stage12 (.clk(clk), .rst(rst), .x_in(x12), .y_in(y12), .z_in(z12), .x_out(x13), .y_out(y13), .z_out(z13));
    cordic_stage_16bit #(.SHIFT(13), .ANGLE(16'sd1))    u_stage13 (.clk(clk), .rst(rst), .x_in(x13), .y_in(y13), .z_in(z13), .x_out(x14), .y_out(y14), .z_out(z14));
    cordic_stage_16bit #(.SHIFT(14), .ANGLE(16'sd1))    u_stage14 (.clk(clk), .rst(rst), .x_in(x14), .y_in(y14), .z_in(z14), .x_out(x15), .y_out(y15), .z_out(z15));
    cordic_stage_16bit #(.SHIFT(15), .ANGLE(16'sd0))    u_stage15 (.clk(clk), .rst(rst), .x_in(x15), .y_in(y15), .z_in(z15), .x_out(x16), .y_out(y16), .z_out(z16));

    // Final 16-bit sine/cosine outputs
    // Values are already scaled to approximately signed Q1.15.
    assign cos = x16[15:0];
    assign sin = y16[15:0];

endmodule


module cordic_stage_16bit (
    clk,
    rst,
    x_in,
    y_in,
    z_in,
    x_out,
    y_out,
    z_out
);
    parameter integer SHIFT = 0;
    parameter signed [15:0] ANGLE = 16'sd0;

    input  wire                    clk;
    input  wire                    rst;
    input  wire signed [17:0]      x_in;
    input  wire signed [17:0]      y_in;
    input  wire signed [15:0]      z_in;
    output reg  signed [17:0]      x_out;
    output reg  signed [17:0]      y_out;
    output reg  signed [15:0]      z_out;

    wire signed [17:0] x_shift;
    wire signed [17:0] y_shift;

    assign x_shift = x_in >>> SHIFT;
    assign y_shift = y_in >>> SHIFT;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_out <= 18'sd0;
            y_out <= 18'sd0;
            z_out <= 16'sd0;
        end else begin
            if (z_in >= 0) begin
                x_out <= x_in - y_shift;
                y_out <= y_in + x_shift;
                z_out <= z_in - ANGLE;
            end else begin
                x_out <= x_in + y_shift;
                y_out <= y_in - x_shift;
                z_out <= z_in + ANGLE;
            end
        end
    end

endmodule