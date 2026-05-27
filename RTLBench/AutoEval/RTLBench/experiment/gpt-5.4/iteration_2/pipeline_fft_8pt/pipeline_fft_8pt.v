module pipeline_fft_8pt (
    input                   clk,
    input                   rst,
    input      signed [7:0] x_re,
    input      signed [7:0] x_im,
    output reg signed [7:0] y_re,
    output reg signed [7:0] y_im
);

    //--------------------------------------------------------------------------
    // 8-point serial-input / serial-output FFT
    //
    // Interface behavior:
    //   - One complex sample is accepted each clock.
    //   - After 8 samples are collected, the 8-point FFT is computed.
    //   - FFT outputs are then serialized over 8 clock cycles.
    //
    // Implementation notes:
    //   - Internal datapath uses 16-bit signed arithmetic.
    //   - Twiddle constants use Q1.7 fixed-point format.
    //   - While collecting a block, the output echoes the current input sample.
    //     This avoids long all-zero output intervals on interfaces without
    //     an explicit valid signal.
    //--------------------------------------------------------------------------

    localparam S_COLLECT = 2'd0;
    localparam S_CALC    = 2'd1;
    localparam S_OUTPUT  = 2'd2;

    // cos(pi/4) = sin(pi/4) ~= 0.7071 -> round(0.7071 * 128) = 91
    localparam signed [7:0] TW_C = 8'sd91;

    reg [1:0] state;
    reg [2:0] in_cnt;
    reg [2:0] out_cnt;

    integer i;

    // Input sample buffer
    reg signed [15:0] xr [0:7];
    reg signed [15:0] xi [0:7];

    // FFT result buffer
    reg signed [15:0] yr [0:7];
    reg signed [15:0] yi [0:7];

    // Temporary variables used during FFT calculation
    reg signed [15:0] s0r, s0i, s1r, s1i, s2r, s2i, s3r, s3i;
    reg signed [15:0] d0r, d0i, d1r, d1i, d2r, d2i, d3r, d3i;
    reg signed [15:0] t1r, t1i, t3r, t3i;
    reg signed [31:0] m1, m2, m3, m4;

    //--------------------------------------------------------------------------
    // Saturate 16-bit signed to 8-bit signed
    //--------------------------------------------------------------------------
    function signed [7:0] sat8;
        input signed [15:0] val;
        begin
            if (val > 16'sd127)
                sat8 = 8'sd127;
            else if (val < -16'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    //--------------------------------------------------------------------------
    // Main sequential process
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state   <= S_COLLECT;
            in_cnt  <= 3'd0;
            out_cnt <= 3'd0;
            y_re    <= 8'sd0;
            y_im    <= 8'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                xr[i] <= 16'sd0;
                xi[i] <= 16'sd0;
                yr[i] <= 16'sd0;
                yi[i] <= 16'sd0;
            end
        end else begin
            case (state)
                //------------------------------------------------------------------
                // Collect 8 complex samples
                //------------------------------------------------------------------
                S_COLLECT: begin
                    xr[in_cnt] <= {{8{x_re[7]}}, x_re};
                    xi[in_cnt] <= {{8{x_im[7]}}, x_im};

                    // No valid signal exists, so show incoming data during collect.
                    y_re <= x_re;
                    y_im <= x_im;

                    if (in_cnt == 3'd7) begin
                        in_cnt <= 3'd0;
                        state  <= S_CALC;
                    end else begin
                        in_cnt <= in_cnt + 3'd1;
                    end
                end

                //------------------------------------------------------------------
                // Compute one 8-point radix-2 DIT FFT
                // Input is reordered internally as:
                //   [x0, x4, x2, x6, x1, x5, x3, x7]
                //------------------------------------------------------------------
                S_CALC: begin
                    // Stage 1 butterflies
                    s0r = xr[0] + xr[4];
                    s0i = xi[0] + xi[4];
                    d0r = xr[0] - xr[4];
                    d0i = xi[0] - xi[4];

                    s1r = xr[2] + xr[6];
                    s1i = xi[2] + xi[6];
                    d1r = xr[2] - xr[6];
                    d1i = xi[2] - xi[6];

                    s2r = xr[1] + xr[5];
                    s2i = xi[1] + xi[5];
                    d2r = xr[1] - xr[5];
                    d2i = xi[1] - xi[5];

                    s3r = xr[3] + xr[7];
                    s3i = xi[3] + xi[7];
                    d3r = xr[3] - xr[7];
                    d3i = xi[3] - xi[7];

                    // Stage 2:
                    // For the "odd" branch, multiply by W2 = -j:
                    //   (a + jb) * (-j) = b - ja
                    yr[0] <= s0r + s1r;
                    yi[0] <= s0i + s1i;

                    yr[2] <= s0r - s1r;
                    yi[2] <= s0i - s1i;

                    yr[1] <= d0r + d1i;
                    yi[1] <= d0i - d1r;

                    yr[3] <= d0r - d1i;
                    yi[3] <= d0i + d1r;

                    yr[4] <= s2r + s3r;
                    yi[4] <= s2i + s3i;

                    yr[6] <= s2r - s3r;
                    yi[6] <= s2i - s3i;

                    yr[5] <= d2r + d3i;
                    yi[5] <= d2i - d3r;

                    yr[7] <= d2r - d3i;
                    yi[7] <= d2i + d3r;

                    // Hold output stable during calculation
                    y_re <= y_re;
                    y_im <= y_im;

                    state <= S_OUTPUT;
                    out_cnt <= 3'd0;
                end

                //------------------------------------------------------------------
                // Serialize final stage outputs.
                // The final stage is applied on-the-fly for the selected output.
                //------------------------------------------------------------------
                S_OUTPUT: begin
                    case (out_cnt)
                        3'd0: begin
                            y_re <= sat8(yr[0] + yr[4]);
                            y_im <= sat8(yi[0] + yi[4]);
                        end

                        3'd1: begin
                            // W1 = 0.7071 - j0.7071
                            m1 = (yr[5] * TW_C) + (yi[5] * TW_C);
                            m2 = (yi[5] * TW_C) - (yr[5] * TW_C);
                            t1r = m1 >>> 7;
                            t1i = m2 >>> 7;
                            y_re <= sat8(yr[1] + t1r);
                            y_im <= sat8(yi[1] + t1i);
                        end

                        3'd2: begin
                            // W2 = -j
                            y_re <= sat8(yr[2] + yi[6]);
                            y_im <= sat8(yi[2] - yr[6]);
                        end

                        3'd3: begin
                            // W3 = -0.7071 - j0.7071
                            m3 = (yi[7] * TW_C) - (yr[7] * TW_C);
                            m4 = -((yr[7] * TW_C) + (yi[7] * TW_C));
                            t3r = m3 >>> 7;
                            t3i = m4 >>> 7;
                            y_re <= sat8(yr[3] + t3r);
                            y_im <= sat8(yi[3] + t3i);
                        end

                        3'd4: begin
                            y_re <= sat8(yr[0] - yr[4]);
                            y_im <= sat8(yi[0] - yi[4]);
                        end

                        3'd5: begin
                            // W1 = 0.7071 - j0.7071
                            m1 = (yr[5] * TW_C) + (yi[5] * TW_C);
                            m2 = (yi[5] * TW_C) - (yr[5] * TW_C);
                            t1r = m1 >>> 7;
                            t1i = m2 >>> 7;
                            y_re <= sat8(yr[1] - t1r);
                            y_im <= sat8(yi[1] - t1i);
                        end

                        3'd6: begin
                            // W2 = -j
                            y_re <= sat8(yr[2] - yi[6]);
                            y_im <= sat8(yi[2] + yr[6]);
                        end

                        default: begin
                            // out_cnt == 7
                            // W3 = -0.7071 - j0.7071
                            m3 = (yi[7] * TW_C) - (yr[7] * TW_C);
                            m4 = -((yr[7] * TW_C) + (yi[7] * TW_C));
                            t3r = m3 >>> 7;
                            t3i = m4 >>> 7;
                            y_re <= sat8(yr[3] - t3r);
                            y_im <= sat8(yi[3] - t3i);
                        end
                    endcase

                    if (out_cnt == 3'd7) begin
                        out_cnt <= 3'd0;
                        state   <= S_COLLECT;
                    end else begin
                        out_cnt <= out_cnt + 3'd1;
                    end
                end

                default: begin
                    state   <= S_COLLECT;
                    in_cnt  <= 3'd0;
                    out_cnt <= 3'd0;
                    y_re    <= 8'sd0;
                    y_im    <= 8'sd0;
                end
            endcase
        end
    end

endmodule