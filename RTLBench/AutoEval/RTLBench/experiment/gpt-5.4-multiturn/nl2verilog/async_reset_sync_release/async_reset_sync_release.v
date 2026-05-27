module async_reset_sync_release (
    input  wire clk,
    input  wire async_rst,
    output reg  sync_rst
);

    // Internal synchronizer stage
    reg sync_ff1;

    // Asynchronous assertion, synchronous deassertion
    // When async_rst is asserted, both stages are immediately set.
    // When async_rst is deasserted, the reset is released synchronously
    // over two clock cycles to reduce metastability risk.
    always @(posedge clk or posedge async_rst) begin
        if (async_rst) begin
            sync_ff1 <= 1'b1;
            sync_rst <= 1'b1;
        end else begin
            sync_ff1 <= 1'b0;
            sync_rst <= sync_ff1;
        end
    end

endmodule