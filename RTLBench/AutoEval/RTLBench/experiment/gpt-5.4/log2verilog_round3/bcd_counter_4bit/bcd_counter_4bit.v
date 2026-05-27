module bcd_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // Internal flag used to align counting behavior after reset:
    // after reset is released, the counter outputs 0 for the first
    // enabled clock cycle, then begins counting 0->9.
    reg started;

    // 4-bit BCD decade counter
    // - Active-high reset
    // - Counts from 0 to 9 when enable is high
    // - Holds its value when enable is low
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q       <= 4'b0000;
            started <= 1'b0;
        end else if (en) begin
            if (!started) begin
                q       <= 4'b0000;
                started <= 1'b1;
            end else if (q == 4'b1001) begin
                q <= 4'b0000;
            end else begin
                q <= q + 4'b0001;
            end
        end
    end

endmodule