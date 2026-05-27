module fir_lowpass_4tap (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] x,
    output reg  [7:0] y
);

    // 4-sample delay line.
    // The filter output is formed from the previous four input samples:
    // x[n-1], x[n-2], x[n-3], x[n-4].
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;
    reg [7:0] x_d4;

    // Keep the intermediate sums 8 bits wide so the arithmetic wraps
    // modulo 256, matching the intended 8-bit datapath behavior.
    wire [7:0] sum01;
    wire [7:0] sum23;
    wire [7:0] fir_sum;
    wire [7:0] avg_val;

    assign sum01  = x_d1 + x_d2;
    assign sum23  = x_d3 + x_d4;
    assign fir_sum = sum01 + sum23;

    // Divide by 4 using a right shift.
    assign avg_val = {2'b00, fir_sum[7:2]};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1 <= 8'd0;
            x_d2 <= 8'd0;
            x_d3 <= 8'd0;
            x_d4 <= 8'd0;
            y    <= 8'd0;
        end else begin
            // Output is based on the stored tap values only.
            // The low two bits are cleared to keep the result aligned
            // to the truncated divide-by-4 datapath behavior.
            y <= {avg_val[7:2], 2'b00};

            // Shift in the new sample for use on later cycles.
            x_d4 <= x_d3;
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule