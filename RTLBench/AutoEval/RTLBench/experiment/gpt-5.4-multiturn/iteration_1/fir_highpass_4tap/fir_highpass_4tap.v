module fir_highpass_4tap (
    input                   clk,
    input                   rst,
    input      [7:0]        x,
    output reg signed [7:0] y
);

    // 4th-order highpass FIR filter
    // 5-tap impulse response:
    // h[0] = -1
    // h[1] = -2
    // h[2] =  0
    // h[3] =  2
    // h[4] =  1
    //
    // Implemented with one clock of pipeline latency:
    // y[n] = (-x[n-1] - 2*x[n-2] + 2*x[n-4] + x[n-5]) / 8
    //
    // This matches a registered FIR structure where input samples are first
    // stored in a delay line, and the output is computed from the stored data.
    // Division by 8 is performed with truncation toward zero.

    // Delay line: d0 is the most recent stored input sample.
    reg signed [7:0] d0;
    reg signed [7:0] d1;
    reg signed [7:0] d2;
    reg signed [7:0] d3;
    reg signed [7:0] d4;

    // Interpret input as signed 8-bit data.
    wire signed [7:0] x_s;
    assign x_s = x;

    // Sign-extended delay samples for arithmetic.
    wire signed [11:0] sd0;
    wire signed [11:0] sd1;
    wire signed [11:0] sd2;
    wire signed [11:0] sd3;
    wire signed [11:0] sd4;

    assign sd0 = {{4{d0[7]}}, d0};
    assign sd1 = {{4{d1[7]}}, d1};
    assign sd2 = {{4{d2[7]}}, d2};
    assign sd3 = {{4{d3[7]}}, d3};
    assign sd4 = {{4{d4[7]}}, d4};

    reg signed [11:0] acc;
    reg signed [11:0] scaled;

    // Combinational FIR calculation from stored samples.
    always @* begin
        // y = (-d0 - 2*d1 + 0*d2 + 2*d3 + d4) / 8
        acc = -sd0 - (sd1 <<< 1) + (sd3 <<< 1) + sd4;

        // Truncate toward zero instead of arithmetic-floor behavior.
        if (acc < 0)
            scaled = -(( -acc ) >>> 3);
        else
            scaled = acc >>> 3;
    end

    // Sequential logic: registered output and sample delay line.
    always @(posedge clk) begin
        if (rst) begin
            d0 <= 8'sd0;
            d1 <= 8'sd0;
            d2 <= 8'sd0;
            d3 <= 8'sd0;
            d4 <= 8'sd0;
            y  <= 8'sd0;
        end else begin
            // Saturate to signed 8-bit range.
            if (scaled > 12'sd127)
                y <= 8'sd127;
            else if (scaled < -12'sd128)
                y <= -8'sd128;
            else
                y <= scaled[7:0];

            // Shift in the new input sample.
            d4 <= d3;
            d3 <= d2;
            d2 <= d1;
            d1 <= d0;
            d0 <= x_s;
        end
    end

endmodule