module assembly_line_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire start,
    output reg  motor,
    output reg  belt,
    output reg  stop
);

    // Internal state:
    // 1'b0 : IDLE
    // 1'b1 : RUNNING
    reg running;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            running <= 1'b0;
            motor   <= 1'b0;
            belt    <= 1'b0;
            stop    <= 1'b0;
        end else begin
            // Default: hold current outputs/state unless conditions below change them
            if (stop) begin
                // Fault/abnormal stop is latched until reset
                running <= 1'b0;
                motor   <= 1'b0;
                belt    <= 1'b0;
                stop    <= 1'b1;
            end else if (!running) begin
                // Start the assembly line only when start is asserted
                // and the sensor indicates a valid condition.
                if (start && sensor) begin
                    running <= 1'b1;
                    motor   <= 1'b1;
                    belt    <= 1'b1;
                    stop    <= 1'b0;
                end else begin
                    running <= 1'b0;
                    motor   <= 1'b0;
                    belt    <= 1'b0;
                    stop    <= 1'b0;
                end
            end else begin
                // While running, if sensor becomes invalid, treat as abnormal
                // and assert stop.
                if (!sensor) begin
                    running <= 1'b0;
                    motor   <= 1'b0;
                    belt    <= 1'b0;
                    stop    <= 1'b1;
                end else begin
                    running <= 1'b1;
                    motor   <= 1'b1;
                    belt    <= 1'b1;
                    stop    <= 1'b0;
                end
            end
        end
    end

endmodule