module pedometer_controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg  [15:0] count,
    output wire        goal
);

    // Daily target step count
    localparam [15:0] DAILY_GOAL = 16'd10000;

    // Goal is achieved once the counter reaches the daily goal
    assign goal = (count >= DAILY_GOAL);

    // Step counter
    // - Asynchronous active-high reset
    // - Increments by 1 when step is high
    // - Saturates at DAILY_GOAL so it does not count beyond 10000
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 16'd0;
        end else if (step) begin
            if (count < DAILY_GOAL)
                count <= count + 16'd1;
            else
                count <= DAILY_GOAL;
        end else begin
            count <= count;
        end
    end

endmodule