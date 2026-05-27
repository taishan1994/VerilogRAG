// Heart rate monitor
// Counts heartbeat pulses over a 60-second window and reports beats per minute (bpm).
// Assumption: clk runs at CLK_FREQ_HZ. Adjust the parameter as needed for the target system.

module heart_rate_monitor (
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output wire       alert
);

    // Clock frequency in Hz
    parameter integer CLK_FREQ_HZ  = 50000000;
    // Number of clock cycles in 60 seconds
    localparam integer WINDOW_CYCLES = CLK_FREQ_HZ * 60;

    reg [31:0] window_counter;
    reg [7:0]  beat_count;
    reg        pulse_d;

    wire pulse_rise;

    // Rising-edge detect for heartbeat pulse
    assign pulse_rise = pulse & ~pulse_d;

    // Alert when bpm is outside the normal range
    assign alert = (bpm < 8'd40) || (bpm > 8'd120);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            window_counter <= 32'd0;
            beat_count     <= 8'd0;
            pulse_d        <= 1'b0;
            bpm            <= 8'd0;
        end else begin
            // Register pulse for edge detection
            pulse_d <= pulse;

            // 60-second measurement window
            if (window_counter == WINDOW_CYCLES - 1) begin
                window_counter <= 32'd0;

                // Latch bpm at end of window, including a pulse that arrives on this cycle
                if (pulse_rise) begin
                    if (beat_count == 8'hFF)
                        bpm <= 8'hFF;
                    else
                        bpm <= beat_count + 8'd1;
                end else begin
                    bpm <= beat_count;
                end

                // Start new window
                beat_count <= 8'd0;
            end else begin
                window_counter <= window_counter + 32'd1;

                // Count heartbeat pulses within the current window
                if (pulse_rise) begin
                    if (beat_count != 8'hFF)
                        beat_count <= beat_count + 8'd1;
                    else
                        beat_count <= 8'hFF;
                end
            end
        end
    end

endmodule