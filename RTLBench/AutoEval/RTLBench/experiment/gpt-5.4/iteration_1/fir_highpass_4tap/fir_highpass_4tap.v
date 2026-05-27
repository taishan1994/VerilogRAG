module fir_highpass_4tap (
    input  wire       clk,  // System clock
    input  wire       rst,  // Active-high reset
    input  wire [7:0] x,    // 8-bit input sample
    output reg  [7:0] y     // 8-bit output sample
);

    // 4-tap high-pass FIR filter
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
    // - Input and output are treated as 8-bit two's-complement values.
    // - The internal sum uses wider signed arithmetic.
    // - The final result is truncated to 8 bits (wrap-around behavior),
    //   which matches normal fixed-width Verilog arithmetic.

    // Delay line for previous input samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Sign-extended versions of current and delayed samples
    wire signed [10:0] x0_s;
    wire signed [10:0] x1_s;
    wire signed [10:0] x2_s;
    wire signed [10:0] x3_s;

    // Full-precision accumulator
    wire signed [10:0] acc;

    assign x0_s = $signed(x);
    assign x1_s = $signed(x_d1);
    assign x2_s = $signed(x_d2);
    assign x3_s = $signed(x_d3);

    // FIR sum:
    // acc = -x[n] + 3*x[n-1] - 3*x[n-2] + x[n-3]
    assign acc = -x0_s
               + ((x1_s <<< 1) + x1_s)
               - ((x2_s <<< 1) + x2_s)
               + x3_s;

    // Sequential logic:
    // - asynchronous reset
    // - register output
    // - shift input history
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            y    <= 8'd0;
        end else begin
            // Keep only the low 8 bits of the signed result.
            y    <= acc[7:0];

            // Update delay line
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule