module ring_counter_16bit (
    input  wire       clk,
    input  wire       rst,
    output reg [15:0] q
);

    // 16-bit ring counter
    // Reset state: 0000_0000_0000_0001
    // On each rising edge of clk, rotate the single '1' bit toward MSB:
    // 0001 -> 8000 -> 4000 -> 2000 -> ... -> 0001
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 16'h0001;
        end else begin
            q <= {q[0], q[15:1]};
        end
    end

endmodule