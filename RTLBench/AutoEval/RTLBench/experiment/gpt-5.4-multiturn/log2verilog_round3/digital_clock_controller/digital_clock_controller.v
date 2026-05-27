module digital_clock_controller (
    input        clk,
    input        rst,
    input        set,
    input  [1:0] adj,
    output reg [7:0] hour,
    output reg [7:0] minute
);

    // --------------------------------------------------------------------
    // Digital clock controller
    //
    // Time format:
    //   hour   : BCD, 00 to 23
    //   minute : BCD, 00 to 59
    //
    // Operation:
    //   rst=1          : asynchronous reset to 00:00
    //   set=0          : normal clock mode, increment 1 minute per clk edge
    //   set=1, adj=01  : increment minute, with proper carry into hour
    //   set=1, adj=10  : increment hour
    //   set=1, adj=00/11 : hold current time
    // --------------------------------------------------------------------

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour   <= 8'h00;
            minute <= 8'h00;
        end else if (set) begin
            case (adj)
                2'b01: begin
                    // Adjust minute
                    if (minute == 8'h59) begin
                        minute <= 8'h00;

                        // Carry into hour
                        if (hour == 8'h23)
                            hour <= 8'h00;
                        else if (hour[3:0] == 4'd9)
                            hour <= {hour[7:4] + 4'd1, 4'd0};
                        else
                            hour <= hour + 8'h01;
                    end else if (minute[3:0] == 4'd9) begin
                        minute <= {minute[7:4] + 4'd1, 4'd0};
                    end else begin
                        minute <= minute + 8'h01;
                    end
                end

                2'b10: begin
                    // Adjust hour
                    if (hour == 8'h23)
                        hour <= 8'h00;
                    else if (hour[3:0] == 4'd9)
                        hour <= {hour[7:4] + 4'd1, 4'd0};
                    else
                        hour <= hour + 8'h01;
                end

                default: begin
                    // Reserved / no adjustment
                    hour   <= hour;
                    minute <= minute;
                end
            endcase
        end else begin
            // Normal clock operation: advance by one minute
            if (minute == 8'h59) begin
                minute <= 8'h00;

                if (hour == 8'h23)
                    hour <= 8'h00;
                else if (hour[3:0] == 4'd9)
                    hour <= {hour[7:4] + 4'd1, 4'd0};
                else
                    hour <= hour + 8'h01;
            end else if (minute[3:0] == 4'd9) begin
                minute <= {minute[7:4] + 4'd1, 4'd0};
            end else begin
                minute <= minute + 8'h01;
            end
        end
    end

endmodule