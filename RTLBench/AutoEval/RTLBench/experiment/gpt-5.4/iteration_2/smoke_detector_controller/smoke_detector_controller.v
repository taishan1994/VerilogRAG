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

reg [3:0] smoke_count;
reg       alarm;
reg       warning;

// Count consecutive cycles of asserted smoke.
// warning must assert on the 5th consecutive smoke cycle.
// alarm must assert on the 10th consecutive smoke cycle.
// reset or disarm clears both the counter and outputs.
always @(posedge clk or posedge rst or posedge disarm) begin
    if (rst) begin
        smoke_count <= 4'd0;
        warning     <= 1'b0;
        alarm       <= 1'b0;
    end
    else if (disarm) begin
        smoke_count <= 4'd0;
        warning     <= 1'b0;
        alarm       <= 1'b0;
    end
    else begin
        if (smoke) begin
            // Increment and saturate at 10.
            if (smoke_count < 4'd10)
                smoke_count <= smoke_count + 4'd1;
            else
                smoke_count <= smoke_count;

            // Use the current count to assert outputs on the exact
            // 5th and 10th consecutive smoke clock cycles.
            if (smoke_count >= 4'd4)
                warning <= 1'b1;
            else
                warning <= 1'b0;

            if (smoke_count >= 4'd9)
                alarm <= 1'b1;
            else
                alarm <= 1'b0;
        end
        else begin
            // Smoke not present: clear count and outputs.
            smoke_count <= 4'd0;
            warning     <= 1'b0;
            alarm       <= 1'b0;
        end
    end
end

endmodule