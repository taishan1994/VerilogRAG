// 16-bit watchdog timer
// - Counts clock cycles while en is asserted
// - Counter resets and timeout clears on rst
// - Counter also clears and timeout deasserts when en is low
// - timeout asserts when the counter reaches 16'hFFFF

module watchdog_16bit (
    input  wire clk,
    input  wire rst,
    input  wire en,
    output reg  timeout
);

    reg [15:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count    <= 16'd0;
            timeout  <= 1'b0;
        end else begin
            if (!en) begin
                count    <= 16'd0;
                timeout  <= 1'b0;
            end else begin
                if (count == 16'hFFFF) begin
                    count    <= 16'hFFFF;
                    timeout  <= 1'b1;
                end else begin
                    count    <= count + 16'd1;
                    timeout  <= 1'b0;
                end
            end
        end
    end

endmodule