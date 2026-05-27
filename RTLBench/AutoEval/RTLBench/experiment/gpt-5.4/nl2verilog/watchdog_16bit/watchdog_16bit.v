module watchdog_16bit (
    input  wire clk,
    input  wire rst,
    input  wire en,
    output reg  timeout
);

    // 16-bit counter for watchdog timing
    reg [15:0] counter;

    // Watchdog timer:
    // - Resets counter and timeout on rst
    // - Counts while en is high
    // - Asserts timeout for one clock cycle when counter reaches 16'hFFFF
    // - Clears counter and timeout when en is low
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter  <= 16'd0;
            timeout  <= 1'b0;
        end else begin
            if (en) begin
                if (counter == 16'hFFFF) begin
                    counter  <= 16'd0;
                    timeout  <= 1'b1;
                end else begin
                    counter  <= counter + 16'd1;
                    timeout  <= 1'b0;
                end
            end else begin
                counter  <= 16'd0;
                timeout  <= 1'b0;
            end
        end
    end

endmodule