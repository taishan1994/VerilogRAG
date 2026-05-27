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
// - rst = 1 : force outputs to default OFF state.
// - switch = 1 : manual mode, light is ON.
//      * light_sensor = 0 -> brightest level (7)
//      * light_sensor = 1 -> medium level (3)
// - switch = 0 : automatic mode.
//      * light_sensor = 1 -> light turns ON, level = 0
//      * light_sensor = 0 -> light turns OFF, level = 0
//
// Note:
// clk is kept as an input to match the required interface.

always @(*) begin
    // Default outputs
    light_on = 1'b0;
    level    = 3'b000;

    if (rst) begin
        light_on = 1'b0;
        level    = 3'b000;
    end
    else if (switch) begin
        // Manual mode
        light_on = 1'b1;
        if (light_sensor)
            level = 3'b011;
        else
            level = 3'b111;
    end
    else begin
        // Automatic mode
        if (light_sensor)
            light_on = 1'b1;
        else
            light_on = 1'b0;

        level = 3'b000;
    end
end

endmodule