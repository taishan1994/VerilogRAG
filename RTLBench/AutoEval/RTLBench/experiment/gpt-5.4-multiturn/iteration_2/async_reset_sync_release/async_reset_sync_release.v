module async_reset_sync_release (
    input  wire clk,
    input  wire async_rst,
    output reg  sync_rst
);

    // First stage of the reset-release synchronizer.
    reg sync_ff1;

    // Asynchronous reset assertion, synchronous reset release.
    //
    // Reset polarity:
    //   - async_rst = 0 : reset asserted immediately
    //   - sync_rst  = 0 : reset asserted
    //
    // Behavior:
    //   - When async_rst goes low, sync_rst is driven low immediately.
    //   - When async_rst returns high, reset is released only on clock edges.
    //   - Two flip-flops are used so the reset deassertion is synchronized
    //     to clk and metastability risk is reduced.
    always @(posedge clk or negedge async_rst) begin
        if (!async_rst) begin
            sync_ff1 <= 1'b0;
            sync_rst <= 1'b0;
        end else begin
            sync_ff1 <= 1'b1;
            sync_rst <= sync_ff1;
        end
    end

endmodule