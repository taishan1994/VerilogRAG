module single_pulse_generator (
    input  wire clk,
    input  wire rst,
    input  wire trigger,
    output wire pulse
);

    // Delayed version of trigger for rising-edge detection
    reg trigger_d;

    // Register the trigger signal
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            trigger_d <= 1'b0;
        end else begin
            trigger_d <= trigger;
        end
    end

    // Generate a single-clock-cycle pulse on the rising edge of trigger
    assign pulse = trigger & ~trigger_d;

endmodule