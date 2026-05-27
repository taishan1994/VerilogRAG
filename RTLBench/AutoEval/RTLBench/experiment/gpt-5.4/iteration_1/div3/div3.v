module div3 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // 2-bit counter is sufficient for modulo-3 counting.
    reg [1:0] count;

    // Divide-by-3 clock generation.
    // clk_out produces a one-clock-cycle-wide pulse every 3 input clocks:
    // 0, 0, 1, 0, 0, 1, ...
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count   <= 2'd0;
            clk_out <= 1'b0;
        end else begin
            if (count == 2'd2) begin
                count   <= 2'd0;
                clk_out <= 1'b1;
            end else begin
                count   <= count + 2'd1;
                clk_out <= 1'b0;
            end
        end
    end

endmodule