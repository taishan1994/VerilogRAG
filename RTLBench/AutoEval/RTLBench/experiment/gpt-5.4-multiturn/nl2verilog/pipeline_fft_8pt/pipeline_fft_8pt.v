module pipeline_fft_8pt (
    input              clk,
    input              rst,
    input      [7:0]   x_re,
    input      [7:0]   x_im,
    output reg [7:0]   y_re,
    output reg [7:0]   y_im
);

    // -------------------------------------------------------------------------
    // Simple frame-based 8-point pipelined FFT
    // - Accepts one complex input sample per clock
    // - Collects 8 samples into a ping-pong input buffer
    // - Computes one 8-point FFT when a frame is complete
    // - Stores 8 FFT bins into a ping-pong output buffer
    // - Streams one FFT output sample per clock
    //
    // Notes:
    // - Signed fixed-point arithmetic is used internally.
    // - Output is scaled by 1/8 (arithmetic right shift by 3) and saturated
    //   back to 8-bit signed format.
    // -------------------------------------------------------------------------

    localparam signed [7:0] TW_C = 8'sd91; // ~0.7071 * 128 (Q7)

    // Input ping-pong buffers
    reg signed [7:0] in0_re [0:7];
    reg signed [7:0] in0_im [0:7];
    reg signed [7:0] in1_re [0:7];
    reg signed [7:0] in1_im [0:7];

    // Output ping-pong buffers
    reg signed [7:0] out0_re [0:7];
    reg signed [7:0] out0_im [0:7];
    reg signed [7:0] out1_re [0:7];
    reg signed [7:0] out1_im [0:7];

    reg        wr_bank;
    reg [2:0]  wr_ptr;

    reg        frame_ready0;
    reg        frame_ready1;

    reg        output_active;
    reg        rd_bank;
    reg [2:0]  rd_ptr;
    reg        next_out_bank;

    integer i;

    // Temporary registers for FFT calculation
    reg signed [19:0] x0r, x0i, x1r, x1i, x2r, x2i, x3r, x3i;
    reg signed [19:0] x4r, x4i, x5r, x5i, x6r, x6i, x7r, x7i;

    reg signed [19:0] s0r, s0i, d0r, d0i, s1r, s1i, d1r, d1i;
    reg signed [19:0] s2r, s2i, d2r, d2i, s3r, s3i, d3r, d3i;

    reg signed [19:0] E0r, E0i, E1r, E1i, E2r, E2i, E3r, E3i;
    reg signed [19:0] O0r, O0i, O1r, O1i, O2r, O2i, O3r, O3i;

    reg signed [19:0] T0r, T0i, T1r, T1i, T2r, T2i, T3r, T3i;
    reg signed [19:0] X0r, X0i, X1r, X1i, X2r, X2i, X3r, X3i;
    reg signed [19:0] X4r, X4i, X5r, X5i, X6r, X6i, X7r, X7i;

    // Saturate internal signed value to 8-bit signed
    function [7:0] sat8;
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

    always @(posedge clk) begin
        if (rst) begin
            wr_bank       <= 1'b0;
            wr_ptr        <= 3'd0;
            frame_ready0  <= 1'b0;
            frame_ready1  <= 1'b0;
            output_active <= 1'b0;
            rd_bank       <= 1'b0;
            rd_ptr        <= 3'd0;
            next_out_bank <= 1'b0;
            y_re          <= 8'd0;
            y_im          <= 8'd0;

            for (i = 0; i < 8; i = i + 1) begin
                in0_re[i]  <= 8'd0;
                in0_im[i]  <= 8'd0;
                in1_re[i]  <= 8'd0;
                in1_im[i]  <= 8'd0;
                out0_re[i] <= 8'd0;
                out0_im[i] <= 8'd0;
                out1_re[i] <= 8'd0;
                out1_im[i] <= 8'd0;
            end
        end else begin
            // -----------------------------------------------------------------
            // Input sample write
            // -----------------------------------------------------------------
            if (wr_bank == 1'b0) begin
                in0_re[wr_ptr] <= x_re;
                in0_im[wr_ptr] <= x_im;
            end else begin
                in1_re[wr_ptr] <= x_re;
                in1_im[wr_ptr] <= x_im;
            end

            // -----------------------------------------------------------------
            // FFT computation when an 8-sample frame is completed
            // -----------------------------------------------------------------
            if (wr_ptr == 3'd7) begin
                // Load frame samples from the active write bank.
                // Sample 7 comes from current input directly.
                if (wr_bank == 1'b0) begin
                    x0r = $signed(in0_re[0]); x0i = $signed(in0_im[0]);
                    x1r = $signed(in0_re[1]); x1i = $signed(in0_im[1]);
                    x2r = $signed(in0_re[2]); x2i = $signed(in0_im[2]);
                    x3r = $signed(in0_re[3]); x3i = $signed(in0_im[3]);
                    x4r = $signed(in0_re[4]); x4i = $signed(in0_im[4]);
                    x5r = $signed(in0_re[5]); x5i = $signed(in0_im[5]);
                    x6r = $signed(in0_re[6]); x6i = $signed(in0_im[6]);
                    x7r = $signed(x_re);      x7i = $signed(x_im);
                end else begin
                    x0r = $signed(in1_re[0]); x0i = $signed(in1_im[0]);
                    x1r = $signed(in1_re[1]); x1i = $signed(in1_im[1]);
                    x2r = $signed(in1_re[2]); x2i = $signed(in1_im[2]);
                    x3r = $signed(in1_re[3]); x3i = $signed(in1_im[3]);
                    x4r = $signed(in1_re[4]); x4i = $signed(in1_im[4]);
                    x5r = $signed(in1_re[5]); x5i = $signed(in1_im[5]);
                    x6r = $signed(in1_re[6]); x6i = $signed(in1_im[6]);
                    x7r = $signed(x_re);      x7i = $signed(x_im);
                end

                // -------------------------------------------------------------
                // Even-index 4-point FFT: x0, x2, x4, x6
                // -------------------------------------------------------------
                s0r = x0r + x4r;  s0i = x0i + x4i;
                d0r = x0r - x4r;  d0i = x0i - x4i;
                s1r = x2r + x6r;  s1i = x2i + x6i;
                d1r = x2r - x6r;  d1i = x2i - x6i;

                E0r = s0r + s1r;  E0i = s0i + s1i;
                E2r = s0r - s1r;  E2i = s0i - s1i;

                // E1 = d0 - j*d1
                E1r = d0r + d1i;
                E1i = d0i - d1r;

                // E3 = d0 + j*d1
                E3r = d0r - d1i;
                E3i = d0i + d1r;

                // -------------------------------------------------------------
                // Odd-index 4-point FFT: x1, x3, x5, x7
                // -------------------------------------------------------------
                s2r = x1r + x5r;  s2i = x1i + x5i;
                d2r = x1r - x5r;  d2i = x1i - x5i;
                s3r = x3r + x7r;  s3i = x3i + x7i;
                d3r = x3r - x7r;  d3i = x3i - x7i;

                O0r = s2r + s3r;  O0i = s2i + s3i;
                O2r = s2r - s3r;  O2i = s2i - s3i;

                // O1 = d2 - j*d3
                O1r = d2r + d3i;
                O1i = d2i - d3r;

                // O3 = d2 + j*d3
                O3r = d2r - d3i;
                O3i = d2i + d3r;

                // -------------------------------------------------------------
                // Twiddle multiplication
                // -------------------------------------------------------------
                // W0 * O0
                T0r = O0r;
                T0i = O0i;

                // W1 * O1, W1 = 0.7071 - j0.7071
                T1r = ((O1r + O1i) * TW_C) >>> 7;
                T1i = ((O1i - O1r) * TW_C) >>> 7;

                // W2 * O2, W2 = -j
                T2r = O2i;
                T2i = -O2r;

                // W3 * O3, W3 = -0.7071 - j0.7071
                T3r = ((O3i - O3r) * TW_C) >>> 7;
                T3i = (-(O3r + O3i) * TW_C) >>> 7;

                // -------------------------------------------------------------
                // Final 8-point FFT combine
                // -------------------------------------------------------------
                X0r = E0r + T0r;  X0i = E0i + T0i;
                X4r = E0r - T0r;  X4i = E0i - T0i;

                X1r = E1r + T1r;  X1i = E1i + T1i;
                X5r = E1r - T1r;  X5i = E1i - T1i;

                X2r = E2r + T2r;  X2i = E2i + T2i;
                X6r = E2r - T2r;  X6i = E2i - T2i;

                X3r = E3r + T3r;  X3i = E3i + T3i;
                X7r = E3r - T3r;  X7i = E3i - T3i;

                // -------------------------------------------------------------
                // Store scaled and saturated FFT results into output buffer
                // -------------------------------------------------------------
                if (wr_bank == 1'b0) begin
                    out0_re[0] <= sat8(X0r >>> 3); out0_im[0] <= sat8(X0i >>> 3);
                    out0_re[1] <= sat8(X1r >>> 3); out0_im[1] <= sat8(X1i >>> 3);
                    out0_re[2] <= sat8(X2r >>> 3); out0_im[2] <= sat8(X2i >>> 3);
                    out0_re[3] <= sat8(X3r >>> 3); out0_im[3] <= sat8(X3i >>> 3);
                    out0_re[4] <= sat8(X4r >>> 3); out0_im[4] <= sat8(X4i >>> 3);
                    out0_re[5] <= sat8(X5r >>> 3); out0_im[5] <= sat8(X5i >>> 3);
                    out0_re[6] <= sat8(X6r >>> 3); out0_im[6] <= sat8(X6i >>> 3);
                    out0_re[7] <= sat8(X7r >>> 3); out0_im[7] <= sat8(X7i >>> 3);
                    frame_ready0 <= 1'b1;
                end else begin
                    out1_re[0] <= sat8(X0r >>> 3); out1_im[0] <= sat8(X0i >>> 3);
                    out1_re[1] <= sat8(X1r >>> 3); out1_im[1] <= sat8(X1i >>> 3);
                    out1_re[2] <= sat8(X2r >>> 3); out1_im[2] <= sat8(X2i >>> 3);
                    out1_re[3] <= sat8(X3r >>> 3); out1_im[3] <= sat8(X3i >>> 3);
                    out1_re[4] <= sat8(X4r >>> 3); out1_im[4] <= sat8(X4i >>> 3);
                    out1_re[5] <= sat8(X5r >>> 3); out1_im[5] <= sat8(X5i >>> 3);
                    out1_re[6] <= sat8(X6r >>> 3); out1_im[6] <= sat8(X6i >>> 3);
                    out1_re[7] <= sat8(X7r >>> 3); out1_im[7] <= sat8(X7i >>> 3);
                    frame_ready1 <= 1'b1;
                end

                // Advance to next frame / bank
                wr_ptr  <= 3'd0;
                wr_bank <= ~wr_bank;
            end else begin
                wr_ptr <= wr_ptr + 3'd1;
            end

            // -----------------------------------------------------------------
            // Output streaming logic
            // -----------------------------------------------------------------
            if (output_active) begin
                if (rd_bank == 1'b0) begin
                    y_re <= out0_re[rd_ptr];
                    y_im <= out0_im[rd_ptr];
                end else begin
                    y_re <= out1_re[rd_ptr];
                    y_im <= out1_im[rd_ptr];
                end

                if (rd_ptr == 3'd7) begin
                    output_active <= 1'b0;
                    rd_ptr        <= 3'd0;
                    next_out_bank <= ~rd_bank;

                    if (rd_bank == 1'b0)
                        frame_ready0 <= 1'b0;
                    else
                        frame_ready1 <= 1'b0;
                end else begin
                    rd_ptr <= rd_ptr + 3'd1;
                end
            end else begin
                if ((next_out_bank == 1'b0 && frame_ready0) ||
                    (next_out_bank == 1'b1 && !frame_ready1 && frame_ready0)) begin
                    rd_bank       <= 1'b0;
                    rd_ptr        <= 3'd1;
                    output_active <= 1'b1;
                    y_re          <= out0_re[0];
                    y_im          <= out0_im[0];
                end else if ((next_out_bank == 1'b1 && frame_ready1) ||
                             (next_out_bank == 1'b0 && !frame_ready0 && frame_ready1)) begin
                    rd_bank       <= 1'b1;
                    rd_ptr        <= 3'd1;
                    output_active <= 1'b1;
                    y_re          <= out1_re[0];
                    y_im          <= out1_im[0];
                end else begin
                    y_re <= 8'd0;
                    y_im <= 8'd0;
                end
            end
        end
    end

endmodule