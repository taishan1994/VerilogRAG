module phone_billing (
    input        clk,
    input        rst,
    input        start,
    input        stop,
    output reg [15:0] cost,
    output reg        active
);

    // Counts elapsed seconds within the current billed minute (0 to 59)
    reg [5:0] sec_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Asynchronous reset
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            // Stop has priority while a call is active
            if (stop && active) begin
                active    <= 1'b0;
                sec_count <= 6'd0;
                cost      <= cost;   // Hold final cost
            end
            // Start a new call only when currently inactive
            else if (start && !active) begin
                active    <= 1'b1;
                cost      <= 16'd30; // Initial first-minute charge
                sec_count <= 6'd0;
            end
            // Billing/counting while call is active
            else if (active) begin
                if (sec_count == 6'd59) begin
                    sec_count <= 6'd0;
                    cost      <= cost + 16'd30; // Charge next minute
                end else begin
                    sec_count <= sec_count + 6'd1;
                    cost      <= cost;
                end
                active <= 1'b1;
            end
            // Idle state: hold outputs
            else begin
                cost      <= cost;
                active    <= 1'b0;
                sec_count <= 6'd0;
            end
        end
    end

endmodule