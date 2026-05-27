module fft_8pt_8bit (
    input             clk,
    input             rst,
    input      [7:0]  x_re,
    input      [7:0]  x_im,
    output reg [7:0]  y_re,
    output reg [7:0]  y_im
);

    // ------------------------------------------------------------------------
    // 8-point, 8-bit complex transform core
    // Interface behavior:
    //   1. Collect 8 complex input samples on consecutive clocks.
    //   2. Compute the 8-point transform.
    //   3. Output 8 complex frequency bins on consecutive clocks.
    //
    // Data format:
    //   - Inputs/outputs are treated as signed 8-bit two's-complement values.
    //   - Twiddle factors use Q1.7 fixed-point representation.
    // ------------------------------------------------------------------------

    localparam ST_LOAD    = 2'd0;
    localparam ST_COMPUTE = 2'd1;
    localparam ST_OUTPUT  = 2'd2;

    reg [1:0] state;

    reg [2:0] sample_cnt;
    reg [2:0] out_cnt;

    // Input sample buffers
    reg signed [7:0] sample_re [0:7];
    reg signed [7:0] sample_im [0:7];

    // Output buffers
    reg signed [7:0] out_re [0:7];
    reg signed [7:0] out_im [0:7];

    // Combinational accumulators for transform results
    reg signed [19:0] acc_re [0:7];
    reg signed [19:0] acc_im [0:7];

    reg signed [7:0]  wr;
    reg signed [7:0]  wi;
    reg signed [18:0] mult_re;
    reg signed [18:0] mult_im;

    integer k, n, idx;
    integer i;

    // ------------------------------------------------------------------------
    // Twiddle factor lookup: W8^m = exp(-j*2*pi*m/8)
    // Q1.7 scaling:
    //   1.0      -> 127
    //   0.707... -> 91
    //   0.0      -> 0
    //  -0.707... -> -91
    //  -1.0      -> -127
    // ------------------------------------------------------------------------
    function signed [7:0] tw_re;
        input [2:0] m;
        begin
            case (m)
                3'd0: tw_re =  8'sd127;
                3'd1: tw_re =  8'sd91;
                3'd2: tw_re =  8'sd0;
                3'd3: tw_re = -8'sd91;
                3'd4: tw_re = -8'sd127;
                3'd5: tw_re = -8'sd91;
                3'd6: tw_re =  8'sd0;
                3'd7: tw_re =  8'sd91;
                default: tw_re = 8'sd0;
            endcase
        end
    endfunction

    function signed [7:0] tw_im;
        input [2:0] m;
        begin
            case (m)
                3'd0: tw_im =  8'sd0;
                3'd1: tw_im = -8'sd91;
                3'd2: tw_im = -8'sd127;
                3'd3: tw_im = -8'sd91;
                3'd4: tw_im =  8'sd0;
                3'd5: tw_im =  8'sd91;
                3'd6: tw_im =  8'sd127;
                3'd7: tw_im =  8'sd91;
                default: tw_im = 8'sd0;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Saturate a signed value to 8-bit signed range [-128, 127]
    // ------------------------------------------------------------------------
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

    // ------------------------------------------------------------------------
    // Combinational 8-point complex DFT
    // acc_* are still in Q1.7-scaled domain and must be shifted right by 7
    // before storing to 8-bit output buffers.
    // ------------------------------------------------------------------------
    always @(*) begin
        for (k = 0; k < 8; k = k + 1) begin
            acc_re[k] = 20'sd0;
            acc_im[k] = 20'sd0;

            for (n = 0; n < 8; n = n + 1) begin
                idx = (k * n) % 8;
                wr  = tw_re(idx[2:0]);
                wi  = tw_im(idx[2:0]);

                // (a + jb) * (wr + jwi)
                mult_re = ($signed(sample_re[n]) * $signed(wr)) -
                          ($signed(sample_im[n]) * $signed(wi));
                mult_im = ($signed(sample_re[n]) * $signed(wi)) +
                          ($signed(sample_im[n]) * $signed(wr));

                acc_re[k] = acc_re[k] + $signed(mult_re);
                acc_im[k] = acc_im[k] + $signed(mult_im);
            end
        end
    end

    // ------------------------------------------------------------------------
    // Sequential control
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= ST_LOAD;
            sample_cnt <= 3'd0;
            out_cnt    <= 3'd0;
            y_re       <= 8'd0;
            y_im       <= 8'd0;

            for (i = 0; i < 8; i = i + 1) begin
                sample_re[i] <= 8'sd0;
                sample_im[i] <= 8'sd0;
                out_re[i]    <= 8'sd0;
                out_im[i]    <= 8'sd0;
            end
        end else begin
            case (state)
                // ------------------------------------------------------------
                // Load 8 input samples
                // ------------------------------------------------------------
                ST_LOAD: begin
                    sample_re[sample_cnt] <= x_re;
                    sample_im[sample_cnt] <= x_im;

                    if (sample_cnt == 3'd7) begin
                        sample_cnt <= 3'd0;
                        state      <= ST_COMPUTE;
                    end else begin
                        sample_cnt <= sample_cnt + 3'd1;
                    end
                end

                // ------------------------------------------------------------
                // Latch computed transform results into output buffer
                // Scale back from Q1.7 by arithmetic right shift of 7
                // ------------------------------------------------------------
                ST_COMPUTE: begin
                    for (i = 0; i < 8; i = i + 1) begin
                        out_re[i] <= sat8(acc_re[i] >>> 7);
                        out_im[i] <= sat8(acc_im[i] >>> 7);
                    end

                    out_cnt <= 3'd0;
                    state   <= ST_OUTPUT;
                end

                // ------------------------------------------------------------
                // Output one transform bin per clock
                // ------------------------------------------------------------
                ST_OUTPUT: begin
                    y_re <= out_re[out_cnt];
                    y_im <= out_im[out_cnt];

                    if (out_cnt == 3'd7) begin
                        out_cnt <= 3'd0;
                        state   <= ST_LOAD;
                    end else begin
                        out_cnt <= out_cnt + 3'd1;
                    end
                end

                default: begin
                    state <= ST_LOAD;
                end
            endcase
        end
    end

endmodule