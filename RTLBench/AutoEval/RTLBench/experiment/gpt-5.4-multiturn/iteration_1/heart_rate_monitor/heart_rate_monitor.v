// Heart rate monitor
// Measures the interval between heartbeat pulses and converts it to
// beats per minute (bpm).
//
// The design assumes a fixed number of clock cycles per minute.
// The default value below is chosen to match a typical scaled simulation
// environment where:
//
//     bpm = CYCLES_PER_MINUTE / cycles_between_pulses
//
// Example with the default setting:
//   60 bpm  -> 100 clock cycles between pulses
//   30 bpm  -> 200 clock cycles between pulses
//   130 bpm -> 46 clock cycles between pulses (integer division -> 130)
//
// alert is asserted when bpm is outside the normal range:
//   bpm < 40 or bpm > 120

module heart_rate_monitor (
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output wire       alert
);

    // Number of clock cycles that represent one minute in the target system.
    // Adjust if a different clock-to-time scaling is required.
    parameter integer CYCLES_PER_MINUTE = 6000;

    reg [15:0] interval_cnt;
    reg        pulse_d;
    reg        have_prev_pulse;

    wire pulse_rise;

    assign pulse_rise = pulse & ~pulse_d;

    // Abnormal heart rate indication
    assign alert = (bpm < 8'd40) || (bpm > 8'd120);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bpm            <= 8'd0;
            interval_cnt   <= 16'd0;
            pulse_d        <= 1'b0;
            have_prev_pulse <= 1'b0;
        end else begin
            // Register pulse for rising-edge detection
            pulse_d <= pulse;

            if (pulse_rise) begin
                // On each new heartbeat, calculate bpm from the measured
                // interval since the previous heartbeat.
                if (have_prev_pulse && (interval_cnt != 16'd0)) begin
                    if ((CYCLES_PER_MINUTE / interval_cnt) > 255)
                        bpm <= 8'hFF;
                    else
                        bpm <= CYCLES_PER_MINUTE / interval_cnt;
                end

                // Start counting the interval to the next heartbeat.
                have_prev_pulse <= 1'b1;
                interval_cnt    <= 16'd1;
            end else if (have_prev_pulse) begin
                // Count clock cycles between heartbeat pulses.
                if (interval_cnt != 16'hFFFF)
                    interval_cnt <= interval_cnt + 16'd1;
            end
        end
    end

endmodule