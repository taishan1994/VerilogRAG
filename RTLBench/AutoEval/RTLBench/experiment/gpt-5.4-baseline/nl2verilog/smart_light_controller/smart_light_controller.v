module smart_light_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       switch,
    input  wire       light_sensor,
    output reg        light_on,
    output reg [2:0]  level
);

    // Behavior:
    // - rst: synchronous reset, clears outputs
    // - switch = 1: manual mode, light forced ON at maximum brightness
    // - switch = 0: automatic mode
    //     * light_sensor = 1 -> increase brightness gradually up to 7
    //     * light_sensor = 0 -> decrease brightness gradually down to 0

    always @(posedge clk) begin
        if (rst) begin
            light_on <= 1'b0;
            level    <= 3'b000;
        end else begin
            if (switch) begin
                // Manual control enabled: force light fully on
                light_on <= 1'b1;
                level    <= 3'b111;
            end else begin
                // Automatic brightness adjustment
                if (light_sensor) begin
                    if (level < 3'b111)
                        level <= level + 3'b001;
                    else
                        level <= level;
                end else begin
                    if (level > 3'b000)
                        level <= level - 3'b001;
                    else
                        level <= level;
                end

                // Light is considered ON whenever brightness is non-zero
                if (light_sensor || (level > 3'b001))
                    light_on <= 1'b1;
                else if (!light_sensor && (level <= 3'b001))
                    light_on <= 1'b0;
            end
        end
    end

endmodule