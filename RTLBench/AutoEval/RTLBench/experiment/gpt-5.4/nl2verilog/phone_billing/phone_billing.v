module phone_billing (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire        stop,
    output reg [15:0]  cost,
    output reg         active
);

    // Counts elapsed seconds within the current billed minute window.
    // Range used: 0 to 60
    // - On start: sec_count = 0, cost = 30
    // - For call durations 1..60 seconds, cost remains 30
    // - On the 61st second, cost increases to 60, and so on
    reg [6:0] sec_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 7'd0;
        end else begin
            // Stop has priority over start/counting so cost is frozen immediately
            if (stop) begin
                active    <= 1'b0;
                cost      <= cost;
                sec_count <= sec_count;
            end
            // Start a new call only when not already active
            else if (start && !active) begin
                active    <= 1'b1;
                cost      <= 16'd30;   // First-minute fee charged immediately
                sec_count <= 7'd0;
            end
            // Billing while call is active
            else if (active) begin
                // Charge another 30 cents only after more than 60 seconds
                // have elapsed in the current billed interval
                if (sec_count == 7'd60) begin
                    cost      <= cost + 16'd30;
                    sec_count <= 7'd1;
                end else begin
                    sec_count <= sec_count + 7'd1;
                    cost      <= cost;
                end
                active <= 1'b1;
            end
            // Idle state
            else begin
                active    <= 1'b0;
                cost      <= cost;
                sec_count <= 7'd0;
            end
        end
    end

endmodule