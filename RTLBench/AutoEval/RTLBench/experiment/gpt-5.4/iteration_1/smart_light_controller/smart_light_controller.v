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
// 1. Reset clears the brightness level and turns the light off.
// 2. Automatic brightness control:
//    - When light_sensor = 1, brightness level increases step-by-step up to 7.
//    - When light_sensor = 0, brightness level returns to 0.
// 3. Manual switch control:
//    - When switch = 1, the light is forced ON.
//    - The brightness level is still maintained by the automatic logic.
// 4. In automatic mode (switch = 0), light_on follows the sensor state.

always @(posedge clk or posedge rst) begin
    if (rst) begin
        level <= 3'b000;
    end
    else begin
        if (light_sensor) begin
            if (level < 3'b111)
                level <= level + 3'b001;
            else
                level <= 3'b111;
        end
        else begin
            level <= 3'b000;
        end
    end
end

always @(*) begin
    if (switch)
        light_on = 1'b1;
    else if (light_sensor)
        light_on = 1'b1;
    else
        light_on = 1'b0;
end

endmodule