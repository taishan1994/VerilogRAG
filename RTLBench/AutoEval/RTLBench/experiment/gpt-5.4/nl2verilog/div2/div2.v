module div2 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // Divide-by-2 clock generator
    // Asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            clk_out <= 1'b0;
        else
            clk_out <= ~clk_out;
    end

endmodule