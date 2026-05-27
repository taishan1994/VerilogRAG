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
    // 8-bit cross-clock-domain data transfer
    //
    // Implementation:
    // - Small asynchronous FIFO (depth = 4, width = 8)
    // - Write side pushes din into the FIFO on wclk when wr is asserted
    // - Read side automatically pops one byte on each rclk when data exists
    // - dout is updated with the popped byte and rd_valid pulses for 1 rclk
    //
    // Notes:
    // - This implementation is robust for clock-domain crossing because only
    //   Gray-coded pointers are synchronized across domains.
    // - There is no backpressure/full output in the interface. Therefore, if
    //   writes continue while the FIFO is full, additional writes are ignored.
    //--------------------------------------------------------------------------

    localparam ADDR_W = 2;  // FIFO depth = 2^ADDR_W = 4
    localparam PTR_W  = ADDR_W;

    //--------------------------------------------------------------------------
    // FIFO storage
    //--------------------------------------------------------------------------
    reg [7:0] mem [0:(1<<ADDR_W)-1];

    //--------------------------------------------------------------------------
    // Binary and Gray-coded pointers
    // Extra pointer bit is used for full/empty detection.
    //--------------------------------------------------------------------------
    reg [PTR_W:0] wptr_bin;
    reg [PTR_W:0] wptr_gray;
    reg [PTR_W:0] rptr_bin;
    reg [PTR_W:0] rptr_gray;

    //--------------------------------------------------------------------------
    // Pointer synchronizers
    //--------------------------------------------------------------------------
    reg [PTR_W:0] rptr_gray_wclk_ff1;
    reg [PTR_W:0] rptr_gray_wclk_ff2;
    reg [PTR_W:0] wptr_gray_rclk_ff1;
    reg [PTR_W:0] wptr_gray_rclk_ff2;

    //--------------------------------------------------------------------------
    // Next-pointer calculations
    //--------------------------------------------------------------------------
    wire                 winc;
    wire                 rinc;
    wire                 wfull;
    wire                 rempty;
    wire [PTR_W:0]       wptr_bin_next;
    wire [PTR_W:0]       wptr_gray_next;
    wire [PTR_W:0]       rptr_bin_next;
    wire [PTR_W:0]       rptr_gray_next;

    assign winc = wr && !wfull;
    assign rinc = !rempty;

    assign wptr_bin_next  = wptr_bin + (winc ? {{PTR_W{1'b0}}, 1'b1} : {(PTR_W+1){1'b0}});
    assign wptr_gray_next = (wptr_bin_next >> 1) ^ wptr_bin_next;

    assign rptr_bin_next  = rptr_bin + (rinc ? {{PTR_W{1'b0}}, 1'b1} : {(PTR_W+1){1'b0}});
    assign rptr_gray_next = (rptr_bin_next >> 1) ^ rptr_bin_next;

    //--------------------------------------------------------------------------
    // Status flags
    // - Empty when read pointer equals synchronized write pointer
    // - Full when next write pointer reaches read pointer with wrap inversion
    //--------------------------------------------------------------------------
    assign rempty = (rptr_gray == wptr_gray_rclk_ff2);

    assign wfull  = (wptr_gray_next ==
                     {~rptr_gray_wclk_ff2[PTR_W:PTR_W-1],
                       rptr_gray_wclk_ff2[PTR_W-2:0]});

    //--------------------------------------------------------------------------
    // Synchronize read pointer into write clock domain
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rptr_gray_wclk_ff1 <= {(PTR_W+1){1'b0}};
            rptr_gray_wclk_ff2 <= {(PTR_W+1){1'b0}};
        end else begin
            rptr_gray_wclk_ff1 <= rptr_gray;
            rptr_gray_wclk_ff2 <= rptr_gray_wclk_ff1;
        end
    end

    //--------------------------------------------------------------------------
    // Synchronize write pointer into read clock domain
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wptr_gray_rclk_ff1 <= {(PTR_W+1){1'b0}};
            wptr_gray_rclk_ff2 <= {(PTR_W+1){1'b0}};
        end else begin
            wptr_gray_rclk_ff1 <= wptr_gray;
            wptr_gray_rclk_ff2 <= wptr_gray_rclk_ff1;
        end
    end

    //--------------------------------------------------------------------------
    // Write domain logic
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= {(PTR_W+1){1'b0}};
            wptr_gray <= {(PTR_W+1){1'b0}};
        end else begin
            if (winc) begin
                mem[wptr_bin[ADDR_W-1:0]] <= din;
                wptr_bin  <= wptr_bin_next;
                wptr_gray <= wptr_gray_next;
            end
        end
    end

    //--------------------------------------------------------------------------
    // Read domain logic
    // - Automatically outputs one stored byte whenever FIFO is not empty
    // - rd_valid pulses high for one rclk cycle with each transferred byte
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= {(PTR_W+1){1'b0}};
            rptr_gray <= {(PTR_W+1){1'b0}};
            dout      <= 8'd0;
            rd_valid  <= 1'b0;
        end else begin
            rd_valid <= 1'b0;

            if (rinc) begin
                dout      <= mem[rptr_bin[ADDR_W-1:0]];
                rd_valid  <= 1'b1;
                rptr_bin  <= rptr_bin_next;
                rptr_gray <= rptr_gray_next;
            end
        end
    end

endmodule