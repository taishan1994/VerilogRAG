// single_pulse_generator
// Generates a single-clock-cycle pulse on the rising edge of trigger.

module single_pulse_generator (
    input  wire clk,
    input  wire rst,
    input  wire trigger,
    output reg  pulse
);

    reg trigger_d;

    always @(posedge clk) begin
        if (rst) begin
            trigger_d <= 1'b0;
            pulse     <= 1'b0;
        end else begin
            pulse     <= trigger & ~trigger_d;
            trigger_d <= trigger;
        end
    end

endmodule