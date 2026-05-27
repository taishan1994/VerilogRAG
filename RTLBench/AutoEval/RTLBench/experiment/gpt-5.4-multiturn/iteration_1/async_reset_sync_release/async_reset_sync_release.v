module async_reset_sync_release (
    input  wire clk,
    input  wire async_rst,
    output reg  sync_rst
);

    // First stage of the reset synchronizer.
    reg sync_ff1;

    // Asynchronous assertion, synchronous release.
    //
    // async_rst is treated as an active-low asynchronous reset input:
    //   - When async_rst = 0, reset is asserted immediately.
    //   - When async_rst returns to 1, the reset output remains asserted
    //     and is then released synchronously through the clock domain.
    //
    // Two flip-flops are used to reduce metastability risk during reset release.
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