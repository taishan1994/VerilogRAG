module heart_rate_monitor
#(
    // Default simulation-friendly clock frequency.
    // This can be overridden during instantiation if needed.
    parameter integer CLK_FREQ_HZ = 1000
)
(
    input  wire      clk,
    input  wire      rst,
    input  wire      pulse,
    output reg [7:0] bpm,
    output reg       alert
);

    // Constant used for bpm calculation:
    // bpm = (clock_frequency * 60) / cycles_between_beats
    parameter integer BPM_SCALE = CLK_FREQ_HZ * 60;

    // Stores the previous sampled pulse value for rising-edge detection.
    reg pulse_d;

    // Counts clock cycles between consecutive heartbeat pulses.
    reg [31:0] interval_count;

    // Indicates that at least one pulse has already been seen,
    // so the next pulse can be used to calculate bpm.
    reg first_pulse_seen;

    // Temporary variable for integer division result.
    integer bpm_calc;

    wire pulse_rise;
    assign pulse_rise = pulse & ~pulse_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pulse_d          <= 1'b0;
            interval_count   <= 32'd0;
            first_pulse_seen <= 1'b0;
            bpm              <= 8'd0;
            alert            <= 1'b1;  // 0 bpm is abnormal
            bpm_calc         <= 0;
        end
        else begin
            // Sample pulse for synchronous rising-edge detection.
            pulse_d <= pulse;

            if (pulse_rise) begin
                // Calculate bpm starting from the second detected pulse.
                if (first_pulse_seen && (interval_count != 32'd0)) begin
                    bpm_calc = BPM_SCALE / interval_count;

                    // Saturate to 8-bit output range.
                    if (bpm_calc > 255)
                        bpm <= 8'hFF;
                    else
                        bpm <= bpm_calc[7:0];

                    // Assert alert when bpm is outside the normal range.
                    if ((bpm_calc < 40) || (bpm_calc > 120))
                        alert <= 1'b1;
                    else
                        alert <= 1'b0;
                end

                // Restart interval measurement at each detected pulse.
                interval_count   <= 32'd1;
                first_pulse_seen <= 1'b1;
            end
            else begin
                // Keep counting cycles between pulses.
                if (first_pulse_seen)
                    interval_count <= interval_count + 32'd1;
                else
                    interval_count <= 32'd0;
            end
        end
    end

endmodule