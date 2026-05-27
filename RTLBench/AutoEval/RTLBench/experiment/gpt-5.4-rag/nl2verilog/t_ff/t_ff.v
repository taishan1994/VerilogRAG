module t_ff (
    clk,
    rst,
    t,
    q
);

    input  clk;
    input  rst;
    input  t;
    output reg q;

    // Synchronous T flip-flop with synchronous reset
    always @(posedge clk) begin
        if (rst)
            q <= 1'b0;
        else if (t)
            q <= ~q;
        else
            q <= q;
    end

endmodule