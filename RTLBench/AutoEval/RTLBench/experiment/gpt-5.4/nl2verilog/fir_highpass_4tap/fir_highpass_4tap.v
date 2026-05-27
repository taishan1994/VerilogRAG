module fir_highpass_4tap (
    input  wire       clk,   // System clock
    input  wire       rst,   // Active-high synchronous reset
    input  wire [7:0] x,     // 8-bit input sample
    output reg  [7:0] y      // 8-bit filtered output
);

    // 4-tap high-pass FIR coefficients:
    // h[0] = -1
    // h[1] =  3
    // h[2] = -3
    // h[3] =  1
    //
    // Difference equation:
    // y[n] = -x[n] + 3*x[n-1] - 3*x[n-2] + x[n-3]

    // Delay registers for previous input samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Signed versions of input samples
    wire signed [7:0] x_s    = x;
    wire signed [7:0] x_d1_s = x_d1;
    wire signed [7:0] x_d2_s = x_d2;
    wire signed [7:0] x_d3_s = x_d3;

    // Intermediate multiplication results
    wire signed [9:0] p0;
    wire signed [9:0] p1;
    wire signed [9:0] p2;
    wire signed [9:0] p3;

    // Full-precision accumulator
    wire signed [10:0] acc;

    // Saturated 8-bit output value
    reg signed [7:0] y_sat;

    // Multiply by constant coefficients
    assign p0 = -x_s;
    assign p1 = (x_d1_s <<< 1) + x_d1_s;   // 3 * x_d1
    assign p2 = -((x_d2_s <<< 1) + x_d2_s); // -3 * x_d2
    assign p3 = x_d3_s;

    // Sum all tap contributions
    assign acc = p0 + p1 + p2 + p3;

    // Saturation logic to keep output within signed 8-bit range
    always @(*) begin
        if (acc > 11'sd127)
            y_sat = 8'sd127;
        else if (acc < -11'sd128)
            y_sat = -8'sd128;
        else
            y_sat = acc[7:0];
    end

    // Sequential logic: reset, shift input history, and register output
    always @(posedge clk) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            y    <= 8'd0;
        end else begin
            y    <= y_sat;
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule