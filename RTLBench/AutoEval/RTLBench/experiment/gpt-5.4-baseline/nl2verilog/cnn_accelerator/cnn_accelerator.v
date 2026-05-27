module cnn_accelerator (
    input              clk,
    input              rst,
    input              start,
    input      [127:0] ifm,   // Flattened 4x4 input feature map, 16 elements x 8 bits
    input      [71:0]  w,     // Flattened 3x3 kernel, 9 elements x 8 bits (only top-left 2x2 used)
    output reg [71:0]  ofm    // Flattened 3x3 output feature map, 9 elements x 8 bits
);

    // -------------------------------------------------------------------------
    // Flattened bus mapping:
    // ifm[(row*4 + col)*8 +: 8] corresponds to ifm[row][col]
    // w  [(row*3 + col)*8 +: 8] corresponds to w[row][col]
    // ofm[(row*3 + col)*8 +: 8] corresponds to ofm[row][col]
    //
    // Requirement specifies a 2x2 convolution with stride 1 on a 4x4 input,
    // producing a 3x3 output. Therefore, only w[0][0], w[0][1], w[1][0], w[1][1]
    // are used. The remaining kernel elements are ignored.
    // -------------------------------------------------------------------------

    reg [71:0] ofm_next;

    integer i, j;
    reg [17:0] acc;

    // Return one 8-bit IFM element from the flattened 4x4 input
    function [7:0] get_ifm;
        input [127:0] bus;
        input integer row;
        input integer col;
        begin
            get_ifm = bus[((row*4 + col)*8) +: 8];
        end
    endfunction

    // Return one 8-bit kernel element from the flattened 3x3 kernel
    function [7:0] get_w;
        input [71:0] bus;
        input integer row;
        input integer col;
        begin
            get_w = bus[((row*3 + col)*8) +: 8];
        end
    endfunction

    // Combinational convolution result
    always @(*) begin
        ofm_next = 72'd0;

        for (i = 0; i < 3; i = i + 1) begin
            for (j = 0; j < 3; j = j + 1) begin
                acc =
                    (get_ifm(ifm, i,   j  ) * get_w(w, 0, 0)) +
                    (get_ifm(ifm, i,   j+1) * get_w(w, 0, 1)) +
                    (get_ifm(ifm, i+1, j  ) * get_w(w, 1, 0)) +
                    (get_ifm(ifm, i+1, j+1) * get_w(w, 1, 1));

                // Store the lower 8 bits of the accumulation result
                ofm_next[((i*3 + j)*8) +: 8] = acc[7:0];
            end
        end
    end

    // Sequential output register
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ofm <= 72'd0;
        end else if (start) begin
            ofm <= ofm_next;
        end
    end

endmodule