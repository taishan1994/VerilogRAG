module pipeline_fft_8pt (
    input              clk,
    input              rst,
    input      [7:0]   x_re,
    input      [7:0]   x_im,
    output reg [7:0]   y_re,
    output reg [7:0]   y_im
);

    // ------------------------------------------------------------------------
    // 8-point frame-based pipelined FFT
    // - Collects 8 complex input samples
    // - Processes them through 3 registered radix-2 DIF FFT stages
    // - Streams 8 complex output bins
    // - Internal arithmetic uses signed fixed-point values
    // - Outputs are scaled by 1/2 per stage (overall 1/8 normalization)
    // ------------------------------------------------------------------------

    localparam signed [8:0] TW_C = 9'sd181; // ~= 0.7071 * 256

    integer i;

    // Input frame buffer
    reg signed [15:0] in_re_mem [0:7];
    reg signed [15:0] in_im_mem [0:7];

    // FFT pipeline stage registers
    reg signed [15:0] s1_re [0:7];
    reg signed [15:0] s1_im [0:7];

    reg signed [15:0] s2_re [0:7];
    reg signed [15:0] s2_im [0:7];

    reg signed [15:0] s3_re [0:7];
    reg signed [15:0] s3_im [0:7];

    // Output buffer (natural order)
    reg signed [15:0] out_re_mem [0:7];
    reg signed [15:0] out_im_mem [0:7];

    // Control
    reg [2:0] sample_cnt;
    reg       frame_ready_d;
    reg       stage1_valid;
    reg       stage2_valid;
    reg       stage3_valid;

    reg       out_active;
    reg [2:0] out_cnt;

    // ------------------------------------------------------------------------
    // Helper functions
    // ------------------------------------------------------------------------

    function signed [15:0] half_add;
        input signed [15:0] a;
        input signed [15:0] b;
        begin
            half_add = (a + b) >>> 1;
        end
    endfunction

    function signed [15:0] half_sub;
        input signed [15:0] a;
        input signed [15:0] b;
        begin
            half_sub = (a - b) >>> 1;
        end
    endfunction

    function signed [15:0] mul_c;
        input signed [15:0] a;
        reg   signed [31:0] mult_tmp;
        begin
            mult_tmp = a * TW_C;
            mul_c    = mult_tmp >>> 8;
        end
    endfunction

    function [7:0] sat8;
        input signed [15:0] a;
        begin
            if (a > 16'sd127)
                sat8 = 8'sd127;
            else if (a < -16'sd128)
                sat8 = -8'sd128;
            else
                sat8 = a[7:0];
        end
    endfunction

    // ------------------------------------------------------------------------
    // Sequential logic
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_cnt    <= 3'd0;
            frame_ready_d <= 1'b0;
            stage1_valid  <= 1'b0;
            stage2_valid  <= 1'b0;
            stage3_valid  <= 1'b0;
            out_active    <= 1'b0;
            out_cnt       <= 3'd0;
            y_re          <= 8'd0;
            y_im          <= 8'd0;

            for (i = 0; i < 8; i = i + 1) begin
                in_re_mem[i]  <= 16'sd0;
                in_im_mem[i]  <= 16'sd0;
                s1_re[i]      <= 16'sd0;
                s1_im[i]      <= 16'sd0;
                s2_re[i]      <= 16'sd0;
                s2_im[i]      <= 16'sd0;
                s3_re[i]      <= 16'sd0;
                s3_im[i]      <= 16'sd0;
                out_re_mem[i] <= 16'sd0;
                out_im_mem[i] <= 16'sd0;
            end
        end else begin
            // ----------------------------------------------------------------
            // Input sample capture
            // ----------------------------------------------------------------
            in_re_mem[sample_cnt] <= {{8{x_re[7]}}, x_re};
            in_im_mem[sample_cnt] <= {{8{x_im[7]}}, x_im};

            if (sample_cnt == 3'd7) begin
                sample_cnt    <= 3'd0;
                frame_ready_d <= 1'b1;
            end else begin
                sample_cnt    <= sample_cnt + 3'd1;
                frame_ready_d <= 1'b0;
            end

            // Pipeline valid propagation
            stage1_valid <= frame_ready_d;
            stage2_valid <= stage1_valid;
            stage3_valid <= stage2_valid;

            // ----------------------------------------------------------------
            // Stage 1: butterflies of distance 4 with twiddles
            // DIF FFT stage
            // ----------------------------------------------------------------
            if (frame_ready_d) begin
                // k = 0, W0 = 1
                s1_re[0] <= half_add(in_re_mem[0], in_re_mem[4]);
                s1_im[0] <= half_add(in_im_mem[0], in_im_mem[4]);
                s1_re[4] <= half_sub(in_re_mem[0], in_re_mem[4]);
                s1_im[4] <= half_sub(in_im_mem[0], in_im_mem[4]);

                // k = 1, W1 = 0.7071 - j0.7071
                s1_re[1] <= half_add(in_re_mem[1], in_re_mem[5]);
                s1_im[1] <= half_add(in_im_mem[1], in_im_mem[5]);
                s1_re[5] <= mul_c(half_sub(in_re_mem[1], in_re_mem[5]) +
                                  half_sub(in_im_mem[1], in_im_mem[5]));
                s1_im[5] <= mul_c(half_sub(in_im_mem[1], in_im_mem[5]) -
                                  half_sub(in_re_mem[1], in_re_mem[5]));

                // k = 2, W2 = -j
                s1_re[2] <= half_add(in_re_mem[2], in_re_mem[6]);
                s1_im[2] <= half_add(in_im_mem[2], in_im_mem[6]);
                s1_re[6] <= half_sub(in_im_mem[2], in_im_mem[6]);
                s1_im[6] <= -half_sub(in_re_mem[2], in_re_mem[6]);

                // k = 3, W3 = -0.7071 - j0.7071
                s1_re[3] <= half_add(in_re_mem[3], in_re_mem[7]);
                s1_im[3] <= half_add(in_im_mem[3], in_im_mem[7]);
                s1_re[7] <= mul_c(half_sub(in_im_mem[3], in_im_mem[7]) -
                                  half_sub(in_re_mem[3], in_re_mem[7]));
                s1_im[7] <= -mul_c(half_sub(in_re_mem[3], in_re_mem[7]) +
                                   half_sub(in_im_mem[3], in_im_mem[7]));
            end

            // ----------------------------------------------------------------
            // Stage 2: butterflies of distance 2
            // ----------------------------------------------------------------
            if (stage1_valid) begin
                // Group 0: indices 0..3
                s2_re[0] <= half_add(s1_re[0], s1_re[2]);
                s2_im[0] <= half_add(s1_im[0], s1_im[2]);

                s2_re[2] <= half_sub(s1_re[0], s1_re[2]);
                s2_im[2] <= half_sub(s1_im[0], s1_im[2]);

                s2_re[1] <= half_add(s1_re[1], s1_re[3]);
                s2_im[1] <= half_add(s1_im[1], s1_im[3]);

                // W2 = -j
                s2_re[3] <= half_sub(s1_im[1], s1_im[3]);
                s2_im[3] <= -half_sub(s1_re[1], s1_re[3]);

                // Group 1: indices 4..7
                s2_re[4] <= half_add(s1_re[4], s1_re[6]);
                s2_im[4] <= half_add(s1_im[4], s1_im[6]);

                s2_re[6] <= half_sub(s1_re[4], s1_re[6]);
                s2_im[6] <= half_sub(s1_im[4], s1_im[6]);

                s2_re[5] <= half_add(s1_re[5], s1_re[7]);
                s2_im[5] <= half_add(s1_im[5], s1_im[7]);

                // W2 = -j
                s2_re[7] <= half_sub(s1_im[5], s1_im[7]);
                s2_im[7] <= -half_sub(s1_re[5], s1_re[7]);
            end

            // ----------------------------------------------------------------
            // Stage 3: butterflies of distance 1
            // ----------------------------------------------------------------
            if (stage2_valid) begin
                s3_re[0] <= half_add(s2_re[0], s2_re[1]);
                s3_im[0] <= half_add(s2_im[0], s2_im[1]);
                s3_re[1] <= half_sub(s2_re[0], s2_re[1]);
                s3_im[1] <= half_sub(s2_im[0], s2_im[1]);

                s3_re[2] <= half_add(s2_re[2], s2_re[3]);
                s3_im[2] <= half_add(s2_im[2], s2_im[3]);
                s3_re[3] <= half_sub(s2_re[2], s2_re[3]);
                s3_im[3] <= half_sub(s2_im[2], s2_im[3]);

                s3_re[4] <= half_add(s2_re[4], s2_re[5]);
                s3_im[4] <= half_add(s2_im[4], s2_im[5]);
                s3_re[5] <= half_sub(s2_re[4], s2_re[5]);
                s3_im[5] <= half_sub(s2_im[4], s2_im[5]);

                s3_re[6] <= half_add(s2_re[6], s2_re[7]);
                s3_im[6] <= half_add(s2_im[6], s2_im[7]);
                s3_re[7] <= half_sub(s2_re[6], s2_re[7]);
                s3_im[7] <= half_sub(s2_im[6], s2_im[7]);
            end

            // ----------------------------------------------------------------
            // Output reordering for natural frequency-bin order
            // DIF FFT produces bit-reversed order; remap to natural order:
            // [0,4,2,6,1,5,3,7] -> [0,1,2,3,4,5,6,7]
            // ----------------------------------------------------------------
            if (stage3_valid) begin
                out_re_mem[0] <= s3_re[0];
                out_im_mem[0] <= s3_im[0];

                out_re_mem[1] <= s3_re[4];
                out_im_mem[1] <= s3_im[4];

                out_re_mem[2] <= s3_re[2];
                out_im_mem[2] <= s3_im[2];

                out_re_mem[3] <= s3_re[6];
                out_im_mem[3] <= s3_im[6];

                out_re_mem[4] <= s3_re[1];
                out_im_mem[4] <= s3_im[1];

                out_re_mem[5] <= s3_re[5];
                out_im_mem[5] <= s3_im[5];

                out_re_mem[6] <= s3_re[3];
                out_im_mem[6] <= s3_im[3];

                out_re_mem[7] <= s3_re[7];
                out_im_mem[7] <= s3_im[7];

                out_active <= 1'b1;
                out_cnt    <= 3'd0;
            end else if (out_active) begin
                if (out_cnt == 3'd7) begin
                    out_active <= 1'b0;
                    out_cnt    <= 3'd0;
                end else begin
                    out_cnt <= out_cnt + 3'd1;
                end
            end

            // ----------------------------------------------------------------
            // Output streaming
            // ----------------------------------------------------------------
            if (out_active) begin
                y_re <= sat8(out_re_mem[out_cnt]);
                y_im <= sat8(out_im_mem[out_cnt]);
            end else begin
                y_re <= 8'd0;
                y_im <= 8'd0;
            end
        end
    end

endmodule