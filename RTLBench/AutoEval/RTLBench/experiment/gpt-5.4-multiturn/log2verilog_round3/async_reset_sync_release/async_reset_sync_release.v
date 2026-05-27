module async_reset_sync_release (
    input  wire clk,
    input  wire async_rst,
    output reg  sync_rst
);

    // First stage of the reset-release synchronizer.
    reg sync_ff1;

    // Asynchronous assertion, synchronous release reset synchronizer.
    //
    // Reset polarity:
    //   - async_rst = 0 : asynchronous reset asserted
    //   - sync_rst  = 1 : synchronized reset asserted
    //
    // Behavior:
    //   - When async_rst goes low, sync_rst is asserted immediately.
    //   - When async_rst returns high, sync_rst remains asserted and is
    //     released synchronously to clk after passing through two flip-flops.
    //   - This structure reduces metastability risk on reset deassertion.
    always @(posedge clk or negedge async_rst) begin
        if (!async_rst) begin
            sync_ff1 <= 1'b1;
            sync_rst <= 1'b1;
        end else begin
            sync_ff1 <= 1'b0;
            sync_rst <= sync_ff1;
        end
    end

endmodule