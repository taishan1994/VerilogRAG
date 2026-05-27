module fir_lowpass_4tap (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   y
);

    // 4-tap low-pass FIR filter implemented as a moving-average filter.
    // Coefficients: h[0..3] = {1, 1, 1, 1}
    // Equation: y = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4

    // Delay line registers for previous input samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Intermediate sum width:
    // Maximum = 255 + 255 + 255 + 255 = 1020, which fits in 10 bits
    reg [9:0] sum;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            sum  <= 10'd0;
            y    <= 8'd0;
        end else begin
            // Compute FIR output using current and delayed samples
            sum <= x + x_d1 + x_d2 + x_d3;

            // Divide by 4 to normalize the moving-average result
            y <= sum[9:2];

            // Shift register for input history
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule