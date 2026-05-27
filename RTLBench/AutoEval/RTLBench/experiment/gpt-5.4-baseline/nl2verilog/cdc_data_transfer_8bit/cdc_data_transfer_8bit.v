module cdc_data_transfer_8bit (
    input              wclk,
    input              rclk,
    input              rst,
    input      [7:0]   din,
    input              wr,
    output reg [7:0]   dout,
    output reg         rd_valid
);

    // Write-domain holding register for data being transferred.
    reg [7:0] wdata_hold;

    // Toggle-based request/acknowledge handshake.
    reg wreq_toggle;
    reg rack_toggle;

    // Synchronizers for acknowledge into write clock domain.
    reg rack_sync1_w;
    reg rack_sync2_w;

    // Synchronizers for request into read clock domain.
    reg wreq_sync1_r;
    reg wreq_sync2_r;
    reg wreq_sync2_r_d;

    wire w_busy;
    wire r_new_data;

    // Write side is busy while request and synchronized acknowledge differ.
    assign w_busy    = (wreq_toggle != rack_sync2_w);

    // New data is detected in read domain when synchronized request toggles.
    assign r_new_data = (wreq_sync2_r ^ wreq_sync2_r_d);

    // ------------------------------------------------------------------------
    // Write clock domain
    // Accepts a write only when the single-entry transfer buffer is not busy.
    // ------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wdata_hold   <= 8'b0;
            wreq_toggle  <= 1'b0;
            rack_sync1_w <= 1'b0;
            rack_sync2_w <= 1'b0;
        end else begin
            // Synchronize read-domain acknowledge back into write domain.
            rack_sync1_w <= rack_toggle;
            rack_sync2_w <= rack_sync1_w;

            // Latch data and issue a new transfer request when not busy.
            if (wr && !w_busy) begin
                wdata_hold  <= din;
                wreq_toggle <= ~wreq_toggle;
            end
        end
    end

    // ------------------------------------------------------------------------
    // Read clock domain
    // Detects new transfer request, captures stable write-domain data, and
    // generates a one-cycle rd_valid pulse.
    // ------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wreq_sync1_r   <= 1'b0;
            wreq_sync2_r   <= 1'b0;
            wreq_sync2_r_d <= 1'b0;
            rack_toggle    <= 1'b0;
            dout           <= 8'b0;
            rd_valid       <= 1'b0;
        end else begin
            // Synchronize write-domain request into read domain.
            wreq_sync1_r   <= wreq_toggle;
            wreq_sync2_r   <= wreq_sync1_r;
            wreq_sync2_r_d <= wreq_sync2_r;

            // Default: no valid pulse unless a new transfer is detected.
            rd_valid <= 1'b0;

            if (r_new_data) begin
                // Safe because write domain holds wdata_hold stable until ack returns.
                dout       <= wdata_hold;
                rd_valid   <= 1'b1;
                rack_toggle <= ~rack_toggle;
            end
        end
    end

endmodule