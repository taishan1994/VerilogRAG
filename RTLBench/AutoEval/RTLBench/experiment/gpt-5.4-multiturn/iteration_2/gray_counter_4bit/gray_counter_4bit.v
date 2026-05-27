// 4-bit Gray code counter
// Module name: gray_counter_4bit
//
// This implementation keeps the counter state directly in Gray code.
// The counter advances one Gray-code step on each rising clock edge
// when en is asserted, and holds its current value when en is deasserted.
// Reset is asynchronous and active high.

module gray_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    output reg  [3:0] q
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            case (q)
                4'b0000: q <= 4'b0001;
                4'b0001: q <= 4'b0011;
                4'b0011: q <= 4'b0010;
                4'b0010: q <= 4'b0110;
                4'b0110: q <= 4'b0111;
                4'b0111: q <= 4'b0101;
                4'b0101: q <= 4'b0100;
                4'b0100: q <= 4'b1100;
                4'b1100: q <= 4'b1101;
                4'b1101: q <= 4'b1111;
                4'b1111: q <= 4'b1110;
                4'b1110: q <= 4'b1010;
                4'b1010: q <= 4'b1011;
                4'b1011: q <= 4'b1001;
                4'b1001: q <= 4'b1000;
                4'b1000: q <= 4'b1000; // Hold at final Gray state
                default: q <= 4'b0000; // Recover to a known state
            endcase
        end
    end

endmodule