module cnn_accelerator (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] ifm [0:3][0:3],
    input  wire [7:0] w   [0:2][0:2],
    output reg  [7:0] ofm [0:2][0:2]
);

    integer i, j;
    reg [17:0] acc;

    // 2x2 convolution, stride = 1
    // Note:
    // - The provided kernel input is 3x3, but the required output size is 3x3
    //   for a 4x4 input, which matches a 2x2 convolution.
    // - Therefore, only w[0][0], w[0][1], w[1][0], and w[1][1] are used.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Clear output feature map on reset
            for (i = 0; i < 3; i = i + 1) begin
                for (j = 0; j < 3; j = j + 1) begin
                    ofm[i][j] <= 8'd0;
                end
            end
        end
        else if (start) begin
            // Compute 3x3 output feature map
            for (i = 0; i < 3; i = i + 1) begin
                for (j = 0; j < 3; j = j + 1) begin
                    acc =
                        {2'b00, (ifm[i][j]     * w[0][0])} +
                        {2'b00, (ifm[i][j+1]   * w[0][1])} +
                        {2'b00, (ifm[i+1][j]   * w[1][0])} +
                        {2'b00, (ifm[i+1][j+1] * w[1][1])};

                    // Truncate accumulated result to 8 bits
                    ofm[i][j] <= acc[7:0];
                end
            end
        end
    end

endmodule