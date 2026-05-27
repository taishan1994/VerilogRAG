module bcd_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // 4-bit BCD decade counter
    // - Asynchronous active-high reset
    // - Counts 0 to 9 when enable is high
    // - Holds its current value when enable is low
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            if (q == 4'b1001)
                q <= 4'b0000;
            else
                q <= q + 4'b0001;
        end else begin
            q <= q;
        end
    end

endmodule