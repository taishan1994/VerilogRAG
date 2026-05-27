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

    // 8-entry, 8-bit storage array
    reg [7:0] mem [0:7];

    // Circular read/write pointers
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy counter: valid range 0 to 8
    reg [3:0] count;

    // Current FIFO status
    wire curr_empty;
    wire curr_full;

    // Qualified operations for this cycle
    wire do_read;
    wire do_write;

    assign curr_empty = (count == 4'd0);
    assign curr_full  = (count == 4'd8);

    // Read is allowed only when FIFO is not empty
    assign do_read = rd && !curr_empty;

    // Write is allowed when FIFO is not full, or when a read happens
    // in the same cycle so one entry is freed.
    assign do_write = wr && (!curr_full || do_read);

    // Output flags reflect the current registered FIFO state
    assign empty = curr_empty;
    assign full  = curr_full;

    // Show-ahead read data.
    // When FIFO is empty, drive dout to 0 to avoid unknown output after reset.
    assign dout = curr_empty ? 8'd0 : mem[rd_ptr];

    // Synchronous FIFO state update
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
        end else begin
            // Write operation
            if (do_write) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 3'd1;
            end

            // Read operation
            if (do_read) begin
                rd_ptr <= rd_ptr + 3'd1;
            end

            // Occupancy count update
            case ({do_write, do_read})
                2'b10: count <= count + 4'd1; // write only
                2'b01: count <= count - 4'd1; // read only
                default: count <= count;      // no change or simultaneous read/write
            endcase
        end
    end

endmodule