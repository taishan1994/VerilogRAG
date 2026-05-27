module heart_rate_monitor
#(
    // Clock frequency in Hz.
    // Default value matches a simulation-friendly setup where:
    // 1 minute = 60,000 clock cycles.
    parameter integer CLK_FREQ_HZ = 1000
)
(
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output reg        alert
);

    // Number of clock cycles in one minute.
    localparam integer CYCLES_PER_MINUTE = CLK_FREQ_HZ * 60;

    // Previous sampled pulse value for rising-edge detection.
    reg pulse_d;

    // Counts clock cycles across one 60-second measurement window.
    reg [31:0] minute_count;

    // Counts heartbeat pulses detected within the current minute window.
    reg [15:0] pulse_count;

    // Rising edge detect for heartbeat pulse.
    wire pulse_rise;
    assign pulse_rise = pulse & ~pulse_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pulse_d      <= 1'b0;
            minute_count <= 32'd0;
            pulse_count  <= 16'd0;
            bpm          <= 8'd0;
            alert        <= 1'b1;   // 0 bpm is abnormal
        end
        else begin
            // Sample input pulse for edge detection.
            pulse_d <= pulse;

            // One-minute measurement window.
            if (minute_count == CYCLES_PER_MINUTE - 1) begin
                // Include a pulse that arrives on the last cycle of the window.
                if (pulse_rise) begin
                    if ((pulse_count + 16'd1) > 16'd255)
                        bpm <= 8'hFF;
                    else
                        bpm <= (pulse_count + 16'd1)[7:0];

                    if (((pulse_count + 16'd1) < 16'd40) || ((pulse_count + 16'd1) > 16'd120))
                        alert <= 1'b1;
                    else
                        alert <= 1'b0;
                end
                else begin
                    if (pulse_count > 16'd255)
                        bpm <= 8'hFF;
                    else
                        bpm <= pulse_count[7:0];

                    if ((pulse_count < 16'd40) || (pulse_count > 16'd120))
                        alert <= 1'b1;
                    else
                        alert <= 1'b0;
                end

                // Start a new 1-minute window.
                minute_count <= 32'd0;
                pulse_count  <= 16'd0;
            end
            else begin
                minute_count <= minute_count + 32'd1;

                // Count each detected heartbeat pulse once.
                if (pulse_rise)
                    pulse_count <= pulse_count + 16'd1;
            end
        end
    end

endmodule