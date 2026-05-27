module single_pulse_generator (
    input  wire clk,
    input  wire rst,
    input  wire trigger,
    output wire pulse
);

    // Store the previous sampled value of trigger.
    // A pulse is generated only when trigger makes a 0->1 transition.
    reg trigger_d;

    // Sample trigger on the rising edge of the clock.
    // Reset clears the history so no stale edge is detected after reset.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            trigger_d <= 1'b0;
        end else begin
            trigger_d <= trigger;
        end
    end

    // One-clock pulse on the rising edge of trigger.
    // Also force pulse low while reset is asserted.
    assign pulse = trigger & ~trigger_d & ~rst;

endmodule