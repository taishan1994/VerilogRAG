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
    // Operation:
    //   1. Collect 8 complex samples on x_re/x_im over 8 clock cycles.
    //   2. Compute radix-2 DIT FFT through 3 registered stages.
    //   3. Output 8 FFT bins serially on y_re/y_im over 8 clock cycles.
    //
    // Notes:
    //   - No explicit valid signal is provided by the required interface.
    //   - Output is driven to 0 while samples are being collected and processed.
    //   - Internal datapath uses 16-bit signed values to reduce overflow risk.
    //--------------------------------------------------------------------------

    localparam S_COLLECT = 3'd0;
    localparam S_STAGE1  = 3'd1;
    localparam S_STAGE2  = 3'd2;
    localparam S_STAGE3  = 3'd3;
    localparam S_OUTPUT  = 3'd4;

    // Twiddle constant for sqrt(2)/2 in Q1.7 format: round(0.7071 * 128) = 91
    localparam signed [7:0] TW_C     = 8'sd91;
    localparam integer      TW_SHIFT = 7;

    reg [2:0] state;
    reg [2:0] in_cnt;
    reg [2:0] out_cnt;

    integer i;

    // Input buffer
    reg signed [15:0] sample_re [0:7];
    reg signed [15:0] sample_im [0:7];

    // FFT pipeline registers
    reg signed [15:0] stg1_re [0:7];
    reg signed [15:0] stg1_im [0:7];
    reg signed [15:0] stg2_re [0:7];
    reg signed [15:0] stg2_im [0:7];
    reg signed [15:0] stg3_re [0:7];
    reg signed [15:0] stg3_im [0:7];

    //--------------------------------------------------------------------------
    // Saturate 16-bit signed value to 8-bit signed value
    //--------------------------------------------------------------------------
    function [7:0] sat8;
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
    // Twiddle multiplication helpers
    //
    // sel = 0 : W0 =  1 + j0
    // sel = 1 : W1 =  sqrt(2)/2 - j*sqrt(2)/2
    // sel = 2 : W2 =  0 - j1
    // sel = 3 : W3 = -sqrt(2)/2 - j*sqrt(2)/2
    //--------------------------------------------------------------------------
    function signed [15:0] tw_mul_re;
        input signed [15:0] a_re;
        input signed [15:0] a_im;
        input [1:0] sel;
        reg signed [31:0] tmp;
        begin
            case (sel)
                2'd0: tw_mul_re = a_re;
                2'd1: begin
                    tmp = (a_re * TW_C) + (a_im * TW_C);
                    tw_mul_re = tmp >>> TW_SHIFT;
                end
                2'd2: tw_mul_re = a_im;
                2'd3: begin
                    tmp = (-a_re * TW_C) + (a_im * TW_C);
                    tw_mul_re = tmp >>> TW_SHIFT;
                end
                default: tw_mul_re = 16'sd0;
            endcase
        end
    endfunction

    function signed [15:0] tw_mul_im;
        input signed [15:0] a_re;
        input signed [15:0] a_im;
        input [1:0] sel;
        reg signed [31:0] tmp;
        begin
            case (sel)
                2'd0: tw_mul_im = a_im;
                2'd1: begin
                    tmp = (-a_re * TW_C) + (a_im * TW_C);
                    tw_mul_im = tmp >>> TW_SHIFT;
                end
                2'd2: tw_mul_im = -a_re;
                2'd3: begin
                    tmp = (-a_re * TW_C) - (a_im * TW_C);
                    tw_mul_im = tmp >>> TW_SHIFT;
                end
                default: tw_mul_im = 16'sd0;
            endcase
        end
    endfunction

    //--------------------------------------------------------------------------
    // Main sequential control
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state   <= S_COLLECT;
            in_cnt  <= 3'd0;
            out_cnt <= 3'd0;
            y_re    <= 8'sd0;
            y_im    <= 8'sd0;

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
                // Collect one block of 8 serial input samples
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
                    end
                end

                //------------------------------------------------------------------
                // Stage 1:
                // Bit-reordered inputs:
                //   [x0, x4, x2, x6, x1, x5, x3, x7]
                // Butterfly pairs:
                //   (0,1), (2,3), (4,5), (6,7)
                //------------------------------------------------------------------
                S_STAGE1: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    stg1_re[0] <= sample_re[0] + sample_re[4];
                    stg1_im[0] <= sample_im[0] + sample_im[4];
                    stg1_re[1] <= sample_re[0] - sample_re[4];
                    stg1_im[1] <= sample_im[0] - sample_im[4];

                    stg1_re[2] <= sample_re[2] + sample_re[6];
                    stg1_im[2] <= sample_im[2] + sample_im[6];
                    stg1_re[3] <= sample_re[2] - sample_re[6];
                    stg1_im[3] <= sample_im[2] - sample_im[6];

                    stg1_re[4] <= sample_re[1] + sample_re[5];
                    stg1_im[4] <= sample_im[1] + sample_im[5];
                    stg1_re[5] <= sample_re[1] - sample_re[5];
                    stg1_im[5] <= sample_im[1] - sample_im[5];

                    stg1_re[6] <= sample_re[3] + sample_re[7];
                    stg1_im[6] <= sample_im[3] + sample_im[7];
                    stg1_re[7] <= sample_re[3] - sample_re[7];
                    stg1_im[7] <= sample_im[3] - sample_im[7];

                    state <= S_STAGE2;
                end

                //------------------------------------------------------------------
                // Stage 2:
                // Groups [0..3] and [4..7]
                // Twiddle on odd butterflies is W2 = -j
                //------------------------------------------------------------------
                S_STAGE2: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    // Group 0
                    stg2_re[0] <= stg1_re[0] + stg1_re[2];
                    stg2_im[0] <= stg1_im[0] + stg1_im[2];
                    stg2_re[2] <= stg1_re[0] - stg1_re[2];
                    stg2_im[2] <= stg1_im[0] - stg1_im[2];

                    stg2_re[1] <= stg1_re[1] + tw_mul_re(stg1_re[3], stg1_im[3], 2'd2);
                    stg2_im[1] <= stg1_im[1] + tw_mul_im(stg1_re[3], stg1_im[3], 2'd2);
                    stg2_re[3] <= stg1_re[1] - tw_mul_re(stg1_re[3], stg1_im[3], 2'd2);
                    stg2_im[3] <= stg1_im[1] - tw_mul_im(stg1_re[3], stg1_im[3], 2'd2);

                    // Group 1
                    stg2_re[4] <= stg1_re[4] + stg1_re[6];
                    stg2_im[4] <= stg1_im[4] + stg1_im[6];
                    stg2_re[6] <= stg1_re[4] - stg1_re[6];
                    stg2_im[6] <= stg1_im[4] - stg1_im[6];

                    stg2_re[5] <= stg1_re[5] + tw_mul_re(stg1_re[7], stg1_im[7], 2'd2);
                    stg2_im[5] <= stg1_im[5] + tw_mul_im(stg1_re[7], stg1_im[7], 2'd2);
                    stg2_re[7] <= stg1_re[5] - tw_mul_re(stg1_re[7], stg1_im[7], 2'd2);
                    stg2_im[7] <= stg1_im[5] - tw_mul_im(stg1_re[7], stg1_im[7], 2'd2);

                    state <= S_STAGE3;
                end

                //------------------------------------------------------------------
                // Stage 3:
                // Final butterflies with twiddles W0, W1, W2, W3
                //------------------------------------------------------------------
                S_STAGE3: begin
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    stg3_re[0] <= stg2_re[0] + tw_mul_re(stg2_re[4], stg2_im[4], 2'd0);
                    stg3_im[0] <= stg2_im[0] + tw_mul_im(stg2_re[4], stg2_im[4], 2'd0);
                    stg3_re[4] <= stg2_re[0] - tw_mul_re(stg2_re[4], stg2_im[4], 2'd0);
                    stg3_im[4] <= stg2_im[0] - tw_mul_im(stg2_re[4], stg2_im[4], 2'd0);

                    stg3_re[1] <= stg2_re[1] + tw_mul_re(stg2_re[5], stg2_im[5], 2'd1);
                    stg3_im[1] <= stg2_im[1] + tw_mul_im(stg2_re[5], stg2_im[5], 2'd1);
                    stg3_re[5] <= stg2_re[1] - tw_mul_re(stg2_re[5], stg2_im[5], 2'd1);
                    stg3_im[5] <= stg2_im[1] - tw_mul_im(stg2_re[5], stg2_im[5], 2'd1);

                    stg3_re[2] <= stg2_re[2] + tw_mul_re(stg2_re[6], stg2_im[6], 2'd2);
                    stg3_im[2] <= stg2_im[2] + tw_mul_im(stg2_re[6], stg2_im[6], 2'd2);
                    stg3_re[6] <= stg2_re[2] - tw_mul_re(stg2_re[6], stg2_im[6], 2'd2);
                    stg3_im[6] <= stg2_im[2] - tw_mul_im(stg2_re[6], stg2_im[6], 2'd2);

                    stg3_re[3] <= stg2_re[3] + tw_mul_re(stg2_re[7], stg2_im[7], 2'd3);
                    stg3_im[3] <= stg2_im[3] + tw_mul_im(stg2_re[7], stg2_im[7], 2'd3);
                    stg3_re[7] <= stg2_re[3] - tw_mul_re(stg2_re[7], stg2_im[7], 2'd3);
                    stg3_im[7] <= stg2_im[3] - tw_mul_im(stg2_re[7], stg2_im[7], 2'd3);

                    out_cnt <= 3'd0;
                    state   <= S_OUTPUT;
                end

                //------------------------------------------------------------------
                // Serialize FFT outputs y0..y7
                //------------------------------------------------------------------
                S_OUTPUT: begin
                    y_re <= sat8(stg3_re[out_cnt]);
                    y_im <= sat8(stg3_im[out_cnt]);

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