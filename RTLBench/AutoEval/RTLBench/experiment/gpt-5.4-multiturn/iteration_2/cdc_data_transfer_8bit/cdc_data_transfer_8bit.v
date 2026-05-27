module cdc_data_transfer_8bit (
    input            wclk,
    input            rclk,
    input            rst,
    input      [7:0] din,
    input            wr,
    output reg [7:0] dout,
    output reg       rd_valid
);

    //--------------------------------------------------------------------------
    // 8-bit clock-domain crossing data transfer
    //
    // Implementation:
    // - A one-word handshake-based CDC bridge is used.
    // - When wr is asserted in the write clock domain and the bridge is idle,
    //   din is captured into a holding register.
    // - A request toggle is sent to the read clock domain.
    // - The read clock domain detects the request toggle, captures the stable
    //   data, updates dout, and pulses rd_valid for one rclk cycle.
    // - An acknowledge toggle is sent back to the write clock domain so that
    //   the next write can be accepted.
    //
    // Notes:
    // - This design safely transfers one byte at a time across clock domains.
    // - If wr is asserted while a previous transfer is still pending, the new
    //   input is ignored because there is no backpressure output in the spec.
    //--------------------------------------------------------------------------

    //--------------------------------------------------------------------------
    // Write-domain holding register and request handshake
    //--------------------------------------------------------------------------
    reg [7:0] data_hold;
    reg       req_toggle;

    // Acknowledge toggle synchronized into write clock domain
    reg ack_sync_wclk_ff1;
    reg ack_sync_wclk_ff2;

    //--------------------------------------------------------------------------
    // Read-domain synchronized request handshake
    //--------------------------------------------------------------------------
    reg req_sync_rclk_ff1;
    reg req_sync_rclk_ff2;
    reg req_sync_rclk_ff3;

    //--------------------------------------------------------------------------
    // Data bus synchronized into read clock domain
    // Since data_hold remains stable until acknowledge returns, it can be
    // sampled in the read domain using simple multi-stage registers.
    //--------------------------------------------------------------------------
    reg [7:0] data_sync_rclk_ff1;
    reg [7:0] data_sync_rclk_ff2;

    //--------------------------------------------------------------------------
    // Read-domain acknowledge handshake
    //--------------------------------------------------------------------------
    reg ack_toggle;

    //--------------------------------------------------------------------------
    // Write side can accept a new transfer only when request and synchronized
    // acknowledge toggles are equal, meaning no transfer is pending.
    //--------------------------------------------------------------------------
    wire write_ready;
    assign write_ready = (req_toggle == ack_sync_wclk_ff2);

    //--------------------------------------------------------------------------
    // Synchronize acknowledge toggle into write clock domain
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            ack_sync_wclk_ff1 <= 1'b0;
            ack_sync_wclk_ff2 <= 1'b0;
        end else begin
            ack_sync_wclk_ff1 <= ack_toggle;
            ack_sync_wclk_ff2 <= ack_sync_wclk_ff1;
        end
    end

    //--------------------------------------------------------------------------
    // Write clock domain:
    // Capture input data and launch a new request when idle.
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            data_hold  <= 8'd0;
            req_toggle <= 1'b0;
        end else begin
            if (wr && write_ready) begin
                data_hold  <= din;
                req_toggle <= ~req_toggle;
            end
        end
    end

    //--------------------------------------------------------------------------
    // Synchronize request toggle and data bus into read clock domain
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            req_sync_rclk_ff1  <= 1'b0;
            req_sync_rclk_ff2  <= 1'b0;
            req_sync_rclk_ff3  <= 1'b0;
            data_sync_rclk_ff1 <= 8'd0;
            data_sync_rclk_ff2 <= 8'd0;
        end else begin
            req_sync_rclk_ff1  <= req_toggle;
            req_sync_rclk_ff2  <= req_sync_rclk_ff1;
            req_sync_rclk_ff3  <= req_sync_rclk_ff2;

            data_sync_rclk_ff1 <= data_hold;
            data_sync_rclk_ff2 <= data_sync_rclk_ff1;
        end
    end

    //--------------------------------------------------------------------------
    // Read clock domain:
    // Detect a new request by observing a toggle change after synchronization.
    // When a new transfer arrives, update dout and pulse rd_valid for one cycle.
    // Then toggle acknowledge back to the write domain.
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            dout      <= 8'd0;
            rd_valid  <= 1'b0;
            ack_toggle <= 1'b0;
        end else begin
            rd_valid <= 1'b0;

            if (req_sync_rclk_ff2 != req_sync_rclk_ff3) begin
                dout       <= data_sync_rclk_ff2;
                rd_valid   <= 1'b1;
                ack_toggle <= ~ack_toggle;
            end
        end
    end

endmodule