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
    // Simple asynchronous FIFO based CDC transfer
    // - 8-bit data width
    // - 4-entry storage depth
    // - Write side accepts data when FIFO is not full
    // - Read side automatically outputs one entry per rclk when FIFO is not empty
    // - rd_valid pulses for one rclk cycle for each transferred byte
    //--------------------------------------------------------------------------
    localparam ADDR_W = 2;
    localparam DEPTH  = 4;

    reg [7:0] mem [0:DEPTH-1];

    //--------------------------------------------------------------------------
    // Binary and Gray-code pointers
    // Pointer width is ADDR_W+1 for full/empty detection.
    //--------------------------------------------------------------------------
    reg [ADDR_W:0] wptr_bin;
    reg [ADDR_W:0] wptr_gray;
    reg [ADDR_W:0] rptr_bin;
    reg [ADDR_W:0] rptr_gray;

    //--------------------------------------------------------------------------
    // Cross-clock synchronized Gray pointers
    //--------------------------------------------------------------------------
    reg [ADDR_W:0] rptr_gray_wclk_ff1;
    reg [ADDR_W:0] rptr_gray_wclk_ff2;
    reg [ADDR_W:0] wptr_gray_rclk_ff1;
    reg [ADDR_W:0] wptr_gray_rclk_ff2;

    //--------------------------------------------------------------------------
    // Helper function: binary to Gray code
    //--------------------------------------------------------------------------
    function [ADDR_W:0] bin2gray;
        input [ADDR_W:0] bin;
        begin
            bin2gray = (bin >> 1) ^ bin;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Next-pointer calculations
    //--------------------------------------------------------------------------
    wire                 write_fire;
    wire                 read_fire;
    wire                 fifo_full;
    wire                 fifo_empty;

    wire [ADDR_W:0]      wptr_bin_next;
    wire [ADDR_W:0]      wptr_gray_next;
    wire [ADDR_W:0]      rptr_bin_next;
    wire [ADDR_W:0]      rptr_gray_next;

    assign write_fire    = wr && !fifo_full;
    assign read_fire     = !fifo_empty;

    assign wptr_bin_next  = wptr_bin + (write_fire ? {{ADDR_W{1'b0}},1'b1} : {(ADDR_W+1){1'b0}});
    assign wptr_gray_next = bin2gray(wptr_bin_next);

    assign rptr_bin_next  = rptr_bin + (read_fire ? {{ADDR_W{1'b0}},1'b1} : {(ADDR_W+1){1'b0}});
    assign rptr_gray_next = bin2gray(rptr_bin_next);

    //--------------------------------------------------------------------------
    // FIFO status
    // Empty when synchronized write pointer equals local read pointer.
    // Full when next write pointer equals synchronized read pointer with
    // inverted top two Gray-code bits.
    //--------------------------------------------------------------------------
    assign fifo_empty = (wptr_gray_rclk_ff2 == rptr_gray);

    assign fifo_full  = (wptr_gray_next ==
                        {~rptr_gray_wclk_ff2[ADDR_W:ADDR_W-1],
                          rptr_gray_wclk_ff2[ADDR_W-2:0]});

    //--------------------------------------------------------------------------
    // Synchronize read pointer into write clock domain
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            rptr_gray_wclk_ff1 <= {(ADDR_W+1){1'b0}};
            rptr_gray_wclk_ff2 <= {(ADDR_W+1){1'b0}};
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
            wptr_gray_rclk_ff1 <= {(ADDR_W+1){1'b0}};
            wptr_gray_rclk_ff2 <= {(ADDR_W+1){1'b0}};
        end else begin
            wptr_gray_rclk_ff1 <= wptr_gray;
            wptr_gray_rclk_ff2 <= wptr_gray_rclk_ff1;
        end
    end

    //--------------------------------------------------------------------------
    // Write clock domain
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= {(ADDR_W+1){1'b0}};
            wptr_gray <= {(ADDR_W+1){1'b0}};
        end else begin
            if (write_fire) begin
                mem[wptr_bin[ADDR_W-1:0]] <= din;
                wptr_bin                  <= wptr_bin_next;
                wptr_gray                 <= wptr_gray_next;
            end
        end
    end

    //--------------------------------------------------------------------------
    // Read clock domain
    // Automatically read one entry whenever FIFO is not empty.
    // rd_valid is a one-cycle pulse aligned with dout update.
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= {(ADDR_W+1){1'b0}};
            rptr_gray <= {(ADDR_W+1){1'b0}};
            dout      <= 8'd0;
            rd_valid  <= 1'b0;
        end else begin
            rd_valid <= 1'b0;

            if (read_fire) begin
                dout      <= mem[rptr_bin[ADDR_W-1:0]];
                rd_valid  <= 1'b1;
                rptr_bin  <= rptr_bin_next;
                rptr_gray <= rptr_gray_next;
            end
        end
    end

endmodule