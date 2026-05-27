module smart_light_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       switch,
    input  wire       light_sensor,
    output wire       light_on,
    output reg  [2:0] level
);

    // Light output control:
    // - Manual mode: switch directly turns the light on.
    // - Automatic mode: light_sensor can also request the light to turn on.
    assign light_on = switch | light_sensor;

    // Brightness level control:
    // - Reset clears the brightness level.
    // - When the light sensor is active, the level ramps up from 0 to 7.
    // - When the light sensor is inactive, the level returns to 0.
    // - The manual switch does not force the brightness level; it only enables
    //   manual light activation through light_on.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            level <= 3'b000;
        end else begin
            if (light_sensor) begin
                if (level < 3'b111)
                    level <= level + 3'b001;
                else
                    level <= 3'b111;
            end else begin
                level <= 3'b000;
            end
        end
    end

endmodule