// 16-bit watchdog timer
// - Counts clock cycles while enabled
// - Asserts timeout when the 16-bit counter reaches its maximum value
// - Timeout remains asserted until reset or disable

module watchdog_16bit (
    input  wire clk,
    input  wire rst,
    input  wire en,
    output reg  timeout
);

    reg [15:0] counter;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter  <= 16'd0;
            timeout  <= 1'b0;
        end else begin
            if (!en) begin
                counter  <= 16'd0;
                timeout  <= 1'b0;
            end else begin
                if (!timeout) begin
                    counter <= counter + 16'd1;
                    if (counter == 16'hFFFF) begin
                        timeout <= 1'b1;
                    end
                end
            end
        end
    end

endmodule