module pedometer_controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg [15:0]  count,
    output reg         goal
);

    // Daily step goal
    localparam [15:0] DAILY_GOAL = 16'd10000;

    // Step counter and goal detection
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 16'd0;
            goal  <= 1'b0;
        end else begin
            // Increment count on each detected step, with saturation at 16'hFFFF
            if (step) begin
                if (count != 16'hFFFF)
                    count <= count + 16'd1;
                else
                    count <= count;

                // Assert goal when count reaches 10000 steps
                if (count >= (DAILY_GOAL - 16'd1))
                    goal <= 1'b1;
            end
        end
    end

endmodule