module bcd_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    output reg  [3:0] q
);

    // 4-bit BCD counter
    // - Asynchronous active-high reset
    // - Counts from 0 to 9 when enable is high
    // - Wraps from 9 back to 0
    // - Holds its current value when enable is low
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'd0;
        end else if (en) begin
            if (q == 4'd9)
                q <= 4'd0;
            else
                q <= q + 4'd1;
        end else begin
            q <= q;
        end
    end

endmodule