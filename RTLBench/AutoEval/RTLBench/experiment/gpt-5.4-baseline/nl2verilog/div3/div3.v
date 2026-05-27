// Module: div3
// Description:
//   Simple divide-by-3 clock divider.
//   clk_out completes one full period every 3 input clock cycles.
//   Duty cycle is not 50%; clk_out is high for 1 input clock cycle
//   and low for 2 input clock cycles.

module div3 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    reg [1:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count   <= 2'd0;
            clk_out <= 1'b0;
        end else begin
            if (count == 2'd2)
                count <= 2'd0;
            else
                count <= count + 2'd1;

            if (count == 2'd0)
                clk_out <= 1'b1;
            else
                clk_out <= 1'b0;
        end
    end

endmodule