module d_ff (
    input  wire clk,  // Clock input
    input  wire rst,  // Synchronous reset input
    input  wire d,    // Data input
    output reg  q     // Registered output
);

    // Synchronous D flip-flop with active-high reset
    always @(posedge clk) begin
        if (rst)
            q <= 1'b0;
        else
            q <= d;
    end

endmodule