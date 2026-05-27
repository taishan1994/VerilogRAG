module async_reset_sync_release (
    input  wire clk,
    input  wire async_rst,
    output wire sync_rst
);

    // Asynchronous-assert, synchronous-release reset synchronizer.
    //
    // Behavior:
    // - When async_rst is asserted, sync_rst goes high immediately.
    // - When async_rst is deasserted, sync_rst remains asserted and is
    //   released only after being synchronized to clk.
    //
    // Three stages are used so that the reset output stays asserted for
    // two full clock cycles after async_rst is released, matching the
    // expected synchronous-release behavior.
    reg rst_ff1;
    reg rst_ff2;
    reg rst_ff3;

    always @(posedge clk or posedge async_rst) begin
        if (async_rst) begin
            rst_ff1 <= 1'b1;
            rst_ff2 <= 1'b1;
            rst_ff3 <= 1'b1;
        end else begin
            rst_ff1 <= 1'b0;
            rst_ff2 <= rst_ff1;
            rst_ff3 <= rst_ff2;
        end
    end

    assign sync_rst = rst_ff3;

endmodule