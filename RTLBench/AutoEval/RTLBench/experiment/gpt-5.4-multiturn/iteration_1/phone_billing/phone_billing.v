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
    // Billing behavior:
    // - On start, a new call begins immediately:
    //     active = 1
    //     cost   = 30 cents
    // - While the call is active, another 30 cents is added every 60 seconds.
    // - On stop, the call ends immediately and cost is held.
    // - On rst, all state is cleared.
    //
    // To match the required behavior, the start clock is counted as the first
    // second of the current 60-second billing interval. Therefore:
    // - sec_count = 1 right after start
    // - when sec_count reaches 60, another 30 cents is charged and the counter
    //   restarts at 1 for the next interval

    reg [5:0] sec_count;  // Counts 1 to 60 while active

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            if (active) begin
                // stop has priority: end billing immediately and keep final cost
                if (stop) begin
                    active    <= 1'b0;
                    sec_count <= 6'd0;
                end else begin
                    // Continue active call timing
                    if (sec_count == 6'd60) begin
                        cost      <= cost + 16'd30;
                        sec_count <= 6'd1;
                    end else begin
                        sec_count <= sec_count + 6'd1;
                    end
                    active <= 1'b1;
                end
            end else begin
                // Idle state: wait for a new call to start
                if (start) begin
                    active    <= 1'b1;
                    cost      <= 16'd30;
                    sec_count <= 6'd1;
                end else begin
                    active    <= 1'b0;
                    cost      <= 16'd0;
                    sec_count <= 6'd0;
                end
            end
        end
    end

endmodule