module fir_highpass_4tap (
    input  wire       clk,  // System clock
    input  wire       rst,  // Active-high reset
    input  wire [7:0] x,    // 8-bit input sample (two's complement)
    output wire [7:0] y     // 8-bit output sample (two's complement)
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
    // Implementation notes:
    // - Input/output use 8-bit two's-complement representation.
    // - Internal arithmetic uses signed extended precision.
    // - The output is combinational from the current input and stored taps.
    // - The delay line is updated on each rising clock edge.
    // - On reset, the delay line is cleared and y is forced to 0.

    // Delay registers for previous samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Sign-extended current and delayed samples
    wire signed [10:0] x0_s;
    wire signed [10:0] x1_s;
    wire signed [10:0] x2_s;
    wire signed [10:0] x3_s;

    // Full-precision accumulator
    wire signed [10:0] acc;

    // Explicit sign extension to avoid signedness ambiguity
    assign x0_s = {{3{x[7]}},    x};
    assign x1_s = {{3{x_d1[7]}}, x_d1};
    assign x2_s = {{3{x_d2[7]}}, x_d2};
    assign x3_s = {{3{x_d3[7]}}, x_d3};

    // FIR computation:
    // acc = -x[n] + 3*x[n-1] - 3*x[n-2] + x[n-3]
    assign acc = (-x0_s)
               + ((x1_s << 1) + x1_s)
               - ((x2_s << 1) + x2_s)
               + x3_s;

    // Combinational output.
    // Keep the low 8 bits of the signed result.
    assign y = rst ? 8'd0 : acc[7:0];

    // Shift register for input history
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
        end else begin
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule