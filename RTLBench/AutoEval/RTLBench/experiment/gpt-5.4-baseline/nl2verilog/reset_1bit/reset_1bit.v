module reset_1bit (
    input  wire clk,
    input  wire rst,
    input  wire d,
    output reg  q
);

    // 1-bit register with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 1'b0;
        else
            q <= d;
    end

endmodule