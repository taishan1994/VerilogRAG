module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // 4-bit Johnson counter
    // On reset, initialize to 4'b0000
    // On each rising clock edge, shift right and feed back inverted LSB
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else begin
            q <= {~q[0], q[3:1]};
        end
    end

endmodule