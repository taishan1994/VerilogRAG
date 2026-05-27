module fft_8pt_16bit (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    output reg  signed [15:0] y_re,
    output reg  signed [15:0] y_im
);

    // ------------------------------------------------------------------------
    // 8-point, 16-bit complex FFT
    //
    // Interface behavior:
    // - The module captures 8 consecutive complex input samples.
    // - After 8 samples are stored, it computes and outputs one FFT bin per clock.
    // - A full 8-point transform therefore requires:
    //     8 cycles to load samples + 8 cycles to output FFT bins.
    // - There is no explicit input/output valid signal in the requested interface,
    //   so y_re/y_im are driven to zero while samples are being collected.
    // ------------------------------------------------------------------------

    localparam STATE_LOAD = 1'b0;
    localparam STATE_CALC = 1'b1;

    reg state;

    // Input sample buffers
    reg signed [15:0] sample_re [0:7];
    reg signed [15:0] sample_im [0:7];

    // Counters
    reg [2:0] load_idx;
    reg [2:0] calc_idx;

    // Current-bin DFT combinational result
    reg signed [35:0] sum_re_comb;
    reg signed [35:0] sum_im_comb;

    // Temporary variables for combinational DFT calculation
    integer n;
    integer tw_idx;
    reg signed [15:0] w_re;
    reg signed [15:0] w_im;
    reg signed [31:0] prod_rr;
    reg signed [31:0] prod_ii;
    reg signed [31:0] prod_ri;
    reg signed [31:0] prod_ir;
    reg signed [32:0] term_re;
    reg signed [32:0] term_im;

    // ------------------------------------------------------------------------
    // Twiddle factor lookup, Q1.15 format
    // W8^k = exp(-j*2*pi*k/8)
    // ------------------------------------------------------------------------
    function signed [15:0] twiddle_re;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: twiddle_re = 16'sd32767;   //  1.0000
                3'd1: twiddle_re = 16'sd23170;   //  0.7071
                3'd2: twiddle_re = 16'sd0;       //  0.0000
                3'd3: twiddle_re = -16'sd23170;  // -0.7071
                3'd4: twiddle_re = -16'sd32768;  // -1.0000
                3'd5: twiddle_re = -16'sd23170;  // -0.7071
                3'd6: twiddle_re = 16'sd0;       //  0.0000
                3'd7: twiddle_re = 16'sd23170;   //  0.7071
                default: twiddle_re = 16'sd0;
            endcase
        end
    endfunction

    function signed [15:0] twiddle_im;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: twiddle_im = 16'sd0;       //  0.0000
                3'd1: twiddle_im = -16'sd23170;  // -0.7071
                3'd2: twiddle_im = -16'sd32768;  // -1.0000
                3'd3: twiddle_im = -16'sd23170;  // -0.7071
                3'd4: twiddle_im = 16'sd0;       //  0.0000
                3'd5: twiddle_im = 16'sd23170;   //  0.7071
                3'd6: twiddle_im = 16'sd32767;   //  1.0000
                3'd7: twiddle_im = 16'sd23170;   //  0.7071
                default: twiddle_im = 16'sd0;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Saturation from wide signed value to 16-bit signed output
    // ------------------------------------------------------------------------
    function signed [15:0] sat16;
        input signed [35:0] val;
        begin
            if (val > 36'sd32767)
                sat16 = 16'sd32767;
            else if (val < -36'sd32768)
                sat16 = -16'sd32768;
            else
                sat16 = val[15:0];
        end
    endfunction

    // ------------------------------------------------------------------------
    // Combinational DFT for the currently selected FFT bin (calc_idx)
    // X[k] = sum(n=0..7) x[n] * W8^(k*n)
    // ------------------------------------------------------------------------
    always @* begin
        sum_re_comb = 36'sd0;
        sum_im_comb = 36'sd0;

        for (n = 0; n < 8; n = n + 1) begin
            tw_idx = (calc_idx * n) % 8;
            w_re   = twiddle_re(tw_idx[2:0]);
            w_im   = twiddle_im(tw_idx[2:0]);

            prod_rr = sample_re[n] * w_re;
            prod_ii = sample_im[n] * w_im;
            prod_ri = sample_re[n] * w_im;
            prod_ir = sample_im[n] * w_re;

            // Q1.15 multiply result scaled back to integer domain
            term_re = (prod_rr - prod_ii) >>> 15;
            term_im = (prod_ri + prod_ir) >>> 15;

            sum_re_comb = sum_re_comb + term_re;
            sum_im_comb = sum_im_comb + term_im;
        end
    end

    // ------------------------------------------------------------------------
    // Sequential control
    // ------------------------------------------------------------------------
    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state    <= STATE_LOAD;
            load_idx <= 3'd0;
            calc_idx <= 3'd0;
            y_re     <= 16'sd0;
            y_im     <= 16'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                sample_re[i] <= 16'sd0;
                sample_im[i] <= 16'sd0;
            end
        end else begin
            case (state)
                STATE_LOAD: begin
                    // Capture 8 sequential complex input samples
                    sample_re[load_idx] <= x_re;
                    sample_im[load_idx] <= x_im;

                    // Outputs are zero while loading inputs
                    y_re <= 16'sd0;
                    y_im <= 16'sd0;

                    if (load_idx == 3'd7) begin
                        load_idx <= 3'd0;
                        calc_idx <= 3'd0;
                        state    <= STATE_CALC;
                    end else begin
                        load_idx <= load_idx + 3'd1;
                    end
                end

                STATE_CALC: begin
                    // Output one FFT bin per clock
                    y_re <= sat16(sum_re_comb);
                    y_im <= sat16(sum_im_comb);

                    if (calc_idx == 3'd7) begin
                        calc_idx <= 3'd0;
                        state    <= STATE_LOAD;
                    end else begin
                        calc_idx <= calc_idx + 3'd1;
                    end
                end

                default: begin
                    state    <= STATE_LOAD;
                    load_idx <= 3'd0;
                    calc_idx <= 3'd0;
                    y_re     <= 16'sd0;
                    y_im     <= 16'sd0;
                end
            endcase
        end
    end

endmodule