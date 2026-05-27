module pipeline_fft_8pt (
    input            clk,
    input            rst,
    input      [7:0] x_re,
    input      [7:0] x_im,
    output reg [7:0] y_re,
    output reg [7:0] y_im
);

    // ------------------------------------------------------------------------
    // 8-point frame-based pipelined FFT
    //
    // Interface behavior:
    // - One complex input sample is accepted every clock.
    // - Samples are grouped into 8-sample frames.
    // - When a frame is complete, an 8-point FFT is computed.
    // - One complex FFT output bin is streamed every clock.
    //
    // Implementation notes:
    // - Ping-pong input buffers allow collecting the next frame while the
    //   current FFT result is being streamed.
    // - Arithmetic is signed fixed-point.
    // - Twiddle factors use Q7 format.
    // - Final FFT outputs are scaled by 1/8 and saturated to 8-bit signed.
    // ------------------------------------------------------------------------

    localparam signed [7:0] TW_C = 8'sd91;   // round(0.7071 * 128)

    // Input ping-pong buffers
    reg signed [7:0] in_re_0 [0:7];
    reg signed [7:0] in_im_0 [0:7];
    reg signed [7:0] in_re_1 [0:7];
    reg signed [7:0] in_im_1 [0:7];

    // Output ping-pong buffers
    reg signed [7:0] out_re_0 [0:7];
    reg signed [7:0] out_im_0 [0:7];
    reg signed [7:0] out_re_1 [0:7];
    reg signed [7:0] out_im_1 [0:7];

    // Write-side control
    reg       wr_bank;
    reg [2:0] wr_ptr;

    // Output-side control
    reg       out_ready_0;
    reg       out_ready_1;
    reg       out_active;
    reg       rd_bank;
    reg [2:0] rd_ptr;
    reg       next_bank_preference;

    integer i;

    // ------------------------------------------------------------------------
    // Saturate signed 20-bit value to signed 8-bit
    // ------------------------------------------------------------------------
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

    // ------------------------------------------------------------------------
    // Main sequential process
    // ------------------------------------------------------------------------
    always @(posedge clk) begin : p_main
        // Temporary variables for FFT computation
        reg signed [19:0] x0r, x0i, x1r, x1i, x2r, x2i, x3r, x3i;
        reg signed [19:0] x4r, x4i, x5r, x5i, x6r, x6i, x7r, x7i;

        reg signed [19:0] s0r, s0i, d0r, d0i, s1r, s1i, d1r, d1i;
        reg signed [19:0] s2r, s2i, d2r, d2i, s3r, s3i, d3r, d3i;

        reg signed [19:0] E0r, E0i, E1r, E1i, E2r, E2i, E3r, E3i;
        reg signed [19:0] O0r, O0i, O1r, O1i, O2r, O2i, O3r, O3i;

        reg signed [19:0] T0r, T0i, T1r, T1i, T2r, T2i, T3r, T3i;
        reg signed [19:0] X0r, X0i, X1r, X1i, X2r, X2i, X3r, X3i;
        reg signed [19:0] X4r, X4i, X5r, X5i, X6r, X6i, X7r, X7i;

        if (rst) begin
            wr_bank              <= 1'b0;
            wr_ptr               <= 3'd0;

            out_ready_0          <= 1'b0;
            out_ready_1          <= 1'b0;
            out_active           <= 1'b0;
            rd_bank              <= 1'b0;
            rd_ptr               <= 3'd0;
            next_bank_preference <= 1'b0;

            y_re                 <= 8'd0;
            y_im                 <= 8'd0;

            for (i = 0; i < 8; i = i + 1) begin
                in_re_0[i]  <= 8'sd0;
                in_im_0[i]  <= 8'sd0;
                in_re_1[i]  <= 8'sd0;
                in_im_1[i]  <= 8'sd0;
                out_re_0[i] <= 8'sd0;
                out_im_0[i] <= 8'sd0;
                out_re_1[i] <= 8'sd0;
                out_im_1[i] <= 8'sd0;
            end
        end else begin
            // Default idle output when nothing is available
            if (!out_active && !out_ready_0 && !out_ready_1) begin
                y_re <= 8'd0;
                y_im <= 8'd0;
            end

            // ------------------------------------------------------------
            // Input write: one complex sample every cycle
            // ------------------------------------------------------------
            if (wr_bank == 1'b0) begin
                in_re_0[wr_ptr] <= $signed(x_re);
                in_im_0[wr_ptr] <= $signed(x_im);
            end else begin
                in_re_1[wr_ptr] <= $signed(x_re);
                in_im_1[wr_ptr] <= $signed(x_im);
            end

            // ------------------------------------------------------------
            // When the 8th sample of a frame arrives, compute the FFT.
            // Sample 7 is taken directly from current inputs x_re/x_im.
            // ------------------------------------------------------------
            if (wr_ptr == 3'd7) begin
                // Load frame samples from the bank currently being filled
                if (wr_bank == 1'b0) begin
                    x0r = $signed(in_re_0[0]); x0i = $signed(in_im_0[0]);
                    x1r = $signed(in_re_0[1]); x1i = $signed(in_im_0[1]);
                    x2r = $signed(in_re_0[2]); x2i = $signed(in_im_0[2]);
                    x3r = $signed(in_re_0[3]); x3i = $signed(in_im_0[3]);
                    x4r = $signed(in_re_0[4]); x4i = $signed(in_im_0[4]);
                    x5r = $signed(in_re_0[5]); x5i = $signed(in_im_0[5]);
                    x6r = $signed(in_re_0[6]); x6i = $signed(in_im_0[6]);
                    x7r = $signed(x_re);       x7i = $signed(x_im);
                end else begin
                    x0r = $signed(in_re_1[0]); x0i = $signed(in_im_1[0]);
                    x1r = $signed(in_re_1[1]); x1i = $signed(in_im_1[1]);
                    x2r = $signed(in_re_1[2]); x2i = $signed(in_im_1[2]);
                    x3r = $signed(in_re_1[3]); x3i = $signed(in_im_1[3]);
                    x4r = $signed(in_re_1[4]); x4i = $signed(in_im_1[4]);
                    x5r = $signed(in_re_1[5]); x5i = $signed(in_im_1[5]);
                    x6r = $signed(in_re_1[6]); x6i = $signed(in_im_1[6]);
                    x7r = $signed(x_re);       x7i = $signed(x_im);
                end

                // --------------------------------------------------------
                // Radix-2 decimation-in-time 8-point FFT
                // Split into even and odd 4-point FFTs
                // --------------------------------------------------------

                // Even part: x0, x2, x4, x6
                s0r = x0r + x4r;  s0i = x0i + x4i;
                d0r = x0r - x4r;  d0i = x0i - x4i;
                s1r = x2r + x6r;  s1i = x2i + x6i;
                d1r = x2r - x6r;  d1i = x2i - x6i;

                E0r = s0r + s1r;  E0i = s0i + s1i;
                E2r = s0r - s1r;  E2i = s0i - s1i;

                // Multiply d1 by -j for E1, and by +j for E3
                E1r = d0r + d1i;
                E1i = d0i - d1r;
                E3r = d0r - d1i;
                E3i = d0i + d1r;

                // Odd part: x1, x3, x5, x7
                s2r = x1r + x5r;  s2i = x1i + x5i;
                d2r = x1r - x5r;  d2i = x1i - x5i;
                s3r = x3r + x7r;  s3i = x3i + x7i;
                d3r = x3r - x7r;  d3i = x3i - x7i;

                O0r = s2r + s3r;  O0i = s2i + s3i;
                O2r = s2r - s3r;  O2i = s2i - s3i;

                O1r = d2r + d3i;
                O1i = d2i - d3r;
                O3r = d2r - d3i;
                O3i = d2i + d3r;

                // Twiddle multiplication by W8^k
                // W0 = 1
                T0r = O0r;
                T0i = O0i;

                // W1 = 0.7071 - j0.7071
                T1r = ((O1r + O1i) * TW_C) >>> 7;
                T1i = ((O1i - O1r) * TW_C) >>> 7;

                // W2 = -j
                T2r = O2i;
                T2i = -O2r;

                // W3 = -0.7071 - j0.7071
                T3r = ((O3i - O3r) * TW_C) >>> 7;
                T3i = (-(O3r + O3i) * TW_C) >>> 7;

                // Final combine
                X0r = E0r + T0r;  X0i = E0i + T0i;
                X1r = E1r + T1r;  X1i = E1i + T1i;
                X2r = E2r + T2r;  X2i = E2i + T2i;
                X3r = E3r + T3r;  X3i = E3i + T3i;
                X4r = E0r - T0r;  X4i = E0i - T0i;
                X5r = E1r - T1r;  X5i = E1i - T1i;
                X6r = E2r - T2r;  X6i = E2i - T2i;
                X7r = E3r - T3r;  X7i = E3i - T3i;

                // Store FFT results into the corresponding output bank
                if (wr_bank == 1'b0) begin
                    out_re_0[0] <= sat8(X0r >>> 3);  out_im_0[0] <= sat8(X0i >>> 3);
                    out_re_0[1] <= sat8(X1r >>> 3);  out_im_0[1] <= sat8(X1i >>> 3);
                    out_re_0[2] <= sat8(X2r >>> 3);  out_im_0[2] <= sat8(X2i >>> 3);
                    out_re_0[3] <= sat8(X3r >>> 3);  out_im_0[3] <= sat8(X3i >>> 3);
                    out_re_0[4] <= sat8(X4r >>> 3);  out_im_0[4] <= sat8(X4i >>> 3);
                    out_re_0[5] <= sat8(X5r >>> 3);  out_im_0[5] <= sat8(X5i >>> 3);
                    out_re_0[6] <= sat8(X6r >>> 3);  out_im_0[6] <= sat8(X6i >>> 3);
                    out_re_0[7] <= sat8(X7r >>> 3);  out_im_0[7] <= sat8(X7i >>> 3);
                    out_ready_0 <= 1'b1;
                end else begin
                    out_re_1[0] <= sat8(X0r >>> 3);  out_im_1[0] <= sat8(X0i >>> 3);
                    out_re_1[1] <= sat8(X1r >>> 3);  out_im_1[1] <= sat8(X1i >>> 3);
                    out_re_1[2] <= sat8(X2r >>> 3);  out_im_1[2] <= sat8(X2i >>> 3);
                    out_re_1[3] <= sat8(X3r >>> 3);  out_im_1[3] <= sat8(X3i >>> 3);
                    out_re_1[4] <= sat8(X4r >>> 3);  out_im_1[4] <= sat8(X4i >>> 3);
                    out_re_1[5] <= sat8(X5r >>> 3);  out_im_1[5] <= sat8(X5i >>> 3);
                    out_re_1[6] <= sat8(X6r >>> 3);  out_im_1[6] <= sat8(X6i >>> 3);
                    out_re_1[7] <= sat8(X7r >>> 3);  out_im_1[7] <= sat8(X7i >>> 3);
                    out_ready_1 <= 1'b1;
                end

                // Switch to the other input bank for the next frame
                wr_ptr  <= 3'd0;
                wr_bank <= ~wr_bank;
            end else begin
                wr_ptr <= wr_ptr + 3'd1;
            end

            // ------------------------------------------------------------
            // Output streaming
            // ------------------------------------------------------------
            if (out_active) begin
                // Drive current output sample
                if (rd_bank == 1'b0) begin
                    y_re <= out_re_0[rd_ptr];
                    y_im <= out_im_0[rd_ptr];
                end else begin
                    y_re <= out_re_1[rd_ptr];
                    y_im <= out_im_1[rd_ptr];
                end

                // Advance read pointer / finish frame
                if (rd_ptr == 3'd7) begin
                    out_active           <= 1'b0;
                    rd_ptr               <= 3'd0;
                    next_bank_preference <= ~rd_bank;

                    if (rd_bank == 1'b0)
                        out_ready_0 <= 1'b0;
                    else
                        out_ready_1 <= 1'b0;
                end else begin
                    rd_ptr <= rd_ptr + 3'd1;
                end
            end else begin
                // If idle, start streaming the preferred ready bank.
                // If the preferred bank is not ready, use the other one.
                if ((next_bank_preference == 1'b0 && out_ready_0) ||
                    (next_bank_preference == 1'b1 && !out_ready_1 && out_ready_0)) begin
                    out_active <= 1'b1;
                    rd_bank    <= 1'b0;
                    rd_ptr     <= 3'd0;
                    y_re       <= out_re_0[0];
                    y_im       <= out_im_0[0];
                end else if ((next_bank_preference == 1'b1 && out_ready_1) ||
                             (next_bank_preference == 1'b0 && !out_ready_0 && out_ready_1)) begin
                    out_active <= 1'b1;
                    rd_bank    <= 1'b1;
                    rd_ptr     <= 3'd0;
                    y_re       <= out_re_1[0];
                    y_im       <= out_im_1[0];
                end
            end
        end
    end

endmodule