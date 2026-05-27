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

    // 8 entries x 8 bits storage
    reg [7:0] mem [0:7];

    // 3-bit pointers for 8-depth FIFO
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy counter: valid range 0 to 8
    reg [3:0] count;

    // FIFO status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Synchronous FIFO operation
    // Behavior:
    // - Write occurs when wr is asserted and FIFO is not full.
    // - Read occurs when rd is asserted and FIFO is not empty.
    // - If both wr and rd are asserted:
    //   * empty FIFO  -> write only
    //   * full FIFO   -> read and write in same cycle
    //   * partial FIFO-> read and write in same cycle
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            case ({(wr && (!full || rd)), (rd && !empty)})
                2'b00: begin
                    // No valid operation
                end

                2'b10: begin
                    // Valid write only
                    mem[wr_ptr] <= din;
                    wr_ptr      <= wr_ptr + 3'd1;
                    count       <= count + 4'd1;
                end

                2'b01: begin
                    // Valid read only
                    dout   <= mem[rd_ptr];
                    rd_ptr <= rd_ptr + 3'd1;
                    count  <= count - 4'd1;
                end

                2'b11: begin
                    // Simultaneous valid read and write
                    // Occupancy remains unchanged
                    dout        <= mem[rd_ptr];
                    mem[wr_ptr] <= din;
                    rd_ptr      <= rd_ptr + 3'd1;
                    wr_ptr      <= wr_ptr + 3'd1;
                    count       <= count;
                end
            endcase
        end
    end

endmodule