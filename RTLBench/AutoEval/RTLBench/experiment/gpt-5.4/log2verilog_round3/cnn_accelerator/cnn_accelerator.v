module cnn_accelerator (
    clk,
    rst,
    start,
    ifm,
    w,
    ofm
);

    //-------------------------------------------------------------------------
    // Port declarations
    //-------------------------------------------------------------------------
    input         clk;
    input         rst;
    input         start;
    input  [127:0] ifm;   // Flattened 4x4 input feature map, 8-bit per element
    input  [71:0]  w;     // Flattened 3x3 kernel, 8-bit per element
    output reg [71:0] ofm; // Flattened 3x3 output feature map, 8-bit per element

    //-------------------------------------------------------------------------
    // Data mapping on flattened buses
    //-------------------------------------------------------------------------
    // ifm[r][c] is stored at ifm[(r*4+c)*8 +: 8]
    // w[r][c]   is stored at w[(r*3+c)*8 +: 8]
    // ofm[r][c] is stored at ofm[(r*3+c)*8 +: 8]
    //
    // Design requirement summary:
    // - Input feature map size : 4x4
    // - Convolution kernel size: 2x2
    // - Stride               : 1
    // - Output feature map   : 3x3
    //
    // Note:
    // The kernel input bus is defined as 3x3 in the interface. For the required
    // 2x2 convolution, only the upper-left 2x2 kernel coefficients are used:
    //
    //   w00 w01
    //   w10 w11
    //-------------------------------------------------------------------------

    //-------------------------------------------------------------------------
    // Input feature map extraction
    //-------------------------------------------------------------------------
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

    //-------------------------------------------------------------------------
    // Kernel extraction
    // Only the upper-left 2x2 weights are used by the 2x2 convolution.
    //-------------------------------------------------------------------------
    wire [7:0] w00, w01;
    wire [7:0] w10, w11;

    assign w00 = w[7:0];
    assign w01 = w[15:8];
    assign w10 = w[31:24];
    assign w11 = w[39:32];

    //-------------------------------------------------------------------------
    // Convolution sums
    // Each multiplication is 8x8 -> 16 bits.
    // Sum of four products fits within 18 bits.
    //-------------------------------------------------------------------------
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

    //-------------------------------------------------------------------------
    // Output register
    // - rst   : clears all outputs
    // - start : captures one full 3x3 convolution result
    // The low 8 bits of each accumulation are written to the output bus.
    //-------------------------------------------------------------------------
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