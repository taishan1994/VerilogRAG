module security_alarm (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire disarm,
    output reg  alarm
);

    // Synchronous security alarm logic:
    // - Reset clears the alarm
    // - Disarm suppresses/clears the alarm
    // - Alarm is asserted when sensor is active and disarm is not active
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            alarm <= 1'b0;
        end else if (disarm) begin
            alarm <= 1'b0;
        end else if (sensor) begin
            alarm <= 1'b1;
        end else begin
            alarm <= 1'b0;
        end
    end

endmodule