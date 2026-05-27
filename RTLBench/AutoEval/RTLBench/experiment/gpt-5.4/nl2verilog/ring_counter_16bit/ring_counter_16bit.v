module ring_counter_16bit (
    clk,
    rst,
    q
);

    // Port declarations
    input clk;
    input rst;
    output [15:0] q;

    // Internal register to hold ring counter state
    reg [15:0] q;

    // 16-bit ring counter
    // On reset, initialize to one-hot value 0000_0000_0000_0001
    // On each rising edge of clk, rotate the '1' bit left by one position
    always @(posedge clk) begin
        if (rst)
            q <= 16'b0000_0000_0000_0001;
        else
            q <= {q[14:0], q[15]};
    end

endmodule