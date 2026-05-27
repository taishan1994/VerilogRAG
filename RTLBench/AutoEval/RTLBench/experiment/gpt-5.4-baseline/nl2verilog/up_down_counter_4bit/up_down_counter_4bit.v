// 4-bit up/down counter
// - Synchronous operation on rising edge of clk
// - Active-high reset
// - Counts up when up_down = 1
// - Counts down when up_down = 0
// - Holds value when en = 0

module up_down_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    input        up_down,
    output reg [3:0] q
);

always @(posedge clk) begin
    if (rst) begin
        q <= 4'b0000;
    end else if (en) begin
        if (up_down) begin
            q <= q + 4'b0001;
        end else begin
            q <= q - 4'b0001;
        end
    end
end

endmodule