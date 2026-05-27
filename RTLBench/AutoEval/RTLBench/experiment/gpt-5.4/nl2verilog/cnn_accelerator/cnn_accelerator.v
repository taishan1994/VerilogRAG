module cnn_accelerator (
    clk,
    rst,
    start,
    ifm,
    w,
    ofm
);

    input              clk;
    input              rst;
    input              start;
    input      [127:0] ifm;  // Flattened 4x4x8 input feature map
    input      [71:0]  w;    // Flattened 3x3x8 kernel, only w[0:1][0:1] used for 2x2 convolution
    output reg [71:0]  ofm;  // Flattened 3x3x8 output feature map

    reg [17:0] sum;

    integer r;
    integer c;

    // -------------------------------------------------------------------------
    // Flattened array mapping
    // ifm[row][col] = ifm[((row*4 + col)*8) +: 8]
    // w[row][col]   = w[((row*3 + col)*8) +: 8]
    // ofm[row][col] = ofm[((row*3 + col)*8) +: 8]
    //
    // 2x2 convolution, stride = 1:
    // ofm[r][c] = ifm[r][c]   * w[0][0] +
    //             ifm[r][c+1] * w[0][1] +
    //             ifm[r+1][c] * w[1][0] +
    //             ifm[r+1][c+1] * w[1][1]
    //
    // Note:
    // - Although kernel input is sized as 3x3, this design uses only the
    //   upper-left 2x2 coefficients to satisfy the 2x2 convolution requirement.
    // - The accumulated result is truncated to 8 bits.
    // -------------------------------------------------------------------------

    function [7:0] get_ifm;
        input [127:0] data;
        input integer row;
        input integer col;
        integer idx;
        begin
            idx = (row * 4 + col) * 8;
            get_ifm = data[idx +: 8];
        end
    endfunction

    function [7:0] get_w;
        input [71:0] data;
        input integer row;
        input integer col;
        integer idx;
        begin
            idx = (row * 3 + col) * 8;
            get_w = data[idx +: 8];
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ofm <= 72'd0;
        end else if (start) begin
            for (r = 0; r < 3; r = r + 1) begin
                for (c = 0; c < 3; c = c + 1) begin
                    sum =
                        (get_ifm(ifm, r,     c    ) * get_w(w, 0, 0)) +
                        (get_ifm(ifm, r,     c + 1) * get_w(w, 0, 1)) +
                        (get_ifm(ifm, r + 1, c    ) * get_w(w, 1, 0)) +
                        (get_ifm(ifm, r + 1, c + 1) * get_w(w, 1, 1));

                    ofm[((r * 3 + c) * 8) +: 8] <= sum[7:0];
                end
            end
        end
    end

endmodule