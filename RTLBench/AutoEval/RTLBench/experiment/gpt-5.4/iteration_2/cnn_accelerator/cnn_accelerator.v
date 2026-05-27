module cnn_accelerator (
    clk,
    rst,
    start,
    ifm,
    w,
    ofm
);

    //--------------------------------------------------------------------------
    // Port declarations
    //--------------------------------------------------------------------------
    input         clk;
    input         rst;
    input         start;
    input  [127:0] ifm;   // Flattened 4x4 input feature map, 8 bits per element
    input  [71:0]  w;     // Flattened 3x3 kernel, 8 bits per element
    output reg [71:0] ofm; // Flattened 3x3 output feature map, 8 bits per element

    //--------------------------------------------------------------------------
    // Data layout on flattened buses
    //
    // ifm[r][c] -> ifm[((r*4+c)*8) +: 8]
    // w[r][c]   -> w[((r*3+c)*8) +: 8]
    // ofm[r][c] -> ofm[((r*3+c)*8) +: 8]
    //
    // Design requirement:
    // - 4x4 input feature map
    // - 2x2 convolution
    // - stride = 1
    // - output size = 3x3
    //
    // Since the kernel input bus is 3x3, only the upper-left 2x2 coefficients
    // are used for the 2x2 convolution:
    //   w00, w01
    //   w10, w11
    //--------------------------------------------------------------------------
    
    //--------------------------------------------------------------------------
    // Input feature map extraction
    //--------------------------------------------------------------------------
    wire [7:0] ifm00, ifm01, ifm02, ifm03;
    wire [7:0] ifm10, ifm11, ifm12, ifm13;
    wire [7:0] ifm20, ifm21, ifm22, ifm23;
    wire [7:0] ifm30, ifm31, ifm32, ifm33;

    assign ifm00 = ifm[7:0];
    assign ifm01 = ifm[15:8];
    assign ifm02 = ifm[23:16];
    assign ifm03 = ifm[31:24];

    assign ifm10 = ifm[39:32];
    assign ifm11 = ifm[47:40];
    assign ifm12 = ifm[55:48];
    assign ifm13 = ifm[63:56];

    assign ifm20 = ifm[71:64];
    assign ifm21 = ifm[79:72];
    assign ifm22 = ifm[87:80];
    assign ifm23 = ifm[95:88];

    assign ifm30 = ifm[103:96];
    assign ifm31 = ifm[111:104];
    assign ifm32 = ifm[119:112];
    assign ifm33 = ifm[127:120];

    //--------------------------------------------------------------------------
    // Kernel extraction
    // Only w00, w01, w10 and w11 are used by the 2x2 convolution.
    //--------------------------------------------------------------------------
    wire [7:0] w00, w01, w02;
    wire [7:0] w10, w11, w12;
    wire [7:0] w20, w21, w22;

    assign w00 = w[7:0];
    assign w01 = w[15:8];
    assign w02 = w[23:16];

    assign w10 = w[31:24];
    assign w11 = w[39:32];
    assign w12 = w[47:40];

    assign w20 = w[55:48];
    assign w21 = w[63:56];
    assign w22 = w[71:64];

    //--------------------------------------------------------------------------
    // Convolution products and sums
    // Each product is 8x8 -> 16 bits.
    // Sum of four 16-bit products requires up to 18 bits.
    //--------------------------------------------------------------------------
    wire [17:0] sum00, sum01, sum02;
    wire [17:0] sum10, sum11, sum12;
    wire [17:0] sum20, sum21, sum22;

    assign sum00 = (ifm00 * w00) + (ifm01 * w01) + (ifm10 * w10) + (ifm11 * w11);
    assign sum01 = (ifm01 * w00) + (ifm02 * w01) + (ifm11 * w10) + (ifm12 * w11);
    assign sum02 = (ifm02 * w00) + (ifm03 * w01) + (ifm12 * w10) + (ifm13 * w11);

    assign sum10 = (ifm10 * w00) + (ifm11 * w01) + (ifm20 * w10) + (ifm21 * w11);
    assign sum11 = (ifm11 * w00) + (ifm12 * w01) + (ifm21 * w10) + (ifm22 * w11);
    assign sum12 = (ifm12 * w00) + (ifm13 * w01) + (ifm22 * w10) + (ifm23 * w11);

    assign sum20 = (ifm20 * w00) + (ifm21 * w01) + (ifm30 * w10) + (ifm31 * w11);
    assign sum21 = (ifm21 * w00) + (ifm22 * w01) + (ifm31 * w10) + (ifm32 * w11);
    assign sum22 = (ifm22 * w00) + (ifm23 * w01) + (ifm32 * w10) + (ifm33 * w11);

    //--------------------------------------------------------------------------
    // Sequential output register
    // - Reset clears the output feature map
    // - When start is asserted, convolution results are captured
    // - Lower 8 bits of each accumulated sum are written to output
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ofm <= 72'b0;
        end else if (start) begin
            ofm[7:0]    <= sum00[7:0];
            ofm[15:8]   <= sum01[7:0];
            ofm[23:16]  <= sum02[7:0];

            ofm[31:24]  <= sum10[7:0];
            ofm[39:32]  <= sum11[7:0];
            ofm[47:40]  <= sum12[7:0];

            ofm[55:48]  <= sum20[7:0];
            ofm[63:56]  <= sum21[7:0];
            ofm[71:64]  <= sum22[7:0];
        end
    end

endmodule