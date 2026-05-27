module water_pump_controller (
    input  clk,
    input  rst,
    input  water_level,
    input  manual,
    output reg pump
);

    // Pump control logic:
    // - Turn pump ON when water_level = 0
    // - Turn pump ON when manual = 1
    // - Otherwise turn pump OFF
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pump <= 1'b0;
        end else begin
            pump <= (~water_level) | manual;
        end
    end

endmodule