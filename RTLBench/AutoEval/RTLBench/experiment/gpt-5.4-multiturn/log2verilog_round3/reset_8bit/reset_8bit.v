module reset_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] d,
    output reg  [7:0] q
);

    // 8-bit register with synchronous active-high reset
    always @(posedge clk) begin
        if (rst)
            q <= 8'b00000000;
        else
            q <= d;
    end

endmodule