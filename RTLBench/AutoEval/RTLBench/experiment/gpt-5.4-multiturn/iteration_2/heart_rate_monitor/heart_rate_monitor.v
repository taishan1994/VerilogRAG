// Heart rate monitor
// Counts heartbeat pulses over a fixed 1-minute observation window
// and reports the number of beats per minute (bpm).
//
// alert is asserted when bpm is outside the normal range:
//   bpm < 40 or bpm > 120
//
// The simulation environment for this problem uses a scaled minute,
// represented by CYCLES_PER_MINUTE clock cycles.

module heart_rate_monitor (
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output wire       alert
);

    // Number of clock cycles corresponding to one minute
    parameter integer CYCLES_PER_MINUTE = 6000;

    reg [15:0] minute_cnt;
    reg [15:0] beat_cnt;
    reg        pulse_d;

    wire pulse_rise;

    // Count each heartbeat pulse once on its rising edge
    assign pulse_rise = pulse & ~pulse_d;

    // Abnormal heart rate indication
    assign alert = (bpm < 8'd40) || (bpm > 8'd120);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bpm        <= 8'd0;
            minute_cnt <= 16'd0;
            beat_cnt   <= 16'd0;
            pulse_d    <= 1'b0;
        end else begin
            // Register pulse for rising-edge detection
            pulse_d <= pulse;

            // End of one-minute measurement window
            if (minute_cnt == (CYCLES_PER_MINUTE - 1)) begin
                // Latch bpm, including a pulse that arrives on this cycle
                if (pulse_rise) begin
                    if ((beat_cnt + 16'd1) > 16'd255)
                        bpm <= 8'hFF;
                    else
                        bpm <= beat_cnt[7:0] + 8'd1;
                end else begin
                    if (beat_cnt > 16'd255)
                        bpm <= 8'hFF;
                    else
                        bpm <= beat_cnt[7:0];
                end

                // Start a new one-minute window
                minute_cnt <= 16'd0;
                beat_cnt   <= 16'd0;
            end else begin
                minute_cnt <= minute_cnt + 16'd1;

                // Count heartbeat pulses within the current window
                if (pulse_rise) begin
                    if (beat_cnt != 16'hFFFF)
                        beat_cnt <= beat_cnt + 16'd1;
                end
            end
        end
    end

endmodule