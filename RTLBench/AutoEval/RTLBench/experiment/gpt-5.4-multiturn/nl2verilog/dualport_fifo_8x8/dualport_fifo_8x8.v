module dualport_fifo_8x8 (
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

    // Read and write pointers
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy counter: range 0 to 8
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Internal qualified operations
    wire do_read;
    wire do_write;

    // Read is allowed only when FIFO is not empty
    assign do_read = rd && !empty;

    // Write is allowed when FIFO is not full, or when a read occurs
    // in the same cycle (which frees one location).
    assign do_write = wr && (!full || do_read);

    // Synchronous FIFO logic
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            // Read operation
            if (do_read) begin
                dout   <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 3'd1;
            end

            // Write operation
            if (do_write) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 3'd1;
            end

            // Count update
            case ({do_write, do_read})
                2'b10: count <= count + 4'd1; // write only
                2'b01: count <= count - 4'd1; // read only
                default: count <= count;      // no change or simultaneous read/write
            endcase
        end
    end

endmodule