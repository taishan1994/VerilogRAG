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
    // Behavior:
    // - Asynchronous reset is active-low:
    //     rst = 0 -> motor=0, belt=0, stop=0
    // - Normal operation:
    //     sensor=1 and start=1 -> motor=1, belt=1, stop=0
    // - Abnormal condition:
    //     sensor=1 and start=0 -> motor=0, belt=0, stop=1
    // - Idle condition:
    //     sensor=0 -> motor=0, belt=0, stop=0
    //
    // Outputs are registered and updated on the rising edge of clk,
    // with an asynchronous active-low reset.

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            motor <= 1'b0;
            belt  <= 1'b0;
            stop  <= 1'b0;
        end else begin
            if (sensor) begin
                if (start) begin
                    // Assembly line starts and runs normally
                    motor <= 1'b1;
                    belt  <= 1'b1;
                    stop  <= 1'b0;
                end else begin
                    // Abnormal condition detected
                    motor <= 1'b0;
                    belt  <= 1'b0;
                    stop  <= 1'b1;
                end
            end else begin
                // No sensor request, keep the line idle
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b0;
            end
        end
    end

endmodule