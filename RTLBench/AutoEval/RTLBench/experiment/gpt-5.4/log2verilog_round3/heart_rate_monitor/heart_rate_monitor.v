module heart_rate_monitor
#(
    // Clock frequency in Hz.
    // The monitor measures heartbeats over a 60-second window.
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

    // Delayed pulse sample for rising-edge detection.
    reg pulse_d;

    // Clock-cycle counter for the 60-second measurement window.
    reg [31:0] minute_count;

    // Number of heartbeat pulses detected in the current window.
    reg [15:0] pulse_count;

    // Rising-edge detection for heartbeat input.
    wire pulse_rise;
    assign pulse_rise = pulse & ~pulse_d;

    // Effective pulse count at the end of the current window.
    // This includes a pulse that may arrive on the final clock of the window.
    wire [15:0] final_pulse_count;
    assign final_pulse_count = pulse_count + (pulse_rise ? 16'd1 : 16'd0);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pulse_d      <= 1'b0;
            minute_count <= 32'd0;
            pulse_count  <= 16'd0;
            bpm          <= 8'd0;
            alert        <= 1'b1;   // 0 bpm is outside the normal range
        end
        else begin
            // Register the current pulse input for edge detection on the next cycle.
            pulse_d <= pulse;

            // End of one-minute measurement window.
            if (minute_count == (CYCLES_PER_MINUTE - 1)) begin
                // Update bpm with saturation to 8 bits.
                if (final_pulse_count > 16'd255)
                    bpm <= 8'hFF;
                else
                    bpm <= final_pulse_count[7:0];

                // Assert alert when bpm is outside the normal range.
                if ((final_pulse_count < 16'd40) || (final_pulse_count > 16'd120))
                    alert <= 1'b1;
                else
                    alert <= 1'b0;

                // Start a new measurement window.
                minute_count <= 32'd0;
                pulse_count  <= 16'd0;
            end
            else begin
                // Continue counting within the current measurement window.
                minute_count <= minute_count + 32'd1;

                // Count each detected heartbeat pulse once.
                if (pulse_rise)
                    pulse_count <= pulse_count + 16'd1;
            end
        end
    end

endmodule