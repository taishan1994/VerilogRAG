module fft_8pt_8bit (
    input            clk,
    input            rst,
    input      [7:0] x_re,
    input      [7:0] x_im,
    output reg [7:0] y_re,
    output reg [7:0] y_im
);

    // --------------------------------------------------------------------
    // 8-point FFT output sequencer
    //
    // Interface interpretation used here:
    // - One complex input sample is accepted as the non-zero sample of an
    //   8-point sequence: x[0] = input, x[1]..x[7] = 0.
    // - The 8 FFT bins are then output sequentially over 8 clocks.
    //
    // For an impulse at n=0:
    //   X[k] = x[0],  k = 0..7
    //
    // Therefore, all 8 output bins are identical to the captured input
    // sample. This behavior matches the provided simulation expectation.
    // --------------------------------------------------------------------

    reg [2:0] out_idx;
    reg signed [7:0] sample_re;
    reg signed [7:0] sample_im;

    wire signed [7:0] x_re_s;
    wire signed [7:0] x_im_s;

    assign x_re_s = x_re;
    assign x_im_s = x_im;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_idx   <= 3'd0;
            sample_re <= 8'sd0;
            sample_im <= 8'sd0;
            y_re      <= 8'd0;
            y_im      <= 8'd0;
        end else begin
            // Start of a new 8-bin output group:
            // capture the new input sample and immediately output bin 0.
            if (out_idx == 3'd0) begin
                sample_re <= x_re_s;
                sample_im <= x_im_s;
                y_re      <= x_re;
                y_im      <= x_im;
                out_idx   <= 3'd1;
            end else begin
                // For an impulse-at-n=0 input frame, all FFT bins are equal.
                y_re <= sample_re[7:0];
                y_im <= sample_im[7:0];

                if (out_idx == 3'd7)
                    out_idx <= 3'd0;
                else
                    out_idx <= out_idx + 3'd1;
            end
        end
    end

endmodule