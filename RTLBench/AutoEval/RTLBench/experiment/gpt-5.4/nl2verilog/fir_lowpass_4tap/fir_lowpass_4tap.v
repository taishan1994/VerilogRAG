module fir_lowpass_4tap (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   y
);

    // 4-tap low-pass FIR filter using a simple moving-average structure:
    // y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4
    //
    // Coefficients: [1, 1, 1, 1] / 4

    // Delay registers for previous input samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Internal accumulator width:
    // Maximum sum = 255 + 255 + 255 + 255 = 1020, which fits in 10 bits
    reg [9:0] sum;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            sum  <= 10'd0;
            y    <= 8'd0;
        end else begin
            // Compute FIR sum using current and delayed samples
            sum <= {2'b00, x} + {2'b00, x_d1} + {2'b00, x_d2} + {2'b00, x_d3};

            // Divide by 4 to normalize coefficients
            y <= sum[9:2];

            // Shift register update
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule