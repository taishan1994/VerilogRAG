module ring_fifo_8x8 (
    input              clk,
    input              rst,
    input              wr,
    input              rd,
    input      [7:0]   din,
    output reg [7:0]   dout,
    output             empty,
    output             full
);

    // 8-depth x 8-bit storage
    reg [7:0] mem [0:7];

    // 3-bit pointers for 8 entries
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Count tracks number of valid entries: 0 to 8
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // FIFO control
    wire do_read;
    wire do_write;

    // Allow write when not full, or when a read occurs in the same cycle
    // Allow read only when not empty
    assign do_read  = rd && (count != 4'd0);
    assign do_write = wr && ((count != 4'd8) || do_read);

    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            case ({do_write, do_read})
                2'b10: begin
                    // Write only
                    mem[wr_ptr] <= din;
                    wr_ptr      <= wr_ptr + 3'd1;
                    count       <= count + 4'd1;
                end

                2'b01: begin
                    // Read only
                    dout        <= mem[rd_ptr];
                    rd_ptr      <= rd_ptr + 3'd1;
                    count       <= count - 4'd1;
                end

                2'b11: begin
                    // Simultaneous write and read
                    mem[wr_ptr] <= din;
                    dout        <= mem[rd_ptr];
                    wr_ptr      <= wr_ptr + 3'd1;
                    rd_ptr      <= rd_ptr + 3'd1;
                    count       <= count;
                end

                default: begin
                    // No operation
                    count <= count;
                end
            endcase
        end
    end

endmodule