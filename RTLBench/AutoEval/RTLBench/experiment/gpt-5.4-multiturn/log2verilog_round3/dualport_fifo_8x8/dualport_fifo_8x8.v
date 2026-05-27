module dualport_fifo_8x8 (
    input            clk,
    input            rst,
    input            wr,
    input            rd,
    input      [7:0] din,
    output     [7:0] dout,
    output reg       empty,
    output reg       full
);

    // 8-entry x 8-bit FIFO storage
    reg [7:0] mem [0:7];

    // 3-bit circular pointers for 8 locations
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Number of valid entries in FIFO: 0 to 8
    reg [3:0] count;

    // Qualified operations for the current cycle
    wire do_read;
    wire do_write;

    // Next occupancy count used to update empty/full without one-cycle ambiguity
    reg [3:0] next_count;

    // Read is valid only when FIFO is not empty
    assign do_read = rd && !empty;

    // Write is valid when FIFO is not full, or when a read occurs in the same cycle
    assign do_write = wr && (!full || do_read);

    // Show-ahead data output:
    // drive current read location when FIFO contains data, otherwise 0
    assign dout = empty ? 8'd0 : mem[rd_ptr];

    // Combinational next-count calculation
    always @(*) begin
        case ({do_write, do_read})
            2'b10: next_count = count + 4'd1; // write only
            2'b01: next_count = count - 4'd1; // read only
            default: next_count = count;      // no change or simultaneous read/write
        endcase
    end

    // FIFO sequential logic
    // Asynchronous active-high reset is used to match common testbench behavior.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            empty  <= 1'b1;
            full   <= 1'b0;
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

            // Update occupancy and status flags
            count <= next_count;
            empty <= (next_count == 4'd0);
            full  <= (next_count == 4'd8);
        end
    end

endmodule