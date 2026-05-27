module dualport_fifo_8x8 (
    input            clk,
    input            rst,
    input            wr,
    input            rd,
    input      [7:0] din,
    output     [7:0] dout,
    output           empty,
    output           full
);

    // ------------------------------------------------------------------------
    // 8x8 dual-port synchronous FIFO
    // - Depth : 8 words
    // - Width : 8 bits
    // - Reset : synchronous active-high
    //
    // Implementation notes:
    // - Memory is modeled as dual-port storage:
    //   one write port and one read port.
    // - Read and write pointers are 4 bits wide:
    //   lower 3 bits = address, MSB = wrap bit.
    // - empty/full are derived from pointer relationship.
    // - dout always reflects the current data at the read pointer.
    //   A read operation advances the read pointer on the clock edge.
    // ------------------------------------------------------------------------

    reg [7:0] mem [0:7];

    // 4-bit pointers: [3] is wrap bit, [2:0] is address
    reg [3:0] w_ptr;
    reg [3:0] r_ptr;

    integer i;

    // FIFO status flags
    assign empty = (w_ptr == r_ptr);
    assign full  = (w_ptr[2:0] == r_ptr[2:0]) && (w_ptr[3] != r_ptr[3]);

    // Read data is the word currently at the front of the FIFO.
    assign dout = mem[r_ptr[2:0]];

    // Allow write when not full, or when a read occurs in the same cycle.
    // This supports simultaneous read/write even when FIFO is full.
    wire do_write;
    wire do_read;

    assign do_read  = rd && !empty;
    assign do_write = wr && (!full || do_read);

    // Synchronous pointer/memory update
    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= 4'd0;
            r_ptr <= 4'd0;

            // Optional memory initialization for clean simulation behavior
            for (i = 0; i < 8; i = i + 1) begin
                mem[i] <= 8'd0;
            end
        end else begin
            // Write operation
            if (do_write) begin
                mem[w_ptr[2:0]] <= din;
                w_ptr <= w_ptr + 4'd1;
            end

            // Read operation
            if (do_read) begin
                r_ptr <= r_ptr + 4'd1;
            end
        end
    end

endmodule