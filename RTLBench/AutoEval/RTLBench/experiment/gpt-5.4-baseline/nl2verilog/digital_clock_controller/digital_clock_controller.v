module digital_clock_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       set,
    input  wire [1:0] adj,
    output reg  [7:0] hour,
    output reg  [7:0] minute
);

    // Internal binary time counters
    reg [4:0] hour_bin;    // 0 to 23
    reg [5:0] minute_bin;  // 0 to 59

    // Sequential timekeeping and adjustment logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            hour_bin   <= 5'd0;
            minute_bin <= 6'd0;
        end else begin
            if (set) begin
                // Time adjustment mode
                case (adj)
                    2'b01: begin
                        // Adjust minute
                        if (minute_bin == 6'd59)
                            minute_bin <= 6'd0;
                        else
                            minute_bin <= minute_bin + 6'd1;

                        hour_bin <= hour_bin;
                    end

                    2'b10: begin
                        // Adjust hour
                        if (hour_bin == 5'd23)
                            hour_bin <= 5'd0;
                        else
                            hour_bin <= hour_bin + 5'd1;

                        minute_bin <= minute_bin;
                    end

                    default: begin
                        // No adjustment
                        hour_bin   <= hour_bin;
                        minute_bin <= minute_bin;
                    end
                endcase
            end else begin
                // Normal clock operation: advance time every clock
                if (minute_bin == 6'd59) begin
                    minute_bin <= 6'd0;

                    if (hour_bin == 5'd23)
                        hour_bin <= 5'd0;
                    else
                        hour_bin <= hour_bin + 5'd1;
                end else begin
                    minute_bin <= minute_bin + 6'd1;
                    hour_bin   <= hour_bin;
                end
            end
        end
    end

    // Binary to BCD conversion for outputs
    always @(*) begin
        hour   = {((hour_bin / 10) & 4'hF), ((hour_bin % 10) & 4'hF)};
        minute = {((minute_bin / 10) & 4'hF), ((minute_bin % 10) & 4'hF)};
    end

endmodule