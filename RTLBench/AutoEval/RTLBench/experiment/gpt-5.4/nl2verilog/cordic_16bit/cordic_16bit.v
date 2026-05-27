module cordic_16bit (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] z,
    output reg  [15:0] sin,
    output reg  [15:0] cos
);

    // ------------------------------------------------------------------------
    // 16-bit CORDIC sine/cosine generator
    //
    // Angle format:
    //   z is interpreted as a signed 16-bit "binary angle" value where:
    //     0x0000 =   0 degrees
    //     0x4000 = +90 degrees
    //     0x8000 = 180/-180 degrees
    //     0xC000 = -90 degrees
    //
    // Output format:
    //   sin/cos are signed 16-bit Q1.15 values.
    // ------------------------------------------------------------------------

    // Signed view of the input angle
    wire signed [15:0] z_in;
    assign z_in = z;

    // CORDIC gain compensation constant for Q1.15:
    // K = product(1/sqrt(1+2^(-2i))) for i=0..15 ~= 0.607252935
    // K * 2^15 ~= 19899
    localparam signed [16:0] CORDIC_K = 17'sd19899;

    // Angle constants in 16-bit binary-angle units
    localparam signed [15:0] ATAN_0  = 16'sd8192;  // atan(2^ 0)
    localparam signed [15:0] ATAN_1  = 16'sd4836;  // atan(2^-1)
    localparam signed [15:0] ATAN_2  = 16'sd2555;  // atan(2^-2)
    localparam signed [15:0] ATAN_3  = 16'sd1297;  // atan(2^-3)
    localparam signed [15:0] ATAN_4  = 16'sd651;   // atan(2^-4)
    localparam signed [15:0] ATAN_5  = 16'sd326;   // atan(2^-5)
    localparam signed [15:0] ATAN_6  = 16'sd163;   // atan(2^-6)
    localparam signed [15:0] ATAN_7  = 16'sd81;    // atan(2^-7)
    localparam signed [15:0] ATAN_8  = 16'sd41;    // atan(2^-8)
    localparam signed [15:0] ATAN_9  = 16'sd20;    // atan(2^-9)
    localparam signed [15:0] ATAN_10 = 16'sd10;    // atan(2^-10)
    localparam signed [15:0] ATAN_11 = 16'sd5;     // atan(2^-11)
    localparam signed [15:0] ATAN_12 = 16'sd3;     // atan(2^-12)
    localparam signed [15:0] ATAN_13 = 16'sd1;     // atan(2^-13)
    localparam signed [15:0] ATAN_14 = 16'sd1;     // atan(2^-14)
    localparam signed [15:0] ATAN_15 = 16'sd0;     // atan(2^-15)

    // ------------------------------------------------------------------------
    // Quadrant correction:
    // Bring the input angle into the CORDIC convergence range [-90, +90] deg.
    // For angles outside this range, rotate by 180 degrees and negate X.
    // ------------------------------------------------------------------------
    wire signed [16:0] x0;
    wire signed [16:0] y0;
    wire signed [15:0] z0;

    assign y0 = 17'sd0;
    assign x0 = (z_in >  16'sh4000 || z_in < 16'shC000) ? -CORDIC_K : CORDIC_K;
    assign z0 = (z_in >  16'sh4000) ? (z_in - 16'sh8000) :
                (z_in <  16'shC000) ? (z_in + 16'sh8000) :
                                      z_in;

    // ------------------------------------------------------------------------
    // 16 unrolled CORDIC iterations
    // Internal X/Y use 17 bits to provide margin during iteration.
    // ------------------------------------------------------------------------

    wire signed [16:0] x1,  y1;
    wire signed [15:0] z1;
    assign x1 = z0[15] ? (x0 + (y0 >>> 0)) : (x0 - (y0 >>> 0));
    assign y1 = z0[15] ? (y0 - (x0 >>> 0)) : (y0 + (x0 >>> 0));
    assign z1 = z0[15] ? (z0 + ATAN_0)     : (z0 - ATAN_0);

    wire signed [16:0] x2,  y2;
    wire signed [15:0] z2;
    assign x2 = z1[15] ? (x1 + (y1 >>> 1)) : (x1 - (y1 >>> 1));
    assign y2 = z1[15] ? (y1 - (x1 >>> 1)) : (y1 + (x1 >>> 1));
    assign z2 = z1[15] ? (z1 + ATAN_1)     : (z1 - ATAN_1);

    wire signed [16:0] x3,  y3;
    wire signed [15:0] z3;
    assign x3 = z2[15] ? (x2 + (y2 >>> 2)) : (x2 - (y2 >>> 2));
    assign y3 = z2[15] ? (y2 - (x2 >>> 2)) : (y2 + (x2 >>> 2));
    assign z3 = z2[15] ? (z2 + ATAN_2)     : (z2 - ATAN_2);

    wire signed [16:0] x4,  y4;
    wire signed [15:0] z4;
    assign x4 = z3[15] ? (x3 + (y3 >>> 3)) : (x3 - (y3 >>> 3));
    assign y4 = z3[15] ? (y3 - (x3 >>> 3)) : (y3 + (x3 >>> 3));
    assign z4 = z3[15] ? (z3 + ATAN_3)     : (z3 - ATAN_3);

    wire signed [16:0] x5,  y5;
    wire signed [15:0] z5;
    assign x5 = z4[15] ? (x4 + (y4 >>> 4)) : (x4 - (y4 >>> 4));
    assign y5 = z4[15] ? (y4 - (x4 >>> 4)) : (y4 + (x4 >>> 4));
    assign z5 = z4[15] ? (z4 + ATAN_4)     : (z4 - ATAN_4);

    wire signed [16:0] x6,  y6;
    wire signed [15:0] z6;
    assign x6 = z5[15] ? (x5 + (y5 >>> 5)) : (x5 - (y5 >>> 5));
    assign y6 = z5[15] ? (y5 - (x5 >>> 5)) : (y5 + (x5 >>> 5));
    assign z6 = z5[15] ? (z5 + ATAN_5)     : (z5 - ATAN_5);

    wire signed [16:0] x7,  y7;
    wire signed [15:0] z7;
    assign x7 = z6[15] ? (x6 + (y6 >>> 6)) : (x6 - (y6 >>> 6));
    assign y7 = z6[15] ? (y6 - (x6 >>> 6)) : (y6 + (x6 >>> 6));
    assign z7 = z6[15] ? (z6 + ATAN_6)     : (z6 - ATAN_6);

    wire signed [16:0] x8,  y8;
    wire signed [15:0] z8;
    assign x8 = z7[15] ? (x7 + (y7 >>> 7)) : (x7 - (y7 >>> 7));
    assign y8 = z7[15] ? (y7 - (x7 >>> 7)) : (y7 + (x7 >>> 7));
    assign z8 = z7[15] ? (z7 + ATAN_7)     : (z7 - ATAN_7);

    wire signed [16:0] x9,  y9;
    wire signed [15:0] z9;
    assign x9 = z8[15] ? (x8 + (y8 >>> 8)) : (x8 - (y8 >>> 8));
    assign y9 = z8[15] ? (y8 - (x8 >>> 8)) : (y8 + (x8 >>> 8));
    assign z9 = z8[15] ? (z8 + ATAN_8)     : (z8 - ATAN_8);

    wire signed [16:0] x10, y10;
    wire signed [15:0] z10;
    assign x10 = z9[15] ? (x9 + (y9 >>> 9)) : (x9 - (y9 >>> 9));
    assign y10 = z9[15] ? (y9 - (x9 >>> 9)) : (y9 + (x9 >>> 9));
    assign z10 = z9[15] ? (z9 + ATAN_9)     : (z9 - ATAN_9);

    wire signed [16:0] x11, y11;
    wire signed [15:0] z11;
    assign x11 = z10[15] ? (x10 + (y10 >>> 10)) : (x10 - (y10 >>> 10));
    assign y11 = z10[15] ? (y10 - (x10 >>> 10)) : (y10 + (x10 >>> 10));
    assign z11 = z10[15] ? (z10 + ATAN_10)      : (z10 - ATAN_10);

    wire signed [16:0] x12, y12;
    wire signed [15:0] z12;
    assign x12 = z11[15] ? (x11 + (y11 >>> 11)) : (x11 - (y11 >>> 11));
    assign y12 = z11[15] ? (y11 - (x11 >>> 11)) : (y11 + (x11 >>> 11));
    assign z12 = z11[15] ? (z11 + ATAN_11)      : (z11 - ATAN_11);

    wire signed [16:0] x13, y13;
    wire signed [15:0] z13;
    assign x13 = z12[15] ? (x12 + (y12 >>> 12)) : (x12 - (y12 >>> 12));
    assign y13 = z12[15] ? (y12 - (x12 >>> 12)) : (y12 + (x12 >>> 12));
    assign z13 = z12[15] ? (z12 + ATAN_12)      : (z12 - ATAN_12);

    wire signed [16:0] x14, y14;
    wire signed [15:0] z14;
    assign x14 = z13[15] ? (x13 + (y13 >>> 13)) : (x13 - (y13 >>> 13));
    assign y14 = z13[15] ? (y13 - (x13 >>> 13)) : (y13 + (x13 >>> 13));
    assign z14 = z13[15] ? (z13 + ATAN_13)      : (z13 - ATAN_13);

    wire signed [16:0] x15, y15;
    wire signed [15:0] z15;
    assign x15 = z14[15] ? (x14 + (y14 >>> 14)) : (x14 - (y14 >>> 14));
    assign y15 = z14[15] ? (y14 - (x14 >>> 14)) : (y14 + (x14 >>> 14));
    assign z15 = z14[15] ? (z14 + ATAN_14)      : (z14 - ATAN_14);

    wire signed [16:0] x16, y16;
    wire signed [15:0] z16;
    assign x16 = z15[15] ? (x15 + (y15 >>> 15)) : (x15 - (y15 >>> 15));
    assign y16 = z15[15] ? (y15 - (x15 >>> 15)) : (y15 + (x15 >>> 15));
    assign z16 = z15[15] ? (z15 + ATAN_15)      : (z15 - ATAN_15);

    // ------------------------------------------------------------------------
    // Saturation helper: convert internal 17-bit signed Q-format to 16-bit Q1.15
    // ------------------------------------------------------------------------
    function [15:0] sat16;
        input signed [16:0] val;
        begin
            if (val > 17'sd32767)
                sat16 = 16'h7FFF;
            else if (val < -17'sd32768)
                sat16 = 16'h8000;
            else
                sat16 = val[15:0];
        end
    endfunction

    wire [15:0] sin_next;
    wire [15:0] cos_next;

    assign sin_next = sat16(y16);
    assign cos_next = sat16(x16);

    // Registered outputs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 16'd0;
            cos <= 16'd0;
        end else begin
            sin <= sin_next;
            cos <= cos_next;
        end
    end

endmodule