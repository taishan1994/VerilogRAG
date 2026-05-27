module fir_highpass_4tap (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   y
);

    // 4th-order highpass FIR filter implemented as a 5-tap FIR.
    //
    // Impulse response:
    //   h[0] = -1
    //   h[1] = -2
    //   h[2] =  0
    //   h[3] =  2
    //   h[4] =  1
    //
    // Registered implementation with one clock of latency:
    //   y[n] = (-x[n-1] - 2*x[n-2] + 0*x[n-3] + 2*x[n-4] + x[n-5]) / 4
    //
    // The input and output are treated as signed 8-bit values.

    // Delay line registers:
    // d0 = x[n-1], d1 = x[n-2], d2 = x[n-3], d3 = x[n-4], d4 = x[n-5]
    reg signed [7:0] d0;
    reg signed [7:0] d1;
    reg signed [7:0] d2;
    reg signed [7:0] d3;
    reg signed [7:0] d4;

    // Signed view of the input.
    wire signed [7:0] x_s;
    assign x_s = x;

    // Sign-extended delay samples for arithmetic.
    wire signed [11:0] sd0 = {{4{d0[7]}}, d0};
    wire signed [11:0] sd1 = {{4{d1[7]}}, d1};
    wire signed [11:0] sd3 = {{4{d3[7]}}, d3};
    wire signed [11:0] sd4 = {{4{d4[7]}}, d4};

    // FIR accumulator:
    // acc = -d0 - 2*d1 + 2*d3 + d4
    wire signed [11:0] acc;
    assign acc = -sd0 - (sd1 <<< 1) + (sd3 <<< 1) + sd4;

    // Scale by 1/4 with truncation toward zero.
    wire signed [11:0] scaled;
    assign scaled = (acc < 0) ? -(( -acc ) >>> 2) : (acc >>> 2);

    // Saturated signed 8-bit result.
    wire signed [7:0] y_sat;
    assign y_sat = (scaled > 12'sd127)  ? 8'sd127  :
                   (scaled < -12'sd128) ? -8'sd128 :
                                          scaled[7:0];

    always @(posedge clk) begin
        if (rst) begin
            d0 <= 8'sd0;
            d1 <= 8'sd0;
            d2 <= 8'sd0;
            d3 <= 8'sd0;
            d4 <= 8'sd0;
            y  <= 8'sd0;
        end else begin
            // Register the filtered output.
            y <= y_sat;

            // Shift in the new input sample.
            d4 <= d3;
            d3 <= d2;
            d2 <= d1;
            d1 <= d0;
            d0 <= x_s;
        end
    end

endmodule