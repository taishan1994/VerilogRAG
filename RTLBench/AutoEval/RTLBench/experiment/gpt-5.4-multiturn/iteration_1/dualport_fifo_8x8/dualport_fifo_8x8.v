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

    // 8-entry, 8-bit memory array
    reg [7:0] mem [0:7];

    // 3-bit circular pointers for 8 locations
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy count: 0 to 8
    reg [3:0] count;

    // Internal status based on current state
    wire curr_empty;
    wire curr_full;

    // Qualified read/write operations for the current cycle
    wire do_read;
    wire do_write;

    // Next occupancy count, used to provide "look-ahead" status flags
    reg [3:0] next_count;

    assign curr_empty = (count == 4'd0);
    assign curr_full  = (count == 4'd8);

    // A read is valid only when data is available
    assign do_read = rd && !curr_empty;

    // A write is valid when space is available, or when a read occurs
    // in the same cycle to free one location.
    assign do_write = wr && (!curr_full || do_read);

    // Show-ahead read data:
    // dout always reflects the data at the current read pointer.
    assign dout = mem[rd_ptr];

    // Predict next FIFO occupancy so empty/full reflect the effective
    // post-operation state for the current cycle.
    always @(*) begin
        case ({do_write, do_read})
            2'b10: next_count = count + 4'd1; // write only
            2'b01: next_count = count - 4'd1; // read only
            default: next_count = count;      // no change or simultaneous read/write
        endcase
    end

    assign empty = (next_count == 4'd0);
    assign full  = (next_count == 4'd8);

    // Synchronous FIFO state updates
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
        end else begin
            // Write port
            if (do_write) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 3'd1;
            end

            // Read port
            if (do_read) begin
                rd_ptr <= rd_ptr + 3'd1;
            end

            // Occupancy update
            count <= next_count;
        end
    end

endmodule