module pedometer_controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg [15:0]  count,
    output wire        goal
);

    // Daily step goal threshold
    localparam [15:0] GOAL_STEPS = 16'd10000;

    // Step counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 16'd0;
        end else begin
            // Increment count when a step is detected
            // Saturate at maximum 16-bit value to prevent overflow
            if (step) begin
                if (count != 16'hFFFF)
                    count <= count + 16'd1;
                else
                    count <= count;
            end else begin
                count <= count;
            end
        end
    end

    // Goal achieved when count reaches or exceeds 10000
    assign goal = (count >= GOAL_STEPS) ? 1'b1 : 1'b0;

endmodule