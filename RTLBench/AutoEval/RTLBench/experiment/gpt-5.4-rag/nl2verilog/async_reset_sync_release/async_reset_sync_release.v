module async_reset_sync_release (
    input  wire clk,
    input  wire async_rst,
    output wire sync_rst
);

    // Two-stage synchronizer for asynchronous reset assertion
    // and synchronous reset deassertion.
    reg [1:0] rst_sync_ff;

    always @(posedge clk or posedge async_rst) begin
        if (async_rst)
            rst_sync_ff <= 2'b11;
        else
            rst_sync_ff <= {rst_sync_ff[0], 1'b0};
    end

    assign sync_rst = rst_sync_ff[1];

endmodule