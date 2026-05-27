module smoke_detector_controller (
    input  wire clk,
    input  wire rst,
    input  wire smoke,
    input  wire disarm,
    output reg  alarm,
    output reg  warning
);

    // Counter to track consecutive clock cycles of asserted smoke input.
    // Counts from 0 to 10 and saturates at 10.
    reg [3:0] smoke_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            smoke_count <= 4'd0;
            warning    <= 1'b0;
            alarm      <= 1'b0;
        end else if (disarm) begin
            // Disarm clears outputs and tracking state immediately on the next clock.
            smoke_count <= 4'd0;
            warning    <= 1'b0;
            alarm      <= 1'b0;
        end else begin
            if (smoke) begin
                // Increment consecutive smoke count, saturating at 10.
                if (smoke_count < 4'd10)
                    smoke_count <= smoke_count + 4'd1;
                else
                    smoke_count <= smoke_count;

                // Assert warning after 5 consecutive smoke cycles.
                if (smoke_count >= 4'd4)
                    warning <= 1'b1;
                else
                    warning <= 1'b0;

                // Assert alarm after 10 consecutive smoke cycles.
                if (smoke_count >= 4'd9)
                    alarm <= 1'b1;
                else
                    alarm <= 1'b0;
            end else begin
                // Smoke is no longer present; clear counter and outputs.
                smoke_count <= 4'd0;
                warning    <= 1'b0;
                alarm      <= 1'b0;
            end
        end
    end

endmodule