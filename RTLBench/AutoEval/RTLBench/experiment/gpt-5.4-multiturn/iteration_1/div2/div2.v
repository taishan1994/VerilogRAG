// 2-divider module
// Divides the input clock by 2 using a toggle flip-flop.
// Active-high synchronous reset.

module div2 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

always @(posedge clk) begin
    if (rst)
        clk_out <= 1'b0;
    else
        clk_out <= ~clk_out;
end

endmodule