module single_pulse_generator (
    input  wire clk,
    input  wire rst,
    input  wire trigger,
    output reg  pulse
);

    // Delayed version of trigger for edge detection
    reg trigger_d;

    // Generate a single-clock pulse on the rising edge of trigger
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            trigger_d <= 1'b0;
            pulse     <= 1'b0;
        end else begin
            pulse     <= trigger & ~trigger_d;
            trigger_d <= trigger;
        end
    end

endmodule