module d_ff(
    clk,
    rst,
    d,
    q
);

input clk;   // 1-bit clock input
input rst;   // synchronous reset input
input d;     // 1-bit data input
output reg q; // 1-bit registered output

// Synchronous D flip-flop with active-high reset
always @(posedge clk)
begin
    if (rst == 1'b1)
        q <= 1'b0;
    else
        q <= d;
end

endmodule