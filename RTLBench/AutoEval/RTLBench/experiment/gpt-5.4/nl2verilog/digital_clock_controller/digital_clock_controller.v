module digital_clock_controller (
    input              clk,
    input              rst,
    input              set,
    input      [1:0]   adj,
    output reg [7:0]   hour,
    output reg [7:0]   minute
);

    // Internal binary time counters
    reg [4:0] hour_cnt;    // 0 to 23
    reg [5:0] minute_cnt;  // 0 to 59

    //--------------------------------------------------------------------------
    // Time keeping and time adjustment logic
    // Assumption:
    // - clk is a 1-minute tick for normal clock operation.
    // - When set = 1:
    //     adj = 2'b01 -> increment hour
    //     adj = 2'b10 -> increment minute
    //     other values -> hold current time
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour_cnt   <= 5'd0;
            minute_cnt <= 6'd0;
        end else if (set) begin
            case (adj)
                2'b01: begin
                    if (hour_cnt == 5'd23)
                        hour_cnt <= 5'd0;
                    else
                        hour_cnt <= hour_cnt + 5'd1;
                end

                2'b10: begin
                    if (minute_cnt == 6'd59)
                        minute_cnt <= 6'd0;
                    else
                        minute_cnt <= minute_cnt + 6'd1;
                end

                default: begin
                    hour_cnt   <= hour_cnt;
                    minute_cnt <= minute_cnt;
                end
            endcase
        end else begin
            // Normal timekeeping: increment minute every clock tick
            if (minute_cnt == 6'd59) begin
                minute_cnt <= 6'd0;

                if (hour_cnt == 5'd23)
                    hour_cnt <= 5'd0;
                else
                    hour_cnt <= hour_cnt + 5'd1;
            end else begin
                minute_cnt <= minute_cnt + 6'd1;
            end
        end
    end

    //--------------------------------------------------------------------------
    // Binary to BCD conversion for outputs
    // hour   = {tens, ones} in BCD, valid range 00 to 23
    // minute = {tens, ones} in BCD, valid range 00 to 59
    //--------------------------------------------------------------------------
    always @(*) begin
        hour[7:4]   = hour_cnt / 10;
        hour[3:0]   = hour_cnt % 10;

        minute[7:4] = minute_cnt / 10;
        minute[3:0] = minute_cnt % 10;
    end

endmodule