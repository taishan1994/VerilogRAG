module smoke_detector_controller (
    input  wire clk,
    input  wire rst,
    input  wire smoke,
    input  wire disarm,
    output wire alarm,
    output wire warning
);

    // Counter for consecutive clock cycles with smoke asserted.
    // Counts up to 10 and then saturates.
    reg [3:0] smoke_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            smoke_count <= 4'd0;
        end else if (disarm) begin
            // Clear state when disarm is asserted
            smoke_count <= 4'd0;
        end else if (smoke) begin
            // Count consecutive smoke cycles, saturating at 10
            if (smoke_count < 4'd10)
                smoke_count <= smoke_count + 4'd1;
            else
                smoke_count <= smoke_count;
        end else begin
            // Smoke no longer present, clear consecutive count
            smoke_count <= 4'd0;
        end
    end

    // Outputs are immediately cleared when disarm is asserted
    assign warning = (~disarm) && (smoke_count >= 4'd5);
    assign alarm   = (~disarm) && (smoke_count >= 4'd10);

endmodule