// single_pulse_generator
// Generates a one-clock-cycle pulse when trigger rises.
// A new pulse is allowed only after trigger has been sampled low
// for two consecutive clock cycles. This prevents retriggering
// from a very short low glitch between two high periods.

module single_pulse_generator (
    input  wire clk,
    input  wire rst,
    input  wire trigger,
    output reg  pulse
);

    // Delayed sample of trigger from the previous clock.
    reg trigger_d;

    // Rearm flag:
    //   1 -> ready to generate a pulse on a new rising edge
    //   0 -> pulse already generated; wait for trigger to be stably low
    reg armed;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            trigger_d <= 1'b0;
            armed     <= 1'b1;
            pulse     <= 1'b0;
        end else begin
            // Default output is low; assert for one clock only when needed.
            pulse <= 1'b0;

            if (armed) begin
                // Detect a rising edge of trigger.
                if (trigger && !trigger_d) begin
                    pulse <= 1'b1;
                    armed <= 1'b0;
                end
            end else begin
                // Rearm only after trigger has been low for two consecutive
                // sampled clock cycles: current sample low and previous sample low.
                if (!trigger && !trigger_d) begin
                    armed <= 1'b1;
                end
            end

            // Store current trigger sample for next-cycle edge/level checks.
            trigger_d <= trigger;
        end
    end

endmodule