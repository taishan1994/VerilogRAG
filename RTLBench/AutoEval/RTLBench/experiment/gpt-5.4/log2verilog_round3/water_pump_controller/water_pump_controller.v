module water_pump_controller (
    input  clk,
    input  rst,
    input  water_level,
    input  manual,
    output reg pump
);

    // Pump control:
    // - Turn ON when water_level = 0
    // - Turn ON when manual = 1
    // - Otherwise turn OFF
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pump <= 1'b0;
        end else begin
            if ((water_level == 1'b0) || (manual == 1'b1))
                pump <= 1'b1;
            else
                pump <= 1'b0;
        end
    end

endmodule