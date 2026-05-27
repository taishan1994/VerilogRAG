module fir_lowpass_4tap (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] x,
    output reg  [7:0] y
);

    // Delay line registers for 4-tap FIR filter
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Internal sum width: max = 255 * 4 = 1020, needs 10 bits
    reg [9:0] sum;

    // 4-tap low-pass FIR filter
    // Coefficients: [1, 1, 1, 1] / 4
    // y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) >> 2
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            sum  <= 10'd0;
            y    <= 8'd0;
        end else begin
            // Compute FIR sum using current and delayed samples
            sum <= x + x_d1 + x_d2 + x_d3;

            // Normalize by 4 to keep output within 8 bits
            y <= sum[9:2];

            // Shift delay line
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule