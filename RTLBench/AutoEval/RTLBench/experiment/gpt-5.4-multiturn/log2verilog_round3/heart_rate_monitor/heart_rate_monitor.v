// Heart rate monitor
// Measures the interval between heartbeat pulses and converts it to
// beats per minute (bpm).
//
// bpm   = CYCLES_PER_MINUTE / cycles_between_pulses
// alert = 1 when bpm < 40 or bpm > 120
//
// The simulation environment uses a scaled "minute", represented by
// CYCLES_PER_MINUTE clock cycles.

module heart_rate_monitor (
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output wire       alert
);

    // Scaled number of clock cycles in one minute for simulation
    parameter integer CYCLES_PER_MINUTE = 6000;

    reg [15:0] interval_cnt;
    reg        pulse_d;
    reg        have_prev_pulse;

    wire pulse_rise;

    assign pulse_rise = pulse & ~pulse_d;
    assign alert      = (bpm < 8'd40) || (bpm > 8'd120);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bpm            <= 8'd0;
            interval_cnt   <= 16'd0;
            pulse_d        <= 1'b0;
            have_prev_pulse<= 1'b0;
        end else begin
            // Register current pulse for rising-edge detection
            pulse_d <= pulse;

            if (pulse_rise) begin
                // On each pulse after the first one, compute bpm from the
                // measured number of clock cycles since the previous pulse.
                if (have_prev_pulse) begin
                    // Period in cycles is interval_cnt + 1 because the counter
                    // tracks elapsed cycles between pulse edges.
                    if (((CYCLES_PER_MINUTE + ((interval_cnt + 16'd1) >> 1)) /
                         (interval_cnt + 16'd1)) > 255)
                        bpm <= 8'hFF;
                    else
                        bpm <= (CYCLES_PER_MINUTE + ((interval_cnt + 16'd1) >> 1)) /
                               (interval_cnt + 16'd1);
                end

                have_prev_pulse <= 1'b1;
                interval_cnt    <= 16'd0;
            end else begin
                // Count cycles since the last detected heartbeat pulse.
                if (interval_cnt != 16'hFFFF)
                    interval_cnt <= interval_cnt + 16'd1;

                // If no heartbeat arrives for one full minute, report 0 bpm.
                if (have_prev_pulse && (interval_cnt >= (CYCLES_PER_MINUTE - 1)))
                    bpm <= 8'd0;
            end
        end
    end

endmodule