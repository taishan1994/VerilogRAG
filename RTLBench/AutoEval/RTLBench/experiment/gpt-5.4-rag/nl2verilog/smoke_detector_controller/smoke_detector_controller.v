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

// Counter to track consecutive clock cycles of detected smoke.
// 4 bits are sufficient to count up to 10 and saturate there.
reg [3:0] smoke_count;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        smoke_count <= 4'd0;
        warning     <= 1'b0;
        alarm       <= 1'b0;
    end
    else if (disarm) begin
        // Disarm clears the outputs and counter immediately
        smoke_count <= 4'd0;
        warning     <= 1'b0;
        alarm       <= 1'b0;
    end
    else begin
        // Count consecutive smoke detection cycles
        if (smoke) begin
            if (smoke_count < 4'd10)
                smoke_count <= smoke_count + 4'd1;
            else
                smoke_count <= smoke_count;
        end
        else begin
            smoke_count <= 4'd0;
        end

        // Assert warning after 5 consecutive smoke cycles
        if (smoke && (smoke_count >= 4'd4))
            warning <= 1'b1;
        else
            warning <= 1'b0;

        // Assert alarm after 10 consecutive smoke cycles
        if (smoke && (smoke_count >= 4'd9))
            alarm <= 1'b1;
        else
            alarm <= 1'b0;
    end
end

endmodule