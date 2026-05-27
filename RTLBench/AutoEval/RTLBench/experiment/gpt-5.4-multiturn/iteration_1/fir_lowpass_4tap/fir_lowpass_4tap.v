module fir_lowpass_4tap (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] x,
    output reg  [7:0] y
);

    // 3-stage delay line for a 4-tap FIR:
    // taps are x[n], x[n-1], x[n-2], x[n-3]
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Full-precision accumulation:
    // maximum unsigned sum = 255 + 255 + 255 + 255 = 1020
    // therefore 10 bits are required.
    wire [9:0] fir_sum;

    assign fir_sum = {2'b00, x} +
                     {2'b00, x_d1} +
                     {2'b00, x_d2} +
                     {2'b00, x_d3};

    // 4-tap low-pass FIR filter
    // Coefficients: [1, 1, 1, 1] / 4
    // y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4
    //
    // The output is updated from the current input sample and the
    // previous three stored samples in the same clock cycle.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            y    <= 8'd0;
        end else begin
            // Compute normalized FIR output from the current tap set
            y <= fir_sum[9:2];

            // Shift delay line for the next sample
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule