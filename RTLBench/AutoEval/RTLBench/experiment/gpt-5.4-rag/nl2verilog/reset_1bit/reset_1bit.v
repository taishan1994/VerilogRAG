module reset_1bit(clk, rst, d, q);
input clk;  // 1-bit clock input
input rst;  // asynchronous reset input
input d;    // 1-bit data input
output reg q; // 1-bit output

// D flip-flop with asynchronous active-high reset
always @(posedge clk or posedge rst)
begin
 if (rst == 1'b1)
  q <= 1'b0;
 else
  q <= d;
end

endmodule