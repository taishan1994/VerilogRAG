module cdc_data_transfer_8bit (
    input            wclk,      // write clock domain clock
    input            rclk,      // read clock domain clock
    input            rst,       // asynchronous active-high reset
    input      [7:0] din,       // write data
    input            wr,        // write enable in wclk domain
    output reg [7:0] dout,      // read data in rclk domain
    output reg       rd_valid   // 1-cycle pulse in rclk domain when dout updates
);

    // --------------------------------------------------------------------
    // 2-entry asynchronous FIFO for 8-bit CDC transfer
    //
    // Behavior:
    // - Data is written in the wclk domain when wr is asserted and FIFO is not full.
    // - Data is read automatically in the rclk domain whenever FIFO is not empty.
    // - dout updates and rd_valid pulses high for one rclk cycle on each read.
    // - If wr is asserted while the FIFO is full, that write is ignored because
    //   the interface has no backpressure/ready output.
    //
    // This implementation avoids directly sampling a multi-bit register written
    // in another clock domain. Instead, it uses a small asynchronous FIFO with
    // Gray-coded pointers and 2-flop pointer synchronizers.
    // --------------------------------------------------------------------

    // 2-entry storage
    reg [7:0] mem [0:1];

    // Binary and Gray-coded pointers
    reg [1:0] wbin;
    reg [1:0] wgray;
    reg [1:0] rbin;
    reg [1:0] rgray;

    // Synchronized pointers
    reg [1:0] rgray_wclk_ff1;
    reg [1:0] rgray_wclk_ff2;
    reg [1:0] wgray_rclk_ff1;
    reg [1:0] wgray_rclk_ff2;

    // Next-state signals
    reg [1:0] wbin_next;
    reg [1:0] wgray_next;
    reg [1:0] rbin_next;
    reg [1:0] rgray_next;

    reg       winc;
    reg       rinc;

    wire      fifo_full_w;
    wire      fifo_empty_r;

    // --------------------------------------------------------------------
    // Binary-to-Gray conversion for 2-bit pointers
    // --------------------------------------------------------------------
    function [1:0] bin2gray2;
        input [1:0] bin;
        begin
            bin2gray2 = (bin >> 1) ^ bin;
        end
    endfunction

    // --------------------------------------------------------------------
    // Combinational next-state logic
    // --------------------------------------------------------------------
    always @(*) begin
        // Write side
        winc      = wr && !fifo_full_w;
        wbin_next = wbin + (winc ? 2'b01 : 2'b00);
        wgray_next = bin2gray2(wbin_next);

        // Read side: automatically pop when data is available
        rinc      = !fifo_empty_r;
        rbin_next = rbin + (rinc ? 2'b01 : 2'b00);
        rgray_next = bin2gray2(rbin_next);
    end

    // FIFO full when next write pointer equals synchronized read pointer
    // with both Gray bits inverted (standard async FIFO full test for 2-bit ptr).
    assign fifo_full_w  = (wgray_next == {~rgray_wclk_ff2[1], ~rgray_wclk_ff2[0]});

    // FIFO empty when current read pointer equals synchronized write pointer.
    assign fifo_empty_r = (rgray == wgray_rclk_ff2);

    // --------------------------------------------------------------------
    // Write clock domain
    // --------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wbin          <= 2'b00;
            wgray         <= 2'b00;
            rgray_wclk_ff1 <= 2'b00;
            rgray_wclk_ff2 <= 2'b00;
        end else begin
            // Synchronize read pointer into write clock domain
            rgray_wclk_ff1 <= rgray;
            rgray_wclk_ff2 <= rgray_wclk_ff1;

            // Perform write when enabled and not full
            if (winc) begin
                mem[wbin[0]] <= din;
                wbin         <= wbin_next;
                wgray        <= wgray_next;
            end
        end
    end

    // --------------------------------------------------------------------
    // Read clock domain
    // --------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            dout           <= 8'b0;
            rd_valid       <= 1'b0;
            rbin           <= 2'b00;
            rgray          <= 2'b00;
            wgray_rclk_ff1 <= 2'b00;
            wgray_rclk_ff2 <= 2'b00;
        end else begin
            // Synchronize write pointer into read clock domain
            wgray_rclk_ff1 <= wgray;
            wgray_rclk_ff2 <= wgray_rclk_ff1;

            // Default: rd_valid pulses for one cycle only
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