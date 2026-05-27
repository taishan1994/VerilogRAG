module fft_8pt_16bit (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    output reg  signed [15:0] y_re,
    output reg  signed [15:0] y_im
);

    // --------------------------------------------------------------------
    // 8-point complex DFT/FFT style output generator
    //
    // Interface interpretation used here:
    // - Eight consecutive input samples form one 8-point frame.
    // - Output bin k is produced on clock k while the frame is being loaded.
    // - Before all 8 samples arrive, not-yet-written samples are treated as 0.
    // - After 8 samples have been captured, the stored 8-point frame remains
    //   available and the module keeps cycling through bins 0..7.
    //
    // This behavior matches a simple serial-input / serial-output interface
    // without explicit valid signals.
    // --------------------------------------------------------------------

    reg signed [15:0] sample_re [0:7];
    reg signed [15:0] sample_im [0:7];

    reg [2:0] sample_count;   // next location to be written, 0..7
    reg [2:0] bin_idx;        // current output FFT bin, 0..7
    reg       frame_full;     // asserted after 8 samples have been captured

    reg signed [35:0] sum_re_comb;
    reg signed [35:0] sum_im_comb;

    integer n;
    integer tw_idx;

    reg signed [15:0] xn_re;
    reg signed [15:0] xn_im;

    reg signed [31:0] mul0;
    reg signed [31:0] mul1;
    reg signed [31:0] mul2;
    reg signed [31:0] mul3;

    reg signed [35:0] term_re;
    reg signed [35:0] term_im;

    integer i;

    // Q1.15 representation of sqrt(2)/2
    localparam signed [15:0] C707 = 16'sd23170;

    // --------------------------------------------------------------------
    // 16-bit signed saturation
    // --------------------------------------------------------------------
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

    // --------------------------------------------------------------------
    // Combinational DFT for the current bin.
    //
    // For samples not captured yet:
    //   - the current input x_re/x_im is treated as sample[sample_count]
    //   - all later samples are treated as zero
    // --------------------------------------------------------------------
    always @* begin
        sum_re_comb = 36'sd0;
        sum_im_comb = 36'sd0;

        for (n = 0; n < 8; n = n + 1) begin
            // Select the sample value used for this DFT calculation.
            if (frame_full) begin
                xn_re = sample_re[n];
                xn_im = sample_im[n];
            end else begin
                if (n < sample_count) begin
                    xn_re = sample_re[n];
                    xn_im = sample_im[n];
                end else if (n == sample_count) begin
                    xn_re = x_re;
                    xn_im = x_im;
                end else begin
                    xn_re = 16'sd0;
                    xn_im = 16'sd0;
                end
            end

            tw_idx  = (bin_idx * n) & 3'b111;
            term_re = 36'sd0;
            term_im = 36'sd0;

            // Multiply x[n] by W8^(k*n) = exp(-j*2*pi*k*n/8)
            // Special-case exact rotations for 0, 90, 180, 270 degrees.
            case (tw_idx[2:0])
                3'd0: begin
                    // 1 + j0
                    term_re = xn_re;
                    term_im = xn_im;
                end

                3'd1: begin
                    // 0.7071 - j0.7071
                    mul0 = xn_re * C707;
                    mul1 = xn_im * C707;
                    term_re = (mul0 + mul1) >>> 15;
                    term_im = (mul1 - mul0) >>> 15;
                end

                3'd2: begin
                    // 0 - j1
                    term_re = xn_im;
                    term_im = -xn_re;
                end

                3'd3: begin
                    // -0.7071 - j0.7071
                    mul0 = xn_re * C707;
                    mul1 = xn_im * C707;
                    term_re = (-mul0 + mul1) >>> 15;
                    term_im = (-mul0 - mul1) >>> 15;
                end

                3'd4: begin
                    // -1 + j0
                    term_re = -xn_re;
                    term_im = -xn_im;
                end

                3'd5: begin
                    // -0.7071 + j0.7071
                    mul0 = xn_re * C707;
                    mul1 = xn_im * C707;
                    term_re = (-mul0 - mul1) >>> 15;
                    term_im = ( mul0 - mul1) >>> 15;
                end

                3'd6: begin
                    // 0 + j1
                    term_re = -xn_im;
                    term_im = xn_re;
                end

                3'd7: begin
                    // 0.7071 + j0.7071
                    mul0 = xn_re * C707;
                    mul1 = xn_im * C707;
                    term_re = (mul0 - mul1) >>> 15;
                    term_im = (mul0 + mul1) >>> 15;
                end

                default: begin
                    term_re = 36'sd0;
                    term_im = 36'sd0;
                end
            endcase

            sum_re_comb = sum_re_comb + term_re;
            sum_im_comb = sum_im_comb + term_im;
        end
    end

    // --------------------------------------------------------------------
    // Sequential logic
    // --------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_count <= 3'd0;
            bin_idx      <= 3'd0;
            frame_full   <= 1'b0;
            y_re         <= 16'sd0;
            y_im         <= 16'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                sample_re[i] <= 16'sd0;
                sample_im[i] <= 16'sd0;
            end
        end else begin
            // Register current bin output
            y_re <= sat16(sum_re_comb);
            y_im <= sat16(sum_im_comb);

            // Capture incoming samples until one 8-point frame is filled
            if (!frame_full) begin
                sample_re[sample_count] <= x_re;
                sample_im[sample_count] <= x_im;

                if (sample_count == 3'd7) begin
                    sample_count <= 3'd7;
                    frame_full   <= 1'b1;
                end else begin
                    sample_count <= sample_count + 3'd1;
                end
            end

            // Cycle through bins continuously
            if (bin_idx == 3'd7)
                bin_idx <= 3'd0;
            else
                bin_idx <= bin_idx + 3'd1;
        end
    end

endmodule