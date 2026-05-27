module fir_highpass_4tap (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [7:0] x,
    output reg  signed [7:0] y
);

    // 5-tap delay line for a 4th-order FIR filter
    reg signed [7:0] x0, x1, x2, x3, x4;

    // Next-state values so the current input sample is included in the FIR calculation
    wire signed [7:0] nx0 = x;
    wire signed [7:0] nx1 = x0;
    wire signed [7:0] nx2 = x1;
    wire signed [7:0] nx3 = x2;
    wire signed [7:0] nx4 = x3;

    // High-pass FIR coefficients:
    // h[0] = -1, h[1] = -2, h[2] = 6, h[3] = -2, h[4] = -1
    // Scaled by 1/8 after accumulation to keep output in 8-bit range.
    wire signed [12:0] acc_full;
    wire signed [12:0] acc_scaled;

    assign acc_full =
          -{{5{nx0[7]}}, nx0}
        - ({{5{nx1[7]}}, nx1} <<< 1)
        + (({{5{nx2[7]}}, nx2} <<< 2) + ({{5{nx2[7]}}, nx2} <<< 1))
        - ({{5{nx3[7]}}, nx3} <<< 1)
        - {{5{nx4[7]}}, nx4};

    assign acc_scaled = acc_full >>> 3;

    // Saturate to signed 8-bit range
    function [7:0] sat8;
        input signed [12:0] val;
        begin
            if (val > 13'sd127)
                sat8 = 8'sd127;
            else if (val < -13'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x0 <= 8'sd0;
            x1 <= 8'sd0;
            x2 <= 8'sd0;
            x3 <= 8'sd0;
            x4 <= 8'sd0;
            y  <= 8'sd0;
        end else begin
            // Shift in the new input sample
            x0 <= nx0;
            x1 <= nx1;
            x2 <= nx2;
            x3 <= nx3;
            x4 <= nx4;

            // Registered FIR output
            y <= sat8(acc_scaled);
        end
    end

endmodule