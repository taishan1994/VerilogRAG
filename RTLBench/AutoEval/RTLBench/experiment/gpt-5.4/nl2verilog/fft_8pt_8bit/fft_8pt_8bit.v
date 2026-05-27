module fft_8pt_8bit (
    input                   clk,
    input                   rst,
    input      signed [7:0] x_re,
    input      signed [7:0] x_im,
    output reg signed [7:0] y_re,
    output reg signed [7:0] y_im
);

    // -------------------------------------------------------------------------
    // 8-point, 8-bit FFT
    //
    // Interface behavior:
    // - The module captures 8 consecutive complex input samples.
    // - After 8 samples are stored, it computes the 8 FFT bins sequentially.
    // - One FFT bin is produced every 8 clock cycles during compute phase.
    // - After all 8 bins are generated, the module returns to input capture mode.
    //
    // Notes:
    // - Fixed-point twiddle factors use signed Q1.7 format.
    // - Output is saturated to signed 8-bit range.
    // -------------------------------------------------------------------------

    localparam STATE_CAPTURE = 1'b0;
    localparam STATE_COMPUTE = 1'b1;

    reg state;

    // Sample storage for one 8-point frame
    reg signed [7:0] xr [0:7];
    reg signed [7:0] xi [0:7];

    // Counters
    reg [2:0] sample_cnt;
    reg [2:0] k_idx;
    reg [2:0] n_idx;

    // Accumulators
    reg signed [19:0] acc_re;
    reg signed [19:0] acc_im;

    // Twiddle factor lookup
    reg signed [7:0] tw_re;
    reg signed [7:0] tw_im;

    // Current sample being processed
    wire signed [7:0] cur_x_re;
    wire signed [7:0] cur_x_im;

    // Twiddle index = (k * n) mod 8
    wire [5:0] kn_mul;
    wire [2:0] tw_idx;

    // Complex multiply intermediate terms
    wire signed [15:0] mul_rr;
    wire signed [15:0] mul_ii;
    wire signed [15:0] mul_ri;
    wire signed [15:0] mul_ir;

    wire signed [16:0] diff_re;
    wire signed [16:0] sum_im;

    // One butterfly contribution to the DFT sum
    wire signed [16:0] term_re;
    wire signed [16:0] term_im;

    // Final accumulated values for current output bin
    wire signed [19:0] next_acc_re;
    wire signed [19:0] next_acc_im;

    assign cur_x_re = xr[n_idx];
    assign cur_x_im = xi[n_idx];

    assign kn_mul = k_idx * n_idx;
    assign tw_idx = kn_mul[2:0]; // modulo 8

    // Twiddle factors: W8^m = exp(-j*2*pi*m/8), Q1.7 format
    always @(*) begin
        case (tw_idx)
            3'd0: begin tw_re =  8'sd127; tw_im =   8'sd0;   end  //  1 + j0
            3'd1: begin tw_re =   8'sd90; tw_im = -8'sd90;  end  //  sqrt(2)/2 - j*sqrt(2)/2
            3'd2: begin tw_re =   8'sd0;  tw_im = -8'sd127; end  //  0 - j1
            3'd3: begin tw_re = -8'sd90;  tw_im = -8'sd90;  end  // -sqrt(2)/2 - j*sqrt(2)/2
            3'd4: begin tw_re = -8'sd127; tw_im =   8'sd0;   end  // -1 + j0
            3'd5: begin tw_re = -8'sd90;  tw_im =  8'sd90;  end  // -sqrt(2)/2 + j*sqrt(2)/2
            3'd6: begin tw_re =   8'sd0;  tw_im =  8'sd127; end  //  0 + j1
            3'd7: begin tw_re =   8'sd90; tw_im =  8'sd90;  end  //  sqrt(2)/2 + j*sqrt(2)/2
            default: begin tw_re = 8'sd0; tw_im = 8'sd0; end
        endcase
    end

    // Complex multiplication:
    // (x_re + j*x_im) * (tw_re + j*tw_im)
    assign mul_rr = cur_x_re * tw_re;
    assign mul_ii = cur_x_im * tw_im;
    assign mul_ri = cur_x_re * tw_im;
    assign mul_ir = cur_x_im * tw_re;

    assign diff_re = $signed(mul_rr) - $signed(mul_ii);
    assign sum_im  = $signed(mul_ri) + $signed(mul_ir);

    // Scale back from Q1.7
    assign term_re = diff_re >>> 7;
    assign term_im = sum_im  >>> 7;

    assign next_acc_re = acc_re + term_re;
    assign next_acc_im = acc_im + term_im;

    // Saturation helper: clamp to signed 8-bit range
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

    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= STATE_CAPTURE;
            sample_cnt <= 3'd0;
            k_idx      <= 3'd0;
            n_idx      <= 3'd0;
            acc_re     <= 20'sd0;
            acc_im     <= 20'sd0;
            y_re       <= 8'sd0;
            y_im       <= 8'sd0;

            for (i = 0; i < 8; i = i + 1) begin
                xr[i] <= 8'sd0;
                xi[i] <= 8'sd0;
            end
        end else begin
            case (state)
                // -------------------------------------------------------------
                // Capture 8 input samples
                // -------------------------------------------------------------
                STATE_CAPTURE: begin
                    xr[sample_cnt] <= x_re;
                    xi[sample_cnt] <= x_im;

                    if (sample_cnt == 3'd7) begin
                        sample_cnt <= 3'd0;
                        k_idx      <= 3'd0;
                        n_idx      <= 3'd0;
                        acc_re     <= 20'sd0;
                        acc_im     <= 20'sd0;
                        state      <= STATE_COMPUTE;
                    end else begin
                        sample_cnt <= sample_cnt + 3'd1;
                    end
                end

                // -------------------------------------------------------------
                // Compute FFT bins sequentially
                // One input term is accumulated each cycle.
                // When n_idx reaches 7, one output bin is completed.
                // -------------------------------------------------------------
                STATE_COMPUTE: begin
                    if (n_idx == 3'd7) begin
                        y_re <= sat8(next_acc_re);
                        y_im <= sat8(next_acc_im);

                        acc_re <= 20'sd0;
                        acc_im <= 20'sd0;
                        n_idx  <= 3'd0;

                        if (k_idx == 3'd7) begin
                            k_idx  <= 3'd0;
                            state  <= STATE_CAPTURE;
                        end else begin
                            k_idx  <= k_idx + 3'd1;
                        end
                    end else begin
                        acc_re <= next_acc_re;
                        acc_im <= next_acc_im;
                        n_idx  <= n_idx + 3'd1;
                    end
                end

                default: begin
                    state <= STATE_CAPTURE;
                end
            endcase
        end
    end

endmodule