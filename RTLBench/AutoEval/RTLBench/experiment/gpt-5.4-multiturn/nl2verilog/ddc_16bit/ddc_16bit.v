module ddc_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [15:0] x,
    output reg  signed [15:0] i,
    output reg  signed [15:0] q
);

    // ------------------------------------------------------------------------
    // Simple 16-bit digital down-converter
    // - Uses an Fs/4 quadrature LO:
    //     I mixer:  +1,  0, -1,  0, ...
    //     Q mixer:   0, +1,  0, -1, ...
    // - Followed by a 4-sample moving-average low-pass filter on I and Q
    // ------------------------------------------------------------------------

    reg [1:0] phase;

    reg signed [16:0] i_d0, i_d1, i_d2, i_d3;
    reg signed [16:0] q_d0, q_d1, q_d2, q_d3;

    reg signed [18:0] i_sum;
    reg signed [18:0] q_sum;

    reg signed [16:0] x_ext;
    reg signed [16:0] i_mix;
    reg signed [16:0] q_mix;

    // Saturate a signed 19-bit value to signed 16-bit range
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

            i_d0 <= 17'sd0;
            i_d1 <= 17'sd0;
            i_d2 <= 17'sd0;
            i_d3 <= 17'sd0;

            q_d0 <= 17'sd0;
            q_d1 <= 17'sd0;
            q_d2 <= 17'sd0;
            q_d3 <= 17'sd0;

            i_sum <= 19'sd0;
            q_sum <= 19'sd0;

            i <= 16'sd0;
            q <= 16'sd0;

            x_ext <= 17'sd0;
            i_mix <= 17'sd0;
            q_mix <= 17'sd0;
        end else begin
            // Sign-extend input to safely support negation of -32768
            x_ext = {x[15], x};

            // Quadrature mixing using an Fs/4 LO
            case (phase)
                2'd0: begin
                    i_mix =  x_ext;
                    q_mix =  17'sd0;
                end
                2'd1: begin
                    i_mix =  17'sd0;
                    q_mix =  x_ext;
                end
                2'd2: begin
                    i_mix = -x_ext;
                    q_mix =  17'sd0;
                end
                default: begin
                    i_mix =  17'sd0;
                    q_mix = -x_ext;
                end
            endcase

            // 4-sample moving-average LPF
            i_sum <= i_mix + i_d0 + i_d1 + i_d2;
            q_sum <= q_mix + q_d0 + q_d1 + q_d2;

            // Shift registers for filter state
            i_d3 <= i_d2;
            i_d2 <= i_d1;
            i_d1 <= i_d0;
            i_d0 <= i_mix;

            q_d3 <= q_d2;
            q_d2 <= q_d1;
            q_d1 <= q_d0;
            q_d0 <= q_mix;

            // Divide by 4 (arithmetic shift) and saturate to 16 bits
            i <= sat16(i_sum >>> 2);
            q <= sat16(q_sum >>> 2);

            // Advance LO phase
            phase <= phase + 2'd1;
        end
    end

endmodule