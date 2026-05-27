module fft_8pt_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    output reg  signed [15:0] y_re,
    output reg  signed [15:0] y_im
);

    // -------------------------------------------------------------------------
    // 8-point, 16-bit fixed-point FFT/DFT engine
    //
    // Operation:
    // 1. Capture 8 complex input samples over 8 clock cycles.
    // 2. Compute and output one FFT bin per clock over the next 8 cycles.
    // 3. Inputs are ignored during output phase.
    //
    // Fixed-point format:
    // - Data: signed 16-bit
    // - Twiddles: Q1.15
    // - Products are accumulated in wider signed registers
    // - Final result is scaled back by >> 15 with saturation to 16 bits
    // -------------------------------------------------------------------------

    localparam MODE_CAPTURE = 1'b0;
    localparam MODE_OUTPUT  = 1'b1;

    reg mode;
    reg [2:0] sample_idx;
    reg [2:0] out_idx;

    reg signed [15:0] sample_re [0:7];
    reg signed [15:0] sample_im [0:7];

    reg signed [39:0] sum_re;
    reg signed [39:0] sum_im;
    reg signed [31:0] prod_rr;
    reg signed [31:0] prod_ii;
    reg signed [31:0] prod_ri;
    reg signed [31:0] prod_ir;
    reg signed [15:0] tw_re;
    reg signed [15:0] tw_im;
    reg signed [15:0] dft_re;
    reg signed [15:0] dft_im;

    integer i;
    integer phase_idx;
    integer j;

    // Twiddle real lookup: cos(2*pi*m/8) in Q1.15
    function signed [15:0] tw_re_lut;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: tw_re_lut = 16'sd32767;   //  1.0000
                3'd1: tw_re_lut = 16'sd23170;   //  0.7071
                3'd2: tw_re_lut = 16'sd0;       //  0.0000
                3'd3: tw_re_lut = -16'sd23170;  // -0.7071
                3'd4: tw_re_lut = -16'sd32768;  // -1.0000
                3'd5: tw_re_lut = -16'sd23170;  // -0.7071
                3'd6: tw_re_lut = 16'sd0;       //  0.0000
                3'd7: tw_re_lut = 16'sd23170;   //  0.7071
                default: tw_re_lut = 16'sd0;
            endcase
        end
    endfunction

    // Twiddle imaginary lookup: -sin(2*pi*m/8) in Q1.15
    function signed [15:0] tw_im_lut;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: tw_im_lut = 16'sd0;       //  0.0000
                3'd1: tw_im_lut = -16'sd23170;  // -0.7071
                3'd2: tw_im_lut = -16'sd32768;  // -1.0000
                3'd3: tw_im_lut = -16'sd23170;  // -0.7071
                3'd4: tw_im_lut = 16'sd0;       //  0.0000
                3'd5: tw_im_lut = 16'sd23170;   //  0.7071
                3'd6: tw_im_lut = 16'sd32767;   //  1.0000
                3'd7: tw_im_lut = 16'sd23170;   //  0.7071
                default: tw_im_lut = 16'sd0;
            endcase
        end
    endfunction

    // Saturate wide signed value to 16-bit signed range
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

    // Combinational computation of the selected FFT output bin
    always @* begin
        sum_re = 40'sd0;
        sum_im = 40'sd0;

        for (i = 0; i < 8; i = i + 1) begin
            phase_idx = (out_idx * i) % 8;
            tw_re = tw_re_lut(phase_idx[2:0]);
            tw_im = tw_im_lut(phase_idx[2:0]);

            // Complex multiply: (a + jb) * (c + jd)
            // Real = ac - bd
            // Imag = ad + bc
            prod_rr = $signed(sample_re[i]) * $signed(tw_re);
            prod_ii = $signed(sample_im[i]) * $signed(tw_im);
            prod_ri = $signed(sample_re[i]) * $signed(tw_im);
            prod_ir = $signed(sample_im[i]) * $signed(tw_re);

            sum_re = sum_re + $signed(prod_rr) - $signed(prod_ii);
            sum_im = sum_im + $signed(prod_ri) + $signed(prod_ir);
        end

        // Convert back from Q1.15 scaling
        dft_re = sat16(sum_re >>> 15);
        dft_im = sat16(sum_im >>> 15);
    end

    // Sequential control: capture 8 samples, then output 8 FFT bins
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mode      <= MODE_CAPTURE;
            sample_idx <= 3'd0;
            out_idx   <= 3'd0;
            y_re      <= 16'sd0;
            y_im      <= 16'sd0;

            for (j = 0; j < 8; j = j + 1) begin
                sample_re[j] <= 16'sd0;
                sample_im[j] <= 16'sd0;
            end
        end else begin
            case (mode)
                MODE_CAPTURE: begin
                    sample_re[sample_idx] <= x_re;
                    sample_im[sample_idx] <= x_im;

                    if (sample_idx == 3'd7) begin
                        sample_idx <= 3'd0;
                        out_idx    <= 3'd0;
                        mode       <= MODE_OUTPUT;
                    end else begin
                        sample_idx <= sample_idx + 3'd1;
                    end
                end

                MODE_OUTPUT: begin
                    y_re <= dft_re;
                    y_im <= dft_im;

                    if (out_idx == 3'd7) begin
                        out_idx    <= 3'd0;
                        sample_idx <= 3'd0;
                        mode       <= MODE_CAPTURE;
                    end else begin
                        out_idx <= out_idx + 3'd1;
                    end
                end

                default: begin
                    mode       <= MODE_CAPTURE;
                    sample_idx <= 3'd0;
                    out_idx    <= 3'd0;
                    y_re       <= 16'sd0;
                    y_im       <= 16'sd0;
                end
            endcase
        end
    end

endmodule