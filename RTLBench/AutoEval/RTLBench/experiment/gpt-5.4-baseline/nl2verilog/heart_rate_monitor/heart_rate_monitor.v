module heart_rate_monitor (
    input  wire       clk,
    input  wire       rst,
    input  wire       pulse,
    output reg  [7:0] bpm,
    output reg        alert
);

    //--------------------------------------------------------------------------
    // Parameters
    //--------------------------------------------------------------------------
    // Default system clock frequency in Hz.
    // bpm is calculated by counting heartbeat pulses over a 60-second window.
    parameter integer CLK_FREQ_HZ   = 50000000;
    parameter integer WINDOW_SECONDS = 60;
    parameter integer WINDOW_CYCLES  = CLK_FREQ_HZ * WINDOW_SECONDS;

    //--------------------------------------------------------------------------
    // Registers and wires
    //--------------------------------------------------------------------------
    reg  [31:0] cycle_count;
    reg  [15:0] pulse_count;
    reg         pulse_dly;

    wire        pulse_rise;
    wire [15:0] pulse_count_inc;

    assign pulse_rise     = pulse & ~pulse_dly;
    assign pulse_count_inc = pulse_count + (pulse_rise ? 16'd1 : 16'd0);

    //--------------------------------------------------------------------------
    // Heart rate monitor logic
    //--------------------------------------------------------------------------
    // Counts heartbeat pulse rising edges over a 60-second interval.
    // At the end of each interval:
    //   bpm   <= number of pulses counted in that minute
    //   alert <= 1 when bpm < 40 or bpm > 120
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cycle_count <= 32'd0;
            pulse_count <= 16'd0;
            pulse_dly   <= 1'b0;
            bpm         <= 8'd0;
            alert       <= 1'b1;  // 0 bpm is abnormal after reset
        end else begin
            // Delay register for rising-edge detection
            pulse_dly <= pulse;

            if (cycle_count == (WINDOW_CYCLES - 1)) begin
                cycle_count <= 32'd0;

                // Latch bpm value at the end of the 60-second window
                if (pulse_count_inc > 16'd255)
                    bpm <= 8'd255;
                else
                    bpm <= pulse_count_inc[7:0];

                // Generate alert for abnormal heart rate
                if ((pulse_count_inc < 16'd40) || (pulse_count_inc > 16'd120))
                    alert <= 1'b1;
                else
                    alert <= 1'b0;

                // Start next measurement window
                pulse_count <= 16'd0;
            end else begin
                cycle_count <= cycle_count + 32'd1;

                if (pulse_rise)
                    pulse_count <= pulse_count + 16'd1;
            end
        end
    end

endmodule