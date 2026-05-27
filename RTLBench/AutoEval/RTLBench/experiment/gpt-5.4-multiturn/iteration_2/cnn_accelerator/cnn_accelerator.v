module cnn_accelerator (
    input              clk,
    input              rst,
    input              start,
    input      [127:0] ifm,   // Flattened 4x4 input feature map: 16 elements x 8 bits
    input      [71:0]  w,     // Flattened 3x3 kernel: 9 elements x 8 bits
    output reg [71:0]  ofm    // Flattened 3x3 output feature map: 9 elements x 8 bits
);

    integer i, j;
    reg [17:0] acc;

    // -------------------------------------------------------------------------
    // Bus mapping
    // -------------------------------------------------------------------------
    // IFM element mapping:
    //   ifm[row][col] = ifm[((row*4 + col)*8) +: 8], row=0..3, col=0..3
    //
    // Kernel element mapping:
    //   w[row][col]   = w[((row*3 + col)*8) +: 8],   row=0..2, col=0..2
    //
    // OFM element mapping:
    //   ofm[row][col] = ofm[((row*3 + col)*8) +: 8], row=0..2, col=0..2
    //
    // Design requirement:
    // - 2x2 convolution
    // - stride = 1
    // - input feature map size = 4x4
    // - output feature map size = 3x3
    //
    // Therefore, only these kernel taps are used:
    //   w[0][0], w[0][1], w[1][0], w[1][1]
    // -------------------------------------------------------------------------

    // Read one 8-bit IFM element from flattened input bus
    function [7:0] ifm_at;
        input [127:0] bus;
        input integer row;
        input integer col;
        integer base;
        begin
            base   = (row * 4 + col) * 8;
            ifm_at = bus[base +: 8];
        end
    endfunction

    // Read one 8-bit kernel element from flattened kernel bus
    function [7:0] w_at;
        input [71:0] bus;
        input integer row;
        input integer col;
        integer base;
        begin
            base = (row * 3 + col) * 8;
            w_at = bus[base +: 8];
        end
    endfunction

    // Saturate 18-bit accumulated result to 8 bits
    function [7:0] sat8;
        input [17:0] value;
        begin
            if (value > 18'd255)
                sat8 = 8'hFF;
            else
                sat8 = value[7:0];
        end
    endfunction

    // -------------------------------------------------------------------------
    // Sequential convolution
    // - On reset: clear output feature map
    // - On start: compute all 3x3 output pixels in one clock cycle
    // - When start is low: hold previous output
    // -------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ofm <= 72'd0;
        end else if (start) begin
            for (i = 0; i < 3; i = i + 1) begin
                for (j = 0; j < 3; j = j + 1) begin
                    acc = (ifm_at(ifm, i,   j  ) * w_at(w, 0, 0)) +
                          (ifm_at(ifm, i,   j+1) * w_at(w, 0, 1)) +
                          (ifm_at(ifm, i+1, j  ) * w_at(w, 1, 0)) +
                          (ifm_at(ifm, i+1, j+1) * w_at(w, 1, 1));

                    ofm[((i * 3 + j) * 8) +: 8] <= sat8(acc);
                end
            end
        end
    end

endmodule