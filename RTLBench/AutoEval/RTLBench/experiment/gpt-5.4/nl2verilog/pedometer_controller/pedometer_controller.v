module pedometer_controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg  [15:0] count,
    output wire        goal
);

    // Daily step goal
    localparam [15:0] DAILY_GOAL = 16'd10000;

    // Goal is achieved when count reaches or exceeds 10000
    assign goal = (count >= DAILY_GOAL);

    // Step counter
    // Increments by 1 on each clock when step is high
    // Resets to 0 when rst is asserted
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 16'd0;
        end else if (step) begin
            // Prevent overflow of the 16-bit counter
            if (count != 16'hFFFF)
                count <= count + 16'd1;
            else
                count <= count;
        end else begin
            count <= count;
        end
    end

endmodule