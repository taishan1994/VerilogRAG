module ddc_8bit (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   i,
    output reg [7:0]   q
);

    // 8-bit digital down-converter simplified behavioral model.
    //
    // This implementation generates I and Q as the input scaled by
    // approximately 1/sqrt(2) using:
    //
    //   y = (x * 180) >>> 8
    //
    // where x is treated as a signed 8-bit two's-complement value.
    //
    // Example:
    //   x = -128 -> y = -90
    //
    // Outputs are registered on the rising edge of clk and cleared by rst.

    reg signed [15:0] mult_result;
    reg signed [7:0]  scaled_value;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mult_result  <= 16'sd0;
            scaled_value <= 8'sd0;
            i            <= 8'd0;
            q            <= 8'd0;
        end else begin
            mult_result  = $signed(x) * 16'sd180;
            scaled_value = mult_result >>> 8;

            i <= scaled_value[7:0];
            q <= scaled_value[7:0];
        end
    end

endmodule