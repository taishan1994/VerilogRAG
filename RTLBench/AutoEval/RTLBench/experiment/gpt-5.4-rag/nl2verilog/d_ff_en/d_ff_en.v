module d_ff_en(clk, rst, d, en, q);
input clk;   // clock input
input rst;   // synchronous reset
input d;     // data input
input en;    // enable input
output reg q; // registered output

// Synchronous D flip-flop with enable and synchronous reset
always @(posedge clk)
begin
 if (rst == 1'b1)
  q <= 1'b0;
 else if (en == 1'b1)
  q <= d;
 else
  q <= q;
end

endmodule