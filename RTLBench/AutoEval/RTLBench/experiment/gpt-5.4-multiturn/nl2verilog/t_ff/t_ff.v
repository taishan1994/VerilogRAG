module t_ff (
    input  wire clk,
    input  wire rst,
    input  wire t,
    output reg  q
);

    // Synchronous T flip-flop with synchronous active-high reset
    always @(posedge clk) begin
        if (rst)
            q <= 1'b0;
        else if (t)
            q <= ~q;
        else
            q <= q;
    end

endmodule