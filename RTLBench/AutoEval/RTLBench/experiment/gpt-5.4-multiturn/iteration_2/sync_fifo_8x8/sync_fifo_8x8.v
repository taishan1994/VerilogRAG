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

    // 8 entries x 8 bits
    reg [7:0] mem [0:7];

    // 3-bit pointers for 8-depth FIFO
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy count: 0 to 8
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Synchronous FIFO logic
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            case ({wr, rd})
                2'b00: begin
                    // No operation
                end

                2'b10: begin
                    // Write only when not full
                    if (!full) begin
                        mem[wr_ptr] <= din;
                        wr_ptr      <= wr_ptr + 3'd1;
                        count       <= count + 4'd1;
                    end
                end

                2'b01: begin
                    // Read only when not empty
                    if (!empty) begin
                        dout   <= mem[rd_ptr];
                        rd_ptr <= rd_ptr + 3'd1;
                        count  <= count - 4'd1;
                    end
                end

                2'b11: begin
                    // Simultaneous read and write
                    if (empty) begin
                        // FIFO empty:
                        // treat as a read/write bypass with no stored occupancy change
                        // so no stale extra entry remains in the FIFO
                        dout <= din;
                    end else if (full) begin
                        // FIFO full:
                        // read one item and write one item in the same cycle
                        // occupancy remains full
                        dout        <= mem[rd_ptr];
                        mem[wr_ptr] <= din;
                        rd_ptr      <= rd_ptr + 3'd1;
                        wr_ptr      <= wr_ptr + 3'd1;
                        count       <= count;
                    end else begin
                        // Normal simultaneous read and write
                        // occupancy remains unchanged
                        dout        <= mem[rd_ptr];
                        mem[wr_ptr] <= din;
                        rd_ptr      <= rd_ptr + 3'd1;
                        wr_ptr      <= wr_ptr + 3'd1;
                        count       <= count;
                    end
                end
            endcase
        end
    end

endmodule