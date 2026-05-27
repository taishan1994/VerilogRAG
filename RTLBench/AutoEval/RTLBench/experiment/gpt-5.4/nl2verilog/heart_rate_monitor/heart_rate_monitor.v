module heart_rate_monitor
#(
    // Clock frequency in Hz. Default can be changed as needed.
    parameter integer CLK_FREQ_HZ = 50000000,
    // Number of clock cycles in one minute
    parameter integer ONE_MINUTE_CYCLES = CLK_FREQ_HZ * 60
)
(
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg [7:0]  bpm,
    output reg        alert
);

    // Counter width chosen to safely hold ONE_MINUTE_CYCLES
    reg [31:0] minute_count;
    reg [7:0]  beat_count;
    reg        pulse_d;

    wire pulse_rise;

    assign pulse_rise = pulse & ~pulse_d;

    // Main logic:
    // 1. Detect rising edge of heartbeat pulse
    // 2. Count heartbeats within a one-minute interval
    // 3. Update bpm once every minute
    // 4. Assert alert when bpm is outside normal range
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            minute_count <= 32'd0;
            beat_count   <= 8'd0;
            bpm          <= 8'd0;
            alert        <= 1'b1;   // 0 bpm is abnormal after reset
            pulse_d      <= 1'b0;
        end
        else begin
            // Register previous pulse state for edge detection
            pulse_d <= pulse;

            // Count heartbeats on rising edge only
            if (pulse_rise) begin
                if (beat_count != 8'hFF)
                    beat_count <= beat_count + 8'd1;
            end

            // One-minute measurement window
            if (minute_count == ONE_MINUTE_CYCLES - 1) begin
                minute_count <= 32'd0;
                bpm          <= beat_count;

                // Alert if bpm is below 40 or above 120
                if ((beat_count < 8'd40) || (beat_count > 8'd120))
                    alert <= 1'b1;
                else
                    alert <= 1'b0;

                // Start next measurement window
                beat_count <= 8'd0;
            end
            else begin
                minute_count <= minute_count + 32'd1;
            end
        end
    end

endmodule