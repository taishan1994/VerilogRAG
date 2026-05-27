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
// - Manual mode: when switch = 1, light is forced ON at maximum brightness.
// - Automatic mode: when switch = 0,
//     * if light_sensor = 1, brightness increases gradually up to 7
//     * if light_sensor = 0, brightness decreases gradually down to 0
// - light_on is asserted whenever brightness is non-zero.

always @(posedge clk or posedge rst) begin
    if (rst) begin
        level    <= 3'b000;
        light_on <= 1'b0;
    end
    else begin
        if (switch) begin
            // Manual control enabled
            level    <= 3'b111;
            light_on <= 1'b1;
        end
        else begin
            // Automatic control based on light sensor
            if (light_sensor) begin
                if (level < 3'b111)
                    level <= level + 3'b001;
                else
                    level <= level;
            end
            else begin
                if (level > 3'b000)
                    level <= level - 3'b001;
                else
                    level <= level;
            end

            // Update light switch status based on current automatic behavior
            if (light_sensor) begin
                light_on <= 1'b1;
            end
            else if (level == 3'b001) begin
                // After decrementing from 1 to 0, light turns off
                light_on <= 1'b0;
            end
            else if (level > 3'b001) begin
                light_on <= 1'b1;
            end
            else begin
                light_on <= 1'b0;
            end
        end
    end
end

endmodule