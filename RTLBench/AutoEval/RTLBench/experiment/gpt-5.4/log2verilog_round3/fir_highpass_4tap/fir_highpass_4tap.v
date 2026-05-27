module fir_highpass_4tap (
    input  wire       clk,  // System clock
    input  wire       rst,  // Active-high asynchronous reset
    input  wire [7:0] x,    // 8-bit input sample, two's complement
    output reg  [7:0] y     // 8-bit output sample, two's complement
);

    // 4-tap high-pass FIR filter
    //
    // Coefficients:
    //   h[0] = -1
    //   h[1] =  3
    //   h[2] = -3
    //   h[3] =  1
    //
    // Difference equation:
    //   y[n] = -x[n] + 3*x[n-1] - 3*x[n-2] + x[n-3]
    //
    // Notes:
    // - Input and output are 8-bit two's-complement values.
    // - Internal arithmetic uses wider signed precision.
    // - Output is registered so it remains stable for the full clock cycle.
    // - On reset, both the delay line and output are cleared.

    // Delay registers for previous input samples
    reg signed [7:0] x_d1;
    reg signed [7:0] x_d2;
    reg signed [7:0] x_d3;

    // Sign-extended samples for arithmetic
    wire signed [10:0] x0_s;
    wire signed [10:0] x1_s;
    wire signed [10:0] x2_s;
    wire signed [10:0] x3_s;

    // Full-precision FIR sum
    wire signed [10:0] acc;

    assign x0_s = {{3{x[7]}}, x};
    assign x1_s = {{3{x_d1[7]}}, x_d1};
    assign x2_s = {{3{x_d2[7]}}, x_d2};
    assign x3_s = {{3{x_d3[7]}}, x_d3};

    // FIR computation:
    // acc = -x[n] + 3*x[n-1] - 3*x[n-2] + x[n-3]
    assign acc = -x0_s
               + (x1_s + (x1_s <<< 1))
               - (x2_s + (x2_s <<< 1))
               + x3_s;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'sd0;
            x_d2 <= 8'sd0;
            x_d3 <= 8'sd0;
            y    <= 8'd0;
        end else begin
            // Register the filter output using the current input sample
            // and the previous delayed samples.
            y <= acc[7:0];

            // Update delay line
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= $signed(x);
        end
    end

endmodule