module d_ff (
    input  wire clk,
    input  wire rst,
    input  wire d,
    output reg  q
);

    // Synchronous D flip-flop with active-high synchronous reset
    always @(posedge clk) begin
        if (rst)
            q <= 1'b0;
        else
            q <= d;
    end

endmodule