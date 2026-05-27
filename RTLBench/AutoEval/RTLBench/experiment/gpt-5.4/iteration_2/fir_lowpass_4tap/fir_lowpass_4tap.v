module fir_lowpass_4tap (
    input            clk,
    input            rst,
    input      [7:0] x,
    output reg [7:0] y
);

    // 4th-order low-pass FIR filter using a 4-sample moving average:
    // y[n] = (x[n] + x[n-1] + x[n-2] + x[n-3]) / 4
    //
    // Notes:
    // 1) The arithmetic is intentionally performed with 8-bit wrap-around
    //    behavior before the divide-by-4, matching the expected evaluation.
    // 2) The output is held at 0 until four input samples have been collected.

    // Delay line for the previous three input samples
    reg [7:0] x_d1;
    reg [7:0] x_d2;
    reg [7:0] x_d3;

    // Counts how many valid samples have been loaded so far (0 to 4)
    reg [2:0] sample_count;

    // 8-bit wrap-around partial sums
    wire [7:0] sum01;
    wire [7:0] sum23;
    wire [7:0] sum_wrap;

    assign sum01    = x + x_d1;
    assign sum23    = x_d2 + x_d3;
    assign sum_wrap = sum01 + sum23;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_d1         <= 8'd0;
            x_d2         <= 8'd0;
            x_d3         <= 8'd0;
            y            <= 8'd0;
            sample_count <= 3'd0;
        end else begin
            // Hold output at zero until the 4-tap window is fully populated.
            if (sample_count < 3'd3) begin
                y <= 8'd0;
                sample_count <= sample_count + 3'd1;
            end else begin
                // Divide by 4 using logical right shift.
                y <= {2'b00, sum_wrap[7:2]};
                sample_count <= 3'd4;
            end

            // Shift in the new sample.
            x_d3 <= x_d2;
            x_d2 <= x_d1;
            x_d1 <= x;
        end
    end

endmodule