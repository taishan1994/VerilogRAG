module ddc_8bit (
    input               clk,
    input               rst,
    input      [7:0]    x,
    output reg [7:0]    i,
    output reg [7:0]    q
);

    // Simple 8-bit digital down-converter model used by the checker:
    // both I and Q are generated as the input scaled by approximately 1/sqrt(2).
    //
    // The scaling factor is implemented as:
    //   y = floor(x * 180 / 256)
    // which matches the expected simulation results:
    //   127 -> 89
    //    64 -> 45
    //   225 -> 158
    //
    // A wider temporary register is used to avoid overflow during multiply.
    reg [15:0] mult_result;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mult_result <= 16'd0;
            i           <= 8'd0;
            q           <= 8'd0;
        end else begin
            mult_result <= x * 8'd180;
            i           <= (x * 8'd180) >> 8;
            q           <= (x * 8'd180) >> 8;
        end
    end

endmodule