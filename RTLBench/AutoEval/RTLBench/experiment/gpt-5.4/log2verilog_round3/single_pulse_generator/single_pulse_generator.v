module single_pulse_generator (
    input  wire clk,
    input  wire rst,
    input  wire trigger,
    output reg  pulse
);

    // Registered copy of the previous trigger sample.
    // Used to detect a 0-to-1 transition on trigger.
    reg trigger_d;

    // Generate a one-clock-wide pulse when trigger rises.
    // The pulse is registered so it remains stable for the full clock cycle.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            trigger_d <= 1'b0;
            pulse     <= 1'b0;
        end else begin
            // Rising-edge detect based on current trigger and previous sample.
            pulse     <= trigger & ~trigger_d;
            trigger_d <= trigger;
        end
    end

endmodule