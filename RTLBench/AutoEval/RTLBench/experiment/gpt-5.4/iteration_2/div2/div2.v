module div2 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // Divide-by-2 clock generator
    // Synchronous active-high reset:
    // - When rst is asserted, clk_out is driven low on the next rising edge of clk.
    // - Otherwise, clk_out toggles on each rising edge of clk.
    always @(posedge clk) begin
        if (rst)
            clk_out <= 1'b0;
        else
            clk_out <= ~clk_out;
    end

endmodule