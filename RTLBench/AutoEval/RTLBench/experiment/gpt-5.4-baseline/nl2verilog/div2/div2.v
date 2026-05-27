module div2 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // Divide-by-2 clock generator
    // clk_out toggles on each rising edge of clk
    // rst asynchronously resets clk_out to 1'b0
    always @(posedge clk or posedge rst) begin
        if (rst)
            clk_out <= 1'b0;
        else
            clk_out <= ~clk_out;
    end

endmodule