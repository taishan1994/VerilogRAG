module digital_clock_controller (
    input        clk,
    input        rst,
    input        set,
    input  [1:0] adj,
    output reg [7:0] hour,
    output reg [7:0] minute
);

    // Internal seconds counter.
    // The input clk is treated as a 1-second tick.
    reg [5:0] second;

    // ------------------------------------------------------------
    // BCD increment helpers
    // ------------------------------------------------------------

    // Increment minute in BCD: 00 -> 59 -> 00
    task inc_minute_only;
        begin
            if (minute == 8'h59) begin
                minute <= 8'h00;
            end else if (minute[3:0] == 4'd9) begin
                minute <= {minute[7:4] + 4'd1, 4'd0};
            end else begin
                minute <= {minute[7:4], minute[3:0] + 4'd1};
            end
        end
    endtask

    // Increment hour in BCD: 00 -> 23 -> 00
    task inc_hour_only;
        begin
            if (hour == 8'h23) begin
                hour <= 8'h00;
            end else if (hour[3:0] == 4'd9) begin
                hour <= {hour[7:4] + 4'd1, 4'd0};
            end else begin
                hour <= {hour[7:4], hour[3:0] + 4'd1};
            end
        end
    endtask

    // ------------------------------------------------------------
    // Main sequential logic
    // ------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour   <= 8'h00;
            minute <= 8'h00;
            second <= 6'd0;
        end else begin
            if (set) begin
                // In setting mode, hold seconds at 0.
                second <= 6'd0;

                // adj decoding:
                // 00 : no adjustment
                // 01 : increment minute
                // 10 : increment hour
                // 11 : reserved, no change
                case (adj)
                    2'b01: begin
                        inc_minute_only();
                    end

                    2'b10: begin
                        inc_hour_only();
                    end

                    default: begin
                        hour   <= hour;
                        minute <= minute;
                    end
                endcase
            end else begin
                // Normal clock mode:
                // one clk = one second, minute increments every 60 seconds
                if (second == 6'd59) begin
                    second <= 6'd0;

                    if (minute == 8'h59) begin
                        minute <= 8'h00;

                        if (hour == 8'h23) begin
                            hour <= 8'h00;
                        end else if (hour[3:0] == 4'd9) begin
                            hour <= {hour[7:4] + 4'd1, 4'd0};
                        end else begin
                            hour <= {hour[7:4], hour[3:0] + 4'd1};
                        end
                    end else if (minute[3:0] == 4'd9) begin
                        minute <= {minute[7:4] + 4'd1, 4'd0};
                    end else begin
                        minute <= {minute[7:4], minute[3:0] + 4'd1};
                    end
                end else begin
                    second <= second + 6'd1;
                    hour   <= hour;
                    minute <= minute;
                end
            end
        end
    end

endmodule