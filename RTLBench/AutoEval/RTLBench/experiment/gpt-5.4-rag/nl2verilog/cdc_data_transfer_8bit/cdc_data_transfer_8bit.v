module cdc_data_transfer_8bit (
    input              wclk,      // write clock domain
    input              rclk,      // read clock domain
    input              rst,       // asynchronous active-high reset
    input      [7:0]   din,       // write data
    input              wr,        // write strobe in wclk domain
    output reg [7:0]   dout,      // read data in rclk domain
    output reg         rd_valid   // pulses high for one rclk when new data is available
);

    // -------------------------------------------------------------------------
    // This module transfers 8-bit data from wclk domain to rclk domain.
    //
    // Implementation notes:
    // - A write-side holding register stores din when wr is asserted.
    // - A toggle bit is flipped for each write event.
    // - The toggle bit is synchronized into the read clock domain using 2 FFs.
    // - A change in the synchronized toggle indicates new data availability.
    // - The read domain captures the held data and pulses rd_valid for one rclk.
    //
    // Assumption:
    // - The write side must not issue a new wr pulse until the previous data has
    //   had enough time to be observed in the read clock domain. Since there is
    //   no acknowledge/backpressure port in the interface, back-to-back writes
    //   faster than the CDC latency may overwrite pending data.
    // -------------------------------------------------------------------------

    reg [7:0] data_hold_wclk;
    reg       wr_toggle_wclk;

    reg       wr_toggle_sync1_rclk;
    reg       wr_toggle_sync2_rclk;

    // Write clock domain:
    // Latch input data and toggle the event flag on each write request.
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            data_hold_wclk <= 8'b0;
            wr_toggle_wclk <= 1'b0;
        end else begin
            if (wr) begin
                data_hold_wclk <= din;
                wr_toggle_wclk <= ~wr_toggle_wclk;
            end
        end
    end

    // Read clock domain:
    // Synchronize the write toggle and detect a new transfer.
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wr_toggle_sync1_rclk <= 1'b0;
            wr_toggle_sync2_rclk <= 1'b0;
            dout                 <= 8'b0;
            rd_valid             <= 1'b0;
        end else begin
            wr_toggle_sync1_rclk <= wr_toggle_wclk;
            wr_toggle_sync2_rclk <= wr_toggle_sync1_rclk;

            // Pulse rd_valid when a new write event is observed.
            if (wr_toggle_sync2_rclk ^ wr_toggle_sync1_rclk) begin
                dout     <= data_hold_wclk;
                rd_valid <= 1'b1;
            end else begin
                rd_valid <= 1'b0;
            end
        end
    end

endmodule