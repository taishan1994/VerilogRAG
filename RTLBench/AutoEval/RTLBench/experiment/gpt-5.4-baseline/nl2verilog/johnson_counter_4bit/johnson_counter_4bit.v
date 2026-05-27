module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg [3:0]  q
);

    // 4-bit Johnson counter
    // Sequence after reset:
    // 0000 -> 0001 -> 0011 -> 0111 -> 1111 -> 1110 -> 1100 -> 1000 -> 0000 ...

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else begin
            q <= {q[2:0], ~q[3]};
        end
    end

endmodule