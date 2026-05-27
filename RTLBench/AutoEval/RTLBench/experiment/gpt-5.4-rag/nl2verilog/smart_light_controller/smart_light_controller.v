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

    // Behavior:
    // - rst = 1 : turn light off and clear brightness level
    // - switch = 1 : manual mode, light forced on at maximum brightness
    // - switch = 0 : automatic mode
    //      * light_sensor = 1 : increase brightness gradually up to 7
    //      * light_sensor = 0 : decrease brightness gradually down to 0

    always @(posedge clk) begin
        if (rst) begin
            light_on <= 1'b0;
            level    <= 3'b000;
        end
        else if (switch) begin
            // Manual mode
            light_on <= 1'b1;
            level    <= 3'b111;
        end
        else begin
            // Automatic mode
            if (light_sensor) begin
                // Increase brightness up to maximum
                if (level < 3'b111)
                    level <= level + 3'b001;
                else
                    level <= level;
            end
            else begin
                // Decrease brightness down to minimum
                if (level > 3'b000)
                    level <= level - 3'b001;
                else
                    level <= level;
            end

            // Light is on whenever brightness is non-zero,
            // or when the sensor requests illumination.
            if (light_sensor || (level != 3'b000))
                light_on <= 1'b1;
            else
                light_on <= 1'b0;
        end
    end

endmodule