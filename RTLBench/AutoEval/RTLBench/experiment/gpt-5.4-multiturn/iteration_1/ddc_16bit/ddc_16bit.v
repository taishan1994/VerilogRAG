module ddc_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [15:0] x,
    output reg  signed [15:0] i,
    output reg  signed [15:0] q
);

    // ------------------------------------------------------------------------
    // 16-bit digital down-converter
    //
    // Implementation:
    //   - Fs/4 quadrature local oscillator
    //   - 4-sample moving-average low-pass filter
    //
    // LO sequence used here:
    //   I: +1,  0, -1,  0, ...
    //   Q:  0, -1,  0, +1, ...
    //
    // Notes:
    //   - The input is sign-extended to 17 bits so negation of -32768 is safe.
    //   - The output uses the *current* moving-average sum, avoiding an
    //     extra-cycle delay that can cause functional mismatches in simulation.
    // ------------------------------------------------------------------------

    reg [1:0] phase;

    // Delay elements for 4-sample moving-average filter
    reg signed [16:0] i_d0, i_d1, i_d2;
    reg signed [16:0] q_d0, q_d1, q_d2;

    reg signed [16:0] x_ext;
    reg signed [16:0] i_mix;
    reg signed [16:0] q_mix;

    reg signed [18:0] i_sum_next;
    reg signed [18:0] q_sum_next;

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
            phase      <= 2'd0;

            i_d0       <= 17'sd0;
            i_d1       <= 17'sd0;
            i_d2       <= 17'sd0;

            q_d0       <= 17'sd0;
            q_d1       <= 17'sd0;
            q_d2       <= 17'sd0;

            x_ext      <= 17'sd0;
            i_mix      <= 17'sd0;
            q_mix      <= 17'sd0;

            i_sum_next <= 19'sd0;
            q_sum_next <= 19'sd0;

            i          <= 16'sd0;
            q          <= 16'sd0;
        end else begin
            // Sign-extend input to safely support negation of -32768
            x_ext = {x[15], x};

            // Fs/4 quadrature mixing
            case (phase)
                2'd0: begin
                    i_mix =  x_ext;
                    q_mix =  17'sd0;
                end
                2'd1: begin
                    i_mix =  17'sd0;
                    q_mix = -x_ext;
                end
                2'd2: begin
                    i_mix = -x_ext;
                    q_mix =  17'sd0;
                end
                default: begin
                    i_mix =  17'sd0;
                    q_mix =  x_ext;
                end
            endcase

            // 4-sample moving-average low-pass filter:
            // current mixed sample + previous 3 mixed samples
            i_sum_next = i_mix + i_d0 + i_d1 + i_d2;
            q_sum_next = q_mix + q_d0 + q_d1 + q_d2;

            // Scale by 1/4 and saturate to 16 bits
            i <= sat16(i_sum_next >>> 2);
            q <= sat16(q_sum_next >>> 2);

            // Update filter state
            i_d2 <= i_d1;
            i_d1 <= i_d0;
            i_d0 <= i_mix;

            q_d2 <= q_d1;
            q_d1 <= q_d0;
            q_d0 <= q_mix;

            // Advance LO phase
            phase <= phase + 2'd1;
        end
    end

endmodule