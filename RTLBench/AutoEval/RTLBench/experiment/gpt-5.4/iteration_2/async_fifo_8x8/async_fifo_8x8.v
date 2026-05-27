module async_fifo_8x8 (
    input            wclk,   // Write clock
    input            rclk,   // Read clock
    input            rst,    // Asynchronous reset, active high
    input            wr,     // Write enable
    input            rd,     // Read enable
    input      [7:0] din,    // Write data
    output reg [7:0] dout,   // Read data
    output reg       empty,  // FIFO empty flag
    output reg       full    // FIFO full flag
);

    // -------------------------------------------------------------------------
    // Configuration
    // Depth = 8 entries, data width = 8 bits
    // Pointer width = address bits + 1 extra wrap bit = 4 bits
    // -------------------------------------------------------------------------
    localparam ADDR_W = 3;
    localparam PTR_W  = 4;

    // -------------------------------------------------------------------------
    // FIFO storage
    // -------------------------------------------------------------------------
    reg [7:0] mem [0:7];

    // -------------------------------------------------------------------------
    // Binary and Gray-code pointers
    // Binary pointers are used for memory addressing.
    // Gray-code pointers are synchronized across clock domains.
    // -------------------------------------------------------------------------
    reg [PTR_W-1:0] wbin;
    reg [PTR_W-1:0] wgray;
    reg [PTR_W-1:0] rbin;
    reg [PTR_W-1:0] rgray;

    // -------------------------------------------------------------------------
    // Cross-domain pointer synchronizers
    // -------------------------------------------------------------------------
    reg [PTR_W-1:0] rgray_sync1, rgray_sync2;  // Read pointer into write domain
    reg [PTR_W-1:0] wgray_sync1, wgray_sync2;  // Write pointer into read domain

    // -------------------------------------------------------------------------
    // Gray-code conversion
    // -------------------------------------------------------------------------
    function [PTR_W-1:0] bin2gray;
        input [PTR_W-1:0] bin;
        begin
            bin2gray = (bin >> 1) ^ bin;
        end
    endfunction

    // -------------------------------------------------------------------------
    // Next-pointer calculations
    // -------------------------------------------------------------------------
    wire              winc;
    wire              rinc;
    wire [PTR_W-1:0]  wbin_next;
    wire [PTR_W-1:0]  wgray_next;
    wire [PTR_W-1:0]  rbin_next;
    wire [PTR_W-1:0]  rgray_next;
    wire              full_next;

    assign winc      = wr && !full;
    assign rinc      = rd && !empty;

    assign wbin_next  = wbin + {{(PTR_W-1){1'b0}}, winc};
    assign wgray_next = bin2gray(wbin_next);

    assign rbin_next  = rbin + {{(PTR_W-1){1'b0}}, rinc};
    assign rgray_next = bin2gray(rbin_next);

    // Standard async FIFO full detection in Gray code:
    // FIFO is full when the next write pointer equals the synchronized read
    // pointer with the two MSBs inverted.
    assign full_next =
        (wgray_next == {~rgray_sync2[PTR_W-1:PTR_W-2], rgray_sync2[PTR_W-3:0]});

    // -------------------------------------------------------------------------
    // Synchronize read pointer into write clock domain
    // -------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rgray_sync1 <= {PTR_W{1'b0}};
            rgray_sync2 <= {PTR_W{1'b0}};
        end else begin
            rgray_sync1 <= rgray;
            rgray_sync2 <= rgray_sync1;
        end
    end

    // -------------------------------------------------------------------------
    // Synchronize write pointer into read clock domain
    // -------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wgray_sync1 <= {PTR_W{1'b0}};
            wgray_sync2 <= {PTR_W{1'b0}};
        end else begin
            wgray_sync1 <= wgray;
            wgray_sync2 <= wgray_sync1;
        end
    end

    // -------------------------------------------------------------------------
    // Write-domain logic
    // -------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wbin <= {PTR_W{1'b0}};
            wgray <= {PTR_W{1'b0}};
            full <= 1'b0;
        end else begin
            // Write data when enabled and FIFO is not full.
            if (winc) begin
                mem[wbin[ADDR_W-1:0]] <= din;
                wbin  <= wbin_next;
                wgray <= wgray_next;
            end

            // Full flag is generated in the write clock domain.
            full <= full_next;
        end
    end

    // -------------------------------------------------------------------------
    // Read-domain logic
    // Empty is intentionally derived from the current synchronized write pointer
    // and current read pointer. This avoids asserting empty too early while a
    // read is still being completed in simulation.
    // -------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rbin  <= {PTR_W{1'b0}};
            rgray <= {PTR_W{1'b0}};
            dout  <= 8'h00;
            empty <= 1'b1;
        end else begin
            // Read data when enabled and FIFO is not empty.
            if (rinc) begin
                dout  <= mem[rbin[ADDR_W-1:0]];
                rbin  <= rbin_next;
                rgray <= rgray_next;
            end

            // Optional defined output on invalid read attempt.
            if (rd && empty) begin
                dout <= 8'h00;
            end

            // Empty flag is generated in the read clock domain.
            empty <= (rgray == wgray_sync2);
        end
    end

endmodule