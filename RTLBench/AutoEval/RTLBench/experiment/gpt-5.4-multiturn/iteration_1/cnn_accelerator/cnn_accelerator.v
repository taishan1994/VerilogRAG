module cnn_accelerator (
    input              clk,
    input              rst,
    input              start,
    input      [127:0] ifm,   // Flattened 4x4 input feature map, 8 bits per element
    input      [71:0]  w,     // Flattened 3x3 kernel, 8 bits per element
    output reg [71:0]  ofm    // Flattened 3x3 output feature map, 8 bits per element
);

    integer i, j;
    reg [17:0] acc;

    // -------------------------------------------------------------------------
    // Bus mapping
    // -------------------------------------------------------------------------
    // ifm[row][col] -> ifm[(row*4 + col)*8 +: 8], row=0..3, col=0..3
    // w[row][col]   -> w[(row*3 + col)*8 +: 8],   row=0..2, col=0..2
    // ofm[row][col] -> ofm[(row*3 + col)*8 +: 8], row=0..2, col=0..2
    //
    // Requirement asks for 2x2 convolution with stride 1 on a 4x4 IFM.
    // Therefore the output size is 3x3, and only the following kernel taps
    // are used:
    //   w[0][0], w[0][1], w[1][0], w[1][1]
    // -------------------------------------------------------------------------

    // Return one 8-bit IFM element from the flattened bus
    function [7:0] ifm_at;
        input [127:0] bus;
        input integer row;
        input integer col;
        integer base;
        begin
            base   = (row * 4 + col) * 8;
            ifm_at = bus[base + 7 -: 8];
        end
    endfunction

    // Return one 8-bit kernel element from the flattened bus
    function [7:0] w_at;
        input [71:0] bus;
        input integer row;
        input integer col;
        integer base;
        begin
            base = (row * 3 + col) * 8;
            w_at = bus[base + 7 -: 8];
        end
    endfunction

    // Saturate an 18-bit value to 8 bits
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
    // Computes all 3x3 output pixels when start is asserted.
    // Output retains its previous value when start is low.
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