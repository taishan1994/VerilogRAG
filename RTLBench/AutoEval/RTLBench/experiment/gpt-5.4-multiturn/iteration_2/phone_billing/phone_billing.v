module phone_billing (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       stop,
    output reg [15:0] cost,
    output reg        active
);

    // Assumption:
    // clk is a 1 Hz clock, so each rising edge represents 1 second.
    //
    // Billing rules implemented:
    // - rst=1: clear all state immediately
    // - start=1 while idle: begin a new call, active=1, cost=30 cents
    // - while active: add 30 cents every 60 seconds
    // - stop=1 while active: end the call immediately, hold final cost
    //
    // Second counter behavior:
    // - sec_count counts elapsed seconds since the last charge interval started
    // - On start, sec_count is cleared to 0
    // - Each active second increments sec_count
    // - When 60 seconds have elapsed, another 30 cents is charged and
    //   sec_count restarts from 0

    reg [5:0] sec_count;  // Counts 0 to 59

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            if (active) begin
                // stop has priority over continued billing
                if (stop) begin
                    active    <= 1'b0;
                    sec_count <= 6'd0;
                    cost      <= cost;      // hold final cost
                end else begin
                    active <= 1'b1;

                    // Charge every 60 active seconds
                    if (sec_count == 6'd59) begin
                        cost      <= cost + 16'd30;
                        sec_count <= 6'd0;
                    end else begin
                        cost      <= cost;
                        sec_count <= sec_count + 6'd1;
                    end
                end
            end else begin
                // Idle state: retain previous cost until reset or next start
                if (start) begin
                    active    <= 1'b1;
                    cost      <= 16'd30;
                    sec_count <= 6'd0;
                end else begin
                    active    <= 1'b0;
                    cost      <= cost;
                    sec_count <= 6'd0;
                end
            end
        end
    end

endmodule