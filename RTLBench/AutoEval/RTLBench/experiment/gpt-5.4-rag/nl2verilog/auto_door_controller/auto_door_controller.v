module auto_door_controller (
    input  clk,
    input  rst,
    input  sensor,
    output reg open,
    output reg close
);

    // Set CLK_FREQ_HZ to the input clock frequency in Hz.
    // The door remains open for 5 seconds after sensor activation.
    parameter integer CLK_FREQ_HZ   = 1;
    parameter integer OPEN_TIME_CNT = 5 * CLK_FREQ_HZ;

    reg [31:0] timer_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open     <= 1'b0;
            close    <= 1'b1;
            timer_cnt <= 32'd0;
        end else begin
            // If sensor is active, open the door and reload the 5-second timer.
            if (sensor) begin
                open      <= 1'b1;
                close     <= 1'b0;
                timer_cnt <= OPEN_TIME_CNT;
            end
            // If door is open, count down until timeout, then close the door.
            else if (open) begin
                if (timer_cnt > 32'd1) begin
                    timer_cnt <= timer_cnt - 32'd1;
                    open      <= 1'b1;
                    close     <= 1'b0;
                end else begin
                    timer_cnt <= 32'd0;
                    open      <= 1'b0;
                    close     <= 1'b1;
                end
            end
            // Default closed state.
            else begin
                open      <= 1'b0;
                close     <= 1'b1;
                timer_cnt <= 32'd0;
            end
        end
    end

endmodule