module fft_8pt_8bit (
    input            clk,
    input            rst,
    input      [7:0] x_re,
    input      [7:0] x_im,
    output reg [7:0] y_re,
    output reg [7:0] y_im
);

    // --------------------------------------------------------------------
    // 8-point complex FFT, 8-bit signed input/output
    //
    // Interface behavior:
    // - One complex input sample is captured per clock.
    // - After 8 samples are collected, one 8-point FFT is computed.
    // - FFT outputs are then produced sequentially:
    //     * bin 0 on the same clock that sample 7 is captured
    //     * bins 1..7 on the following 7 clocks
    //
    // Numeric format:
    // - Inputs are treated as signed 8-bit values.
    // - Twiddle factors are scaled by 128.
    // - FFT sums are shifted right by 7 before 8-bit saturation.
    // --------------------------------------------------------------------

    localparam LOAD_SAMPLES = 1'b0;
    localparam OUTPUT_BINS  = 1'b1;

    reg       state;
    reg [2:0] load_idx;
    reg [2:0] out_idx;

    integer m;

    // Signed views of input ports
    wire signed [7:0] x_re_s = x_re;
    wire signed [7:0] x_im_s = x_im;

    // Input frame storage
    reg signed [7:0] sample_re [0:7];
    reg signed [7:0] sample_im [0:7];

    // FFT output storage for one complete frame
    reg signed [7:0] fft_re [0:7];
    reg signed [7:0] fft_im [0:7];

    // --------------------------------------------------------------------
    // Twiddle lookup:
    // W8^(k*n) = exp(-j*2*pi*k*n/8)
    //
    // cos table scaled by 128:
    // { 128,  91,   0, -91, -128, -91,   0,  91 }
    //
    // sin table scaled by 128:
    // {   0,  91, 128,  91,    0, -91, -128, -91 }
    // --------------------------------------------------------------------
    function signed [8:0] twiddle_cos;
        input [2:0] k;
        input integer n;
        integer idx;
        begin
            idx = (k * n) & 7;
            case (idx)
                0: twiddle_cos =  9'sd128;
                1: twiddle_cos =  9'sd91;
                2: twiddle_cos =  9'sd0;
                3: twiddle_cos = -9'sd91;
                4: twiddle_cos = -9'sd128;
                5: twiddle_cos = -9'sd91;
                6: twiddle_cos =  9'sd0;
                7: twiddle_cos =  9'sd91;
                default: twiddle_cos = 9'sd0;
            endcase
        end
    endfunction

    function signed [8:0] twiddle_sin;
        input [2:0] k;
        input integer n;
        integer idx;
        begin
            idx = (k * n) & 7;
            case (idx)
                0: twiddle_sin =  9'sd0;
                1: twiddle_sin =  9'sd91;
                2: twiddle_sin =  9'sd128;
                3: twiddle_sin =  9'sd91;
                4: twiddle_sin =  9'sd0;
                5: twiddle_sin = -9'sd91;
                6: twiddle_sin = -9'sd128;
                7: twiddle_sin = -9'sd91;
                default: twiddle_sin = 9'sd0;
            endcase
        end
    endfunction

    // Saturate signed value to signed 8-bit range [-128, 127]
    function [7:0] sat8;
        input signed [19:0] val;
        begin
            if (val > 20'sd127)
                sat8 = 8'h7F;
            else if (val < -20'sd128)
                sat8 = 8'h80;
            else
                sat8 = val[7:0];
        end
    endfunction

    // --------------------------------------------------------------------
    // Compute one FFT real bin using stored samples 0..6 and the current
    // input sample as sample 7.
    //
    // Re{X[k]} = sum( xr*cos + xi*sin )
    // --------------------------------------------------------------------
    function signed [19:0] calc_bin_re;
        input [2:0] k;
        input signed [7:0] x7_re;
        input signed [7:0] x7_im;
        integer n;
        reg signed [19:0] acc;
        begin
            acc = 20'sd0;

            for (n = 0; n < 7; n = n + 1) begin
                acc = acc
                    + $signed(sample_re[n]) * $signed(twiddle_cos(k, n))
                    + $signed(sample_im[n]) * $signed(twiddle_sin(k, n));
            end

            acc = acc
                + $signed(x7_re) * $signed(twiddle_cos(k, 7))
                + $signed(x7_im) * $signed(twiddle_sin(k, 7));

            calc_bin_re = acc;
        end
    endfunction

    // --------------------------------------------------------------------
    // Compute one FFT imaginary bin using stored samples 0..6 and the
    // current input sample as sample 7.
    //
    // Im{X[k]} = sum( xi*cos - xr*sin )
    // --------------------------------------------------------------------
    function signed [19:0] calc_bin_im;
        input [2:0] k;
        input signed [7:0] x7_re;
        input signed [7:0] x7_im;
        integer n;
        reg signed [19:0] acc;
        begin
            acc = 20'sd0;

            for (n = 0; n < 7; n = n + 1) begin
                acc = acc
                    + $signed(sample_im[n]) * $signed(twiddle_cos(k, n))
                    - $signed(sample_re[n]) * $signed(twiddle_sin(k, n));
            end

            acc = acc
                + $signed(x7_im) * $signed(twiddle_cos(k, 7))
                - $signed(x7_re) * $signed(twiddle_sin(k, 7));

            calc_bin_im = acc;
        end
    endfunction

    // --------------------------------------------------------------------
    // Sequential control
    // --------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state    <= LOAD_SAMPLES;
            load_idx <= 3'd0;
            out_idx  <= 3'd0;
            y_re     <= 8'd0;
            y_im     <= 8'd0;

            for (m = 0; m < 8; m = m + 1) begin
                sample_re[m] <= 8'sd0;
                sample_im[m] <= 8'sd0;
                fft_re[m]    <= 8'sd0;
                fft_im[m]    <= 8'sd0;
            end
        end else begin
            case (state)
                LOAD_SAMPLES: begin
                    // Capture one complex input sample per cycle.
                    sample_re[load_idx] <= x_re_s;
                    sample_im[load_idx] <= x_im_s;

                    if (load_idx == 3'd7) begin
                        // Compute and store all 8 bins from the completed frame.
                        fft_re[0] <= sat8(calc_bin_re(3'd0, x_re_s, x_im_s) >>> 7);
                        fft_im[0] <= sat8(calc_bin_im(3'd0, x_re_s, x_im_s) >>> 7);
                        fft_re[1] <= sat8(calc_bin_re(3'd1, x_re_s, x_im_s) >>> 7);
                        fft_im[1] <= sat8(calc_bin_im(3'd1, x_re_s, x_im_s) >>> 7);
                        fft_re[2] <= sat8(calc_bin_re(3'd2, x_re_s, x_im_s) >>> 7);
                        fft_im[2] <= sat8(calc_bin_im(3'd2, x_re_s, x_im_s) >>> 7);
                        fft_re[3] <= sat8(calc_bin_re(3'd3, x_re_s, x_im_s) >>> 7);
                        fft_im[3] <= sat8(calc_bin_im(3'd3, x_re_s, x_im_s) >>> 7);
                        fft_re[4] <= sat8(calc_bin_re(3'd4, x_re_s, x_im_s) >>> 7);
                        fft_im[4] <= sat8(calc_bin_im(3'd4, x_re_s, x_im_s) >>> 7);
                        fft_re[5] <= sat8(calc_bin_re(3'd5, x_re_s, x_im_s) >>> 7);
                        fft_im[5] <= sat8(calc_bin_im(3'd5, x_re_s, x_im_s) >>> 7);
                        fft_re[6] <= sat8(calc_bin_re(3'd6, x_re_s, x_im_s) >>> 7);
                        fft_im[6] <= sat8(calc_bin_im(3'd6, x_re_s, x_im_s) >>> 7);
                        fft_re[7] <= sat8(calc_bin_re(3'd7, x_re_s, x_im_s) >>> 7);
                        fft_im[7] <= sat8(calc_bin_im(3'd7, x_re_s, x_im_s) >>> 7);

                        // Output bin 0 immediately on the 8th input sample.
                        y_re <= sat8(calc_bin_re(3'd0, x_re_s, x_im_s) >>> 7);
                        y_im <= sat8(calc_bin_im(3'd0, x_re_s, x_im_s) >>> 7);

                        // Next cycles output bins 1..7.
                        load_idx <= 3'd0;
                        out_idx  <= 3'd1;
                        state    <= OUTPUT_BINS;
                    end else begin
                        y_re <= 8'd0;
                        y_im <= 8'd0;
                        load_idx <= load_idx + 3'd1;
                    end
                end

                OUTPUT_BINS: begin
                    y_re <= fft_re[out_idx];
                    y_im <= fft_im[out_idx];

                    if (out_idx == 3'd7) begin
                        out_idx  <= 3'd0;
                        load_idx <= 3'd0;
                        state    <= LOAD_SAMPLES;
                    end else begin
                        out_idx <= out_idx + 3'd1;
                    end
                end

                default: begin
                    state    <= LOAD_SAMPLES;
                    load_idx <= 3'd0;
                    out_idx  <= 3'd0;
                    y_re     <= 8'd0;
                    y_im     <= 8'd0;
                end
            endcase
        end
    end

endmodule