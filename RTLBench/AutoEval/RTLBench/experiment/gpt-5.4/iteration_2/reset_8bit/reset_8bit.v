module reset_8bit (
    input        clk,
    input        rst,
    input  [7:0] d,
    output reg [7:0] q
);

    // 8-bit D flip-flop with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 8'b00000000;
        else
            q <= d;
    end

endmodule