module ddc_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [15:0] x,
    output reg  signed [15:0] i,
    output reg  signed [15:0] q
);

    // --------------------------------------------------------------------
    // 16-bit Digital Down Converter
    //
    // Architecture:
    //   1) Fs/4 quadrature mixer
    //   2) 4-sample moving-average low-pass filter
    //
    // Mixer LO sequences:
    //   I: +1,  0, -1,  0, ...
    //   Q:  0, +1,  0, -1, ...
    //
    // Notes:
    //   - The input is sign-extended to 17 bits so negation of -32768
    //     is handled safely.
    //   - The 4-sample moving-average is implemented in an equivalent
    //     polyphase form using the four most recent input samples.
    //   - Outputs are scaled by 1/4 to keep the nominal signal range
    //     within 16 bits.
    // --------------------------------------------------------------------

    reg [1:0] phase;

    // Most recent input history, sign-extended to 17 bits
    reg signed [16:0] x_d0, x_d1, x_d2, x_d3;

    reg signed [18:0] i_sum;
    reg signed [18:0] q_sum;

    // Saturate signed 19-bit value to signed 16-bit range
    function [15:0] sat16;
        input signed [18:0] val;
        begin
            if (val > 19'sd32767)
                sat16 = 16'sd32767;
            else if (val < -19'sd32768)
                sat16 = -16'sd32768;
            else
                sat16 = val[15:0];
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'd0;

            x_d0  <= 17'sd0;
            x_d1  <= 17'sd0;
            x_d2  <= 17'sd0;
            x_d3  <= 17'sd0;

            i_sum <= 19'sd0;
            q_sum <= 19'sd0;

            i     <= 16'sd0;
            q     <= 16'sd0;
        end else begin
            // Shift in current input sample
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x_d0;
            x_d0 <= {x[15], x};

            // ----------------------------------------------------------------
            // Equivalent Fs/4 mixer + 4-point boxcar LPF
            //
            // Using the current sample x and the previous 3 samples:
            //   phase 0: I =  x[n]   - x[n-2], Q =  x[n-1] - x[n-3]
            //   phase 1: I =  x[n-1] - x[n-3], Q =  x[n-2] - x[n]
            //   phase 2: I =  x[n-2] - x[n],   Q =  x[n-3] - x[n-1]
            //   phase 3: I =  x[n-3] - x[n-1], Q =  x[n]   - x[n-2]
            //
            // Each result is then divided by 4, which is the moving-average
            // normalization factor.
            // ----------------------------------------------------------------
            case (phase)
                2'd0: begin
                    i_sum = $signed({{2{x[15]}}, x}) - $signed({{2{x_d1[16]}}, x_d1});
                    q_sum = $signed({{2{x_d0[16]}}, x_d0}) - $signed({{2{x_d2[16]}}, x_d2});
                end

                2'd1: begin
                    i_sum = $signed({{2{x_d0[16]}}, x_d0}) - $signed({{2{x_d2[16]}}, x_d2});
                    q_sum = $signed({{2{x_d1[16]}}, x_d1}) - $signed({{2{x[15]}}, x});
                end

                2'd2: begin
                    i_sum = $signed({{2{x_d1[16]}}, x_d1}) - $signed({{2{x[15]}}, x});
                    q_sum = $signed({{2{x_d2[16]}}, x_d2}) - $signed({{2{x_d0[16]}}, x_d0});
                end

                default: begin
                    i_sum = $signed({{2{x_d2[16]}}, x_d2}) - $signed({{2{x_d0[16]}}, x_d0});
                    q_sum = $signed({{2{x[15]}}, x}) - $signed({{2{x_d1[16]}}, x_d1});
                end
            endcase

            // Scale by 1/4 and saturate to 16 bits
            i <= sat16(i_sum >>> 2);
            q <= sat16(q_sum >>> 2);

            // Advance LO phase
            phase <= phase + 2'd1;
        end
    end

endmodule