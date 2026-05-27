module async_fifo_8x8 (
    input              wclk,
    input              rclk,
    input              rst,
    input              wr,
    input              rd,
    input      [7:0]   din,
    output reg [7:0]   dout,
    output             empty,
    output             full
);

    // 8-deep FIFO requires 3 address bits.
    // Use 4-bit pointers (3 address bits + 1 wrap bit) for full/empty detection.
    localparam ADDR_WIDTH = 3;
    localparam PTR_WIDTH  = ADDR_WIDTH + 1;

    // FIFO storage
    reg [7:0] mem [0:(1<<ADDR_WIDTH)-1];

    // Binary and Gray pointers
    reg [PTR_WIDTH-1:0] wptr_bin;
    reg [PTR_WIDTH-1:0] wptr_gray;
    reg [PTR_WIDTH-1:0] rptr_bin;
    reg [PTR_WIDTH-1:0] rptr_gray;

    // Synchronized Gray pointers across clock domains
    reg [PTR_WIDTH-1:0] rptr_gray_sync1, rptr_gray_sync2;
    reg [PTR_WIDTH-1:0] wptr_gray_sync1, wptr_gray_sync2;

    // Internal next-state signals
    reg [PTR_WIDTH-1:0] wptr_bin_next;
    reg [PTR_WIDTH-1:0] wptr_gray_next;
    reg [PTR_WIDTH-1:0] rptr_bin_next;
    reg [PTR_WIDTH-1:0] rptr_gray_next;

    reg full_reg;
    reg empty_reg;

    wire write_en;
    wire read_en;

    assign write_en = wr && !full_reg;
    assign read_en  = rd && !empty_reg;

    assign full  = full_reg;
    assign empty = empty_reg;

    // Binary to Gray conversion function
    function [PTR_WIDTH-1:0] bin2gray;
        input [PTR_WIDTH-1:0] bin;
        begin
            bin2gray = (bin >> 1) ^ bin;
        end
    endfunction

    //----------------------------------------------------------------------------
    // Write-domain pointer synchronization (read pointer into write clock domain)
    //----------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rptr_gray_sync1 <= {PTR_WIDTH{1'b0}};
            rptr_gray_sync2 <= {PTR_WIDTH{1'b0}};
        end else begin
            rptr_gray_sync1 <= rptr_gray;
            rptr_gray_sync2 <= rptr_gray_sync1;
        end
    end

    //----------------------------------------------------------------------------
    // Read-domain pointer synchronization (write pointer into read clock domain)
    //----------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wptr_gray_sync1 <= {PTR_WIDTH{1'b0}};
            wptr_gray_sync2 <= {PTR_WIDTH{1'b0}};
        end else begin
            wptr_gray_sync1 <= wptr_gray;
            wptr_gray_sync2 <= wptr_gray_sync1;
        end
    end

    //----------------------------------------------------------------------------
    // Write pointer next-state logic
    //----------------------------------------------------------------------------
    always @(*) begin
        wptr_bin_next  = wptr_bin;
        if (write_en)
            wptr_bin_next = wptr_bin + {{(PTR_WIDTH-1){1'b0}}, 1'b1};

        wptr_gray_next = bin2gray(wptr_bin_next);
    end

    //----------------------------------------------------------------------------
    // Read pointer next-state logic
    //----------------------------------------------------------------------------
    always @(*) begin
        rptr_bin_next  = rptr_bin;
        if (read_en)
            rptr_bin_next = rptr_bin + {{(PTR_WIDTH-1){1'b0}}, 1'b1};

        rptr_gray_next = bin2gray(rptr_bin_next);
    end

    //----------------------------------------------------------------------------
    // Full flag generation (write domain)
    // Full when next write Gray pointer equals synchronized read Gray pointer
    // with inverted two MSBs.
    //----------------------------------------------------------------------------
    wire [PTR_WIDTH-1:0] full_cmp;
    assign full_cmp = {~rptr_gray_sync2[PTR_WIDTH-1:PTR_WIDTH-2],
                        rptr_gray_sync2[PTR_WIDTH-3:0]};

    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= {PTR_WIDTH{1'b0}};
            wptr_gray <= {PTR_WIDTH{1'b0}};
            full_reg  <= 1'b0;
        end else begin
            if (write_en) begin
                mem[wptr_bin[ADDR_WIDTH-1:0]] <= din;
            end

            wptr_bin  <= wptr_bin_next;
            wptr_gray <= wptr_gray_next;
            full_reg  <= (wptr_gray_next == full_cmp);
        end
    end

    //----------------------------------------------------------------------------
    // Empty flag generation and read logic (read domain)
    // Empty when next read Gray pointer equals synchronized write Gray pointer.
    //----------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= {PTR_WIDTH{1'b0}};
            rptr_gray <= {PTR_WIDTH{1'b0}};
            empty_reg <= 1'b1;
            dout      <= 8'b0;
        end else begin
            if (read_en) begin
                dout <= mem[rptr_bin[ADDR_WIDTH-1:0]];
            end

            rptr_bin  <= rptr_bin_next;
            rptr_gray <= rptr_gray_next;
            empty_reg <= (rptr_gray_next == wptr_gray_sync2);
        end
    end

endmodule