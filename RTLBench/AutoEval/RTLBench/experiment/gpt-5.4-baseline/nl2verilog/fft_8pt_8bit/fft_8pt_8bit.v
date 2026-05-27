module fft_8pt_8bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [7:0] x_re,
    input  wire signed [7:0] x_im,
    output reg  signed [7:0] y_re,
    output reg  signed [7:0] y_im
);

    // -------------------------------------------------------------------------
    // 8-point, 8-bit complex FFT
    // Interface behavior:
    // - Accepts 8 sequential complex input samples during COLLECT state.
    // - Computes the 8-point FFT during COMPUTE state.
    // - Outputs 8 sequential complex FFT bins during OUTPUT state.
    // Notes:
    // - Inputs and outputs are treated as signed two's-complement values.
    // - Twiddle factors are represented in Q8 format (scale = 256).
    // - Final outputs are saturated to 8-bit signed range.
    // -------------------------------------------------------------------------

    localparam STATE_COLLECT = 2'd0;
    localparam STATE_COMPUTE = 2'd1;
    localparam STATE_OUTPUT  = 2'd2;

    reg [1:0] state;
    reg [2:0] sample_count;
    reg [2:0] output_count;

    // Input sample storage
    reg signed [7:0] xr [0:7];
    reg signed [7:0] xi [0:7];

    // FFT result storage
    reg signed [7:0] yr_mem [0:7];
    reg signed [7:0] yi_mem [0:7];

    // Combinational FFT calculation storage (wider internal precision)
    reg signed [23:0] calc_re [0:7];
    reg signed [23:0] calc_im [0:7];

    integer k, n;
    reg signed [31:0] prod_re;
    reg signed [31:0] prod_im;

    // Q8 twiddle factor real part
    function signed [9:0] tw_re;
        input integer kk;
        input integer nn;
        integer idx;
        begin
            idx = (kk * nn) % 8;
            case (idx)
                0: tw_re =  10'sd256;  //  1.0000
                1: tw_re =  10'sd181;  //  0.7071
                2: tw_re =  10'sd0;    //  0.0000
                3: tw_re = -10'sd181;  // -0.7071
                4: tw_re = -10'sd256;  // -1.0000
                5: tw_re = -10'sd181;  // -0.7071
                6: tw_re =  10'sd0;    //  0.0000
                7: tw_re =  10'sd181;  //  0.7071
                default: tw_re = 10'sd0;
            endcase
        end
    endfunction

    // Q8 twiddle factor imaginary part
    function signed [9:0] tw_im;
        input integer kk;
        input integer nn;
        integer idx;
        begin
            idx = (kk * nn) % 8;
            case (idx)
                0: tw_im =  10'sd0;    //  0.0000
                1: tw_im = -10'sd181;  // -0.7071
                2: tw_im = -10'sd256;  // -1.0000
                3: tw_im = -10'sd181;  // -0.7071
                4: tw_im =  10'sd0;    //  0.0000
                5: tw_im =  10'sd181;  //  0.7071
                6: tw_im =  10'sd256;  //  1.0000
                7: tw_im =  10'sd181;  //  0.7071
                default: tw_im = 10'sd0;
            endcase
        end
    endfunction

    // Saturate wider signed value to 8-bit signed
    function signed [7:0] sat8;
        input signed [23:0] val;
        begin
            if (val > 24'sd127)
                sat8 = 8'sd127;
            else if (val < -24'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    // -------------------------------------------------------------------------
    // Combinational 8-point DFT/FFT calculation from stored samples
    // -------------------------------------------------------------------------
    always @* begin
        for (k = 0; k < 8; k = k + 1) begin
            calc_re[k] = 24'sd0;
            calc_im[k] = 24'sd0;
        end

        for (k = 0; k < 8; k = k + 1) begin
            for (n = 0; n < 8; n = n + 1) begin
                // Complex multiply:
                // (xr + j*xi) * (tw_re + j*tw_im)
                prod_re = ($signed(xr[n]) * $signed(tw_re(k, n))) -
                          ($signed(xi[n]) * $signed(tw_im(k, n)));

                prod_im = ($signed(xr[n]) * $signed(tw_im(k, n))) +
                          ($signed(xi[n]) * $signed(tw_re(k, n)));

                // Q8 rescaling
                calc_re[k] = calc_re[k] + (prod_re >>> 8);
                calc_im[k] = calc_im[k] + (prod_im >>> 8);
            end
        end
    end

    // -------------------------------------------------------------------------
    // Sequential control: collect 8 samples, compute, then output 8 bins
    // -------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= STATE_COLLECT;
            sample_count <= 3'd0;
            output_count <= 3'd0;
            y_re         <= 8'sd0;
            y_im         <= 8'sd0;

            for (k = 0; k < 8; k = k + 1) begin
                xr[k]     <= 8'sd0;
                xi[k]     <= 8'sd0;
                yr_mem[k] <= 8'sd0;
                yi_mem[k] <= 8'sd0;
            end
        end else begin
            case (state)
                STATE_COLLECT: begin
                    // Store incoming sample
                    xr[sample_count] <= x_re;
                    xi[sample_count] <= x_im;

                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    if (sample_count == 3'd7) begin
                        sample_count <= 3'd0;
                        state        <= STATE_COMPUTE;
                    end else begin
                        sample_count <= sample_count + 3'd1;
                    end
                end

                STATE_COMPUTE: begin
                    // Latch computed FFT values with saturation
                    for (k = 0; k < 8; k = k + 1) begin
                        yr_mem[k] <= sat8(calc_re[k]);
                        yi_mem[k] <= sat8(calc_im[k]);
                    end

                    output_count <= 3'd0;
                    state        <= STATE_OUTPUT;
                end

                STATE_OUTPUT: begin
                    y_re <= yr_mem[output_count];
                    y_im <= yi_mem[output_count];

                    if (output_count == 3'd7) begin
                        output_count <= 3'd0;
                        state        <= STATE_COLLECT;
                    end else begin
                        output_count <= output_count + 3'd1;
                    end
                end

                default: begin
                    state        <= STATE_COLLECT;
                    sample_count <= 3'd0;
                    output_count <= 3'd0;
                    y_re         <= 8'sd0;
                    y_im         <= 8'sd0;
                end
            endcase
        end
    end

endmodule