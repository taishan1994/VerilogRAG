module smart_light_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       switch,
    input  wire       light_sensor,
    output reg        light_on,
    output reg  [2:0] level
);

    // Smart home lighting controller
    //
    // Behavior:
    // - rst = 1: turn light off and clear brightness level to 0
    // - switch = 1: manual mode, light is forced on at maximum brightness
    // - switch = 0 and light_sensor = 1: automatic mode, brightness level
    //   steps through 0 to 7 on each clock cycle
    // - switch = 0 and light_sensor = 0: light is off and brightness is 0
    //
    // Notes:
    // - A clocked process is used because the automatic brightness level
    //   changes over time.
    // - Verilog-2001 syntax is used.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            light_on <= 1'b0;
            level    <= 3'b000;
        end else begin
            if (switch) begin
                // Manual mode: force light on at full brightness
                light_on <= 1'b1;
                level    <= 3'b111;
            end else if (light_sensor) begin
                // Automatic mode: light on, brightness adjusts from 0 to 7
                light_on <= 1'b1;
                level    <= level + 3'b001;
            end else begin
                // No request: turn light off
                light_on <= 1'b0;
                level    <= 3'b000;
            end
        end
    end

endmodule