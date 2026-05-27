module fft_8pt_16bit (
    input                   clk,
    input                   rst,
    input      signed [15:0] x_re,
    input      signed [15:0] x_im,
    output reg signed [15:0] y_re,
    output reg signed [15:0] y_im
);

    // ------------------------------------------------------------------------
    // 8-point complex FFT/DFT engine with serial input and serial output.
    //
    // Interface behavior:
    // - Collects 8 complex input samples on 8 consecutive clocks.
    // - Computes 8 output bins sequentially.
    // - Outputs 8 complex results on 8 consecutive clocks.
    //
    // No valid/ready handshaking is provided by the requirement, so outputs are
    // driven to zero during input-collect and compute phases.
    // ------------------------------------------------------------------------

    localparam N      = 8;
    localparam S_LOAD = 2'd0;
    localparam S_CALC = 2'd1;
    localparam S_OUT  = 2'd2;

    integer i;

    reg [1:0] state;

    reg [2:0] load_cnt;
    reg [2:0] k_cnt;
    reg [2:0] n_cnt;
    reg [2:0] out_cnt;

    // Input sample buffer
    reg signed [15:0] x_re_mem [0:N-1];
    reg signed [15:0] x_im_mem [0:N-1];

    // Output buffer
    reg signed [15:0] y_re_mem [0:N-1];
    reg signed [15:0] y_im_mem [0:N-1];

    // Accumulators
    reg signed [39:0] acc_re;
    reg signed [39:0] acc_im;

    // ------------------------------------------------------------------------
    // Twiddle factor ROM in Q1.15 format for W8^m = exp(-j*2*pi*m/8)
    // ------------------------------------------------------------------------
    function signed [15:0] twiddle_re;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: twiddle_re =  16'sd32767;   //  cos(0)
                3'd1: twiddle_re =  16'sd23170;   //  cos(pi/4)
                3'd2: twiddle_re =  16'sd0;       //  cos(pi/2)
                3'd3: twiddle_re = -16'sd23170;   //  cos(3pi/4)
                3'd4: twiddle_re = -16'sd32768;   //  cos(pi)
                3'd5: twiddle_re = -16'sd23170;   //  cos(5pi/4)
                3'd6: twiddle_re =  16'sd0;       //  cos(3pi/2)
                3'd7: twiddle_re =  16'sd23170;   //  cos(7pi/4)
                default: twiddle_re = 16'sd0;
            endcase
        end
    endfunction

    function signed [15:0] twiddle_im;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: twiddle_im =  16'sd0;       // -sin(0)
                3'd1: twiddle_im = -16'sd23170;   // -sin(pi/4)
                3'd2: twiddle_im = -16'sd32768;   // -sin(pi/2)
                3'd3: twiddle_im = -16'sd23170;   // -sin(3pi/4)
                3'd4: twiddle_im =  16'sd0;       // -sin(pi)
                3'd5: twiddle_im =  16'sd23170;   // -sin(5pi/4)
                3'd6: twiddle_im =  16'sd32767;   // -sin(3pi/2)
                3'd7: twiddle_im =  16'sd23170;   // -sin(7pi/4)
                default: twiddle_im = 16'sd0;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Saturation helper: clamp wide signed value to 16-bit signed range
    // ------------------------------------------------------------------------
    function signed [15:0] sat16;
        input signed [39:0] val;
        begin
            if (val > 40'sd32767)
                sat16 = 16'sd32767;
            else if (val < -40'sd32768)
                sat16 = -16'sd32768;
            else
                sat16 = val[15:0];
        end
    endfunction

    // Current twiddle index = (k * n) mod 8
    wire [5:0] tw_mul_idx;
    wire [2:0] tw_idx;

    assign tw_mul_idx = k_cnt * n_cnt;
    assign tw_idx     = tw_mul_idx[2:0];

    // Current twiddle values
    wire signed [15:0] w_re;
    wire signed [15:0] w_im;

    assign w_re = twiddle_re(tw_idx);
    assign w_im = twiddle_im(tw_idx);

    // Complex multiply: x[n] * W8^(k*n)
    wire signed [31:0] mult_rr;
    wire signed [31:0] mult_ii;
    wire signed [31:0] mult_ri;
    wire signed [31:0] mult_ir;

    assign mult_rr = $signed(x_re_mem[n_cnt]) * $signed(w_re);
    assign mult_ii = $signed(x_im_mem[n_cnt]) * $signed(w_im);
    assign mult_ri = $signed(x_re_mem[n_cnt]) * $signed(w_im);
    assign mult_ir = $signed(x_im_mem[n_cnt]) * $signed(w_re);

    wire signed [32:0] term_re_q15;
    wire signed [32:0] term_im_q15;

    assign term_re_q15 = ($signed({mult_rr[31], mult_rr}) - $signed({mult_ii[31], mult_ii})) >>> 15;
    assign term_im_q15 = ($signed({mult_ri[31], mult_ri}) + $signed({mult_ir[31], mult_ir})) >>> 15;

    wire signed [39:0] term_re_ext;
    wire signed [39:0] term_im_ext;

    assign term_re_ext = {{7{term_re_q15[32]}}, term_re_q15};
    assign term_im_ext = {{7{term_im_q15[32]}}, term_im_q15};

    wire signed [39:0] acc_re_next;
    wire signed [39:0] acc_im_next;

    assign acc_re_next = acc_re + term_re_ext;
    assign acc_im_next = acc_im + term_im_ext;

    // ------------------------------------------------------------------------
    // Main sequential control
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state    <= S_LOAD;
            load_cnt <= 3'd0;
            k_cnt    <= 3'd0;
            n_cnt    <= 3'd0;
            out_cnt  <= 3'd0;
            acc_re   <= 40'sd0;
            acc_im   <= 40'sd0;
            y_re     <= 16'sd0;
            y_im     <= 16'sd0;

            for (i = 0; i < N; i = i + 1) begin
                x_re_mem[i] <= 16'sd0;
                x_im_mem[i] <= 16'sd0;
                y_re_mem[i] <= 16'sd0;
                y_im_mem[i] <= 16'sd0;
            end
        end else begin
            case (state)
                // ------------------------------------------------------------
                // Load 8 input samples
                // ------------------------------------------------------------
                S_LOAD: begin
                    y_re <= 16'sd0;
                    y_im <= 16'sd0;

                    x_re_mem[load_cnt] <= x_re;
                    x_im_mem[load_cnt] <= x_im;

                    if (load_cnt == 3'd7) begin
                        load_cnt <= 3'd0;
                        k_cnt    <= 3'd0;
                        n_cnt    <= 3'd0;
                        acc_re   <= 40'sd0;
                        acc_im   <= 40'sd0;
                        state    <= S_CALC;
                    end else begin
                        load_cnt <= load_cnt + 3'd1;
                    end
                end

                // ------------------------------------------------------------
                // Compute one DFT term per cycle
                // X[k] = sum(n=0..7) x[n] * W8^(k*n)
                // ------------------------------------------------------------
                S_CALC: begin
                    y_re <= 16'sd0;
                    y_im <= 16'sd0;

                    if (n_cnt == 3'd7) begin
                        y_re_mem[k_cnt] <= sat16(acc_re_next);
                        y_im_mem[k_cnt] <= sat16(acc_im_next);

                        if (k_cnt == 3'd7) begin
                            k_cnt   <= 3'd0;
                            n_cnt   <= 3'd0;
                            out_cnt <= 3'd0;
                            acc_re  <= 40'sd0;
                            acc_im  <= 40'sd0;
                            state   <= S_OUT;
                        end else begin
                            k_cnt   <= k_cnt + 3'd1;
                            n_cnt   <= 3'd0;
                            acc_re  <= 40'sd0;
                            acc_im  <= 40'sd0;
                        end
                    end else begin
                        acc_re <= acc_re_next;
                        acc_im <= acc_im_next;
                        n_cnt  <= n_cnt + 3'd1;
                    end
                end

                // ------------------------------------------------------------
                // Output 8 FFT bins sequentially
                // ------------------------------------------------------------
                S_OUT: begin
                    y_re <= y_re_mem[out_cnt];
                    y_im <= y_im_mem[out_cnt];

                    if (out_cnt == 3'd7) begin
                        out_cnt  <= 3'd0;
                        load_cnt <= 3'd0;
                        state    <= S_LOAD;
                    end else begin
                        out_cnt <= out_cnt + 3'd1;
                    end
                end

                default: begin
                    state <= S_LOAD;
                end
            endcase
        end
    end

endmodule