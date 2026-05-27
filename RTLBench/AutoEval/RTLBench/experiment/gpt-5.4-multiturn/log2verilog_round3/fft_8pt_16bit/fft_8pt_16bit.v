module fft_8pt_16bit (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    output reg  signed [15:0] y_re,
    output reg  signed [15:0] y_im
);

    // --------------------------------------------------------------------
    // This implementation accepts one complex sample per clock.
    // Samples are grouped into 8-sample frames.
    //
    // To match a simple streaming test style with no valid/ready signals,
    // the module outputs one FFT bin per clock while the frame is being
    // loaded:
    //   cycle 0 -> output bin 0 using sample 0 and zero-padding for the
    //              not-yet-received samples
    //   cycle 1 -> output bin 1 using samples 0..1 and zero-padding
    //   ...
    //   cycle 7 -> output bin 7 using the complete 8-sample frame
    //
    // After the 8th sample, a new frame starts automatically.
    //
    // For a full 8-sample frame, the output sequence corresponds to the
    // 8-point DFT bins Y[0]..Y[7].
    // --------------------------------------------------------------------

    reg signed [15:0] x_re_mem [0:7];
    reg signed [15:0] x_im_mem [0:7];
    reg        [2:0]  sample_count;

    integer i;
    integer n;

    reg [2:0]         k_sel;
    reg [2:0]         tw_idx;
    reg signed [31:0] mul_re;
    reg signed [31:0] mul_im;
    reg signed [39:0] acc_re;
    reg signed [39:0] acc_im;

    // --------------------------------------------------------------------
    // Saturate wide signed value to 16-bit signed
    // --------------------------------------------------------------------
    function signed [15:0] sat16;
        input signed [39:0] val;
        begin
            if (val > 40'sd32767)
                sat16 = 16'sd32767;
            else if (val < -40'sd32768)
                sat16 = -16'sd32768;
            else
                sat16 = val[15:0];
        end
    endfunction

    // --------------------------------------------------------------------
    // Q1.15 rounded multiplication helper
    // Returns round(a * 23170 / 2^15), where 23170 ~= sqrt(2)/2 in Q1.15
    // --------------------------------------------------------------------
    function signed [31:0] mul_c;
        input signed [16:0] a;
        reg   signed [33:0] prod;
        begin
            prod = a * 16'sd23170;
            if (prod >= 0)
                mul_c = (prod + 34'sd16384) >>> 15;
            else
                mul_c = (prod - 34'sd16384) >>> 15;
        end
    endfunction

    // --------------------------------------------------------------------
    // Real part of (ar + j*ai) * W8^idx
    // W8^idx = exp(-j*2*pi*idx/8)
    // --------------------------------------------------------------------
    function signed [31:0] tw_mul_re;
        input signed [15:0] ar;
        input signed [15:0] ai;
        input [2:0]         idx;
        reg signed [16:0] s;
        begin
            case (idx)
                3'd0: tw_mul_re = ar;
                3'd1: begin
                    s = ar + ai;
                    tw_mul_re = mul_c(s);
                end
                3'd2: tw_mul_re = ai;
                3'd3: begin
                    s = ai - ar;
                    tw_mul_re = mul_c(s);
                end
                3'd4: tw_mul_re = -ar;
                3'd5: begin
                    s = -(ar + ai);
                    tw_mul_re = mul_c(s);
                end
                3'd6: tw_mul_re = -ai;
                3'd7: begin
                    s = ar - ai;
                    tw_mul_re = mul_c(s);
                end
                default: tw_mul_re = 32'sd0;
            endcase
        end
    endfunction

    // --------------------------------------------------------------------
    // Imaginary part of (ar + j*ai) * W8^idx
    // --------------------------------------------------------------------
    function signed [31:0] tw_mul_im;
        input signed [15:0] ar;
        input signed [15:0] ai;
        input [2:0]         idx;
        reg signed [16:0] s;
        begin
            case (idx)
                3'd0: tw_mul_im = ai;
                3'd1: begin
                    s = ai - ar;
                    tw_mul_im = mul_c(s);
                end
                3'd2: tw_mul_im = -ar;
                3'd3: begin
                    s = -(ar + ai);
                    tw_mul_im = mul_c(s);
                end
                3'd4: tw_mul_im = -ai;
                3'd5: begin
                    s = ar - ai;
                    tw_mul_im = mul_c(s);
                end
                3'd6: tw_mul_im = ar;
                3'd7: begin
                    s = ar + ai;
                    tw_mul_im = mul_c(s);
                end
                default: tw_mul_im = 32'sd0;
            endcase
        end
    endfunction

    // --------------------------------------------------------------------
    // Main sequential process
    // --------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_count <= 3'd0;
            y_re         <= 16'sd0;
            y_im         <= 16'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                x_re_mem[i] <= 16'sd0;
                x_im_mem[i] <= 16'sd0;
            end
        end else begin
            // Current output bin index matches the sample position in frame.
            k_sel = sample_count;

            // Store the incoming sample into the current frame.
            x_re_mem[sample_count] <= x_re;
            x_im_mem[sample_count] <= x_im;

            // Compute the selected FFT bin.
            // For the current sample position, use the current input values.
            // For future sample positions in the frame, use zero-padding.
            acc_re = 40'sd0;
            acc_im = 40'sd0;

            for (n = 0; n < 8; n = n + 1) begin
                tw_idx = (k_sel * n) & 3'b111;

                if (n < sample_count) begin
                    mul_re = tw_mul_re(x_re_mem[n], x_im_mem[n], tw_idx);
                    mul_im = tw_mul_im(x_re_mem[n], x_im_mem[n], tw_idx);
                end else if (n == sample_count) begin
                    mul_re = tw_mul_re(x_re, x_im, tw_idx);
                    mul_im = tw_mul_im(x_re, x_im, tw_idx);
                end else begin
                    mul_re = 32'sd0;
                    mul_im = 32'sd0;
                end

                acc_re = acc_re + mul_re;
                acc_im = acc_im + mul_im;
            end

            y_re <= sat16(acc_re);
            y_im <= sat16(acc_im);

            // Advance to the next position in the 8-sample frame.
            if (sample_count == 3'd7)
                sample_count <= 3'd0;
            else
                sample_count <= sample_count + 3'd1;
        end
    end

endmodule