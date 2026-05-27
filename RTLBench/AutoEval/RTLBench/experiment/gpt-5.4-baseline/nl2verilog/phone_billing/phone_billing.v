module phone_billing (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       stop,
    output reg [15:0] cost,
    output reg        active
);

    // Counts elapsed seconds within the current billing minute (0 to 59)
    reg [5:0] sec_count;

    always @(posedge clk) begin
        if (rst) begin
            // Reset all outputs and internal state
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            if (active) begin
                // Stop has priority while a call is active
                if (stop) begin
                    active    <= 1'b0;
                    cost      <= cost;
                    sec_count <= sec_count;
                end else begin
                    // Advance time while the call is active
                    if (sec_count == 6'd59) begin
                        sec_count <= 6'd0;
                        cost      <= cost + 16'd30;
                    end else begin
                        sec_count <= sec_count + 6'd1;
                        cost      <= cost;
                    end
                    active <= 1'b1;
                end
            end else begin
                // Start a new call only when currently inactive
                if (start) begin
                    active    <= 1'b1;
                    cost      <= 16'd30;  // First-minute fee charged immediately
                    sec_count <= 6'd0;
                end else begin
                    active    <= 1'b0;
                    cost      <= cost;
                    sec_count <= sec_count;
                end
            end
        end
    end

endmodule