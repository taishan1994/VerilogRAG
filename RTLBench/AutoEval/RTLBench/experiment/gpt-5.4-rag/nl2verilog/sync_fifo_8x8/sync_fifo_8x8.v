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

    localparam DEPTH = 8;
    localparam ADDR_W = 3;

    reg [7:0] mem [0:DEPTH-1];
    reg [ADDR_W-1:0] w_ptr;
    reg [ADDR_W-1:0] r_ptr;
    reg [ADDR_W:0]   count;

    wire do_read;
    wire do_write;

    // Status flags
    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // Allow write during a simultaneous read when FIFO is full.
    // Read is allowed only when FIFO is not empty.
    assign do_read  = rd && !empty;
    assign do_write = wr && (!full || do_read);

    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= {ADDR_W{1'b0}};
            r_ptr <= {ADDR_W{1'b0}};
            count <= {(ADDR_W+1){1'b0}};
            dout  <= 8'b0;
        end else begin
            // Write operation
            if (do_write) begin
                mem[w_ptr] <= din;
                if (w_ptr == DEPTH-1)
                    w_ptr <= {ADDR_W{1'b0}};
                else
                    w_ptr <= w_ptr + 1'b1;
            end

            // Read operation
            if (do_read) begin
                dout <= mem[r_ptr];
                if (r_ptr == DEPTH-1)
                    r_ptr <= {ADDR_W{1'b0}};
                else
                    r_ptr <= r_ptr + 1'b1;
            end

            // Count update
            case ({do_write, do_read})
                2'b10: count <= count + 1'b1; // write only
                2'b01: count <= count - 1'b1; // read only
                default: count <= count;      // no op or simultaneous read/write
            endcase
        end
    end

endmodule