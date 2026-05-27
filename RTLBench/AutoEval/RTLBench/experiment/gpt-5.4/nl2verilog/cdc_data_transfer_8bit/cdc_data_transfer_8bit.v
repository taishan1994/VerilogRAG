module cdc_data_transfer_8bit (
    input              wclk,      // write clock domain
    input              rclk,      // read clock domain
    input              rst,       // asynchronous reset
    input      [7:0]   din,       // write data
    input              wr,        // write enable
    output reg [7:0]   dout,      // read data
    output reg         rd_valid   // pulses high for one rclk cycle when new data is available
);

    // ------------------------------------------------------------------------
    // Simple 1-deep CDC mailbox using request/acknowledge toggle handshake.
    //
    // Behavior:
    // - On wr in the write clock domain, data is accepted only when the internal
    //   mailbox is not busy.
    // - Accepted data is transferred safely to the read clock domain.
    // - rd_valid pulses for one rclk cycle when dout updates with new data.
    // - If wr is asserted while a previous transfer is still in progress, the
    //   new write is ignored because no backpressure/output-ready port exists.
    // ------------------------------------------------------------------------

    // Data holding register in write clock domain.
    reg [7:0] data_buf;

    // Toggle-based handshake signals.
    reg req_toggle_w;   // generated in write domain
    reg ack_toggle_r;   // generated in read domain

    // Busy flag in write domain.
    reg busy_w;

    // Synchronizers: ack into write domain.
    reg ack_sync_w_ff1, ack_sync_w_ff2;

    // Synchronizers: req into read domain.
    reg req_sync_r_ff1, req_sync_r_ff2;

    // Previous synchronized request toggle in read domain.
    reg req_sync_r_ff2_d;

    // ------------------------------------------------------------------------
    // Write clock domain
    // ------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            data_buf       <= 8'b0;
            req_toggle_w   <= 1'b0;
            busy_w         <= 1'b0;
            ack_sync_w_ff1 <= 1'b0;
            ack_sync_w_ff2 <= 1'b0;
        end else begin
            // Synchronize acknowledge toggle from read domain.
            ack_sync_w_ff1 <= ack_toggle_r;
            ack_sync_w_ff2 <= ack_sync_w_ff1;

            // Clear busy once acknowledge returns.
            if (ack_sync_w_ff2 == req_toggle_w)
                busy_w <= 1'b0;

            // Accept a new write only when not busy.
            if (wr && !busy_w) begin
                data_buf     <= din;
                req_toggle_w <= ~req_toggle_w;
                busy_w       <= 1'b1;
            end
        end
    end

    // ------------------------------------------------------------------------
    // Read clock domain
    // ------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            dout            <= 8'b0;
            rd_valid        <= 1'b0;
            ack_toggle_r    <= 1'b0;
            req_sync_r_ff1  <= 1'b0;
            req_sync_r_ff2  <= 1'b0;
            req_sync_r_ff2_d<= 1'b0;
        end else begin
            // Default: rd_valid is a one-cycle pulse.
            rd_valid <= 1'b0;

            // Synchronize request toggle from write domain.
            req_sync_r_ff1   <= req_toggle_w;
            req_sync_r_ff2   <= req_sync_r_ff1;
            req_sync_r_ff2_d <= req_sync_r_ff2;

            // Detect a new transfer.
            if (req_sync_r_ff2 != req_sync_r_ff2_d) begin
                // Capture stable data bus. The source holds data_buf constant
                // until acknowledgement returns.
                dout         <= data_buf;
                rd_valid     <= 1'b1;
                ack_toggle_r <= req_sync_r_ff2;
            end
        end
    end

endmodule