module async_fifo_8x8 (
    input            wclk,   // write clock
    input            rclk,   // read clock
    input            rst,    // asynchronous reset, active high
    input            wr,     // write enable
    input            rd,     // read enable
    input      [7:0] din,    // write data
    output reg [7:0] dout,   // read data
    output reg       empty,  // FIFO empty flag
    output reg       full    // FIFO full flag
);

    // -------------------------------------------------------------------------
    // 8x8 asynchronous FIFO
    // Depth  : 8 entries
    // Width  : 8 bits
    //
    // Notes:
    // - Separate write and read clocks are supported.
    // - Storage is modeled as a true dual-port array for simulation/synthesis.
    // - Extended 4-bit pointers are used:
    //     [2:0] = memory address
    //     [3]   = wrap bit
    // - full  is asserted when write pointer is exactly 8 positions ahead
    //   of read pointer.
    // - empty is asserted when write and read pointers are equal.
    // -------------------------------------------------------------------------

    localparam ADDR_W = 3;
    localparam PTR_W  = 4;

    // FIFO storage
    reg [7:0] mem [0:7];

    // Extended binary pointers
    reg [PTR_W-1:0] wptr;
    reg [PTR_W-1:0] rptr;

    // Next-pointer calculation for current-cycle flag generation
    wire            winc;
    wire            rinc;
    wire [PTR_W-1:0] wptr_next;
    wire [PTR_W-1:0] rptr_next;

    assign winc     = wr & ~full;
    assign rinc     = rd & ~empty;
    assign wptr_next = wptr + {{(PTR_W-1){1'b0}}, winc};
    assign rptr_next = rptr + {{(PTR_W-1){1'b0}}, rinc};

    // -------------------------------------------------------------------------
    // Combinational status flags
    // full  : pointers have same address bits, different wrap bit
    // empty : pointers are identical
    // -------------------------------------------------------------------------
    always @(*) begin
        empty = (wptr == rptr);
        full  = (wptr[PTR_W-1]    != rptr[PTR_W-1]) &&
                (wptr[ADDR_W-1:0] == rptr[ADDR_W-1:0]);
    end

    // -------------------------------------------------------------------------
    // Write logic
    // Write occurs on wclk when wr is asserted and FIFO is not full.
    // -------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr <= {PTR_W{1'b0}};
        end else begin
            if (winc) begin
                mem[wptr[ADDR_W-1:0]] <= din;
                wptr <= wptr_next;
            end
        end
    end

    // -------------------------------------------------------------------------
    // Read logic
    // Read occurs on rclk when rd is asserted and FIFO is not empty.
    // Data output is registered.
    // -------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr <= {PTR_W{1'b0}};
            dout <= 8'h00;
        end else begin
            if (rinc) begin
                dout <= mem[rptr[ADDR_W-1:0]];
                rptr <= rptr_next;
            end else if (rd && empty) begin
                // Defined output value on invalid read attempt
                dout <= 8'h00;
            end
        end
    end

endmodule