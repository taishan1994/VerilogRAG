module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // Initialize the counter state so simulation starts at 4'b0000
    // even if reset is not asserted at time 0.
    initial begin
        q = 4'b0000;
    end

    // 4-bit Johnson counter
    // Sequence: 0000 -> 1000 -> 1100 -> 1110 -> 1111 -> 0111 -> 0011 -> 0001 -> 0000
    // On reset, initialize to 4'b0000.
    // On each rising clock edge, shift right and feed back the inverted LSB into the MSB.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else begin
            q <= {~q[0], q[3:1]};
        end
    end

endmodule