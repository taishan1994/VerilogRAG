module cdc_data_transfer_8bit (
    input            wclk,      // write clock domain clock
    input            rclk,      // read clock domain clock
    input            rst,       // asynchronous active-high reset
    input      [7:0] din,       // write data in wclk domain
    input            wr,        // write enable in wclk domain
    output reg [7:0] dout,      // read data in rclk domain
    output reg       rd_valid   // 1-cycle pulse in rclk domain when dout updates
);

    // --------------------------------------------------------------------
    // 2-entry asynchronous FIFO for 8-bit clock domain crossing
    //
    // Behavior:
    // - On wclk: if wr is asserted and FIFO is not full, din is written.
    // - On rclk: whenever FIFO is not empty, one entry is automatically read.
    // - dout updates on each successful read and rd_valid pulses for 1 rclk cycle.
    // - If wr is asserted while full, the write is ignored.
    //
    // Notes:
    // - Uses Gray-coded pointers and 2-flop synchronizers for CDC safety.
    // - Depth is 2, so address width is 1 bit and pointer width is 2 bits.
    // --------------------------------------------------------------------

    // 2-entry storage
    reg [7:0] mem [0:1];

    // Binary and Gray pointers: [1] is wrap bit, [0] is memory address bit
    reg [1:0] wbin,  wgray;
    reg [1:0] rbin,  rgray;

    // Synchronized Gray pointers
    reg [1:0] rgray_wclk_ff1, rgray_wclk_ff2;
    reg [1:0] wgray_rclk_ff1, wgray_rclk_ff2;

    // Next-state signals
    wire      winc;
    wire      rinc;
    wire [1:0] wbin_next;
    wire [1:0] wgray_next;
    wire [1:0] rbin_next;
    wire [1:0] rgray_next;

    // Status flags
    wire fifo_full_w;
    wire fifo_empty_r;

    // --------------------------------------------------------------------
    // Binary-to-Gray conversion
    // --------------------------------------------------------------------
    function [1:0] bin2gray2;
        input [1:0] bin;
        begin
            bin2gray2 = (bin >> 1) ^ bin;
        end
    endfunction

    // --------------------------------------------------------------------
    // Write-side next-state logic
    // Important: full detection must be based on the "attempted next write"
    // pointer, not on a combinationally self-dependent signal.
    // --------------------------------------------------------------------
    assign winc      = wr & ~fifo_full_w;
    assign wbin_next = wbin + (wr ? 2'b01 : 2'b00);
    assign wgray_next = bin2gray2(wbin_next);

    // For a 2-entry FIFO (pointer width = 2), full occurs when the next write
    // Gray pointer equals the synchronized read Gray pointer with both bits
    // inverted.
    assign fifo_full_w = (wgray_next == {~rgray_wclk_ff2[1], ~rgray_wclk_ff2[0]});

    // --------------------------------------------------------------------
    // Read-side next-state logic
    // Automatically read whenever FIFO is not empty.
    // --------------------------------------------------------------------
    assign fifo_empty_r = (rgray == wgray_rclk_ff2);
    assign rinc         = ~fifo_empty_r;
    assign rbin_next    = rbin + (rinc ? 2'b01 : 2'b00);
    assign rgray_next   = bin2gray2(rbin_next);

    // --------------------------------------------------------------------
    // Write clock domain
    // --------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wbin           <= 2'b00;
            wgray          <= 2'b00;
            rgray_wclk_ff1 <= 2'b00;
            rgray_wclk_ff2 <= 2'b00;
        end else begin
            // Synchronize read pointer into write clock domain
            rgray_wclk_ff1 <= rgray;
            rgray_wclk_ff2 <= rgray_wclk_ff1;

            // Write data when enabled and not full
            if (winc) begin
                mem[wbin[0]] <= din;
                wbin         <= wbin + 2'b01;
                wgray        <= bin2gray2(wbin + 2'b01);
            end
        end
    end

    // --------------------------------------------------------------------
    // Read clock domain
    // --------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            dout           <= 8'b00000000;
            rd_valid       <= 1'b0;
            rbin           <= 2'b00;
            rgray          <= 2'b00;
            wgray_rclk_ff1 <= 2'b00;
            wgray_rclk_ff2 <= 2'b00;
        end else begin
            // Synchronize write pointer into read clock domain
            wgray_rclk_ff1 <= wgray;
            wgray_rclk_ff2 <= wgray_rclk_ff1;

            // Default: pulse for one cycle only on successful read
            rd_valid <= 1'b0;

            // Automatically read one entry whenever FIFO is not empty
            if (rinc) begin
                dout     <= mem[rbin[0]];
                rd_valid <= 1'b1;
                rbin     <= rbin_next;
                rgray    <= rgray_next;
            end
        end
    end

endmodule