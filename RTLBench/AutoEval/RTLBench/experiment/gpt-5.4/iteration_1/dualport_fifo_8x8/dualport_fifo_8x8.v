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

    // 8-word deep, 8-bit wide storage
    reg [7:0] mem [0:7];

    // Circular buffer pointers
    reg [2:0] w_ptr;
    reg [2:0] r_ptr;

    // Occupancy counter: 0 to 8
    reg [3:0] count;

    integer i;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Allow a write when FIFO is not full, or when a read occurs in the same cycle.
    // This preserves throughput for simultaneous read/write while full.
    wire do_write;
    wire do_read;

    assign do_write = wr && (!full || rd);
    assign do_read  = rd && !empty;

    // Synchronous FIFO logic
    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= 3'd0;
            r_ptr <= 3'd0;
            count <= 4'd0;
            dout  <= 8'd0;

            // Clear memory contents on reset
            for (i = 0; i < 8; i = i + 1) begin
                mem[i] <= 8'd0;
            end
        end else begin
            // Read current FIFO word before pointer update
            if (do_read) begin
                dout <= mem[r_ptr];
            end

            // Write new data before pointer update
            if (do_write) begin
                mem[w_ptr] <= din;
            end

            // Update pointers
            if (do_write) begin
                w_ptr <= w_ptr + 3'd1;
            end

            if (do_read) begin
                r_ptr <= r_ptr + 3'd1;
            end

            // Update occupancy count
            case ({do_write, do_read})
                2'b10: count <= count + 4'd1; // write only
                2'b01: count <= count - 4'd1; // read only
                2'b11: count <= count;        // simultaneous read and write
                default: count <= count;      // no operation
            endcase
        end
    end

endmodule