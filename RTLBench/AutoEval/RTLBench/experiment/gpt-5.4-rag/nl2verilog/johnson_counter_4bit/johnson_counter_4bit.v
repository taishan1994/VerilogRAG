module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // 4-bit Johnson counter
    // On reset, initialize to 4'b0000
    // On each clock edge, shift right and feed back inverted LSB into MSB
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 4'b0000;
        else
            q <= {~q[0], q[3:1]};
    end

endmodule