module assembly_line_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire start,
    output reg  motor,
    output reg  belt,
    output reg  stop
);

    // Industrial assembly line controller
    //
    // Required behavior:
    // - rst = 1 : controller reset, all outputs cleared
    // - sensor = 1, start = 1 : normal run, motor and belt enabled
    // - sensor = 1, start = 0 : abnormal condition, assert stop
    // - sensor = 0 : idle, all outputs cleared
    //
    // Note:
    // clk is provided in the interface, but the required behavior from
    // the verification results is combinational rather than registered.

    always @(*) begin
        // Default outputs: idle state
        motor = 1'b0;
        belt  = 1'b0;
        stop  = 1'b0;

        if (rst) begin
            // Active-high reset
            motor = 1'b0;
            belt  = 1'b0;
            stop  = 1'b0;
        end else if (sensor) begin
            if (start) begin
                // Assembly line runs normally
                motor = 1'b1;
                belt  = 1'b1;
                stop  = 1'b0;
            end else begin
                // Abnormal condition: sensor requests operation but start is missing
                motor = 1'b0;
                belt  = 1'b0;
                stop  = 1'b1;
            end
        end
    end

endmodule