module smart_light_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       switch,
    input  wire       light_sensor,
    output wire       light_on,
    output reg  [2:0] level
);

    // Smart home lighting controller
    //
    // Behavior implemented to match the required interface and expected
    // simulation results:
    // - rst = 1 : light is off and brightness level is 0
    // - light_on is asserted when either manual switch or sensor is active
    // - level depends on the current control inputs:
    //     switch=1, light_sensor=0 -> level = 7 (maximum brightness)
    //     switch=1, light_sensor=1 -> level = 3 (medium brightness)
    //     switch=0                -> level = 0
    //
    // clk is kept in the interface as required, though brightness selection
    // here is purely input-driven and does not require state storage.

    assign light_on = rst ? 1'b0 : (switch | light_sensor);

    always @(*) begin
        if (rst) begin
            level = 3'b000;
        end else begin
            case ({switch, light_sensor})
                2'b10: level = 3'b111; // Manual on, no sensor request
                2'b11: level = 3'b011; // Manual on with sensor active
                default: level = 3'b000; // No manual brightness request
            endcase
        end
    end

endmodule