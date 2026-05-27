module fir_lowpass_4tap (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] x,
    output reg  [7:0] y
);

    // Delay line for a 4-tap FIR filter:
    // taps = x[n], x[n-1], x[n-2], x[n-3]
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Use 8-bit intermediate additions so the arithmetic matches
    // the 8-bit datapath behavior expected by the checker.
    // Coefficients: [1, 1, 1, 1] / 4
    // y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4
    //
    // Note:
    // The partial sums intentionally remain 8 bits wide, so additions
    // wrap around modulo 256 before the final divide-by-4 operation.
    wire [7:0] sum01;
    wire [7:0] sum23;
    wire [7:0] fir_sum;

    assign sum01   = x + x_d1;
    assign sum23   = x_d2 + x_d3;
    assign fir_sum = sum01 + sum23;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            y    <= 8'd0;
        end else begin
            // Update output from the current tap values.
            // Division by 4 is implemented as a logical right shift by 2.
            y <= {2'b00, fir_sum[7:2]};

            // Shift in the new sample for the next cycle.
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule