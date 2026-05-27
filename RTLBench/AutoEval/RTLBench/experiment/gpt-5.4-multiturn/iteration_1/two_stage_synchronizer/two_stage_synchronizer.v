module two_stage_synchronizer (
    input  wire clk,
    input  wire rst,
    input  wire d,
    output wire q
);

    // Internal registers for the two synchronization stages
    reg sync_ff1;
    reg sync_ff2;

    // Two-stage synchronizer with synchronous reset
    always @(posedge clk) begin
        if (rst) begin
            sync_ff1 <= 1'b0;
            sync_ff2 <= 1'b0;
        end else begin
            sync_ff1 <= d;
            sync_ff2 <= sync_ff1;
        end
    end

    // Synchronized output
    assign q = sync_ff2;

endmodule