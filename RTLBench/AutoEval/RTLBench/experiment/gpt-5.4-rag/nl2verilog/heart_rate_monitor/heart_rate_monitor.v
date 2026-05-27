module heart_rate_monitor
#(
    parameter integer CLK_FREQ_HZ = 50000000,  // input clock frequency in Hz
    parameter integer MIN_BPM     = 40,
    parameter integer MAX_BPM     = 120
)
(
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output reg        alert
);

    // Counts clock cycles to generate a 1-second interval
    reg [31:0] sec_counter;

    // Counts elapsed seconds from 0 to 59
    reg [5:0] second_counter;

    // Counts heartbeat pulses detected within the current 60-second window
    reg [7:0] beat_count;

    // Delayed version of pulse for rising-edge detection
    reg pulse_d;

    wire pulse_rise;

    assign pulse_rise = pulse & ~pulse_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sec_counter     <= 32'd0;
            second_counter  <= 6'd0;
            beat_count      <= 8'd0;
            pulse_d         <= 1'b0;
            bpm             <= 8'd0;
            alert           <= 1'b1;  // 0 bpm is abnormal after reset
        end
        else begin
            // Register input pulse for edge detection
            pulse_d <= pulse;

            // 1-second timing generation
            if (sec_counter == (CLK_FREQ_HZ - 1)) begin
                sec_counter <= 32'd0;

                // 60-second measurement window completed
                if (second_counter == 6'd59) begin
                    second_counter <= 6'd0;

                    // Include a pulse occurring on this same clock edge
                    if (pulse_rise) begin
                        bpm <= beat_count + 8'd1;

                        if (((beat_count + 8'd1) < MIN_BPM) || ((beat_count + 8'd1) > MAX_BPM))
                            alert <= 1'b1;
                        else
                            alert <= 1'b0;
                    end
                    else begin
                        bpm <= beat_count;

                        if ((beat_count < MIN_BPM) || (beat_count > MAX_BPM))
                            alert <= 1'b1;
                        else
                            alert <= 1'b0;
                    end

                    // Start next 60-second window
                    beat_count <= 8'd0;
                end
                else begin
                    second_counter <= second_counter + 6'd1;

                    // Continue accumulating heartbeat pulses
                    if (pulse_rise)
                        beat_count <= beat_count + 8'd1;
                end
            end
            else begin
                sec_counter <= sec_counter + 32'd1;

                // Continue accumulating heartbeat pulses
                if (pulse_rise)
                    beat_count <= beat_count + 8'd1;
            end
        end
    end

endmodule