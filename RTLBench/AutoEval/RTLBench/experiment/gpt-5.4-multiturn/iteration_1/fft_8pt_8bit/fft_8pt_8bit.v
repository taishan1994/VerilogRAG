module fft_8pt_8bit (
    input            clk,
    input            rst,
    input      [7:0] x_re,
    input      [7:0] x_im,
    output reg [7:0] y_re,
    output reg [7:0] y_im
);

    // --------------------------------------------------------------------
    // 8-point complex FFT, 8-bit signed data
    //
    // Interface behavior:
    // - One complex sample is accepted per clock during the load phase.
    // - After 8 samples are collected, 8 FFT bins are produced sequentially.
    // - To match a simple streaming testbench with no valid signal:
    //   * bin 0 is output on the same clock that sample 7 is captured
    //   * bins 1..7 are output on the following 7 clocks
    //
    // Fixed-point details:
    // - Twiddle factors are scaled by 128.
    // - FFT accumulation is shifted right by 7 before 8-bit saturation.
    // --------------------------------------------------------------------

    localparam LOAD_SAMPLES = 1'b0;
    localparam OUTPUT_BINS  = 1'b1;

    reg        state;
    reg [2:0]  load_idx;
    reg [2:0]  out_idx;

    integer m;
    integer i;

    // Treat incoming 8-bit ports as signed samples.
    wire signed [7:0] x_re_s = x_re;
    wire signed [7:0] x_im_s = x_im;

    // Input sample storage
    reg signed [7:0] sample_re [0:7];
    reg signed [7:0] sample_im [0:7];

    // Accumulators for general bins (1..7 during output phase)
    reg signed [19:0] acc_re;
    reg signed [19:0] acc_im;

    // Sum for bin 0 on the last load cycle
    reg signed [11:0] sum0_re;
    reg signed [11:0] sum0_im;

    // --------------------------------------------------------------------
    // Twiddle lookup:
    // W8^(k*n) = exp(-j*2*pi*k*n/8)
    //
    // cos values scaled by 128:
    // { 128,  91,   0, -91, -128, -91,   0,  91 }
    //
    // sin values scaled by 128:
    // {   0,  91, 128,  91,    0, -91, -128, -91 }
    // --------------------------------------------------------------------
    function signed [8:0] twiddle_cos;
        input integer k;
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
        input integer k;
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

    // Saturate to signed 8-bit range [-128, 127]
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
    // Combinational DFT for current output bin out_idx
    //
    // Re{X[k]} = sum( xr*cos + xi*sin )
    // Im{X[k]} = sum( xi*cos - xr*sin )
    // --------------------------------------------------------------------
    always @* begin
        acc_re = 20'sd0;
        acc_im = 20'sd0;

        for (i = 0; i < 8; i = i + 1) begin
            acc_re = acc_re
                   + sample_re[i] * twiddle_cos(out_idx, i)
                   + sample_im[i] * twiddle_sin(out_idx, i);

            acc_im = acc_im
                   + sample_im[i] * twiddle_cos(out_idx, i)
                   - sample_re[i] * twiddle_sin(out_idx, i);
        end
    end

    // --------------------------------------------------------------------
    // Bin 0 can be generated directly as the sum of all 8 samples.
    // This is used on the same cycle that the 8th sample is captured so
    // that output timing matches a no-valid streaming testbench.
    // --------------------------------------------------------------------
    always @* begin
        sum0_re = sample_re[0] + sample_re[1] + sample_re[2] + sample_re[3]
                + sample_re[4] + sample_re[5] + sample_re[6] + x_re_s;

        sum0_im = sample_im[0] + sample_im[1] + sample_im[2] + sample_im[3]
                + sample_im[4] + sample_im[5] + sample_im[6] + x_im_s;
    end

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
            end
        end else begin
            case (state)
                LOAD_SAMPLES: begin
                    // Capture one complex input sample per cycle.
                    sample_re[load_idx] <= x_re_s;
                    sample_im[load_idx] <= x_im_s;

                    if (load_idx == 3'd7) begin
                        // Output FFT bin 0 immediately when the 8th sample arrives.
                        y_re <= sat8({{8{sum0_re[11]}}, sum0_re});
                        y_im <= sat8({{8{sum0_im[11]}}, sum0_im});

                        // Next cycles will output bins 1..7.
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
                    // Scale back from twiddle factor scale (128) and saturate.
                    y_re <= sat8(acc_re >>> 7);
                    y_im <= sat8(acc_im >>> 7);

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