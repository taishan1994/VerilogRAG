module async_fifo_8x8 (
    input              wclk,   // Write clock
    input              rclk,   // Read clock
    input              rst,    // Asynchronous reset, active high
    input              wr,     // Write enable
    input              rd,     // Read enable
    input      [7:0]   din,    // Write data
    output reg [7:0]   dout,   // Read data
    output reg         empty,  // FIFO empty flag
    output reg         full    // FIFO full flag
);

    // 8-deep, 8-bit wide FIFO memory
    reg [7:0] mem [0:7];

    // Binary and Gray-code pointers
    // 4 bits are used: 3 address bits + 1 wrap bit
    reg [3:0] wptr_bin;
    reg [3:0] wptr_gray;
    reg [3:0] rptr_bin;
    reg [3:0] rptr_gray;

    // Synchronized Gray pointers across clock domains
    reg [3:0] rptr_gray_sync1, rptr_gray_sync2;
    reg [3:0] wptr_gray_sync1, wptr_gray_sync2;

    // Internal next-state signals
    reg [3:0] wptr_bin_next;
    reg [3:0] wptr_gray_next;
    reg [3:0] rptr_bin_next;
    reg [3:0] rptr_gray_next;

    reg       full_next;
    reg       empty_next;

    // Binary-to-Gray conversion function
    function [3:0] bin2gray;
        input [3:0] bin;
        begin
            bin2gray = (bin >> 1) ^ bin;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Combinational next-state logic
    //--------------------------------------------------------------------------

    always @(*) begin
        // Default: hold current values
        wptr_bin_next  = wptr_bin;
        wptr_gray_next = wptr_gray;

        if (wr && !full) begin
            wptr_bin_next  = wptr_bin + 4'd1;
            wptr_gray_next = bin2gray(wptr_bin + 4'd1);
        end
    end

    always @(*) begin
        // Default: hold current values
        rptr_bin_next  = rptr_bin;
        rptr_gray_next = rptr_gray;

        if (rd && !empty) begin
            rptr_bin_next  = rptr_bin + 4'd1;
            rptr_gray_next = bin2gray(rptr_bin + 4'd1);
        end
    end

    // Full when next write Gray pointer equals synchronized read Gray pointer
    // with inverted two MSBs
    always @(*) begin
        full_next = (wptr_gray_next == {~rptr_gray_sync2[3:2], rptr_gray_sync2[1:0]});
    end

    // Empty when next read Gray pointer equals synchronized write Gray pointer
    always @(*) begin
        empty_next = (rptr_gray_next == wptr_gray_sync2);
    end

    //--------------------------------------------------------------------------
    // Write-domain logic
    //--------------------------------------------------------------------------

    // Synchronize read pointer into write clock domain
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rptr_gray_sync1 <= 4'd0;
            rptr_gray_sync2 <= 4'd0;
        end else begin
            rptr_gray_sync1 <= rptr_gray;
            rptr_gray_sync2 <= rptr_gray_sync1;
        end
    end

    // Write pointer and full flag update
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= 4'd0;
            wptr_gray <= 4'd0;
            full      <= 1'b0;
        end else begin
            wptr_bin  <= wptr_bin_next;
            wptr_gray <= wptr_gray_next;
            full      <= full_next;
        end
    end

    // Memory write
    always @(posedge wclk) begin
        if (wr && !full) begin
            mem[wptr_bin[2:0]] <= din;
        end
    end

    //--------------------------------------------------------------------------
    // Read-domain logic
    //--------------------------------------------------------------------------

    // Synchronize write pointer into read clock domain
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            wptr_gray_sync1 <= 4'd0;
            wptr_gray_sync2 <= 4'd0;
        end else begin
            wptr_gray_sync1 <= wptr_gray;
            wptr_gray_sync2 <= wptr_gray_sync1;
        end
    end

    // Read pointer, data output, and empty flag update
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= 4'd0;
            rptr_gray <= 4'd0;
            dout      <= 8'd0;
            empty     <= 1'b1;
        end else begin
            if (rd && !empty) begin
                dout <= mem[rptr_bin[2:0]];
            end
            rptr_bin  <= rptr_bin_next;
            rptr_gray <= rptr_gray_next;
            empty     <= empty_next;
        end
    end

endmodule