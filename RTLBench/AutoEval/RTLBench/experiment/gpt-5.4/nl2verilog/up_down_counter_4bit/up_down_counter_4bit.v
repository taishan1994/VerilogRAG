module up_down_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    input        up_down,
    output reg [3:0] q
);

    // 4-bit up/down counter with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            if (up_down) begin
                q <= q + 4'b0001;  // Count up
            end else begin
                q <= q - 4'b0001;  // Count down
            end
        end
    end

endmodule