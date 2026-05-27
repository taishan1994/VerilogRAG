module sync_fifo_8x8 (
    input              clk,
    input              rst,
    input              wr,
    input              rd,
    input      [7:0]   din,
    output reg [7:0]   dout,
    output             empty,
    output             full
);

    // 8-entry, 8-bit wide synchronous FIFO
    localparam DEPTH  = 8;
    localparam ADDR_W = 3;

    reg [7:0] mem [0:DEPTH-1];
    reg [ADDR_W-1:0] w_ptr;
    reg [ADDR_W-1:0] r_ptr;
    reg [ADDR_W:0]   count;

    // Status flags
    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // Synchronous FIFO control
    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= {ADDR_W{1'b0}};
            r_ptr <= {ADDR_W{1'b0}};
            count <= {(ADDR_W+1){1'b0}};
            dout  <= 8'b0;
        end else begin
            case ({wr && !full, rd && !empty})
                2'b10: begin
                    // Write only
                    mem[w_ptr] <= din;
                    w_ptr      <= w_ptr + 1'b1;
                    count      <= count + 1'b1;
                end

                2'b01: begin
                    // Read only
                    dout  <= mem[r_ptr];
                    r_ptr <= r_ptr + 1'b1;
                    count <= count - 1'b1;
                end

                2'b11: begin
                    // Simultaneous read and write
                    mem[w_ptr] <= din;
                    dout       <= mem[r_ptr];
                    w_ptr      <= w_ptr + 1'b1;
                    r_ptr      <= r_ptr + 1'b1;
                    count      <= count;
                end

                default: begin
                    // No operation
                    count <= count;
                end
            endcase
        end
    end

endmodule