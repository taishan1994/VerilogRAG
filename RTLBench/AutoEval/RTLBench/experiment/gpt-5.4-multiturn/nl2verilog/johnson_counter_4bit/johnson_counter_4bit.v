module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // 4-bit Johnson counter
    // On reset, initialize counter to 4'b0000
    // On each clock edge, shift left and feed inverted MSB into LSB
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else begin
            q <= {q[2:0], ~q[3]};
        end
    end

endmodule