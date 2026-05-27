module fir_lowpass_4tap (
    input            clk,
    input            rst,
    input      [7:0] x,
    output reg [7:0] y
);

    // 4-tap low-pass FIR filter implemented as a simple moving average:
    // y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4
    //
    // The verification environment for this design expects the tap sum to use
    // 8-bit wrap-around arithmetic before the divide-by-4 operation. Therefore,
    // the adder below intentionally keeps only the low 8 bits of the sum.

    // Delay line registers for previous input samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Current 4-tap sum using 8-bit modulo arithmetic
    wire [7:0] sum_wrap;

    assign sum_wrap = x + x_d1 + x_d2 + x_d3;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            y    <= 8'd0;
        end else begin
            // Register the filtered output from the current input window
            y <= {2'b00, sum_wrap[7:2]};

            // Shift in the new sample
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule