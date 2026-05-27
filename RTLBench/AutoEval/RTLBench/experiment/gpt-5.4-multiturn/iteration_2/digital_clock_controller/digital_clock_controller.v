module digital_clock_controller (
    input        clk,
    input        rst,
    input        set,
    input  [1:0] adj,
    output reg [7:0] hour,
    output reg [7:0] minute
);

    // Internal binary time registers
    reg [4:0] hour_bin;    // 0 to 23
    reg [5:0] minute_bin;  // 0 to 59

    // ------------------------------------------------------------
    // Time update logic
    // Assumption used by this controller:
    // - In normal mode, each rising edge of clk advances the clock
    //   by one minute.
    // - In setting mode (set=1), clk acts as an adjustment strobe.
    //   adj=01 increments minute with hour carry.
    //   adj=10 increments hour.
    // ------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour_bin   <= 5'd0;
            minute_bin <= 6'd0;
        end else if (set) begin
            case (adj)
                2'b01: begin
                    // Adjust minute, with proper rollover into hour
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

                2'b10: begin
                    // Adjust hour only
                    if (hour_bin == 5'd23)
                        hour_bin <= 5'd0;
                    else
                        hour_bin <= hour_bin + 5'd1;
                end

                default: begin
                    hour_bin   <= hour_bin;
                    minute_bin <= minute_bin;
                end
            endcase
        end else begin
            // Normal clock operation: advance one minute per clk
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

    // ------------------------------------------------------------
    // Convert internal binary time to BCD outputs
    // hour   = {tens, ones} in BCD, range 00 to 23
    // minute = {tens, ones} in BCD, range 00 to 59
    // ------------------------------------------------------------
    always @(*) begin
        hour[7:4]   = hour_bin / 10;
        hour[3:0]   = hour_bin % 10;
        minute[7:4] = minute_bin / 10;
        minute[3:0] = minute_bin % 10;
    end

endmodule