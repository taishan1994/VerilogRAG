module fft_8pt_8bit (
    input              clk,
    input              rst,
    input      [7:0]   x_re,
    input      [7:0]   x_im,
    output reg [7:0]   y_re,
    output reg [7:0]   y_im
);

    // ------------------------------------------------------------------------
    // 8-point, 8-bit complex FFT
    //
    // Interface behavior:
    // - Accepts 8 complex input samples sequentially on x_re/x_im, one per clock.
    // - After 8 samples are collected, outputs 8 FFT bins sequentially on y_re/y_im,
    //   one per clock.
    // - Fixed-point twiddle factors are scaled by 128.
    // - Output is scaled back by >> 7 and saturated to 8-bit signed range.
    // ------------------------------------------------------------------------

    localparam LOAD_SAMPLES = 1'b0;
    localparam OUTPUT_BINS  = 1'b1;

    reg state;
    reg [2:0] load_idx;
    reg [2:0] out_idx;

    integer m;

    // Input sample storage
    reg signed [7:0] sample_re [0:7];
    reg signed [7:0] sample_im [0:7];

    // Combinational FFT accumulation for current output bin
    reg signed [19:0] acc_re;
    reg signed [19:0] acc_im;
    integer i;

    // ------------------------------------------------------------------------
    // Twiddle lookup functions
    // W8^(k*n) = exp(-j*2*pi*k*n/8)
    // cos/sin values scaled by 128:
    // cos:  {128,  91,   0, -91, -128, -91,   0,  91}
    // sin:  {  0,  91, 128,  91,    0, -91,-128, -91}
    // ------------------------------------------------------------------------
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
        input signed [12:0] val;
        begin
            if (val > 13'sd127)
                sat8 = 8'sh7F;
            else if (val < -13'sd128)
                sat8 = 8'sh80;
            else
                sat8 = val[7:0];
        end
    endfunction

    // ------------------------------------------------------------------------
    // Combinational DFT for selected output bin out_idx
    // Re{X[k]} = sum( xr*c + xi*s )
    // Im{X[k]} = sum( xi*c - xr*s )
    // ------------------------------------------------------------------------
    always @* begin
        acc_re = 20'sd0;
        acc_im = 20'sd0;

        for (i = 0; i < 8; i = i + 1) begin
            acc_re = acc_re
                   + (sample_re[i] * twiddle_cos(out_idx, i))
                   + (sample_im[i] * twiddle_sin(out_idx, i));

            acc_im = acc_im
                   + (sample_im[i] * twiddle_cos(out_idx, i))
                   - (sample_re[i] * twiddle_sin(out_idx, i));
        end
    end

    // ------------------------------------------------------------------------
    // Sequential control
    // ------------------------------------------------------------------------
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
                    // Capture one complex input sample per cycle
                    sample_re[load_idx] <= x_re;
                    sample_im[load_idx] <= x_im;

                    // Outputs are held at zero during loading
                    y_re <= 8'd0;
                    y_im <= 8'd0;

                    if (load_idx == 3'd7) begin
                        load_idx <= 3'd0;
                        out_idx  <= 3'd0;
                        state    <= OUTPUT_BINS;
                    end else begin
                        load_idx <= load_idx + 3'd1;
                    end
                end

                OUTPUT_BINS: begin
                    // Scale back by 128 and saturate to 8-bit signed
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