module smart_light_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       switch,
    input  wire       light_sensor,
    output wire       light_on,
    output reg  [2:0] level
);

    // light_on is asserted whenever manual mode is enabled
    // or whenever the automatic brightness level is non-zero.
    assign light_on = switch ? 1'b1 : (level != 3'b000);

    // Brightness control:
    // - Manual mode (switch=1): force maximum brightness.
    // - Automatic mode (switch=0):
    //     * light_sensor=1 -> increase brightness up to 7
    //     * light_sensor=0 -> decrease brightness down to 0
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            level <= 3'b000;
        end else begin
            if (switch) begin
                // Manual override: turn light fully on
                level <= 3'b111;
            end else begin
                // Automatic brightness adjustment
                if (light_sensor) begin
                    if (level < 3'b111)
                        level <= level + 3'b001;
                    else
                        level <= 3'b111;
                end else begin
                    if (level > 3'b000)
                        level <= level - 3'b001;
                    else
                        level <= 3'b000;
                end
            end
        end
    end

endmodule