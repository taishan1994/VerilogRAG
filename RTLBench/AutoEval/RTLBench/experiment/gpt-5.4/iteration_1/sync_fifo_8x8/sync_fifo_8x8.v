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

    // 8-entry, 8-bit synchronous FIFO
    localparam DEPTH  = 8;
    localparam ADDR_W = 3;

    reg [7:0] mem [0:DEPTH-1];
    reg [ADDR_W-1:0] w_ptr;
    reg [ADDR_W-1:0] r_ptr;
    reg [ADDR_W:0]   count;

    integer i;

    // FIFO status flags
    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // Allow a write when FIFO is not full.
    // Also allow write during a simultaneous read, which frees one entry.
    wire write_ok;
    wire read_ok;

    assign read_ok  = rd && !empty;
    assign write_ok = wr && (!full || read_ok);

    // Synchronous FIFO operation
    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= {ADDR_W{1'b0}};
            r_ptr <= {ADDR_W{1'b0}};
            count <= {(ADDR_W+1){1'b0}};
            dout  <= 8'b0;

            // Optional memory clear for clean simulation behavior
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem[i] <= 8'b0;
            end
        end else begin
            // Perform write
            if (write_ok) begin
                mem[w_ptr] <= din;
                w_ptr      <= w_ptr + 1'b1;
            end

            // Perform read
            if (read_ok) begin
                dout  <= mem[r_ptr];
                r_ptr <= r_ptr + 1'b1;
            end

            // Update occupancy count
            case ({write_ok, read_ok})
                2'b10: count <= count + 1'b1; // write only
                2'b01: count <= count - 1'b1; // read only
                2'b11: count <= count;        // simultaneous read and write
                default: count <= count;      // no operation
            endcase
        end
    end

endmodule