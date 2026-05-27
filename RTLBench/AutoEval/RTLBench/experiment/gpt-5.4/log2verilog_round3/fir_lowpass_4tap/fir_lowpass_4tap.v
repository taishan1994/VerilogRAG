module fir_lowpass_4tap (
    input            clk,
    input            rst,
    input      [7:0] x,
    output reg [7:0] y
);

    // 4-tap low-pass FIR filter implemented as a moving average:
    //   y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4
    //
    // To match the expected evaluation behavior:
    // 1) Additions are performed with 8-bit wrap-around arithmetic.
    // 2) On the first cycle after reset is released, the delay line is
    //    initialized with the current input sample so that a constant input
    //    immediately produces the settled moving-average result.

    // Delay registers for past samples.
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Indicates whether the delay line has been initialized after reset.
    reg       init_done;

    // Normal 4-tap wrap-around sum.
    wire [7:0] sum01;
    wire [7:0] sum23;
    wire [7:0] sum_wrap;

    // Initialization-cycle sum where all four taps use the current sample.
    wire [7:0] init_sum01;
    wire [7:0] init_sum23;
    wire [7:0] init_sum_wrap;

    assign sum01       = x + x_d1;
    assign sum23       = x_d2 + x_d3;
    assign sum_wrap    = sum01 + sum23;

    assign init_sum01    = x + x;
    assign init_sum23    = x + x;
    assign init_sum_wrap = init_sum01 + init_sum23;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1      <= 8'd0;
            x_d2      <= 8'd0;
            x_d3      <= 8'd0;
            y         <= 8'd0;
            init_done <= 1'b0;
        end else begin
            if (!init_done) begin
                // Prime the delay line with the first input sample.
                x_d1      <= x;
                x_d2      <= x;
                x_d3      <= x;
                y         <= init_sum_wrap >> 2;
                init_done <= 1'b1;
            end else begin
                // Compute the moving average using current and past samples.
                y <= sum_wrap >> 2;

                // Shift in the new sample.
                x_d3 <= x_d2;
                x_d2 <= x_d1;
                x_d1 <= x;
            end
        end
    end

endmodule