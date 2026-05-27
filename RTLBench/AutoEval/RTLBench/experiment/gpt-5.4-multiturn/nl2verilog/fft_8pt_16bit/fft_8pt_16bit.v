module fft_8pt_16bit (
    input  wire                  clk,
    input  wire                  rst,
    input  wire signed [15:0]    x_re,
    input  wire signed [15:0]    x_im,
    output reg  signed [15:0]    y_re,
    output reg  signed [15:0]    y_im
);

    // ------------------------------------------------------------------------
    // 8-point complex input storage
    // ------------------------------------------------------------------------
    reg signed [15:0] x_re_mem [0:7];
    reg signed [15:0] x_im_mem [0:7];

    // ------------------------------------------------------------------------
    // Control
    // ------------------------------------------------------------------------
    reg        processing;
    reg [2:0]  sample_count;
    reg [2:0]  out_idx;

    // ------------------------------------------------------------------------
    // Temporary variables used during FFT calculation
    // ------------------------------------------------------------------------
    integer n;
    integer tw_idx;

    reg signed [15:0] tr;
    reg signed [15:0] ti;

    reg signed [31:0] p0;
    reg signed [31:0] p1;
    reg signed [31:0] p2;
    reg signed [31:0] p3;

    reg signed [39:0] acc_re;
    reg signed [39:0] acc_im;

    // ------------------------------------------------------------------------
    // Twiddle-factor lookup functions in Q1.15 format
    // W8^m = exp(-j*2*pi*m/8)
    // ------------------------------------------------------------------------
    function signed [15:0] tw_re_func;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: tw_re_func =  16'sd32767;  //  cos(0)
                3'd1: tw_re_func =  16'sd23170;  //  cos(pi/4)
                3'd2: tw_re_func =  16'sd0;      //  cos(pi/2)
                3'd3: tw_re_func = -16'sd23170;  //  cos(3pi/4)
                3'd4: tw_re_func = -16'sd32768;  //  cos(pi)
                3'd5: tw_re_func = -16'sd23170;  //  cos(5pi/4)
                3'd6: tw_re_func =  16'sd0;      //  cos(3pi/2)
                3'd7: tw_re_func =  16'sd23170;  //  cos(7pi/4)
                default: tw_re_func = 16'sd0;
            endcase
        end
    endfunction

    function signed [15:0] tw_im_func;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: tw_im_func =  16'sd0;      // -sin(0)
                3'd1: tw_im_func = -16'sd23170;  // -sin(pi/4)
                3'd2: tw_im_func = -16'sd32768;  // -sin(pi/2)
                3'd3: tw_im_func = -16'sd23170;  // -sin(3pi/4)
                3'd4: tw_im_func =  16'sd0;      // -sin(pi)
                3'd5: tw_im_func =  16'sd23170;  // -sin(5pi/4)
                3'd6: tw_im_func =  16'sd32767;  // -sin(3pi/2)
                3'd7: tw_im_func =  16'sd23170;  // -sin(7pi/4)
                default: tw_im_func = 16'sd0;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Saturation from wide signed value to 16-bit signed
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

    // ------------------------------------------------------------------------
    // Sequential operation
    // 1) Collect 8 complex input samples
    // 2) Compute one FFT output bin per clock cycle
    // 3) Present outputs sequentially on y_re/y_im
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_count <= 3'd0;
            out_idx      <= 3'd0;
            processing   <= 1'b0;
            y_re         <= 16'sd0;
            y_im         <= 16'sd0;
        end else begin
            if (!processing) begin
                // Capture 8 input samples
                x_re_mem[sample_count] <= x_re;
                x_im_mem[sample_count] <= x_im;

                if (sample_count == 3'd7) begin
                    sample_count <= 3'd0;
                    out_idx      <= 3'd0;
                    processing   <= 1'b1;
                end else begin
                    sample_count <= sample_count + 3'd1;
                end
            end else begin
                // Compute one DFT/FFT output bin for current out_idx
                acc_re = 40'sd0;
                acc_im = 40'sd0;

                for (n = 0; n < 8; n = n + 1) begin
                    tw_idx = (out_idx * n) & 7;

                    tr = tw_re_func(tw_idx[2:0]);
                    ti = tw_im_func(tw_idx[2:0]);

                    // Complex multiply:
                    // (x_re + j*x_im) * (tr + j*ti)
                    p0 = x_re_mem[n] * tr;
                    p1 = x_im_mem[n] * ti;
                    p2 = x_re_mem[n] * ti;
                    p3 = x_im_mem[n] * tr;

                    acc_re = acc_re + ((p0 - p1) >>> 15);
                    acc_im = acc_im + ((p2 + p3) >>> 15);
                end

                y_re <= sat16(acc_re);
                y_im <= sat16(acc_im);

                if (out_idx == 3'd7) begin
                    out_idx    <= 3'd0;
                    processing <= 1'b0;
                end else begin
                    out_idx <= out_idx + 3'd1;
                end
            end
        end
    end

endmodule