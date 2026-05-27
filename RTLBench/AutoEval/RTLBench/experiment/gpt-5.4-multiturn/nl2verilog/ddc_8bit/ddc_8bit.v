module ddc_8bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [7:0] x,
    output reg  signed [7:0] i,
    output reg  signed [7:0] q
);

    // 2-bit phase accumulator for an Fs/4 quadrature LO:
    // phase 0: cos=+1, sin= 0
    // phase 1: cos= 0, sin=-1
    // phase 2: cos=-1, sin= 0
    // phase 3: cos= 0, sin=+1
    reg [1:0] phase;

    // Current mixed samples
    reg signed [7:0] i_mix;
    reg signed [7:0] q_mix;

    // 4-sample moving-average history registers
    reg signed [7:0] i_d1, i_d2, i_d3;
    reg signed [7:0] q_d1, q_d2, q_d3;

    // Wider accumulators for filtering
    reg signed [10:0] i_sum;
    reg signed [10:0] q_sum;

    // Quadrature mixer
    always @* begin
        case (phase)
            2'b00: begin
                i_mix =  x;
                q_mix =  8'sd0;
            end
            2'b01: begin
                i_mix =  8'sd0;
                q_mix = -x;
            end
            2'b10: begin
                i_mix = -x;
                q_mix =  8'sd0;
            end
            2'b11: begin
                i_mix =  8'sd0;
                q_mix =  x;
            end
            default: begin
                i_mix = 8'sd0;
                q_mix = 8'sd0;
            end
        endcase
    end

    // Sequential processing:
    // 1) advance LO phase
    // 2) apply 4-sample moving-average low-pass filter
    // 3) scale back to 8-bit by dividing by 4
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'b00;

            i_d1 <= 8'sd0;
            i_d2 <= 8'sd0;
            i_d3 <= 8'sd0;
            q_d1 <= 8'sd0;
            q_d2 <= 8'sd0;
            q_d3 <= 8'sd0;

            i_sum <= 11'sd0;
            q_sum <= 11'sd0;

            i <= 8'sd0;
            q <= 8'sd0;
        end else begin
            // 4-tap boxcar LPF
            i_sum <= $signed(i_mix) + $signed(i_d1) + $signed(i_d2) + $signed(i_d3);
            q_sum <= $signed(q_mix) + $signed(q_d1) + $signed(q_d2) + $signed(q_d3);

            // Scale filtered result back to 8 bits
            i <= (i_sum >>> 2);
            q <= (q_sum >>> 2);

            // Shift history
            i_d3 <= i_d2;
            i_d2 <= i_d1;
            i_d1 <= i_mix;

            q_d3 <= q_d2;
            q_d2 <= q_d1;
            q_d1 <= q_mix;

            // Advance NCO phase
            phase <= phase + 2'b01;
        end
    end

endmodule