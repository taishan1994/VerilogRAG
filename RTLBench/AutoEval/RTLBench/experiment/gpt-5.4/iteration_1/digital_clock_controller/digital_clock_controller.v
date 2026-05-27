module digital_clock_controller (
    input            clk,
    input            rst,
    input            set,
    input      [1:0] adj,
    output reg [7:0] hour,
    output reg [7:0] minute
);

    //--------------------------------------------------------------------------
    // BCD increment helper for minute: 00 -> 01 -> ... -> 59 -> 00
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
    // BCD increment helper for hour in 24-hour format: 00 -> ... -> 23 -> 00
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
    // Clock control
    //
    // Normal mode (set = 0):
    //   - Each clk edge advances time by one minute.
    //
    // Set mode (set = 1):
    //   - adj = 2'b01 : increment minute only
    //   - adj = 2'b10 : increment hour only
    //   - adj = 2'b00 or 2'b11 : hold current time
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour   <= 8'h00;
            minute <= 8'h00;
        end else if (set) begin
            case (adj)
                2'b01: begin
                    minute <= bcd_inc_minute(minute);
                    hour   <= hour;
                end

                2'b10: begin
                    hour   <= bcd_inc_hour(hour);
                    minute <= minute;
                end

                default: begin
                    hour   <= hour;
                    minute <= minute;
                end
            endcase
        end else begin
            if (minute == 8'h59) begin
                minute <= 8'h00;
                hour   <= bcd_inc_hour(hour);
            end else begin
                minute <= bcd_inc_minute(minute);
                hour   <= hour;
            end
        end
    end

endmodule