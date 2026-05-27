module reset_1bit (
    input  wire clk,
    input  wire rst,
    input  wire d,
    output reg  q
);

    // Single-bit register with synchronous active-high reset
    always @(posedge clk) begin
        if (rst)
            q <= 1'b0;
        else
            q <= d;
    end

endmodule