module bcd_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // 4-bit BCD counter: counts 0 to 9, then wraps to 0
    always @(posedge clk) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            if (q == 4'b1001)
                q <= 4'b0000;
            else
                q <= q + 4'b0001;
        end
    end

endmodule