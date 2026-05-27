module phone_billing (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       stop,
    output reg [15:0] cost,
    output reg        active
);

    // Counts elapsed seconds within the current paid minute.
    // Range: 0 to 59
    // - On call start, the first 30 cents is charged immediately.
    // - After each additional 60 seconds, another 30 cents is charged.
    reg [5:0] sec_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            // Stop has priority so billing ends immediately on this clock.
            if (stop) begin
                active    <= 1'b0;
                sec_count <= 6'd0;
                cost      <= cost;     // Hold final billed cost
            end
            // Start a new call only when currently idle.
            else if (start && !active) begin
                active    <= 1'b1;
                cost      <= 16'd30;   // First-minute fee charged immediately
                sec_count <= 6'd0;
            end
            // While active, count seconds and add 30 cents every 60 seconds.
            else if (active) begin
                active <= 1'b1;

                if (sec_count == 6'd59) begin
                    sec_count <= 6'd0;
                    cost      <= cost + 16'd30;
                end else begin
                    sec_count <= sec_count + 6'd1;
                    cost      <= cost;
                end
            end
            // Idle state: keep cost unchanged until next start or reset.
            else begin
                active    <= 1'b0;
                sec_count <= 6'd0;
                cost      <= cost;
            end
        end
    end

endmodule