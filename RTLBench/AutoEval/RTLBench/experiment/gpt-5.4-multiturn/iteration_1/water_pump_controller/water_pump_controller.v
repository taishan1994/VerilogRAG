module water_pump_controller (
    input  wire clk,
    input  wire rst,
    input  wire water_level,
    input  wire manual,
    output reg  pump
);

    // Pump control:
    // - Turn on pump when water level is low (water_level = 0)
    // - Turn on pump when manual override is enabled (manual = 1)
    // - Reset forces pump off
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pump <= 1'b0;
        end else begin
            pump <= (~water_level) | manual;
        end
    end

endmodule