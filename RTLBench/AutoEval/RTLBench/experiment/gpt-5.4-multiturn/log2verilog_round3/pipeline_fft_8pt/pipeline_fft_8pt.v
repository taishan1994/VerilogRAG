module pipeline_fft_8pt (
    input            clk,
    input            rst,
    input      [7:0] x_re,
    input      [7:0] x_im,
    output reg [7:0] y_re,
    output reg [7:0] y_im
);

    // --------------------------------------------------------------------
    // 8-point streaming FFT
    //
    // Interface behavior:
    // - One complex sample is accepted every clock.
    // - Samples are collected in 8-sample frames.
    // - When the 8th sample arrives, the 8-point FFT is computed.
    // - FFT bins are streamed out one bin per clock.
    //
    // Numeric format:
    // - Input/output are signed 8-bit values.
    // - Internal arithmetic uses wider signed registers.
    // - Twiddle constants use Q7 fixed-point representation.
    // - Final outputs are scaled by 1/8 and saturated to signed 8-bit.
    //
    // Notes:
    // - This implementation is frame-based and uses ping-pong buffers.
    // - Bin 0 is output immediately when a frame is completed and the
    //   output path is idle, avoiding an unnecessary extra-cycle bubble.
    // --------------------------------------------------------------------

    localparam signed [7:0] TW_C = 8'sd91;   // round(0.70710678 * 128)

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

    // Input control
    reg       wr_bank;
    reg [2:0] wr_ptr;

    // Output control
    reg       out_active;
    reg       rd_bank;
    reg [2:0] rd_ptr;
    reg       out_ready_0;
    reg       out_ready_1;

    integer i;

    // --------------------------------------------------------------------
    // Saturate a signed value to signed 8-bit range
    // --------------------------------------------------------------------
    function [7:0] sat8;
        input signed [19:0] val;
        begin
            if (val > 20'sd127)
                sat8 = 8'sd127;
            else if (val < -20'sd128)
                sat8 = 8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    // --------------------------------------------------------------------
    // Main sequential process
    // --------------------------------------------------------------------
    always @(posedge clk) begin : p_main
        // FFT temporary variables
        reg signed [19:0] x0r, x0i, x1r, x1i, x2r, x2i, x3r, x3i;
        reg signed [19:0] x4r, x4i, x5r, x5i, x6r, x6i, x7r, x7i;

        reg signed [19:0] s0r, s0i, d0r, d0i, s1r, s1i, d1r, d1i;
        reg signed [19:0] s2r, s2i, d2r, d2i, s3r, s3i, d3r, d3i;

        reg signed [19:0] E0r, E0i, E1r, E1i, E2r, E2i, E3r, E3i;
        reg signed [19:0] O0r, O0i, O1r, O1i, O2r, O2i, O3r, O3i;

        reg signed [19:0] T0r, T0i, T1r, T1i, T2r, T2i, T3r, T3i;
        reg signed [19:0] X0r, X0i, X1r, X1i, X2r, X2i, X3r, X3i;
        reg signed [19:0] X4r, X4i, X5r, X5i, X6r, X6i, X7r, X7i;

        // Scaled and saturated FFT outputs
        reg signed [7:0] Y0r, Y0i, Y1r, Y1i, Y2r, Y2i, Y3r, Y3i;
        reg signed [7:0] Y4r, Y4i, Y5r, Y5i, Y6r, Y6i, Y7r, Y7i;

        if (rst) begin
            wr_bank   <= 1'b0;
            wr_ptr    <= 3'd0;

            out_active <= 1'b0;
            rd_bank    <= 1'b0;
            rd_ptr     <= 3'd0;
            out_ready_0 <= 1'b0;
            out_ready_1 <= 1'b0;

            y_re <= 8'd0;
            y_im <= 8'd0;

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
            // Default idle output when nothing is being streamed.
            if (!out_active)
            begin
                y_re <= 8'd0;
                y_im <= 8'd0;
            end

            // ------------------------------------------------------------
            // Input capture: one complex input sample every cycle
            // ------------------------------------------------------------
            if (wr_bank == 1'b0) begin
                in_re_0[wr_ptr] <= $signed(x_re);
                in_im_0[wr_ptr] <= $signed(x_im);
            end else begin
                in_re_1[wr_ptr] <= $signed(x_re);
                in_im_1[wr_ptr] <= $signed(x_im);
            end

            // ------------------------------------------------------------
            // Output streaming from a previously completed frame
            // ------------------------------------------------------------
            if (out_active) begin
                if (rd_bank == 1'b0) begin
                    y_re <= out_re_0[rd_ptr];
                    y_im <= out_im_0[rd_ptr];
                end else begin
                    y_re <= out_re_1[rd_ptr];
                    y_im <= out_im_1[rd_ptr];
                end

                if (rd_ptr == 3'd7) begin
                    out_active <= 1'b0;
                    rd_ptr     <= 3'd0;
                end else begin
                    rd_ptr <= rd_ptr + 3'd1;
                end
            end else begin
                // Start streaming any buffered completed frame.
                if (out_ready_0) begin
                    out_active  <= 1'b1;
                    rd_bank     <= 1'b0;
                    rd_ptr      <= 3'd1;
                    y_re        <= out_re_0[0];
                    y_im        <= out_im_0[0];
                    out_ready_0 <= 1'b0;
                end else if (out_ready_1) begin
                    out_active  <= 1'b1;
                    rd_bank     <= 1'b1;
                    rd_ptr      <= 3'd1;
                    y_re        <= out_re_1[0];
                    y_im        <= out_im_1[0];
                    out_ready_1 <= 1'b0;
                end
            end

            // ------------------------------------------------------------
            // When the 8th sample arrives, compute the 8-point FFT.
            // The newest sample is taken directly from x_re/x_im because
            // the buffer write above uses nonblocking assignment.
            // ------------------------------------------------------------
            if (wr_ptr == 3'd7) begin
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
                // Radix-2 DIT 8-point FFT
                // --------------------------------------------------------

                // 4-point FFT on even-indexed inputs: x0, x2, x4, x6
                s0r = x0r + x4r;  s0i = x0i + x4i;
                d0r = x0r - x4r;  d0i = x0i - x4i;
                s1r = x2r + x6r;  s1i = x2i + x6i;
                d1r = x2r - x6r;  d1i = x2i - x6i;

                E0r = s0r + s1r;  E0i = s0i + s1i;
                E2r = s0r - s1r;  E2i = s0i - s1i;
                E1r = d0r + d1i;  E1i = d0i - d1r;   // d0 - j*d1
                E3r = d0r - d1i;  E3i = d0i + d1r;   // d0 + j*d1

                // 4-point FFT on odd-indexed inputs: x1, x3, x5, x7
                s2r = x1r + x5r;  s2i = x1i + x5i;
                d2r = x1r - x5r;  d2i = x1i - x5i;
                s3r = x3r + x7r;  s3i = x3i + x7i;
                d3r = x3r - x7r;  d3i = x3i - x7i;

                O0r = s2r + s3r;  O0i = s2i + s3i;
                O2r = s2r - s3r;  O2i = s2i - s3i;
                O1r = d2r + d3i;  O1i = d2i - d3r;   // d2 - j*d3
                O3r = d2r - d3i;  O3i = d2i + d3r;   // d2 + j*d3

                // Twiddle multiplication: T[k] = O[k] * W8^k
                // W8^0 = 1
                T0r = O0r;
                T0i = O0i;

                // W8^1 = 0.7071 - j0.7071
                T1r = ((O1r + O1i) * TW_C) >>> 7;
                T1i = ((O1i - O1r) * TW_C) >>> 7;

                // W8^2 = -j
                T2r = O2i;
                T2i = -O2r;

                // W8^3 = -0.7071 - j0.7071
                T3r = ((O3i - O3r) * TW_C) >>> 7;
                T3i = (-(O3r + O3i) * TW_C) >>> 7;

                // Final butterfly combine
                X0r = E0r + T0r;  X0i = E0i + T0i;
                X1r = E1r + T1r;  X1i = E1i + T1i;
                X2r = E2r + T2r;  X2i = E2i + T2i;
                X3r = E3r + T3r;  X3i = E3i + T3i;
                X4r = E0r - T0r;  X4i = E0i - T0i;
                X5r = E1r - T1r;  X5i = E1i - T1i;
                X6r = E2r - T2r;  X6i = E2i - T2i;
                X7r = E3r - T3r;  X7i = E3i - T3i;

                // Final scaling and saturation
                Y0r = sat8(X0r >>> 3);  Y0i = sat8(X0i >>> 3);
                Y1r = sat8(X1r >>> 3);  Y1i = sat8(X1i >>> 3);
                Y2r = sat8(X2r >>> 3);  Y2i = sat8(X2i >>> 3);
                Y3r = sat8(X3r >>> 3);  Y3i = sat8(X3i >>> 3);
                Y4r = sat8(X4r >>> 3);  Y4i = sat8(X4i >>> 3);
                Y5r = sat8(X5r >>> 3);  Y5i = sat8(X5i >>> 3);
                Y6r = sat8(X6r >>> 3);  Y6i = sat8(X6i >>> 3);
                Y7r = sat8(X7r >>> 3);  Y7i = sat8(X7i >>> 3);

                // Store results in the output bank corresponding to the
                // frame that was just collected.
                if (wr_bank == 1'b0) begin
                    out_re_0[0] <= Y0r; out_im_0[0] <= Y0i;
                    out_re_0[1] <= Y1r; out_im_0[1] <= Y1i;
                    out_re_0[2] <= Y2r; out_im_0[2] <= Y2i;
                    out_re_0[3] <= Y3r; out_im_0[3] <= Y3i;
                    out_re_0[4] <= Y4r; out_im_0[4] <= Y4i;
                    out_re_0[5] <= Y5r; out_im_0[5] <= Y5i;
                    out_re_0[6] <= Y6r; out_im_0[6] <= Y6i;
                    out_re_0[7] <= Y7r; out_im_0[7] <= Y7i;

                    // If output path is idle and no pending frame exists,
                    // start streaming this frame immediately with bin 0.
                    if (!out_active && !out_ready_0 && !out_ready_1) begin
                        out_active <= 1'b1;
                        rd_bank    <= 1'b0;
                        rd_ptr     <= 3'd1;
                        y_re       <= Y0r;
                        y_im       <= Y0i;
                    end else begin
                        out_ready_0 <= 1'b1;
                    end
                end else begin
                    out_re_1[0] <= Y0r; out_im_1[0] <= Y0i;
                    out_re_1[1] <= Y1r; out_im_1[1] <= Y1i;
                    out_re_1[2] <= Y2r; out_im_1[2] <= Y2i;
                    out_re_1[3] <= Y3r; out_im_1[3] <= Y3i;
                    out_re_1[4] <= Y4r; out_im_1[4] <= Y4i;
                    out_re_1[5] <= Y5r; out_im_1[5] <= Y5i;
                    out_re_1[6] <= Y6r; out_im_1[6] <= Y6i;
                    out_re_1[7] <= Y7r; out_im_1[7] <= Y7i;

                    if (!out_active && !out_ready_0 && !out_ready_1) begin
                        out_active <= 1'b1;
                        rd_bank    <= 1'b1;
                        rd_ptr     <= 3'd1;
                        y_re       <= Y0r;
                        y_im       <= Y0i;
                    end else begin
                        out_ready_1 <= 1'b1;
                    end
                end

                // Advance to next frame/bank
                wr_ptr  <= 3'd0;
                wr_bank <= ~wr_bank;
            end else begin
                wr_ptr <= wr_ptr + 3'd1;
            end
        end
    end

endmodule