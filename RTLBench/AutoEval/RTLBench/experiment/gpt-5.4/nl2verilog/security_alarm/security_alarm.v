module security_alarm (
    clk,
    rst,
    sensor,
    disarm,
    alarm
);

    // Port declarations
    input  clk;
    input  rst;
    input  sensor;
    input  disarm;
    output reg alarm;

    // Alarm control logic
    // - Reset clears the alarm
    // - Disarm forces the alarm low
    // - Sensor triggers the alarm when disarm is not asserted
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