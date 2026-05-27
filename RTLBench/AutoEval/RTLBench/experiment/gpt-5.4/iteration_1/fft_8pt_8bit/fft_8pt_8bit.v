module fft_8pt_8bit (
    input                   clk,
    input                   rst,
    input      signed [7:0] x_re,
    input      signed [7:0] x_im,
    output reg signed [7:0] y_re,
    output reg signed [7:0] y_im
);

    // -------------------------------------------------------------------------
    // 8-point complex FFT, serial frame interface
    //
    // Operation:
    // 1) Capture 8 consecutive complex input samples.
    // 2) Compute one 8-point FFT from the stored frame.
    // 3) Output 8 FFT bins sequentially, one bin per clock.
    // 4) Return to capture mode for the next frame.
    //
    // Numeric format:
    // - Inputs/outputs are signed 8-bit integers.
    // - Internal accumulation uses wider signed registers.
    // - Twiddle factors for +/-sqrt(2)/2 are approximated in Q1.7 using 90/128.
    // - Final outputs are saturated to the signed 8-bit range.
    // -------------------------------------------------------------------------

    localparam [1:0] STATE_CAPTURE = 2'd0;
    localparam [1:0] STATE_LOAD    = 2'd1;
    localparam [1:0] STATE_OUTPUT  = 2'd2;

    reg [1:0] state;

    // One frame of 8 complex input samples
    reg signed [7:0] xr [0:7];
    reg signed [7:0] xi [0:7];

    // Output buffer for one FFT frame
    reg signed [7:0] yr_buf [0:7];
    reg signed [7:0] yi_buf [0:7];

    reg [2:0] sample_cnt;
    reg [2:0] out_cnt;

    // Combinational FFT results before saturation
    reg signed [19:0] fft_re_comb [0:7];
    reg signed [19:0] fft_im_comb [0:7];

    integer k, n, i;
    reg [2:0] tw_idx;
    reg signed [19:0] sum_re;
    reg signed [19:0] sum_im;

    // -------------------------------------------------------------------------
    // Helper: multiply by sqrt(2)/2 approximately using 90/128 with rounding.
    // Input width is 10-bit to safely hold sums/differences such as x_re +/- x_im.
    // -------------------------------------------------------------------------
    function signed [15:0] mul_c90;
        input signed [9:0] val;
        reg   signed [17:0] prod;
        begin
            prod = val * 8'sd90;
            if (prod >= 0)
                mul_c90 = (prod + 18'sd64) >>> 7;
            else
                mul_c90 = (prod - 18'sd64) >>> 7;
        end
    endfunction

    // -------------------------------------------------------------------------
    // Twiddle multiplication real part:
    // (a + jb) * W8^m
    // -------------------------------------------------------------------------
    function signed [15:0] tw_mul_re;
        input signed [7:0] a;
        input signed [7:0] b;
        input [2:0] idx;
        reg signed [9:0] s_ab;
        reg signed [9:0] d_ab;
        begin
            s_ab = a + b;
            d_ab = a - b;
            case (idx)
                3'd0: tw_mul_re = a;                  // 1
                3'd1: tw_mul_re = mul_c90(s_ab);     // (a+b)/sqrt(2)
                3'd2: tw_mul_re = b;                  // -j
                3'd3: tw_mul_re = -mul_c90(d_ab);    // (-a+b)/sqrt(2)
                3'd4: tw_mul_re = -a;                 // -1
                3'd5: tw_mul_re = -mul_c90(s_ab);    // -(a+b)/sqrt(2)
                3'd6: tw_mul_re = -b;                 // +j
                3'd7: tw_mul_re = mul_c90(d_ab);     // (a-b)/sqrt(2)
                default: tw_mul_re = 16'sd0;
            endcase
        end
    endfunction

    // -------------------------------------------------------------------------
    // Twiddle multiplication imaginary part:
    // (a + jb) * W8^m
    // -------------------------------------------------------------------------
    function signed [15:0] tw_mul_im;
        input signed [7:0] a;
        input signed [7:0] b;
        input [2:0] idx;
        reg signed [9:0] s_ab;
        reg signed [9:0] d_ab;
        begin
            s_ab = a + b;
            d_ab = a - b;
            case (idx)
                3'd0: tw_mul_im = b;                  // 1
                3'd1: tw_mul_im = -mul_c90(d_ab);    // (-a+b)/sqrt(2)
                3'd2: tw_mul_im = -a;                 // -j
                3'd3: tw_mul_im = -mul_c90(s_ab);    // -(a+b)/sqrt(2)
                3'd4: tw_mul_im = -b;                 // -1
                3'd5: tw_mul_im = mul_c90(d_ab);     // (a-b)/sqrt(2)
                3'd6: tw_mul_im = a;                  // +j
                3'd7: tw_mul_im = mul_c90(s_ab);     // (a+b)/sqrt(2)
                default: tw_mul_im = 16'sd0;
            endcase
        end
    endfunction

    // Saturate wide signed value to signed 8-bit
    function signed [7:0] sat8;
        input signed [19:0] val;
        begin
            if (val > 20'sd127)
                sat8 = 8'sd127;
            else if (val < -20'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    // -------------------------------------------------------------------------
    // Full 8-point DFT computed combinationally from stored samples.
    // This avoids output timing problems and provides one output bin per cycle
    // during the output phase.
    // -------------------------------------------------------------------------
    always @(*) begin
        for (k = 0; k < 8; k = k + 1) begin
            sum_re = 20'sd0;
            sum_im = 20'sd0;
            for (n = 0; n < 8; n = n + 1) begin
                tw_idx = (k * n) & 3'b111;
                sum_re = sum_re + tw_mul_re(xr[n], xi[n], tw_idx);
                sum_im = sum_im + tw_mul_im(xr[n], xi[n], tw_idx);
            end
            fft_re_comb[k] = sum_re;
            fft_im_comb[k] = sum_im;
        end
    end

    // -------------------------------------------------------------------------
    // Sequential control
    // -------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= STATE_CAPTURE;
            sample_cnt <= 3'd0;
            out_cnt    <= 3'd0;
            y_re       <= 8'sd0;
            y_im       <= 8'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                xr[i]     <= 8'sd0;
                xi[i]     <= 8'sd0;
                yr_buf[i] <= 8'sd0;
                yi_buf[i] <= 8'sd0;
            end
        end else begin
            case (state)
                // -------------------------------------------------------------
                // Capture 8 input samples
                // -------------------------------------------------------------
                STATE_CAPTURE: begin
                    xr[sample_cnt] <= x_re;
                    xi[sample_cnt] <= x_im;
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    if (sample_cnt == 3'd7) begin
                        sample_cnt <= 3'd0;
                        state      <= STATE_LOAD;
                    end else begin
                        sample_cnt <= sample_cnt + 3'd1;
                    end
                end

                // -------------------------------------------------------------
                // Load saturated FFT results into output buffer.
                // The FFT uses the frame captured in the previous 8 cycles.
                // Also present the first output bin immediately.
                // -------------------------------------------------------------
                STATE_LOAD: begin
                    for (i = 0; i < 8; i = i + 1) begin
                        yr_buf[i] <= sat8(fft_re_comb[i]);
                        yi_buf[i] <= sat8(fft_im_comb[i]);
                    end

                    y_re    <= sat8(fft_re_comb[0]);
                    y_im    <= sat8(fft_im_comb[0]);
                    out_cnt <= 3'd1;
                    state   <= STATE_OUTPUT;
                end

                // -------------------------------------------------------------
                // Output remaining FFT bins, one per clock.
                // -------------------------------------------------------------
                STATE_OUTPUT: begin
                    y_re <= yr_buf[out_cnt];
                    y_im <= yi_buf[out_cnt];

                    if (out_cnt == 3'd7) begin
                        out_cnt <= 3'd0;
                        state   <= STATE_CAPTURE;
                    end else begin
                        out_cnt <= out_cnt + 3'd1;
                    end
                end

                default: begin
                    state      <= STATE_CAPTURE;
                    sample_cnt <= 3'd0;
                    out_cnt    <= 3'd0;
                    y_re       <= 8'sd0;
                    y_im       <= 8'sd0;
                end
            endcase
        end
    end

endmodule