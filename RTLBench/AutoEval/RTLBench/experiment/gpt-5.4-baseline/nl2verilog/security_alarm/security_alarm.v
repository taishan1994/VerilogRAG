module security_alarm (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire disarm,
    output reg  alarm
);

    // Alarm control logic:
    // - Reset clears the alarm
    // - Disarm clears the alarm
    // - Sensor triggers the alarm when not disarmed
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            alarm <= 1'b0;
        end else if (disarm) begin
            alarm <= 1'b0;
        end else if (sensor) begin
            alarm <= 1'b1;
        end else begin
            alarm <= alarm;
        end
    end

endmodule