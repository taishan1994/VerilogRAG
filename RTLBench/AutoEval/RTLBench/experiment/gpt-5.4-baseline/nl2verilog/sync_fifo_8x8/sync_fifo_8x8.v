module sync_fifo_8x8 (
    input             clk,
    input             rst,
    input             wr,
    input             rd,
    input      [7:0]  din,
    output reg [7:0]  dout,
    output            empty,
    output            full
);

    // 8-deep memory, each word is 8 bits
    reg [7:0] mem [0:7];

    // Read and write pointers
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Occupancy count: 0 to 8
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
            // Write operation
            if (wr && !full) begin
                mem[wr_ptr] <= din;
                wr_ptr <= wr_ptr + 3'd1;
            end

            // Read operation
            if (rd && !empty) begin
                dout <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 3'd1;
            end

            // Update count
            case ({(wr && !full), (rd && !empty)})
                2'b10: count <= count + 4'd1; // write only
                2'b01: count <= count - 4'd1; // read only
                default: count <= count;      // no change or simultaneous valid read/write
            endcase
        end
    end

endmodule