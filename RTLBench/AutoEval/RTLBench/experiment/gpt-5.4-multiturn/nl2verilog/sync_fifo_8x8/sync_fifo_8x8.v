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

    // 8-deep memory, 8-bit wide
    reg [7:0] mem [0:7];

    // Read/write pointers and occupancy count
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            case ({wr && !full, rd && !empty})
                2'b10: begin
                    // Write only
                    mem[wr_ptr] <= din;
                    wr_ptr      <= wr_ptr + 3'd1;
                    count       <= count + 4'd1;
                end

                2'b01: begin
                    // Read only
                    dout   <= mem[rd_ptr];
                    rd_ptr <= rd_ptr + 3'd1;
                    count  <= count - 4'd1;
                end

                2'b11: begin
                    // Simultaneous read and write
                    mem[wr_ptr] <= din;
                    dout        <= mem[rd_ptr];
                    wr_ptr      <= wr_ptr + 3'd1;
                    rd_ptr      <= rd_ptr + 3'd1;
                    count       <= count;
                end

                default: begin
                    // No operation
                    count <= count;
                end
            endcase
        end
    end

endmodule