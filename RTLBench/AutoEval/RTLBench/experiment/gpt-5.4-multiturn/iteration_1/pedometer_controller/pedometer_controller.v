module pedometer_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       step,
    output reg [15:0] count,
    output reg        goal
);

    // Daily step target
    localparam [15:0] DAILY_GOAL = 16'd10000;

    // Count steps up to the daily goal.
    // Once the goal is reached, keep count saturated at 10000
    // and assert the goal flag.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 16'd0;
            goal  <= 1'b0;
        end else begin
            if (step) begin
                if (count < DAILY_GOAL)
                    count <= count + 16'd1;
                else
                    count <= DAILY_GOAL;
            end else begin
                count <= count;
            end

            // Goal is asserted once the count reaches the daily target
            if (count >= (DAILY_GOAL - 16'd1) && step)
                goal <= 1'b1;
            else if (count >= DAILY_GOAL)
                goal <= 1'b1;
            else
                goal <= 1'b0;
        end
    end

endmodule