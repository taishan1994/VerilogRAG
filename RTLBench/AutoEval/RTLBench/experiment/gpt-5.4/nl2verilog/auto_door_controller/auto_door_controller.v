module auto_door_controller (
    input  clk,
    input  rst,
    input  sensor,
    output reg open,
    output reg close
);

    // -------------------------------------------------------------------------
    // Parameters
    // Adjust CLK_FREQ_HZ to match the input clock frequency.
    // For example:
    //   50_000_000 for 50 MHz
    //   100_000_000 for 100 MHz
    // -------------------------------------------------------------------------
    parameter CLK_FREQ_HZ      = 50000000;
    parameter DOOR_OPEN_SEC    = 5;
    parameter OPEN_COUNT_MAX   = CLK_FREQ_HZ * DOOR_OPEN_SEC;

    // -------------------------------------------------------------------------
    // Internal registers
    // -------------------------------------------------------------------------
    reg [31:0] timer_cnt;
    reg        sensor_d;

    wire sensor_rise;

    // Rising-edge detect for sensor
    assign sensor_rise = sensor & ~sensor_d;

    // -------------------------------------------------------------------------
    // Door control logic
    // - On sensor rising edge, door opens and timer starts for 5 seconds.
    // - While timer is active, open=1 and close=0.
    // - After 5 seconds, door closes.
    // -------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            timer_cnt <= 32'd0;
            sensor_d  <= 1'b0;
            open      <= 1'b0;
            close     <= 1'b1;
        end else begin
            // Delay register for edge detection
            sensor_d <= sensor;

            // Start/restart 5-second open interval on sensor rising edge
            if (sensor_rise) begin
                timer_cnt <= OPEN_COUNT_MAX - 1;
                open      <= 1'b1;
                close     <= 1'b0;
            end
            // Keep door open while timer is running
            else if (timer_cnt != 32'd0) begin
                timer_cnt <= timer_cnt - 1'b1;
                open      <= 1'b1;
                close     <= 1'b0;
            end
            // Timer expired: close door
            else begin
                timer_cnt <= 32'd0;
                open      <= 1'b0;
                close     <= 1'b1;
            end
        end
    end

endmodule