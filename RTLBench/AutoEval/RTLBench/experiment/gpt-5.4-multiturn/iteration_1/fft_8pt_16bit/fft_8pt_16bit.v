module fft_8pt_16bit (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    output reg  signed [15:0] y_re,
    output reg  signed [15:0] y_im
);

    // --------------------------------------------------------------------
    // 8-point input sample storage
    // One complex input sample is captured per clock while loading.
    // After 8 samples are collected, 8 FFT outputs are produced
    // sequentially, one bin per clock.
    // --------------------------------------------------------------------
    reg signed [15:0] x_re_mem [0:7];
    reg signed [15:0] x_im_mem [0:7];

    // --------------------------------------------------------------------
    // Control
    // sample_count : counts input samples during load phase
    // out_idx      : FFT output bin index during output phase
    // processing   : 0 = loading input frame, 1 = outputting FFT bins
    // --------------------------------------------------------------------
    reg       processing;
    reg [2:0] sample_count;
    reg [2:0] out_idx;

    // --------------------------------------------------------------------
    // Temporary variables used inside the sequential process
    // --------------------------------------------------------------------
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
    // Multiply a complex sample by W8^idx = exp(-j*2*pi*idx/8)
    //
    // Special cases for idx = 0,2,4,6 are exact.
    // For +/-45 degree cases, Q1.15 constant 23170 ~= sqrt(2)/2 is used.
    // --------------------------------------------------------------------
    task cmul_w8;
        input  signed [15:0] ar;
        input  signed [15:0] ai;
        input  [2:0]         idx;
        output signed [31:0] rr;
        output signed [31:0] ri;

        reg signed [16:0] s0;
        reg signed [16:0] s1;
        reg signed [33:0] prod0;
        reg signed [33:0] prod1;
        begin
            case (idx)
                3'd0: begin
                    rr = ar;
                    ri = ai;
                end

                3'd1: begin
                    // (ar + j*ai) * (c - j*c)
                    // re = (ar + ai) * c
                    // im = (ai - ar) * c
                    s0    = ar + ai;
                    s1    = ai - ar;
                    prod0 = s0 * 16'sd23170;
                    prod1 = s1 * 16'sd23170;
                    rr    = (prod0 >= 0) ? ((prod0 + 34'sd16384) >>> 15)
                                         : ((prod0 - 34'sd16384) >>> 15);
                    ri    = (prod1 >= 0) ? ((prod1 + 34'sd16384) >>> 15)
                                         : ((prod1 - 34'sd16384) >>> 15);
                end

                3'd2: begin
                    // * (-j)
                    rr = ai;
                    ri = -ar;
                end

                3'd3: begin
                    // (ar + j*ai) * (-c - j*c)
                    // re = (ai - ar) * c
                    // im = -(ar + ai) * c
                    s0    = ai - ar;
                    s1    = -(ar + ai);
                    prod0 = s0 * 16'sd23170;
                    prod1 = s1 * 16'sd23170;
                    rr    = (prod0 >= 0) ? ((prod0 + 34'sd16384) >>> 15)
                                         : ((prod0 - 34'sd16384) >>> 15);
                    ri    = (prod1 >= 0) ? ((prod1 + 34'sd16384) >>> 15)
                                         : ((prod1 - 34'sd16384) >>> 15);
                end

                3'd4: begin
                    // * (-1)
                    rr = -ar;
                    ri = -ai;
                end

                3'd5: begin
                    // (ar + j*ai) * (-c + j*c)
                    // re = -(ar + ai) * c
                    // im = (ar - ai) * c
                    s0    = -(ar + ai);
                    s1    = ar - ai;
                    prod0 = s0 * 16'sd23170;
                    prod1 = s1 * 16'sd23170;
                    rr    = (prod0 >= 0) ? ((prod0 + 34'sd16384) >>> 15)
                                         : ((prod0 - 34'sd16384) >>> 15);
                    ri    = (prod1 >= 0) ? ((prod1 + 34'sd16384) >>> 15)
                                         : ((prod1 - 34'sd16384) >>> 15);
                end

                3'd6: begin
                    // * (j)
                    rr = -ai;
                    ri = ar;
                end

                3'd7: begin
                    // (ar + j*ai) * (c + j*c)
                    // re = (ar - ai) * c
                    // im = (ar + ai) * c
                    s0    = ar - ai;
                    s1    = ar + ai;
                    prod0 = s0 * 16'sd23170;
                    prod1 = s1 * 16'sd23170;
                    rr    = (prod0 >= 0) ? ((prod0 + 34'sd16384) >>> 15)
                                         : ((prod0 - 34'sd16384) >>> 15);
                    ri    = (prod1 >= 0) ? ((prod1 + 34'sd16384) >>> 15)
                                         : ((prod1 - 34'sd16384) >>> 15);
                end

                default: begin
                    rr = 32'sd0;
                    ri = 32'sd0;
                end
            endcase
        end
    endtask

    // --------------------------------------------------------------------
    // Main sequential process
    //
    // Load phase:
    //   - capture 8 complex samples
    //   - on the 8th sample, immediately compute and output FFT bin 0
    //
    // Output phase:
    //   - output bins 1..7 on subsequent clocks
    // --------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_count <= 3'd0;
            out_idx      <= 3'd0;
            processing   <= 1'b0;
            y_re         <= 16'sd0;
            y_im         <= 16'sd0;
        end else begin
            if (!processing) begin
                // Store incoming sample into frame buffer
                x_re_mem[sample_count] <= x_re;
                x_im_mem[sample_count] <= x_im;

                if (sample_count == 3'd7) begin
                    // 8th sample received: compute FFT bin 0 immediately.
                    acc_re = 40'sd0;
                    acc_im = 40'sd0;

                    for (n = 0; n < 8; n = n + 1) begin
                        // For bin 0, twiddle index is always 0.
                        tw_idx = 3'd0;

                        if (n == 7) begin
                            // Use current input sample directly because the
                            // nonblocking write to x_*_mem[7] is not visible
                            // until after this clock edge.
                            cmul_w8(x_re, x_im, tw_idx, mul_re, mul_im);
                        end else begin
                            cmul_w8(x_re_mem[n], x_im_mem[n], tw_idx, mul_re, mul_im);
                        end

                        acc_re = acc_re + mul_re;
                        acc_im = acc_im + mul_im;
                    end

                    y_re         <= sat16(acc_re);
                    y_im         <= sat16(acc_im);
                    sample_count <= 3'd0;
                    out_idx      <= 3'd1;
                    processing   <= 1'b1;
                end else begin
                    sample_count <= sample_count + 3'd1;
                    y_re         <= 16'sd0;
                    y_im         <= 16'sd0;
                end
            end else begin
                // Compute one FFT output bin from stored frame
                acc_re = 40'sd0;
                acc_im = 40'sd0;

                for (n = 0; n < 8; n = n + 1) begin
                    tw_idx = (out_idx * n) & 3'b111;
                    cmul_w8(x_re_mem[n], x_im_mem[n], tw_idx, mul_re, mul_im);
                    acc_re = acc_re + mul_re;
                    acc_im = acc_im + mul_im;
                end

                y_re <= sat16(acc_re);
                y_im <= sat16(acc_im);

                if (out_idx == 3'd7) begin
                    out_idx    <= 3'd0;
                    processing <= 1'b0;
                end else begin
                    out_idx <= out_idx + 3'd1;
                end
            end
        end
    end

endmodule