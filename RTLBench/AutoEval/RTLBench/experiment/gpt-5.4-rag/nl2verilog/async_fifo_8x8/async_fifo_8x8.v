module async_fifo_8x8 (
    input              wclk,   // Write clock
    input              rclk,   // Read clock
    input              rst,    // Asynchronous active-high reset
    input              wr,     // Write enable
    input              rd,     // Read enable
    input      [7:0]   din,    // Write data
    output reg [7:0]   dout,   // Read data
    output             empty,  // FIFO empty flag
    output             full    // FIFO full flag
);

    // ------------------------------------------------------------------------
    // 8x8 asynchronous FIFO
    // Depth = 8 entries
    // Data width = 8 bits
    //
    // Implementation notes:
    // - Uses Gray-coded read/write pointers for clock-domain crossing.
    // - Uses 2-flop synchronizers for pointer transfer across clock domains.
    // - Full is generated in write clock domain.
    // - Empty is generated in read clock domain.
    // ------------------------------------------------------------------------

    localparam ADDR_WIDTH = 3;   // log2(8) = 3
    localparam PTR_WIDTH  = 4;   // extra bit for full/empty detection

    reg [7:0] mem [0:7];

    // Binary and Gray pointers
    reg [PTR_WIDTH-1:0] wptr_bin,  wptr_bin_next;
    reg [PTR_WIDTH-1:0] wptr_gray, wptr_gray_next;
    reg [PTR_WIDTH-1:0] rptr_bin,  rptr_bin_next;
    reg [PTR_WIDTH-1:0] rptr_gray, rptr_gray_next;

    // Synchronized Gray pointers
    reg [PTR_WIDTH-1:0] rptr_gray_wclk_ff1, rptr_gray_wclk_ff2;
    reg [PTR_WIDTH-1:0] wptr_gray_rclk_ff1, wptr_gray_rclk_ff2;

    reg full_reg;
    reg empty_reg;

    wire write_allow;
    wire read_allow;

    wire [PTR_WIDTH-1:0] wbin_inc;
    wire [PTR_WIDTH-1:0] rbin_inc;

    wire [PTR_WIDTH-1:0] wgray_inc;
    wire [PTR_WIDTH-1:0] rgray_inc;

    wire full_next;
    wire empty_next;

    assign write_allow = wr & ~full_reg;
    assign read_allow  = rd & ~empty_reg;

    // Output flags
    assign full  = full_reg;
    assign empty = empty_reg;

    // ------------------------------------------------------------------------
    // Binary to Gray conversion for next-pointer calculation
    // ------------------------------------------------------------------------
    assign wbin_inc  = wptr_bin + {{(PTR_WIDTH-1){1'b0}}, write_allow};
    assign rbin_inc  = rptr_bin + {{(PTR_WIDTH-1){1'b0}}, read_allow};

    assign wgray_inc = (wbin_inc >> 1) ^ wbin_inc;
    assign rgray_inc = (rbin_inc >> 1) ^ rbin_inc;

    // ------------------------------------------------------------------------
    // Next-state pointer values
    // ------------------------------------------------------------------------
    always @(*) begin
        wptr_bin_next  = wbin_inc;
        wptr_gray_next = wgray_inc;
        rptr_bin_next  = rbin_inc;
        rptr_gray_next = rgray_inc;
    end

    // ------------------------------------------------------------------------
    // Full detection in write clock domain
    // Full when next write Gray pointer equals synchronized read Gray pointer
    // with inverted two MSBs.
    // ------------------------------------------------------------------------
    assign full_next = (wptr_gray_next ==
                        {~rptr_gray_wclk_ff2[PTR_WIDTH-1:PTR_WIDTH-2],
                          rptr_gray_wclk_ff2[PTR_WIDTH-3:0]});

    // ------------------------------------------------------------------------
    // Empty detection in read clock domain
    // Empty when next read Gray pointer equals synchronized write Gray pointer.
    // ------------------------------------------------------------------------
    assign empty_next = (rptr_gray_next == wptr_gray_rclk_ff2);

    // ------------------------------------------------------------------------
    // Synchronize read pointer into write clock domain
    // ------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rptr_gray_wclk_ff1 <= {PTR_WIDTH{1'b0}};
            rptr_gray_wclk_ff2 <= {PTR_WIDTH{1'b0}};
        end else begin
            rptr_gray_wclk_ff1 <= rptr_gray;
            rptr_gray_wclk_ff2 <= rptr_gray_wclk_ff1;
        end
    end

    // ------------------------------------------------------------------------
    // Synchronize write pointer into read clock domain
    // ------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wptr_gray_rclk_ff1 <= {PTR_WIDTH{1'b0}};
            wptr_gray_rclk_ff2 <= {PTR_WIDTH{1'b0}};
        end else begin
            wptr_gray_rclk_ff1 <= wptr_gray;
            wptr_gray_rclk_ff2 <= wptr_gray_rclk_ff1;
        end
    end

    // ------------------------------------------------------------------------
    // Write domain logic
    // ------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= {PTR_WIDTH{1'b0}};
            wptr_gray <= {PTR_WIDTH{1'b0}};
            full_reg  <= 1'b0;
        end else begin
            wptr_bin  <= wptr_bin_next;
            wptr_gray <= wptr_gray_next;
            full_reg  <= full_next;

            if (write_allow) begin
                mem[wptr_bin[ADDR_WIDTH-1:0]] <= din;
            end
        end
    end

    // ------------------------------------------------------------------------
    // Read domain logic
    // ------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= {PTR_WIDTH{1'b0}};
            rptr_gray <= {PTR_WIDTH{1'b0}};
            empty_reg <= 1'b1;
            dout      <= 8'b0;
        end else begin
            rptr_bin  <= rptr_bin_next;
            rptr_gray <= rptr_gray_next;
            empty_reg <= empty_next;

            if (read_allow) begin
                dout <= mem[rptr_bin[ADDR_WIDTH-1:0]];
            end
        end
    end

endmodule