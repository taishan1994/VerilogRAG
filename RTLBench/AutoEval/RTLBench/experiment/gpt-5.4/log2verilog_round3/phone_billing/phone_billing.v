module phone_billing (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       stop,
    output reg [15:0] cost,
    output reg        active
);

    // sec_count tracks elapsed seconds within the current billed minute.
    // Valid range while active:
    //   0  : no extra second accumulated yet after a minute boundary
    //   1-59 : accumulated seconds in the current minute
    //
    // Billing rule implemented:
    // - When a call starts, charge the first minute immediately: cost = 30.
    // - The start clock is treated as the first elapsed second of the call.
    // - After every additional 60 seconds, add another 30.
    reg [5:0] sec_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            // Highest priority: stop billing immediately.
            if (stop) begin
                active    <= 1'b0;
                sec_count <= 6'd0;
                cost      <= cost;
            end
            // Start a new call only when currently idle.
            else if (start && !active) begin
                active    <= 1'b1;
                cost      <= 16'd30;   // First minute charged immediately
                sec_count <= 6'd1;     // Count the start clock as second 1
            end
            // While active, keep counting seconds.
            else if (active) begin
                active <= 1'b1;

                // When 60 seconds have elapsed in the current billed minute,
                // add another 30 cents and restart the second counter.
                if (sec_count == 6'd59) begin
                    sec_count <= 6'd0;
                    cost      <= cost + 16'd30;
                end else begin
                    sec_count <= sec_count + 6'd1;
                    cost      <= cost;
                end
            end
            // Idle: hold outputs/state.
            else begin
                active    <= 1'b0;
                sec_count <= 6'd0;
                cost      <= cost;
            end
        end
    end

endmodule