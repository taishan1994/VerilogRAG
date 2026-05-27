module smoke_detector_controller(
    clk,
    rst,
    smoke,
    disarm,
    alarm,
    warning
);

input  clk;
input  rst;
input  smoke;
input  disarm;
output alarm;
output warning;

// Counts the number of consecutive clock cycles that smoke is asserted.
// 4 bits are sufficient because the count only needs to reach 10.
reg [3:0] smoke_count;

// Consecutive-smoke counter.
// Reset or disarm clears the counter immediately.
// While smoke remains high, the counter increments up to 10 and then saturates.
// If smoke goes low, the counter is cleared.
always @(posedge clk or posedge rst or posedge disarm) begin
    if (rst) begin
        smoke_count <= 4'd0;
    end
    else if (disarm) begin
        smoke_count <= 4'd0;
    end
    else begin
        if (smoke) begin
            if (smoke_count < 4'd10)
                smoke_count <= smoke_count + 4'd1;
            else
                smoke_count <= smoke_count;
        end
        else begin
            smoke_count <= 4'd0;
        end
    end
end

// Output thresholds:
// - warning asserts after 5 consecutive smoke cycles
// - alarm asserts after 10 consecutive smoke cycles
// Outputs are also forced low whenever disarm is asserted.
assign warning = (!disarm && (smoke_count >= 4'd5)) ? 1'b1 : 1'b0;
assign alarm   = (!disarm && (smoke_count >= 4'd10)) ? 1'b1 : 1'b0;

endmodule