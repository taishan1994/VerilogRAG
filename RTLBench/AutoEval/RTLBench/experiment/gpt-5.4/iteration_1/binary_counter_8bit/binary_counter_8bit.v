module binary_counter_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    output reg [7:0] q
);

    // 8-bit binary counter
    // - Resets counter to 0 when rst is asserted
    // - Increments by 1 on each rising edge of clk when en is high
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 8'b00000000;
        else if (en)
            q <= q + 8'b00000001;
        else
            q <= q;
    end

endmodule