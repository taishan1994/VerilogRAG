module async_fifo_8x8 (
    input            wclk,
    input            rclk,
    input            rst,
    input            wr,
    input            rd,
    input      [7:0] din,
    output reg [7:0] dout,
    output reg       empty,
    output reg       full
);

    //--------------------------------------------------------------------------
    // 8x8 Asynchronous FIFO
    //
    // - Data width : 8 bits
    // - Depth      : 8 words
    // - Write side : wclk / wr / din / full
    // - Read side  : rclk / rd / dout / empty
    //
    // Implementation:
    // - Dual-clock FIFO storage
    // - Binary pointers are used for memory addressing
    // - Gray-coded pointers are used for clock-domain crossing
    // - Two-flop synchronizers are used for pointer transfer between domains
    //
    // Notes:
    // - "full" is generated in the write clock domain.
    // - "empty" is generated in the read clock domain.
    // - "dout" updates on a successful read.
    //--------------------------------------------------------------------------

    localparam ADDR_W = 3;  // log2(8)
    localparam PTR_W  = 4;  // address bits + wrap bit

    // FIFO memory
    reg [7:0] mem [0:(1<<ADDR_W)-1];

    // Binary and Gray pointers
    reg [PTR_W-1:0] wbin;
    reg [PTR_W-1:0] wgray;
    reg [PTR_W-1:0] rbin;
    reg [PTR_W-1:0] rgray;

    // Synchronized Gray pointers
    reg [PTR_W-1:0] wq1_rgray, wq2_rgray;  // read pointer synchronized into wclk
    reg [PTR_W-1:0] rq1_wgray, rq2_wgray;  // write pointer synchronized into rclk

    //--------------------------------------------------------------------------
    // Gray-code conversion helper
    //--------------------------------------------------------------------------
    function [PTR_W-1:0] bin2gray;
        input [PTR_W-1:0] bin;
        begin
            bin2gray = (bin >> 1) ^ bin;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Next-state calculations
    //--------------------------------------------------------------------------
    wire               winc;
    wire               rinc;
    wire [PTR_W-1:0]   wbinnext;
    wire [PTR_W-1:0]   rbinnext;
    wire [PTR_W-1:0]   wgraynext;
    wire [PTR_W-1:0]   rgraynext;
    wire               wfull_next;
    wire               rempty_next;

    assign winc      = wr & ~full;
    assign rinc      = rd & ~empty;

    assign wbinnext  = wbin + {{(PTR_W-1){1'b0}}, winc};
    assign rbinnext  = rbin + {{(PTR_W-1){1'b0}}, rinc};

    assign wgraynext = bin2gray(wbinnext);
    assign rgraynext = bin2gray(rbinnext);

    // Full when next write Gray pointer equals synchronized read Gray pointer
    // with the two MSBs inverted.
    assign wfull_next =
        (wgraynext == {~wq2_rgray[PTR_W-1:PTR_W-2], wq2_rgray[PTR_W-3:0]});

    // Empty when next read Gray pointer equals synchronized write Gray pointer.
    assign rempty_next = (rgraynext == rq2_wgray);

    //--------------------------------------------------------------------------
    // Write-domain pointer synchronization
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wq1_rgray <= {PTR_W{1'b0}};
            wq2_rgray <= {PTR_W{1'b0}};
        end else begin
            wq1_rgray <= rgray;
            wq2_rgray <= wq1_rgray;
        end
    end

    //--------------------------------------------------------------------------
    // Read-domain pointer synchronization
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rq1_wgray <= {PTR_W{1'b0}};
            rq2_wgray <= {PTR_W{1'b0}};
        end else begin
            rq1_wgray <= wgray;
            rq2_wgray <= rq1_wgray;
        end
    end

    //--------------------------------------------------------------------------
    // Write-domain logic
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wbin  <= {PTR_W{1'b0}};
            wgray <= {PTR_W{1'b0}};
            full  <= 1'b0;
        end else begin
            if (winc) begin
                mem[wbin[ADDR_W-1:0]] <= din;
            end

            wbin  <= wbinnext;
            wgray <= wgraynext;
            full  <= wfull_next;
        end
    end

    //--------------------------------------------------------------------------
    // Read-domain logic
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rbin  <= {PTR_W{1'b0}};
            rgray <= {PTR_W{1'b0}};
            dout  <= 8'd0;
            empty <= 1'b1;
        end else begin
            if (rinc) begin
                dout <= mem[rbin[ADDR_W-1:0]];
            end

            rbin  <= rbinnext;
            rgray <= rgraynext;
            empty <= rempty_next;
        end
    end

endmodule