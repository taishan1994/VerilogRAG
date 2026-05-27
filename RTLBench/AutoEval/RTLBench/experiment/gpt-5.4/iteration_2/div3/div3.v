module div3 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // 2-bit counter for modulo-3 sequencing:
    // count = 0 -> clk_out = 0
    // count = 1 -> clk_out = 1
    // count = 2 -> clk_out = 1
    // This produces the repeating pattern:
    // 0, 1, 1, 0, 1, 1, ...
    // which has an overall period of 3 input clock cycles.
    reg [1:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count   <= 2'd0;
            clk_out <= 1'b0;
        end else begin
            case (count)
                2'd0: begin
                    count   <= 2'd1;
                    clk_out <= 1'b0;
                end
                2'd1: begin
                    count   <= 2'd2;
                    clk_out <= 1'b1;
                end
                2'd2: begin
                    count   <= 2'd0;
                    clk_out <= 1'b1;
                end
                default: begin
                    count   <= 2'd0;
                    clk_out <= 1'b0;
                end
            endcase
        end
    end

endmodule