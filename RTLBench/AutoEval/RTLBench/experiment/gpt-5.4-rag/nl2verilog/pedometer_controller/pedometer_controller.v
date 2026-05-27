module pedometer_controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg  [15:0] count,
    output reg         goal
);

    // Daily step goal
    localparam [15:0] GOAL_COUNT = 16'd10000;
    localparam [15:0] MAX_COUNT  = 16'hFFFF;

    // Count steps on each rising clock edge when step is asserted.
    // Reset clears both the step count and goal flag.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 16'd0;
            goal  <= 1'b0;
        end else begin
            // Step counter with saturation at maximum 16-bit value
            if (step) begin
                if (count != MAX_COUNT)
                    count <= count + 16'd1;
                else
                    count <= count;
            end

            // Goal flag stays high once the goal is achieved until reset
            if (goal) begin
                goal <= 1'b1;
            end else if (step && ((count + 16'd1) >= GOAL_COUNT)) begin
                goal <= 1'b1;
            end else begin
                goal <= 1'b0;
            end
        end
    end

endmodule