module smoke_detector_controller (
    input  wire clk,
    input  wire rst,
    input  wire smoke,
    input  wire disarm,
    output wire alarm,
    output wire warning
);

    // Counts consecutive clock cycles during which smoke is asserted.
    // The counter saturates at 10 because larger values are not needed.
    reg [3:0] smoke_count;
    reg [3:0] next_smoke_count;

    // Next-state logic for the consecutive-smoke counter.
    always @(*) begin
        if (rst || disarm) begin
            next_smoke_count = 4'd0;
        end else if (smoke) begin
            if (smoke_count < 4'd10)
                next_smoke_count = smoke_count + 4'd1;
            else
                next_smoke_count = 4'd10;
        end else begin
            next_smoke_count = 4'd0;
        end
    end

    // State register.
    always @(posedge clk or posedge rst) begin
        if (rst)
            smoke_count <= 4'd0;
        else
            smoke_count <= next_smoke_count;
    end

    // Drive outputs from the effective count for the current cycle so that:
    // - warning asserts on the 5th consecutive smoke cycle
    // - alarm asserts on the 10th consecutive smoke cycle
    // Outputs are forced low whenever disarm is asserted.
    assign warning = (!disarm) && (next_smoke_count >= 4'd5);
    assign alarm   = (!disarm) && (next_smoke_count >= 4'd10);

endmodule