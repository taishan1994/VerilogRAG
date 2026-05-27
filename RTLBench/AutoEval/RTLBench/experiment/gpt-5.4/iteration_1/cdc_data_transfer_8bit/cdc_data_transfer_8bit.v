module cdc_data_transfer_8bit (
    input            wclk,      // write clock domain clock
    input            rclk,      // read clock domain clock
    input            rst,       // asynchronous active-high reset
    input      [7:0] din,       // write data
    input            wr,        // write enable in wclk domain
    output reg [7:0] dout,      // read data in rclk domain
    output reg       rd_valid   // 1-cycle pulse in rclk domain when dout updates
);

    // --------------------------------------------------------------------
    // 1-deep CDC mailbox
    //
    // Operation:
    // 1) In the write domain, a write is accepted only when no previous
    //    transfer is still pending.
    // 2) The accepted byte is stored in data_buf and held constant until the
    //    read domain acknowledges receipt.
    // 3) A toggle-based request crosses to the read domain through a 2-FF
    //    synchronizer.
    // 4) When the read domain detects a new request, it captures data_buf,
    //    pulses rd_valid for one rclk cycle, and returns an acknowledge toggle.
    // 5) The acknowledge crosses back through another 2-FF synchronizer,
    //    allowing the next write to be accepted.
    //
    // Notes:
    // - This module intentionally supports only one outstanding transfer.
    // - If wr is asserted while a previous transfer is pending, that write is
    //   ignored because there is no backpressure/ready output in the interface.
    // --------------------------------------------------------------------

    // Data is written in wclk domain and held stable until acknowledged.
    reg [7:0] data_buf;

    // Handshake toggles.
    reg req_toggle_w;   // request toggle generated in write domain
    reg ack_toggle_r;   // acknowledge toggle generated in read domain

    // Acknowledge synchronized into write domain.
    reg ack_sync_w_ff1;
    reg ack_sync_w_ff2;

    // Request synchronized into read domain.
    reg req_sync_r_ff1;
    reg req_sync_r_ff2;

    // Tracks the last synchronized request already consumed in read domain.
    reg req_seen_r;

    // Mailbox is full when request and synchronized acknowledge differ.
    wire mailbox_full_w;
    assign mailbox_full_w = (req_toggle_w != ack_sync_w_ff2);

    // --------------------------------------------------------------------
    // Write clock domain
    // --------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            data_buf       <= 8'b0;
            req_toggle_w   <= 1'b0;
            ack_sync_w_ff1 <= 1'b0;
            ack_sync_w_ff2 <= 1'b0;
        end else begin
            // Synchronize acknowledge toggle from read domain.
            ack_sync_w_ff1 <= ack_toggle_r;
            ack_sync_w_ff2 <= ack_sync_w_ff1;

            // Accept a new write only when mailbox is empty.
            if (wr && !mailbox_full_w) begin
                data_buf     <= din;
                req_toggle_w <= ~req_toggle_w;
            end
        end
    end

    // --------------------------------------------------------------------
    // Read clock domain
    // --------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            dout         <= 8'b0;
            rd_valid     <= 1'b0;
            ack_toggle_r <= 1'b0;
            req_sync_r_ff1 <= 1'b0;
            req_sync_r_ff2 <= 1'b0;
            req_seen_r     <= 1'b0;
        end else begin
            // Default: rd_valid is a one-cycle pulse.
            rd_valid <= 1'b0;

            // Synchronize request toggle from write domain.
            req_sync_r_ff1 <= req_toggle_w;
            req_sync_r_ff2 <= req_sync_r_ff1;

            // A new transfer is present when the synchronized request toggle
            // differs from the last request already processed.
            if (req_sync_r_ff2 != req_seen_r) begin
                // Safe because data_buf is held constant by the write domain
                // until this request is acknowledged.
                dout         <= data_buf;
                rd_valid     <= 1'b1;
                req_seen_r   <= req_sync_r_ff2;
                ack_toggle_r <= req_sync_r_ff2;
            end
        end
    end

endmodule