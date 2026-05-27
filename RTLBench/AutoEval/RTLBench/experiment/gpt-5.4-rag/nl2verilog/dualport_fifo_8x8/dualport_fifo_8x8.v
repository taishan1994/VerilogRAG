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

    // Fixed FIFO configuration: 8 entries x 8 bits
    localparam DEPTH      = 8;
    localparam ADDR_WIDTH = 3;

    // FIFO storage
    reg [7:0] mem [0:DEPTH-1];

    // Read and write pointers
    reg [ADDR_WIDTH-1:0] w_ptr;
    reg [ADDR_WIDTH-1:0] r_ptr;

    // Number of stored entries: 0 to 8
    reg [ADDR_WIDTH:0] count;

    integer i;

    // Status flags
    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // Synchronous read/write control
    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= {ADDR_WIDTH{1'b0}};
            r_ptr <= {ADDR_WIDTH{1'b0}};
            count <= {(ADDR_WIDTH+1){1'b0}};
            dout  <= 8'b0;

            // Optional memory clear on reset
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem[i] <= 8'b0;
            end
        end else begin
            case ({(wr && (!full || rd)), (rd && !empty)})
                2'b10: begin
                    // Write only
                    mem[w_ptr] <= din;
                    w_ptr <= w_ptr + 1'b1;
                    count <= count + 1'b1;
                end

                2'b01: begin
                    // Read only
                    dout <= mem[r_ptr];
                    r_ptr <= r_ptr + 1'b1;
                    count <= count - 1'b1;
                end

                2'b11: begin
                    // Simultaneous write and read
                    // Allowed when FIFO is full and both wr/rd are asserted.
                    // Read occurs from current r_ptr, write occurs to current w_ptr.
                    dout <= mem[r_ptr];
                    mem[w_ptr] <= din;
                    r_ptr <= r_ptr + 1'b1;
                    w_ptr <= w_ptr + 1'b1;
                    count <= count;
                end

                default: begin
                    // No operation
                    count <= count;
                end
            endcase
        end
    end

endmodule