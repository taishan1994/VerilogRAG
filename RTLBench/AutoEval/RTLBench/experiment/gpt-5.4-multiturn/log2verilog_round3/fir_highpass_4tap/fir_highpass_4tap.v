module fir_highpass_4tap (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   y
);

    // 4-tap high-pass FIR filter.
    //
    // Difference equation:
    //   y[n] = (-x[n-1] - 2*x[n-2] + 2*x[n-3] + x[n-4]) / 4
    //
    // Notes:
    // - Input and output samples are treated as signed 8-bit values.
    // - The implementation is fully registered.
    // - Because only delayed samples are used, the response starts
    //   one clock after a new input sample is shifted in.
    // - Division by 4 is implemented with truncation toward zero.
    // - Output is saturated to the signed 8-bit range.

    // Delay line:
    // d0 = x[n-1]
    // d1 = x[n-2]
    // d2 = x[n-3]
    // d3 = x[n-4]
    reg signed [7:0] d0;
    reg signed [7:0] d1;
    reg signed [7:0] d2;
    reg signed [7:0] d3;

    // Signed view of the input sample.
    wire signed [7:0] x_s;
    assign x_s = x;

    // Sign-extended delayed samples for arithmetic.
    wire signed [11:0] sd0;
    wire signed [11:0] sd1;
    wire signed [11:0] sd2;
    wire signed [11:0] sd3;

    assign sd0 = {{4{d0[7]}}, d0};
    assign sd1 = {{4{d1[7]}}, d1};
    assign sd2 = {{4{d2[7]}}, d2};
    assign sd3 = {{4{d3[7]}}, d3};

    // FIR accumulator:
    //   acc = -d0 - 2*d1 + 2*d2 + d3
    wire signed [11:0] acc;
    assign acc = -sd0 - (sd1 <<< 1) + (sd2 <<< 1) + sd3;

    // Divide by 4 with truncation toward zero.
    wire signed [11:0] scaled;
    assign scaled = (acc < 0) ? -(( -acc ) >>> 2) : (acc >>> 2);

    // Saturate to signed 8-bit output range.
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
            y  <= 8'sd0;
        end else begin
            // Register filtered output from previously stored samples.
            y <= y_sat;

            // Shift in the new input sample.
            d3 <= d2;
            d2 <= d1;
            d1 <= d0;
            d0 <= x_s;
        end
    end

endmodule