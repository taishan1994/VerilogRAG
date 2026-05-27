module cdc_data_transfer_8bit (
    input              wclk,
    input              rclk,
    input              rst,
    input      [7:0]   din,
    input              wr,
    output reg [7:0]   dout,
    output reg         rd_valid
);

    //--------------------------------------------------------------------------
    // Write-domain storage and handshake
    //--------------------------------------------------------------------------
    reg [7:0] data_buf;
    reg       req_toggle;

    //--------------------------------------------------------------------------
    // Read-domain handshake
    //--------------------------------------------------------------------------
    reg       ack_toggle;

    //--------------------------------------------------------------------------
    // Cross-domain synchronizers
    //--------------------------------------------------------------------------
    reg req_sync_ff1, req_sync_ff2;
    reg ack_sync_ff1, ack_sync_ff2;

    //--------------------------------------------------------------------------
    // Write-domain busy indication:
    // A new write is accepted only when the previous transfer has been
    // acknowledged by the read clock domain.
    //--------------------------------------------------------------------------
    wire write_busy;
    assign write_busy = (req_toggle != ack_sync_ff2);

    //--------------------------------------------------------------------------
    // Write clock domain
    // Latch data and toggle request when a write is accepted.
    // The data remains stable until the read side acknowledges receipt.
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            data_buf    <= 8'd0;
            req_toggle  <= 1'b0;
            ack_sync_ff1 <= 1'b0;
            ack_sync_ff2 <= 1'b0;
        end else begin
            // Synchronize acknowledge toggle from read domain
            ack_sync_ff1 <= ack_toggle;
            ack_sync_ff2 <= ack_sync_ff1;

            // Accept one write when buffer is not busy
            if (wr && !write_busy) begin
                data_buf   <= din;
                req_toggle <= ~req_toggle;
            end
        end
    end

    //--------------------------------------------------------------------------
    // Read clock domain
    // Detect a new request after synchronization, capture the stable data,
    // assert rd_valid for one rclk cycle, and toggle acknowledge.
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            req_sync_ff1 <= 1'b0;
            req_sync_ff2 <= 1'b0;
            ack_toggle   <= 1'b0;
            dout         <= 8'd0;
            rd_valid     <= 1'b0;
        end else begin
            // Synchronize request toggle from write domain
            req_sync_ff1 <= req_toggle;
            req_sync_ff2 <= req_sync_ff1;

            // Default: rd_valid is a one-cycle pulse
            rd_valid <= 1'b0;

            // New data available when synchronized request differs from ack
            if (req_sync_ff2 != ack_toggle) begin
                dout       <= data_buf;
                rd_valid   <= 1'b1;
                ack_toggle <= req_sync_ff2;
            end
        end
    end

endmodule