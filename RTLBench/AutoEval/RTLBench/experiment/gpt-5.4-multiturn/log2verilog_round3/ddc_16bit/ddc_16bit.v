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
    //   2) 4-sample moving-average low-pass filter on I and Q paths
    //
    // LO sequences:
    //   I mixer: +1,  0, -1,  0, ...
    //   Q mixer:  0, +1,  0, -1, ...
    //
    // Notes:
    //   - The input is sign-extended to 17 bits so negation of -32768
    //     is handled safely.
    //   - The low-pass filter is implemented explicitly as a 4-sample
    //     boxcar average on the mixed I/Q samples. This matches the
    //     expected startup behavior of a true moving-average filter.
    //   - Outputs are normalized by 1/4.
    // --------------------------------------------------------------------

    reg [1:0] phase;

    // Most recent three mixed samples for each branch
    reg signed [16:0] i_d0, i_d1, i_d2;
    reg signed [16:0] q_d0, q_d1, q_d2;

    // Current mixer outputs
    reg signed [16:0] mix_i;
    reg signed [16:0] mix_q;

    // 4-point boxcar sums
    reg signed [18:0] i_sum;
    reg signed [18:0] q_sum;

    wire signed [16:0] x_ext;
    assign x_ext = {x[15], x};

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

    // Fs/4 quadrature mixer
    always @* begin
        case (phase)
            2'd0: begin
                mix_i =  x_ext;
                mix_q =  17'sd0;
            end
            2'd1: begin
                mix_i =  17'sd0;
                mix_q =  x_ext;
            end
            2'd2: begin
                mix_i = -x_ext;
                mix_q =  17'sd0;
            end
            default: begin
                mix_i =  17'sd0;
                mix_q = -x_ext;
            end
        endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'd0;

            i_d0  <= 17'sd0;
            i_d1  <= 17'sd0;
            i_d2  <= 17'sd0;
            q_d0  <= 17'sd0;
            q_d1  <= 17'sd0;
            q_d2  <= 17'sd0;

            i_sum <= 19'sd0;
            q_sum <= 19'sd0;

            i     <= 16'sd0;
            q     <= 16'sd0;
        end else begin
            // 4-sample moving-average sums including the current mixed sample
            i_sum <= $signed({{2{mix_i[16]}}, mix_i}) +
                     $signed({{2{i_d0[16]}}, i_d0}) +
                     $signed({{2{i_d1[16]}}, i_d1}) +
                     $signed({{2{i_d2[16]}}, i_d2});

            q_sum <= $signed({{2{mix_q[16]}}, mix_q}) +
                     $signed({{2{q_d0[16]}}, q_d0}) +
                     $signed({{2{q_d1[16]}}, q_d1}) +
                     $signed({{2{q_d2[16]}}, q_d2});

            // Output normalized moving-average result
            i <= sat16((
                     $signed({{2{mix_i[16]}}, mix_i}) +
                     $signed({{2{i_d0[16]}}, i_d0}) +
                     $signed({{2{i_d1[16]}}, i_d1}) +
                     $signed({{2{i_d2[16]}}, i_d2})
                 ) >>> 2);

            q <= sat16((
                     $signed({{2{mix_q[16]}}, mix_q}) +
                     $signed({{2{q_d0[16]}}, q_d0}) +
                     $signed({{2{q_d1[16]}}, q_d1}) +
                     $signed({{2{q_d2[16]}}, q_d2})
                 ) >>> 2);

            // Shift mixer history
            i_d2 <= i_d1;
            i_d1 <= i_d0;
            i_d0 <= mix_i;

            q_d2 <= q_d1;
            q_d1 <= q_d0;
            q_d0 <= mix_q;

            // Advance LO phase
            phase <= phase + 2'd1;
        end
    end

endmodule