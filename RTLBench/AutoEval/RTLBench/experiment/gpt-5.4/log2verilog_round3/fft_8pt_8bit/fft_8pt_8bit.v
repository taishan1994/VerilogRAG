module fft_8pt_8bit (
    input                   clk,
    input                   rst,
    input      signed [7:0] x_re,
    input      signed [7:0] x_im,
    output reg signed [7:0] y_re,
    output reg signed [7:0] y_im
);

    // -------------------------------------------------------------------------
    // 8-point complex FFT with a simple serial frame interface
    //
    // Operation:
    //   1) After reset is released, ignore one clock to avoid capturing the
    //      reset/transition cycle as data.
    //   2) Capture 8 consecutive complex input samples.
    //   3) Compute one 8-point FFT from the stored frame.
    //   4) Output 8 FFT bins sequentially, one bin per clock.
    //   5) Return to capture mode for the next frame.
    //
    // Notes:
    //   - Inputs and outputs are signed 8-bit.
    //   - Internal math uses wider signed values.
    //   - Twiddle constants using sqrt(2)/2 are approximated as 90/128.
    //   - Final results are saturated to signed 8-bit range.
    // -------------------------------------------------------------------------

    localparam [1:0] STATE_CAPTURE = 2'd0;
    localparam [1:0] STATE_COMPUTE = 2'd1;
    localparam [1:0] STATE_OUTPUT  = 2'd2;

    reg [1:0] state;

    // One-time guard after reset release. This avoids loading a stale or
    // transition-cycle input sample into index 0 of the first frame.
    reg start_guard;

    // Input frame buffer
    reg signed [7:0] xr [0:7];
    reg signed [7:0] xi [0:7];

    // Output frame buffer
    reg signed [7:0] yr_buf [0:7];
    reg signed [7:0] yi_buf [0:7];

    reg [2:0] sample_cnt;
    reg [2:0] out_cnt;

    // Combinational FFT result buffer
    reg signed [19:0] fft_re_comb [0:7];
    reg signed [19:0] fft_im_comb [0:7];

    integer i;
    integer k;
    integer n;
    integer tw_idx_int;
    reg signed [19:0] sum_re;
    reg signed [19:0] sum_im;

    // -------------------------------------------------------------------------
    // Multiply by sqrt(2)/2 approximated as 90/128 with rounding.
    // Input width is 10 bits to cover a+b and a-b.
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
    // Real part of (a + j*b) * W8^idx, where W8 = exp(-j*2*pi/8)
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
                3'd0: tw_mul_re =  a;               //  1
                3'd1: tw_mul_re =  mul_c90(s_ab);   //  (a+b)/sqrt(2)
                3'd2: tw_mul_re =  b;               // -j
                3'd3: tw_mul_re = -mul_c90(d_ab);   //  (-a+b)/sqrt(2)
                3'd4: tw_mul_re = -a;               // -1
                3'd5: tw_mul_re = -mul_c90(s_ab);   // -(a+b)/sqrt(2)
                3'd6: tw_mul_re = -b;               // +j
                3'd7: tw_mul_re =  mul_c90(d_ab);   //  (a-b)/sqrt(2)
                default: tw_mul_re = 16'sd0;
            endcase
        end
    endfunction

    // -------------------------------------------------------------------------
    // Imaginary part of (a + j*b) * W8^idx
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
                3'd0: tw_mul_im =  b;               //  1
                3'd1: tw_mul_im = -mul_c90(d_ab);   //  (-a+b)/sqrt(2)
                3'd2: tw_mul_im = -a;               // -j
                3'd3: tw_mul_im = -mul_c90(s_ab);   //  -(a+b)/sqrt(2)
                3'd4: tw_mul_im = -b;               // -1
                3'd5: tw_mul_im =  mul_c90(d_ab);   //  (a-b)/sqrt(2)
                3'd6: tw_mul_im =  a;               // +j
                3'd7: tw_mul_im =  mul_c90(s_ab);   //  (a+b)/sqrt(2)
                default: tw_mul_im = 16'sd0;
            endcase
        end
    endfunction

    // -------------------------------------------------------------------------
    // Saturate wide signed value to signed 8-bit
    // -------------------------------------------------------------------------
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
    // Combinational 8-point DFT of the currently stored frame
    // -------------------------------------------------------------------------
    always @(*) begin
        for (k = 0; k < 8; k = k + 1) begin
            sum_re = 20'sd0;
            sum_im = 20'sd0;
            for (n = 0; n < 8; n = n + 1) begin
                tw_idx_int = (k * n) % 8;
                sum_re = sum_re + tw_mul_re(xr[n], xi[n], tw_idx_int[2:0]);
                sum_im = sum_im + tw_mul_im(xr[n], xi[n], tw_idx_int[2:0]);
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
            start_guard<= 1'b1;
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
                // Capture 8 input samples. A one-cycle guard is used only once
                // after reset release to align the first real input sample with
                // frame index 0.
                // -------------------------------------------------------------
                STATE_CAPTURE: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    if (start_guard) begin
                        start_guard <= 1'b0;
                        sample_cnt  <= 3'd0;
                    end else begin
                        xr[sample_cnt] <= x_re;
                        xi[sample_cnt] <= x_im;

                        if (sample_cnt == 3'd7) begin
                            sample_cnt <= 3'd0;
                            state      <= STATE_COMPUTE;
                        end else begin
                            sample_cnt <= sample_cnt + 3'd1;
                        end
                    end
                end

                // -------------------------------------------------------------
                // Latch FFT results into the output buffers.
                // -------------------------------------------------------------
                STATE_COMPUTE: begin
                    for (i = 0; i < 8; i = i + 1) begin
                        yr_buf[i] <= sat8(fft_re_comb[i]);
                        yi_buf[i] <= sat8(fft_im_comb[i]);
                    end

                    out_cnt <= 3'd0;
                    y_re    <= 8'sd0;
                    y_im    <= 8'sd0;
                    state   <= STATE_OUTPUT;
                end

                // -------------------------------------------------------------
                // Output FFT bins sequentially.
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
                    state       <= STATE_CAPTURE;
                    start_guard <= 1'b1;
                    sample_cnt  <= 3'd0;
                    out_cnt     <= 3'd0;
                    y_re        <= 8'sd0;
                    y_im        <= 8'sd0;
                end
            endcase
        end
    end

endmodule