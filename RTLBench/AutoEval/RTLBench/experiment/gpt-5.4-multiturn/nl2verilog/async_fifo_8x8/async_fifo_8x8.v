module async_fifo_8x8 (
    input              wclk,
    input              rclk,
    input              rst,
    input              wr,
    input              rd,
    input      [7:0]   din,
    output reg [7:0]   dout,
    output reg         empty,
    output reg         full
);

    // 8-depth FIFO memory
    reg [7:0] mem [0:7];

    // Binary and Gray-code pointers
    reg [3:0] wptr_bin,  wptr_gray;
    reg [3:0] rptr_bin,  rptr_gray;

    // Synchronized Gray pointers crossing clock domains
    reg [3:0] rptr_gray_wclk_ff1, rptr_gray_wclk_ff2;
    reg [3:0] wptr_gray_rclk_ff1, wptr_gray_rclk_ff2;

    // Internal next-state signals
    reg [3:0] wptr_bin_next,  wptr_gray_next;
    reg [3:0] rptr_bin_next,  rptr_gray_next;
    reg       full_next;
    reg       empty_next;

    wire winc;
    wire rinc;

    assign winc = wr & ~full;
    assign rinc = rd & ~empty;

    // Binary to Gray conversion function
    function [3:0] bin2gray;
        input [3:0] bin;
        begin
            bin2gray = (bin >> 1) ^ bin;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Write-domain next-state logic
    //--------------------------------------------------------------------------
    always @(*) begin
        wptr_bin_next  = wptr_bin;
        if (winc)
            wptr_bin_next = wptr_bin + 4'd1;

        wptr_gray_next = bin2gray(wptr_bin_next);

        // Full when next write pointer equals synchronized read pointer
        // with the two MSBs inverted
        full_next = (wptr_gray_next == {~rptr_gray_wclk_ff2[3:2], rptr_gray_wclk_ff2[1:0]});
    end

    //--------------------------------------------------------------------------
    // Read-domain next-state logic
    //--------------------------------------------------------------------------
    always @(*) begin
        rptr_bin_next  = rptr_bin;
        if (rinc)
            rptr_bin_next = rptr_bin + 4'd1;

        rptr_gray_next = bin2gray(rptr_bin_next);

        // Empty when next read pointer equals synchronized write pointer
        empty_next = (rptr_gray_next == wptr_gray_rclk_ff2);
    end

    //--------------------------------------------------------------------------
    // Synchronize read pointer into write clock domain
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rptr_gray_wclk_ff1 <= 4'b0000;
            rptr_gray_wclk_ff2 <= 4'b0000;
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
            wptr_gray_rclk_ff1 <= 4'b0000;
            wptr_gray_rclk_ff2 <= 4'b0000;
        end else begin
            wptr_gray_rclk_ff1 <= wptr_gray;
            wptr_gray_rclk_ff2 <= wptr_gray_rclk_ff1;
        end
    end

    //--------------------------------------------------------------------------
    // Write logic and full flag update
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= 4'b0000;
            wptr_gray <= 4'b0000;
            full      <= 1'b0;
        end else begin
            if (winc)
                mem[wptr_bin[2:0]] <= din;

            wptr_bin  <= wptr_bin_next;
            wptr_gray <= wptr_gray_next;
            full      <= full_next;
        end
    end

    //--------------------------------------------------------------------------
    // Read logic and empty flag update
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= 4'b0000;
            rptr_gray <= 4'b0000;
            dout      <= 8'b00000000;
            empty     <= 1'b1;
        end else begin
            if (rinc)
                dout <= mem[rptr_bin[2:0]];

            rptr_bin  <= rptr_bin_next;
            rptr_gray <= rptr_gray_next;
            empty     <= empty_next;
        end
    end

endmodule