module pipeline_fft_8pt (
    input                    clk,
    input                    rst,
    input      signed [7:0]  x_re,
    input      signed [7:0]  x_im,
    output reg signed [7:0]  y_re,
    output reg signed [7:0]  y_im
);

    //--------------------------------------------------------------------------
    // 8-point pipelined FFT
    // - Accepts 8 complex input samples serially: x0 ... x7
    // - Computes an 8-point radix-2 FFT in 3 registered stages
    // - Outputs 8 complex FFT results serially: y0 ... y7
    //
    // Notes:
    // - Input/output interface does not include a valid signal, so outputs are
    //   meaningful only during the internal output phase.
    // - Internal data path is widened to reduce overflow during butterfly stages.
    //--------------------------------------------------------------------------

    localparam S_COLLECT = 3'd0;
    localparam S_STAGE1  = 3'd1;
    localparam S_STAGE2  = 3'd2;
    localparam S_STAGE3  = 3'd3;
    localparam S_OUTPUT  = 3'd4;

    // Q1.7-style approximation for sqrt(2)/2
    localparam signed [7:0] TW_C = 8'sd90;   // ~= 0.707 * 128
    localparam integer      TW_SHIFT = 7;

    reg [2:0] state;
    reg [2:0] in_cnt;
    reg [2:0] out_cnt;

    integer i;

    // Input buffer
    reg signed [15:0] sample_re [0:7];
    reg signed [15:0] sample_im [0:7];

    // FFT stage registers
    reg signed [15:0] stg1_re [0:7];
    reg signed [15:0] stg1_im [0:7];
    reg signed [15:0] stg2_re [0:7];
    reg signed [15:0] stg2_im [0:7];
    reg signed [15:0] stg3_re [0:7];
    reg signed [15:0] stg3_im [0:7];

    // Temporary variables for twiddle multiplication
    reg signed [15:0] tw_re;
    reg signed [15:0] tw_im;

    // Reordered input values for radix-2 DIT FFT:
    // [x0, x4, x2, x6, x1, x5, x3, x7]
    reg signed [15:0] r0_re, r0_im;
    reg signed [15:0] r1_re, r1_im;
    reg signed [15:0] r2_re, r2_im;
    reg signed [15:0] r3_re, r3_im;
    reg signed [15:0] r4_re, r4_im;
    reg signed [15:0] r5_re, r5_im;
    reg signed [15:0] r6_re, r6_im;
    reg signed [15:0] r7_re, r7_im;

    //--------------------------------------------------------------------------
    // Saturation helper: 16-bit signed to 8-bit signed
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
    // Complex multiply by FFT twiddle:
    // sel = 0 : W0 =  1 + j0
    // sel = 1 : W1 =  sqrt(2)/2 - j*sqrt(2)/2
    // sel = 2 : W2 =  0 - j1
    // sel = 3 : W3 = -sqrt(2)/2 - j*sqrt(2)/2
    //--------------------------------------------------------------------------
    task complex_twiddle_mult;
        input  signed [15:0] a_re;
        input  signed [15:0] a_im;
        input  [1:0]         sel;
        output signed [15:0] p_re;
        output signed [15:0] p_im;
        reg    signed [31:0] mul_re;
        reg    signed [31:0] mul_im;
        begin
            case (sel)
                2'd0: begin
                    p_re = a_re;
                    p_im = a_im;
                end

                2'd1: begin
                    // (a_re + j*a_im) * (c - j*c)
                    // real = c*a_re + c*a_im
                    // imag = -c*a_re + c*a_im
                    mul_re = (a_re * TW_C) + (a_im * TW_C);
                    mul_im = (-a_re * TW_C) + (a_im * TW_C);
                    p_re   = mul_re >>> TW_SHIFT;
                    p_im   = mul_im >>> TW_SHIFT;
                end

                2'd2: begin
                    // Multiply by -j
                    // (a_re + j*a_im) * (-j) = a_im - j*a_re
                    p_re = a_im;
                    p_im = -a_re;
                end

                2'd3: begin
                    // (a_re + j*a_im) * (-c - j*c)
                    // real = -c*a_re + c*a_im
                    // imag = -c*a_re - c*a_im
                    mul_re = (-a_re * TW_C) + (a_im * TW_C);
                    mul_im = (-a_re * TW_C) - (a_im * TW_C);
                    p_re   = mul_re >>> TW_SHIFT;
                    p_im   = mul_im >>> TW_SHIFT;
                end

                default: begin
                    p_re = 16'sd0;
                    p_im = 16'sd0;
                end
            endcase
        end
    endtask

    //--------------------------------------------------------------------------
    // Main sequential process
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state  <= S_COLLECT;
            in_cnt <= 3'd0;
            out_cnt <= 3'd0;
            y_re   <= 8'sd0;
            y_im   <= 8'sd0;

            r0_re <= 16'sd0; r0_im <= 16'sd0;
            r1_re <= 16'sd0; r1_im <= 16'sd0;
            r2_re <= 16'sd0; r2_im <= 16'sd0;
            r3_re <= 16'sd0; r3_im <= 16'sd0;
            r4_re <= 16'sd0; r4_im <= 16'sd0;
            r5_re <= 16'sd0; r5_im <= 16'sd0;
            r6_re <= 16'sd0; r6_im <= 16'sd0;
            r7_re <= 16'sd0; r7_im <= 16'sd0;
            tw_re <= 16'sd0;
            tw_im <= 16'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                sample_re[i] <= 16'sd0;
                sample_im[i] <= 16'sd0;
                stg1_re[i]   <= 16'sd0;
                stg1_im[i]   <= 16'sd0;
                stg2_re[i]   <= 16'sd0;
                stg2_im[i]   <= 16'sd0;
                stg3_re[i]   <= 16'sd0;
                stg3_im[i]   <= 16'sd0;
            end
        end else begin
            case (state)
                //------------------------------------------------------------------
                // Collect 8 serial input samples
                //------------------------------------------------------------------
                S_COLLECT: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    sample_re[in_cnt] <= {{8{x_re[7]}}, x_re};
                    sample_im[in_cnt] <= {{8{x_im[7]}}, x_im};

                    if (in_cnt == 3'd7) begin
                        in_cnt <= 3'd0;
                        state  <= S_STAGE1;
                    end else begin
                        in_cnt <= in_cnt + 3'd1;
                        state  <= S_COLLECT;
                    end
                end

                //------------------------------------------------------------------
                // Stage 1 butterflies
                //------------------------------------------------------------------
                S_STAGE1: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    // Bit-reordered input mapping
                    r0_re = sample_re[0]; r0_im = sample_im[0];
                    r1_re = sample_re[4]; r1_im = sample_im[4];
                    r2_re = sample_re[2]; r2_im = sample_im[2];
                    r3_re = sample_re[6]; r3_im = sample_im[6];
                    r4_re = sample_re[1]; r4_im = sample_im[1];
                    r5_re = sample_re[5]; r5_im = sample_im[5];
                    r6_re = sample_re[3]; r6_im = sample_im[3];
                    r7_re = sample_re[7]; r7_im = sample_im[7];

                    // Butterfly pairs: (0,1), (2,3), (4,5), (6,7)
                    stg1_re[0] <= r0_re + r1_re;
                    stg1_im[0] <= r0_im + r1_im;
                    stg1_re[1] <= r0_re - r1_re;
                    stg1_im[1] <= r0_im - r1_im;

                    stg1_re[2] <= r2_re + r3_re;
                    stg1_im[2] <= r2_im + r3_im;
                    stg1_re[3] <= r2_re - r3_re;
                    stg1_im[3] <= r2_im - r3_im;

                    stg1_re[4] <= r4_re + r5_re;
                    stg1_im[4] <= r4_im + r5_im;
                    stg1_re[5] <= r4_re - r5_re;
                    stg1_im[5] <= r4_im - r5_im;

                    stg1_re[6] <= r6_re + r7_re;
                    stg1_im[6] <= r6_im + r7_im;
                    stg1_re[7] <= r6_re - r7_re;
                    stg1_im[7] <= r6_im - r7_im;

                    state <= S_STAGE2;
                end

                //------------------------------------------------------------------
                // Stage 2 butterflies
                //------------------------------------------------------------------
                S_STAGE2: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    // Group 0: indices 0..3
                    stg2_re[0] <= stg1_re[0] + stg1_re[2];
                    stg2_im[0] <= stg1_im[0] + stg1_im[2];
                    stg2_re[2] <= stg1_re[0] - stg1_re[2];
                    stg2_im[2] <= stg1_im[0] - stg1_im[2];

                    complex_twiddle_mult(stg1_re[3], stg1_im[3], 2'd2, tw_re, tw_im);
                    stg2_re[1] <= stg1_re[1] + tw_re;
                    stg2_im[1] <= stg1_im[1] + tw_im;
                    stg2_re[3] <= stg1_re[1] - tw_re;
                    stg2_im[3] <= stg1_im[1] - tw_im;

                    // Group 1: indices 4..7
                    stg2_re[4] <= stg1_re[4] + stg1_re[6];
                    stg2_im[4] <= stg1_im[4] + stg1_im[6];
                    stg2_re[6] <= stg1_re[4] - stg1_re[6];
                    stg2_im[6] <= stg1_im[4] - stg1_im[6];

                    complex_twiddle_mult(stg1_re[7], stg1_im[7], 2'd2, tw_re, tw_im);
                    stg2_re[5] <= stg1_re[5] + tw_re;
                    stg2_im[5] <= stg1_im[5] + tw_im;
                    stg2_re[7] <= stg1_re[5] - tw_re;
                    stg2_im[7] <= stg1_im[5] - tw_im;

                    state <= S_STAGE3;
                end

                //------------------------------------------------------------------
                // Stage 3 butterflies
                //------------------------------------------------------------------
                S_STAGE3: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    complex_twiddle_mult(stg2_re[4], stg2_im[4], 2'd0, tw_re, tw_im);
                    stg3_re[0] <= stg2_re[0] + tw_re;
                    stg3_im[0] <= stg2_im[0] + tw_im;
                    stg3_re[4] <= stg2_re[0] - tw_re;
                    stg3_im[4] <= stg2_im[0] - tw_im;

                    complex_twiddle_mult(stg2_re[5], stg2_im[5], 2'd1, tw_re, tw_im);
                    stg3_re[1] <= stg2_re[1] + tw_re;
                    stg3_im[1] <= stg2_im[1] + tw_im;
                    stg3_re[5] <= stg2_re[1] - tw_re;
                    stg3_im[5] <= stg2_im[1] - tw_im;

                    complex_twiddle_mult(stg2_re[6], stg2_im[6], 2'd2, tw_re, tw_im);
                    stg3_re[2] <= stg2_re[2] + tw_re;
                    stg3_im[2] <= stg2_im[2] + tw_im;
                    stg3_re[6] <= stg2_re[2] - tw_re;
                    stg3_im[6] <= stg2_im[2] - tw_im;

                    complex_twiddle_mult(stg2_re[7], stg2_im[7], 2'd3, tw_re, tw_im);
                    stg3_re[3] <= stg2_re[3] + tw_re;
                    stg3_im[3] <= stg2_im[3] + tw_im;
                    stg3_re[7] <= stg2_re[3] - tw_re;
                    stg3_im[7] <= stg2_im[3] - tw_im;

                    out_cnt <= 3'd0;
                    state   <= S_OUTPUT;
                end

                //------------------------------------------------------------------
                // Serialize FFT outputs y0 ... y7
                //------------------------------------------------------------------
                S_OUTPUT: begin
                    y_re <= sat8(stg3_re[out_cnt]);
                    y_im <= sat8(stg3_im[out_cnt]);

                    if (out_cnt == 3'd7) begin
                        out_cnt <= 3'd0;
                        state   <= S_COLLECT;
                    end else begin
                        out_cnt <= out_cnt + 3'd1;
                        state   <= S_OUTPUT;
                    end
                end

                default: begin
                    state  <= S_COLLECT;
                    in_cnt <= 3'd0;
                    out_cnt <= 3'd0;
                    y_re   <= 8'sd0;
                    y_im   <= 8'sd0;
                end
            endcase
        end
    end

endmodule