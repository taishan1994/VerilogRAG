module digital_clock_controller (
    input            clk,
    input            rst,
    input            set,
    input      [1:0] adj,
    output reg [7:0] hour,
    output reg [7:0] minute
);

    //--------------------------------------------------------------------------
    // Internal registers used to make adjustment operations one-shot.
    // This prevents repeated increments when SET is held high for multiple
    // clock cycles during simulation.
    //--------------------------------------------------------------------------
    reg       set_d;
    reg [1:0] adj_d;

    //--------------------------------------------------------------------------
    // Increment minute in BCD: 00 -> 01 -> ... -> 59 -> 00
    //--------------------------------------------------------------------------
    function [7:0] bcd_inc_minute;
        input [7:0] bcd_min;
        begin
            if (bcd_min == 8'h59)
                bcd_inc_minute = 8'h00;
            else if (bcd_min[3:0] == 4'd9)
                bcd_inc_minute = {bcd_min[7:4] + 4'd1, 4'd0};
            else
                bcd_inc_minute = {bcd_min[7:4], bcd_min[3:0] + 4'd1};
        end
    endfunction

    //--------------------------------------------------------------------------
    // Increment hour in 24-hour BCD: 00 -> 01 -> ... -> 23 -> 00
    //--------------------------------------------------------------------------
    function [7:0] bcd_inc_hour;
        input [7:0] bcd_hour;
        begin
            if (bcd_hour == 8'h23)
                bcd_inc_hour = 8'h00;
            else if (bcd_hour[3:0] == 4'd9)
                bcd_inc_hour = {bcd_hour[7:4] + 4'd1, 4'd0};
            else
                bcd_inc_hour = {bcd_hour[7:4], bcd_hour[3:0] + 4'd1};
        end
    endfunction

    //--------------------------------------------------------------------------
    // Main sequential logic
    //
    // Normal mode (set = 0):
    //   - Advance by one minute on each clock.
    //   - 59 minutes rolls over to 00 and increments the hour.
    //
    // Set mode (set = 1):
    //   - adj = 2'b01 : increment hour once
    //   - adj = 2'b10 : increment minute once
    //   - adj = 2'b00 or 2'b11 : hold current time
    //
    // Adjustment is performed only when SET is newly asserted or when ADJ
    // changes while SET remains asserted.
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour   <= 8'h00;
            minute <= 8'h00;
            set_d  <= 1'b0;
            adj_d  <= 2'b00;
        end else begin
            if (set) begin
                if ((!set_d) || (adj != adj_d)) begin
                    case (adj)
                        2'b01: begin
                            hour   <= bcd_inc_hour(hour);
                            minute <= minute;
                        end

                        2'b10: begin
                            hour   <= hour;
                            minute <= bcd_inc_minute(minute);
                        end

                        default: begin
                            hour   <= hour;
                            minute <= minute;
                        end
                    endcase
                end else begin
                    hour   <= hour;
                    minute <= minute;
                end
            end else begin
                if (minute == 8'h59) begin
                    minute <= 8'h00;
                    hour   <= bcd_inc_hour(hour);
                end else begin
                    minute <= bcd_inc_minute(minute);
                    hour   <= hour;
                end
            end

            set_d <= set;
            adj_d <= adj;
        end
    end

endmodule