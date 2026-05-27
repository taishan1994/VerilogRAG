module fir_lowpass_4tap (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   y
);

    // 4th-order low-pass FIR filter
    // Difference equation:
    // y[n] = (1*x[n] + 4*x[n-1] + 6*x[n-2] + 4*x[n-3] + 1*x[n-4]) / 16
    //
    // Coefficients are symmetric and implement a simple smoothing low-pass response.
    // The division by 16 is implemented as a right shift by 4 bits.

    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;
    reg [7:0] x_d4;

    reg [11:0] acc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            x_d4 <= 8'd0;
            acc  <= 12'd0;
            y    <= 8'd0;
        end else begin
            // Shift register for input samples
            x_d4 <= x_d3;
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;

            // FIR accumulation:
            // 1*x + 4*x_d1 + 6*x_d2 + 4*x_d3 + 1*x_d4
            acc <= ({4'd0, x}) +
                   ({2'd0, x_d1, 2'b00}) +
                   (({2'd0, x_d2, 2'b00}) + ({3'd0, x_d2, 1'b0})) +
                   ({2'd0, x_d3, 2'b00}) +
                   ({4'd0, x_d4});

            // Scaled output
            y <= acc[11:4];
        end
    end

endmodule