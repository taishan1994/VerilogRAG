module water_pump_controller (
    input  wire clk,
    input  wire rst,
    input  wire water_level,
    input  wire manual,
    output reg  pump
);

    // Pump control:
    // - Turn ON when water_level = 0
    // - Turn ON when manual = 1
    // - Otherwise turn OFF
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pump <= 1'b0;
        end else begin
            pump <= (~water_level) | manual;
        end
    end

endmodule