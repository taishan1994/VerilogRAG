module two_stage_synchronizer (
    input  wire clk,  // Destination clock
    input  wire rst,  // Active-high reset
    input  wire d,    // Asynchronous input data
    output wire q     // Synchronized output data
);

    reg sync_ff1;
    reg sync_ff2;

    // Two-stage synchronizer
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync_ff1 <= 1'b0;
            sync_ff2 <= 1'b0;
        end else begin
            sync_ff1 <= d;
            sync_ff2 <= sync_ff1;
        end
    end

    assign q = sync_ff2;

endmodule