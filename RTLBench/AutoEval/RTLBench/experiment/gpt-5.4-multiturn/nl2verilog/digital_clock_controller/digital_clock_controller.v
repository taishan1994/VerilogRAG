module digital_clock_controller (
    input        clk,
    input        rst,
    input        set,
    input  [1:0] adj,
    output reg [7:0] hour,
    output reg [7:0] minute
);

    // Increment minute in BCD (00 to 59), with wrap to 00
    task increment_minute;
        begin
            if (minute == 8'h59) begin
                minute <= 8'h00;
            end else if (minute[3:0] == 4'd9) begin
                minute[3:0] <= 4'd0;
                minute[7:4] <= minute[7:4] + 4'd1;
            end else begin
                minute[3:0] <= minute[3:0] + 4'd1;
            end
        end
    endtask

    // Increment hour in BCD (00 to 23), with wrap to 00
    task increment_hour;
        begin
            if (hour == 8'h23) begin
                hour <= 8'h00;
            end else if (hour[3:0] == 4'd9) begin
                hour[3:0] <= 4'd0;
                hour[7:4] <= hour[7:4] + 4'd1;
            end else begin
                hour[3:0] <= hour[3:0] + 4'd1;
            end
        end
    endtask

    // Main clock control
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour   <= 8'h00;
            minute <= 8'h00;
        end else begin
            if (set) begin
                // Time adjustment mode:
                // adj[0] = increment minute
                // adj[1] = increment hour
                case (adj)
                    2'b01: begin
                        increment_minute();
                    end

                    2'b10: begin
                        increment_hour();
                    end

                    2'b11: begin
                        increment_minute();
                        increment_hour();
                    end

                    default: begin
                        // No adjustment
                        hour   <= hour;
                        minute <= minute;
                    end
                endcase
            end else begin
                // Normal clock mode:
                // Each clk pulse advances time by one minute
                if (minute == 8'h59) begin
                    minute <= 8'h00;

                    if (hour == 8'h23) begin
                        hour <= 8'h00;
                    end else if (hour[3:0] == 4'd9) begin
                        hour[3:0] <= 4'd0;
                        hour[7:4] <= hour[7:4] + 4'd1;
                    end else begin
                        hour[3:0] <= hour[3:0] + 4'd1;
                    end
                end else if (minute[3:0] == 4'd9) begin
                    minute[3:0] <= 4'd0;
                    minute[7:4] <= minute[7:4] + 4'd1;
                end else begin
                    minute[3:0] <= minute[3:0] + 4'd1;
                end
            end
        end
    end

endmodule