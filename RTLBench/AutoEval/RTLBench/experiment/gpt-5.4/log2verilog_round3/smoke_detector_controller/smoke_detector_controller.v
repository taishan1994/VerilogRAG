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

// Count consecutive cycles of smoke detection.
// - warning asserts when smoke has been high for 5 consecutive clock cycles
// - alarm asserts when smoke has been high for 10 consecutive clock cycles
// - rst or disarm clears the counter immediately
always @(posedge clk or posedge rst or posedge disarm) begin
    if (rst) begin
        smoke_count <= 4'd0;
    end
    else if (disarm) begin
        smoke_count <= 4'd0;
    end
    else begin
        if (smoke) begin
            // Saturate the count at 10 since larger values are not needed.
            if (smoke_count < 4'd10)
                smoke_count <= smoke_count + 4'd1;
            else
                smoke_count <= 4'd10;
        end
        else begin
            // Smoke must persist consecutively, so clear the count when smoke drops.
            smoke_count <= 4'd0;
        end
    end
end

// Drive outputs directly from the current consecutive-smoke count.
// This avoids threshold timing ambiguity and ensures:
// - warning is high on the 5th smoke cycle and later
// - alarm is high on the 10th smoke cycle and later
assign warning = (!rst && !disarm && (smoke_count >= 4'd5)) ? 1'b1 : 1'b0;
assign alarm   = (!rst && !disarm && (smoke_count >= 4'd10)) ? 1'b1 : 1'b0;

endmodule