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
output reg alarm;
output reg warning;

// Counter to track how long smoke has remained asserted.
// 4 bits are enough to count beyond 10 cycles.
reg [3:0] smoke_count;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        smoke_count <= 4'd0;
        warning     <= 1'b0;
        alarm       <= 1'b0;
    end
    else if (disarm) begin
        // Disarm immediately clears counter and outputs
        smoke_count <= 4'd0;
        warning     <= 1'b0;
        alarm       <= 1'b0;
    end
    else begin
        if (smoke) begin
            // Increment counter while smoke remains asserted
            if (smoke_count < 4'd10)
                smoke_count <= smoke_count + 4'd1;
            else
                smoke_count <= smoke_count;

            // Assert warning after 5 persistent smoke cycles
            if (smoke_count >= 4'd4)
                warning <= 1'b1;
            else
                warning <= 1'b0;

            // Assert alarm after 10 persistent smoke cycles
            if (smoke_count >= 4'd9)
                alarm <= 1'b1;
            else
                alarm <= 1'b0;
        end
        else begin
            // Clear status when smoke is no longer present
            smoke_count <= 4'd0;
            warning     <= 1'b0;
            alarm       <= 1'b0;
        end
    end
end

endmodule