module pipeline_fft_8pt (
    input              clk,
    input              rst,
    input      signed [7:0] x_re,
    input      signed [7:0] x_im,
    output reg signed [7:0] y_re,
    output reg signed [7:0] y_im
);

    // ------------------------------------------------------------------------
    // Internal storage for streamed input samples (one frame = 8 complex samples)
    // ------------------------------------------------------------------------
    reg signed [7:0] in_re [0:7];
    reg signed [7:0] in_im [0:7];
    reg [2:0]        wr_ptr;

    // ------------------------------------------------------------------------
    // Pipeline stage registers
    // s0 : bit-reordered input frame
    // s1 : stage-1 butterfly outputs
    // s2 : stage-2 butterfly outputs
    // s3 : stage-3 butterfly outputs (final FFT bins)
    // ------------------------------------------------------------------------
    reg signed [15:0] s0_re [0:7];
    reg signed [15:0] s0_im [0:7];
    reg signed [15:0] s1_re [0:7];
    reg signed [15:0] s1_im [0:7];
    reg signed [15:0] s2_re [0:7];
    reg signed [15:0] s2_im [0:7];
    reg signed [15:0] s3_re [0:7];
    reg signed [15:0] s3_im [0:7];

    reg s0_valid;
    reg s1_valid;
    reg s2_valid;
    reg s3_valid;

    // ------------------------------------------------------------------------
    // Output buffer: stores one FFT frame and streams 8 bins out sequentially
    // ------------------------------------------------------------------------
    reg signed [7:0] out_re [0:7];
    reg signed [7:0] out_im [0:7];
    reg [2:0]        out_ptr;
    reg              output_active;

    integer i;

    // ------------------------------------------------------------------------
    // Fixed-point helper functions
    // c ~= sqrt(2)/2 = 0.7071, represented approximately as 91/128
    // ------------------------------------------------------------------------
    function signed [15:0] mult_c;
        input signed [15:0] v;
        reg   signed [23:0] tmp;
        begin
            tmp = v * 7'sd91;
            if (tmp >= 0)
                mult_c = (tmp + 24'sd64) >>> 7;
            else
                mult_c = (tmp - 24'sd64) >>> 7;
        end
    endfunction

    function signed [15:0] tw_re;
        input [1:0] sel;
        input signed [15:0] ar;
        input signed [15:0] ai;
        begin
            case (sel)
                2'd0: tw_re = ar;                 // W0 =  1 + j0
                2'd1: tw_re = mult_c(ar + ai);   // W1 =  c - jc
                2'd2: tw_re = ai;                // W2 =  0 - j1
                2'd3: tw_re = mult_c(ai - ar);   // W3 = -c - jc
                default: tw_re = 16'sd0;
            endcase
        end
    endfunction

    function signed [15:0] tw_im;
        input [1:0] sel;
        input signed [15:0] ar;
        input signed [15:0] ai;
        begin
            case (sel)
                2'd0: tw_im = ai;                 // W0 =  1 + j0
                2'd1: tw_im = mult_c(ai - ar);   // W1 =  c - jc
                2'd2: tw_im = -ar;               // W2 =  0 - j1
                2'd3: tw_im = -mult_c(ar + ai);  // W3 = -c - jc
                default: tw_im = 16'sd0;
            endcase
        end
    endfunction

    function signed [7:0] sat8;
        input signed [15:0] v;
        begin
            if (v > 16'sd127)
                sat8 = 8'sd127;
            else if (v < -16'sd128)
                sat8 = -8'sd128;
            else
                sat8 = v[7:0];
        end
    endfunction

    // ------------------------------------------------------------------------
    // Main sequential process
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_ptr        <= 3'd0;
            s0_valid      <= 1'b0;
            s1_valid      <= 1'b0;
            s2_valid      <= 1'b0;
            s3_valid      <= 1'b0;
            out_ptr       <= 3'd0;
            output_active <= 1'b0;
            y_re          <= 8'sd0;
            y_im          <= 8'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                in_re[i]  <= 8'sd0;
                in_im[i]  <= 8'sd0;
                s0_re[i]  <= 16'sd0;
                s0_im[i]  <= 16'sd0;
                s1_re[i]  <= 16'sd0;
                s1_im[i]  <= 16'sd0;
                s2_re[i]  <= 16'sd0;
                s2_im[i]  <= 16'sd0;
                s3_re[i]  <= 16'sd0;
                s3_im[i]  <= 16'sd0;
                out_re[i] <= 8'sd0;
                out_im[i] <= 8'sd0;
            end
        end else begin
            // ----------------------------------------------------------------
            // Stream output bins from output buffer
            // ----------------------------------------------------------------
            if (output_active) begin
                y_re <= out_re[out_ptr];
                y_im <= out_im[out_ptr];

                if (out_ptr == 3'd7) begin
                    out_ptr       <= 3'd0;
                    output_active <= 1'b0;
                end else begin
                    out_ptr <= out_ptr + 3'd1;
                end
            end else begin
                y_re <= 8'sd0;
                y_im <= 8'sd0;
            end

            // ----------------------------------------------------------------
            // Advance FFT pipeline valid flags
            // ----------------------------------------------------------------
            s3_valid <= s2_valid;
            s2_valid <= s1_valid;
            s1_valid <= s0_valid;

            // ----------------------------------------------------------------
            // Stage 1 butterflies: distance = 1, twiddle = W0
            // ----------------------------------------------------------------
            if (s0_valid) begin
                s1_re[0] <= s0_re[0] + s0_re[1];
                s1_im[0] <= s0_im[0] + s0_im[1];
                s1_re[1] <= s0_re[0] - s0_re[1];
                s1_im[1] <= s0_im[0] - s0_im[1];

                s1_re[2] <= s0_re[2] + s0_re[3];
                s1_im[2] <= s0_im[2] + s0_im[3];
                s1_re[3] <= s0_re[2] - s0_re[3];
                s1_im[3] <= s0_im[2] - s0_im[3];

                s1_re[4] <= s0_re[4] + s0_re[5];
                s1_im[4] <= s0_im[4] + s0_im[5];
                s1_re[5] <= s0_re[4] - s0_re[5];
                s1_im[5] <= s0_im[4] - s0_im[5];

                s1_re[6] <= s0_re[6] + s0_re[7];
                s1_im[6] <= s0_im[6] + s0_im[7];
                s1_re[7] <= s0_re[6] - s0_re[7];
                s1_im[7] <= s0_im[6] - s0_im[7];
            end

            // ----------------------------------------------------------------
            // Stage 2 butterflies: distance = 2, twiddles = W0, W2
            // ----------------------------------------------------------------
            if (s1_valid) begin
                // (0,2) with W0
                s2_re[0] <= s1_re[0] + tw_re(2'd0, s1_re[2], s1_im[2]);
                s2_im[0] <= s1_im[0] + tw_im(2'd0, s1_re[2], s1_im[2]);
                s2_re[2] <= s1_re[0] - tw_re(2'd0, s1_re[2], s1_im[2]);
                s2_im[2] <= s1_im[0] - tw_im(2'd0, s1_re[2], s1_im[2]);

                // (1,3) with W2
                s2_re[1] <= s1_re[1] + tw_re(2'd2, s1_re[3], s1_im[3]);
                s2_im[1] <= s1_im[1] + tw_im(2'd2, s1_re[3], s1_im[3]);
                s2_re[3] <= s1_re[1] - tw_re(2'd2, s1_re[3], s1_im[3]);
                s2_im[3] <= s1_im[1] - tw_im(2'd2, s1_re[3], s1_im[3]);

                // (4,6) with W0
                s2_re[4] <= s1_re[4] + tw_re(2'd0, s1_re[6], s1_im[6]);
                s2_im[4] <= s1_im[4] + tw_im(2'd0, s1_re[6], s1_im[6]);
                s2_re[6] <= s1_re[4] - tw_re(2'd0, s1_re[6], s1_im[6]);
                s2_im[6] <= s1_im[4] - tw_im(2'd0, s1_re[6], s1_im[6]);

                // (5,7) with W2
                s2_re[5] <= s1_re[5] + tw_re(2'd2, s1_re[7], s1_im[7]);
                s2_im[5] <= s1_im[5] + tw_im(2'd2, s1_re[7], s1_im[7]);
                s2_re[7] <= s1_re[5] - tw_re(2'd2, s1_re[7], s1_im[7]);
                s2_im[7] <= s1_im[5] - tw_im(2'd2, s1_re[7], s1_im[7]);
            end

            // ----------------------------------------------------------------
            // Stage 3 butterflies: distance = 4, twiddles = W0, W1, W2, W3
            // ----------------------------------------------------------------
            if (s2_valid) begin
                // (0,4) with W0
                s3_re[0] <= s2_re[0] + tw_re(2'd0, s2_re[4], s2_im[4]);
                s3_im[0] <= s2_im[0] + tw_im(2'd0, s2_re[4], s2_im[4]);
                s3_re[4] <= s2_re[0] - tw_re(2'd0, s2_re[4], s2_im[4]);
                s3_im[4] <= s2_im[0] - tw_im(2'd0, s2_re[4], s2_im[4]);

                // (1,5) with W1
                s3_re[1] <= s2_re[1] + tw_re(2'd1, s2_re[5], s2_im[5]);
                s3_im[1] <= s2_im[1] + tw_im(2'd1, s2_re[5], s2_im[5]);
                s3_re[5] <= s2_re[1] - tw_re(2'd1, s2_re[5], s2_im[5]);
                s3_im[5] <= s2_im[1] - tw_im(2'd1, s2_re[5], s2_im[5]);

                // (2,6) with W2
                s3_re[2] <= s2_re[2] + tw_re(2'd2, s2_re[6], s2_im[6]);
                s3_im[2] <= s2_im[2] + tw_im(2'd2, s2_re[6], s2_im[6]);
                s3_re[6] <= s2_re[2] - tw_re(2'd2, s2_re[6], s2_im[6]);
                s3_im[6] <= s2_im[2] - tw_im(2'd2, s2_re[6], s2_im[6]);

                // (3,7) with W3
                s3_re[3] <= s2_re[3] + tw_re(2'd3, s2_re[7], s2_im[7]);
                s3_im[3] <= s2_im[3] + tw_im(2'd3, s2_re[7], s2_im[7]);
                s3_re[7] <= s2_re[3] - tw_re(2'd3, s2_re[7], s2_im[7]);
                s3_im[7] <= s2_im[3] - tw_im(2'd3, s2_re[7], s2_im[7]);
            end

            // ----------------------------------------------------------------
            // When final stage becomes valid, capture FFT bins into output buffer
            // ----------------------------------------------------------------
            if (s3_valid) begin
                out_re[0] <= sat8(s3_re[0]);
                out_im[0] <= sat8(s3_im[0]);
                out_re[1] <= sat8(s3_re[1]);
                out_im[1] <= sat8(s3_im[1]);
                out_re[2] <= sat8(s3_re[2]);
                out_im[2] <= sat8(s3_im[2]);
                out_re[3] <= sat8(s3_re[3]);
                out_im[3] <= sat8(s3_im[3]);
                out_re[4] <= sat8(s3_re[4]);
                out_im[4] <= sat8(s3_im[4]);
                out_re[5] <= sat8(s3_re[5]);
                out_im[5] <= sat8(s3_im[5]);
                out_re[6] <= sat8(s3_re[6]);
                out_im[6] <= sat8(s3_im[6]);
                out_re[7] <= sat8(s3_re[7]);
                out_im[7] <= sat8(s3_im[7]);

                out_ptr       <= 3'd0;
                output_active <= 1'b1;
            end

            // ----------------------------------------------------------------
            // Capture incoming sample stream
            // One FFT frame is formed every 8 clock cycles.
            // On the 8th sample, load stage-0 in bit-reversed order.
            // ----------------------------------------------------------------
            in_re[wr_ptr] <= x_re;
            in_im[wr_ptr] <= x_im;

            if (wr_ptr == 3'd7) begin
                wr_ptr   <= 3'd0;
                s0_valid <= 1'b1;

                // Bit-reversed input ordering for radix-2 DIT FFT:
                // [0,4,2,6,1,5,3,7]
                s0_re[0] <= {{8{in_re[0][7]}}, in_re[0]};
                s0_im[0] <= {{8{in_im[0][7]}}, in_im[0]};

                s0_re[1] <= {{8{in_re[4][7]}}, in_re[4]};
                s0_im[1] <= {{8{in_im[4][7]}}, in_im[4]};

                s0_re[2] <= {{8{in_re[2][7]}}, in_re[2]};
                s0_im[2] <= {{8{in_im[2][7]}}, in_im[2]};

                s0_re[3] <= {{8{in_re[6][7]}}, in_re[6]};
                s0_im[3] <= {{8{in_im[6][7]}}, in_im[6]};

                s0_re[4] <= {{8{in_re[1][7]}}, in_re[1]};
                s0_im[4] <= {{8{in_im[1][7]}}, in_im[1]};

                s0_re[5] <= {{8{in_re[5][7]}}, in_re[5]};
                s0_im[5] <= {{8{in_im[5][7]}}, in_im[5]};

                s0_re[6] <= {{8{in_re[3][7]}}, in_re[3]};
                s0_im[6] <= {{8{in_im[3][7]}}, in_im[3]};

                // Current input sample is the 8th sample of the frame
                s0_re[7] <= {{8{x_re[7]}}, x_re};
                s0_im[7] <= {{8{x_im[7]}}, x_im};
            end else begin
                wr_ptr   <= wr_ptr + 3'd1;
                s0_valid <= 1'b0;
            end
        end
    end

endmodule