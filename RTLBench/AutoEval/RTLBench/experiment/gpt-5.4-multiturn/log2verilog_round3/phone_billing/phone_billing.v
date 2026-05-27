module phone_billing (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       stop,
    output reg [15:0] cost,
    output reg        active
);

    // Assumption:
    //   clk is a 1 Hz clock, so each rising edge represents 1 second.
    //
    // Billing policy:
    //   - Reset clears all state.
    //   - When a call starts, billing becomes active immediately and the
    //     first-minute fee (30 cents) is charged immediately.
    //   - While active, another 30 cents is charged for each additional
    //     60-second interval.
    //   - When stop is asserted, the call ends immediately and the current
    //     cost is held.
    //
    // Counter definition:
    //   sec_count tracks the current second position within the presently
    //   billed minute, using values 1..60 while active.
    //   - On start: sec_count = 1, because the first billed minute begins
    //     immediately when the call starts.
    //   - Each active second advances sec_count.
    //   - When sec_count reaches 60 and another active second occurs,
    //     the next 30-cent charge is applied and sec_count returns to 1.

    reg [5:0] sec_count;  // Valid active range: 1 to 60

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            if (active) begin
                // stop has priority while a call is active
                if (stop) begin
                    active    <= 1'b0;
                    sec_count <= 6'd0;
                    cost      <= cost;
                end else begin
                    active <= 1'b1;

                    // Charge another 30 cents every 60 active seconds
                    if (sec_count == 6'd60) begin
                        cost      <= cost + 16'd30;
                        sec_count <= 6'd1;
                    end else begin
                        cost      <= cost;
                        sec_count <= sec_count + 6'd1;
                    end
                end
            end else begin
                // Idle state: wait for a new call to start
                if (start) begin
                    active    <= 1'b1;
                    cost      <= 16'd30;
                    sec_count <= 6'd1;
                end else begin
                    active    <= 1'b0;
                    cost      <= cost;
                    sec_count <= 6'd0;
                end
            end
        end
    end

endmodule