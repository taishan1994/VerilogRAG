module pipeline_fft_8pt (
    input                   clk,
    input                   rst,
    input      signed [7:0] x_re,
    input      signed [7:0] x_im,
    output reg signed [7:0] y_re,
    output reg signed [7:0] y_im
);

    // -------------------------------------------------------------------------
    // 8-point serial-input / serial-output FFT
    //
    // Operation:
    //   1. Collect 8 complex input samples, one sample per clock.
    //   2. Compute one 8-point FFT on the collected block.
    //   3. Output the 8 FFT bins serially, one bin per clock.
    //
    // Notes:
    //   - Inputs and outputs are signed 8-bit.
    //   - Internal storage uses wider signed arithmetic.
    //   - Twiddle factors use Q1.7 fixed-point representation.
    //   - No explicit valid signal is provided by the interface.
    // -------------------------------------------------------------------------

    localparam [1:0] S_COLLECT = 2'd0;
    localparam [1:0] S_CALC    = 2'd1;
    localparam [1:0] S_OUTPUT  = 2'd2;

    reg [1:0] state;
    reg [2:0] in_cnt;
    reg [2:0] out_cnt;

    integer i;
    integer k;
    integer n;
    integer idx;

    // Input sample buffer
    reg signed [15:0] xr [0:7];
    reg signed [15:0] xi [0:7];

    // FFT result buffer
    reg signed [15:0] yr [0:7];
    reg signed [15:0] yi [0:7];

    // Temporary variables used during FFT calculation
    reg signed [8:0]  wr;
    reg signed [8:0]  wi;
    reg signed [31:0] pr;
    reg signed [31:0] pi;
    reg signed [31:0] acc_re;
    reg signed [31:0] acc_im;

    // -------------------------------------------------------------------------
    // Saturate signed value to 8-bit signed range
    // -------------------------------------------------------------------------
    function signed [7:0] sat8;
        input signed [31:0] val;
        begin
            if (val > 32'sd127)
                sat8 = 8'sd127;
            else if (val < -32'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    // -------------------------------------------------------------------------
    // Twiddle factor lookup: W8^m = exp(-j*2*pi*m/8), Q1.7 format
    // -------------------------------------------------------------------------
    function signed [8:0] tw_re;
        input [2:0] m;
        begin
            case (m)
                3'd0: tw_re =  9'sd128;  //  1.0000
                3'd1: tw_re =  9'sd91;   //  0.7071
                3'd2: tw_re =  9'sd0;    //  0
                3'd3: tw_re = -9'sd91;   // -0.7071
                3'd4: tw_re = -9'sd128;  // -1.0000
                3'd5: tw_re = -9'sd91;   // -0.7071
                3'd6: tw_re =  9'sd0;    //  0
                default: tw_re =  9'sd91;//  0.7071
            endcase
        end
    endfunction

    function signed [8:0] tw_im;
        input [2:0] m;
        begin
            case (m)
                3'd0: tw_im =  9'sd0;     //  0
                3'd1: tw_im = -9'sd91;    // -0.7071
                3'd2: tw_im = -9'sd128;   // -1.0000
                3'd3: tw_im = -9'sd91;    // -0.7071
                3'd4: tw_im =  9'sd0;     //  0
                3'd5: tw_im =  9'sd91;    //  0.7071
                3'd6: tw_im =  9'sd128;   //  1.0000
                default: tw_im =  9'sd91; //  0.7071
            endcase
        end
    endfunction

    // -------------------------------------------------------------------------
    // Main sequential process
    // -------------------------------------------------------------------------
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
                // -------------------------------------------------------------
                // Collect 8 complex samples
                // -------------------------------------------------------------
                S_COLLECT: begin
                    xr[in_cnt] <= {{8{x_re[7]}}, x_re};
                    xi[in_cnt] <= {{8{x_im[7]}}, x_im};

                    // Keep output quiet while collecting a block.
                    y_re <= 8'sd0;
                    y_im <= 8'sd0;

                    if (in_cnt == 3'd7) begin
                        in_cnt <= 3'd0;
                        state  <= S_CALC;
                    end else begin
                        in_cnt <= in_cnt + 3'd1;
                    end
                end

                // -------------------------------------------------------------
                // Compute the complete 8-point DFT in one clock.
                // X[k] = sum(n=0..7) x[n] * W8^(k*n)
                // -------------------------------------------------------------
                S_CALC: begin
                    for (k = 0; k < 8; k = k + 1) begin
                        acc_re = 32'sd0;
                        acc_im = 32'sd0;

                        for (n = 0; n < 8; n = n + 1) begin
                            idx = (k * n) & 3'b111;
                            wr  = tw_re(idx[2:0]);
                            wi  = tw_im(idx[2:0]);

                            // Complex multiply:
                            // (xr + j*xi) * (wr + j*wi)
                            pr = ((xr[n] * wr) - (xi[n] * wi)) >>> 7;
                            pi = ((xr[n] * wi) + (xi[n] * wr)) >>> 7;

                            acc_re = acc_re + pr;
                            acc_im = acc_im + pi;
                        end

                        yr[k] <= acc_re[15:0];
                        yi[k] <= acc_im[15:0];
                    end

                    y_re    <= 8'sd0;
                    y_im    <= 8'sd0;
                    out_cnt <= 3'd0;
                    state   <= S_OUTPUT;
                end

                // -------------------------------------------------------------
                // Output FFT bins serially
                // -------------------------------------------------------------
                S_OUTPUT: begin
                    y_re <= sat8(yr[out_cnt]);
                    y_im <= sat8(yi[out_cnt]);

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