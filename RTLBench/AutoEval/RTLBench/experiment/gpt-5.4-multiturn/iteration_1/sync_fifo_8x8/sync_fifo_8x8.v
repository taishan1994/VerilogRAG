module sync_fifo_8x8 (
    input            clk,
    input            rst,
    input            wr,
    input            rd,
    input      [7:0] din,
    output reg [7:0] dout,
    output           empty,
    output           full
);

    // 8-entry memory, each entry is 8 bits wide
    reg [7:0] mem [0:7];

    // Read and write pointers
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy count: 0 to 8
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Synchronous FIFO operation
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            // Handle all valid combinations explicitly.
            //
            // Policy:
            // - write only when FIFO is not full
            // - read only when FIFO is not empty
            // - if both wr and rd are asserted:
            //   * empty FIFO  -> perform write only
            //   * full FIFO   -> perform read and write in the same cycle
            //   * otherwise   -> perform read and write in the same cycle
            if (wr && rd) begin
                if (empty) begin
                    // Empty FIFO: no valid data to read, so only write
                    mem[wr_ptr] <= din;
                    wr_ptr      <= wr_ptr + 3'd1;
                    count       <= count + 4'd1;
                end else begin
                    // Normal simultaneous read/write
                    // This also safely handles the full condition.
                    dout        <= mem[rd_ptr];
                    mem[wr_ptr] <= din;
                    rd_ptr      <= rd_ptr + 3'd1;
                    wr_ptr      <= wr_ptr + 3'd1;
                    count       <= count;
                end
            end else if (wr && !full) begin
                // Write only
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 3'd1;
                count       <= count + 4'd1;
            end else if (rd && !empty) begin
                // Read only
                dout   <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 3'd1;
                count  <= count - 4'd1;
            end
            // Otherwise: no valid operation, hold state
        end
    end

endmodule