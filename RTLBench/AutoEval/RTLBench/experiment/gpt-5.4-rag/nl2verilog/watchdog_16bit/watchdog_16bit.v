module watchdog_16bit (
    input  wire clk,
    input  wire rst,
    input  wire en,
    output reg  timeout
);

    // 16-bit counter for watchdog timing
    reg [15:0] counter;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter  <= 16'd0;
            timeout  <= 1'b0;
        end else begin
            if (en) begin
                // Once timeout occurs, hold it asserted until reset or disable
                if (!timeout) begin
                    if (counter == 16'hFFFF) begin
                        counter <= 16'd0;
                        timeout <= 1'b1;
                    end else begin
                        counter <= counter + 16'd1;
                        timeout <= 1'b0;
                    end
                end else begin
                    counter <= 16'd0;
                    timeout <= 1'b1;
                end
            end else begin
                // Disable clears the watchdog state
                counter  <= 16'd0;
                timeout  <= 1'b0;
            end
        end
    end

endmodule