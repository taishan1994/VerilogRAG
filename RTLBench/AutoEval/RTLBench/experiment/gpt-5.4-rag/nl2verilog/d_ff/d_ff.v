module d_ff (
    clk,
    rst,
    d,
    q
);

input  clk;  // Clock input
input  rst;  // Synchronous reset input
input  d;    // Data input
output reg q; // Flip-flop output

// Synchronous D flip-flop with active-high synchronous reset
always @(posedge clk) begin
    if (rst == 1'b1)
        q <= 1'b0;
    else
        q <= d;
end

endmodule