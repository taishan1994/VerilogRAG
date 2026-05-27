module fft_8pt_16bit (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    output reg  signed [15:0] y_re,
    output reg  signed [15:0] y_im
);

    // --------------------------------------------------------------------
    // Input frame buffer
    // One complex input sample is accepted per clock.
    // After 8 samples are collected, the 8-point FFT is computed and
    // the 8 frequency bins are output sequentially, one bin per clock.
    // --------------------------------------------------------------------
    reg signed [15:0] x_re_mem [0:7];
    reg signed [15:0] x_im_mem [0:7];

    // Precomputed FFT result buffer
    reg signed [15:0] fft_re_mem [0:7];
    reg signed [15:0] fft_im_mem [0:7];

    // --------------------------------------------------------------------
    // Control
    // loading    = 1: collecting 8 input samples
    // loading    = 0: outputting 8 FFT bins
    // sample_count counts input samples 0..7
    // out_idx      counts output bins   0..7
    // --------------------------------------------------------------------
    reg       loading;
    reg [2:0] sample_count;
    reg [2:0] out_idx;

    // --------------------------------------------------------------------
    // Temporary variables for sequential computation
    // --------------------------------------------------------------------
    integer i;
    integer k;
    integer n;

    reg [2:0] tw_idx;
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
    // Real part of (ar + j*ai) * W8^idx, where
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
    //
    // Loading phase:
    //   - collect 8 complex samples
    //   - when the 8th sample arrives, compute all 8 FFT bins
    //   - output bin 0 immediately
    //
    // Output phase:
    //   - output bins 1..7 on subsequent clocks
    // --------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            loading      <= 1'b1;
            sample_count <= 3'd0;
            out_idx      <= 3'd0;
            y_re         <= 16'sd0;
            y_im         <= 16'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                x_re_mem[i]   <= 16'sd0;
                x_im_mem[i]   <= 16'sd0;
                fft_re_mem[i] <= 16'sd0;
                fft_im_mem[i] <= 16'sd0;
            end
        end else begin
            if (loading) begin
                // Store incoming sample
                x_re_mem[sample_count] <= x_re;
                x_im_mem[sample_count] <= x_im;

                if (sample_count == 3'd7) begin
                    // Full frame received. Compute all 8 FFT bins.
                    for (k = 0; k < 8; k = k + 1) begin
                        acc_re = 40'sd0;
                        acc_im = 40'sd0;

                        for (n = 0; n < 8; n = n + 1) begin
                            tw_idx = (k * n) & 3'b111;

                            if (n == 7) begin
                                mul_re = tw_mul_re(x_re, x_im, tw_idx);
                                mul_im = tw_mul_im(x_re, x_im, tw_idx);
                            end else begin
                                mul_re = tw_mul_re(x_re_mem[n], x_im_mem[n], tw_idx);
                                mul_im = tw_mul_im(x_re_mem[n], x_im_mem[n], tw_idx);
                            end

                            acc_re = acc_re + mul_re;
                            acc_im = acc_im + mul_im;
                        end

                        fft_re_mem[k] <= sat16(acc_re);
                        fft_im_mem[k] <= sat16(acc_im);

                        // Output bin 0 immediately on frame completion
                        if (k == 0) begin
                            y_re <= sat16(acc_re);
                            y_im <= sat16(acc_im);
                        end
                    end

                    loading      <= 1'b0;
                    sample_count <= 3'd0;
                    out_idx      <= 3'd1;
                end else begin
                    sample_count <= sample_count + 3'd1;
                    y_re         <= 16'sd0;
                    y_im         <= 16'sd0;
                end
            end else begin
                // Output precomputed FFT bins 1..7
                y_re <= fft_re_mem[out_idx];
                y_im <= fft_im_mem[out_idx];

                if (out_idx == 3'd7) begin
                    loading <= 1'b1;
                    out_idx <= 3'd0;
                end else begin
                    out_idx <= out_idx + 3'd1;
                end
            end
        end
    end

endmodule