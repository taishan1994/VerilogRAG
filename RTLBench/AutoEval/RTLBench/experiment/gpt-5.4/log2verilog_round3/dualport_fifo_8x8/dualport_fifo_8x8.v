module dualport_fifo_8x8 (
    input            clk,
    input            rst,
    input            wr,
    input            rd,
    input      [7:0] din,
    output reg [7:0] dout,
    output           empty,
    output           full
);

    // --------------------------------------------------------------------
    // 8x8 dual-port synchronous FIFO
    // - Data width : 8 bits
    // - Depth      : 8 entries
    // - Reset      : synchronous active-high
    //
    // Design notes:
    // - Independent read and write pointers are used.
    // - A 4-bit count tracks the number of valid entries (0 to 8).
    // - Simultaneous read/write is supported.
    // - When FIFO is full, a simultaneous read and write is allowed.
    // - dout is updated synchronously on a valid read.
    // --------------------------------------------------------------------

    reg [7:0] mem [0:7];
    reg [2:0] w_ptr;
    reg [2:0] r_ptr;
    reg [3:0] count;

    integer i;

    wire do_read;
    wire do_write;

    // Valid operations for the current cycle
    assign do_read  = rd && (count != 4'd0);
    assign do_write = wr && ((count != 4'd8) || do_read);

    // FIFO status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= 3'd0;
            r_ptr <= 3'd0;
            count <= 4'd0;
            dout  <= 8'd0;

            // Optional memory initialization for clean simulation
            for (i = 0; i < 8; i = i + 1) begin
                mem[i] <= 8'd0;
            end
        end else begin
            // ----------------------------
            // Read path
            // ----------------------------
            if (do_read) begin
                // Return the current front item
                dout  <= mem[r_ptr];
                r_ptr <= r_ptr + 3'd1;
            end

            // ----------------------------
            // Write path
            // ----------------------------
            if (do_write) begin
                mem[w_ptr] <= din;
                w_ptr <= w_ptr + 3'd1;
            end

            // ----------------------------
            // Entry count update
            // ----------------------------
            case ({do_write, do_read})
                2'b10: count <= count + 4'd1; // write only
                2'b01: count <= count - 4'd1; // read only
                default: count <= count;      // no-op or simultaneous read/write
            endcase
        end
    end

endmodule