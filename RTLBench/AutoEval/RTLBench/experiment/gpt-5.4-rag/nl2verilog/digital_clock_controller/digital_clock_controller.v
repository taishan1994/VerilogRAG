module digital_clock_controller (
    clk,
    rst,
    set,
    adj,
    hour,
    minute
);

    input        clk;
    input        rst;
    input        set;
    input  [1:0] adj;
    output reg [7:0] hour;
    output reg [7:0] minute;

    // Internal binary time registers
    reg [4:0] hour_bin;    // 0 to 23
    reg [5:0] minute_bin;  // 0 to 59

    // Timekeeping and adjustment logic
    // Assumption:
    // - In normal mode (set = 0), each clk pulse represents one minute.
    // - In set mode (set = 1):
    //     adj = 2'b01 -> increment hour
    //     adj = 2'b10 -> increment minute
    //     other values -> hold time
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour_bin   <= 5'd0;
            minute_bin <= 6'd0;
        end else begin
            if (set) begin
                case (adj)
                    2'b01: begin
                        // Adjust hour
                        if (hour_bin == 5'd23)
                            hour_bin <= 5'd0;
                        else
                            hour_bin <= hour_bin + 5'd1;
                    end

                    2'b10: begin
                        // Adjust minute
                        if (minute_bin == 6'd59) begin
                            minute_bin <= 6'd0;
                            if (hour_bin == 5'd23)
                                hour_bin <= 5'd0;
                            else
                                hour_bin <= hour_bin + 5'd1;
                        end else begin
                            minute_bin <= minute_bin + 6'd1;
                        end
                    end

                    default: begin
                        hour_bin   <= hour_bin;
                        minute_bin <= minute_bin;
                    end
                endcase
            end else begin
                // Normal clock operation: increment minute every clock
                if (minute_bin == 6'd59) begin
                    minute_bin <= 6'd0;
                    if (hour_bin == 5'd23)
                        hour_bin <= 5'd0;
                    else
                        hour_bin <= hour_bin + 5'd1;
                end else begin
                    minute_bin <= minute_bin + 6'd1;
                end
            end
        end
    end

    // Binary to BCD conversion for outputs
    always @(*) begin
        // hour[7:4] = tens digit, hour[3:0] = ones digit
        hour[7:4]   = hour_bin / 10;
        hour[3:0]   = hour_bin % 10;

        // minute[7:4] = tens digit, minute[3:0] = ones digit
        minute[7:4] = minute_bin / 10;
        minute[3:0] = minute_bin % 10;
    end

endmodule