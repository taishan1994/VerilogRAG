module smart_light_controller (
    clk,
    rst,
    switch,
    light_sensor,
    light_on,
    level
);

input  clk;
input  rst;
input  switch;
input  light_sensor;
output reg       light_on;
output reg [2:0] level;

// Smart home lighting controller
// Behavior:
// 1. rst = 1 : reset controller, turn light OFF and clear brightness level.
// 2. switch = 1 : manual mode, light is forced ON at maximum brightness.
// 3. switch = 0 : automatic mode.
//    - if light_sensor = 1, light turns ON and brightness level automatically
//      steps through 0~7 on each clock.
//    - if light_sensor = 0, light turns OFF and brightness returns to 0.
//
// Note:
// The brightness level is registered so that automatic adjustment can be
// observed across clock cycles.

always @(posedge clk or posedge rst) begin
    if (rst) begin
        light_on <= 1'b0;
        level    <= 3'b000;
    end else begin
        if (switch) begin
            // Manual mode: force light ON with full brightness
            light_on <= 1'b1;
            level    <= 3'b111;
        end else begin
            // Automatic mode
            if (light_sensor) begin
                light_on <= 1'b1;
                level    <= level + 3'b001;
            end else begin
                light_on <= 1'b0;
                level    <= 3'b000;
            end
        end
    end
end

endmodule