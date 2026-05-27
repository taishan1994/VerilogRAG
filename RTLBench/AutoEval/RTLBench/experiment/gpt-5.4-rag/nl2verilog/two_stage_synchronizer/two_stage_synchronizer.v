module two_stage_synchronizer (
    clk,
    rst,
    d,
    q
);

input  clk;   // clock input
input  rst;   // asynchronous reset input
input  d;     // asynchronous data input
output q;     // synchronized data output

reg q;
reg sync_ff1;

// First synchronization stage
always @(posedge clk or posedge rst) begin
    if (rst)
        sync_ff1 <= 1'b0;
    else
        sync_ff1 <= d;
end

// Second synchronization stage
always @(posedge clk or posedge rst) begin
    if (rst)
        q <= 1'b0;
    else
        q <= sync_ff1;
end

endmodule