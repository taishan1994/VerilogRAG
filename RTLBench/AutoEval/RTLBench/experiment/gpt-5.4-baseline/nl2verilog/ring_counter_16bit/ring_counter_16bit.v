module ring_counter_16bit (
    input  wire       clk,
    input  wire       rst,
    output reg [15:0] q
);

    // 16-bit ring counter
    // On reset, initialize to one-hot state: 16'b0000_0000_0000_0001
    // On each rising edge of clk, rotate left by 1 bit.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 16'b0000_0000_0000_0001;
        end else begin
            q <= {q[14:0], q[15]};
        end
    end

endmodule