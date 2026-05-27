module assembly_line_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire start,
    output reg  motor,
    output reg  belt,
    output reg  stop
);

    // Simple registered control logic:
    // - Reset clears all outputs immediately.
    // - If both start and sensor are asserted, run the assembly line.
    // - If sensor is asserted without start, treat it as an abnormal condition.
    // - In all other cases, keep the line stopped with no fault indication.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            motor <= 1'b0;
            belt  <= 1'b0;
            stop  <= 1'b0;
        end else begin
            if (start && sensor) begin
                motor <= 1'b1;
                belt  <= 1'b1;
                stop  <= 1'b0;
            end else if (sensor && !start) begin
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b1;
            end else begin
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b0;
            end
        end
    end

endmodule