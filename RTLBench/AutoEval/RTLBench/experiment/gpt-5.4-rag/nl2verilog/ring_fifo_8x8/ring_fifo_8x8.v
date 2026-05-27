module ring_fifo_8x8 (
    input  wire       clk,
    input  wire       rst,
    input  wire       wr,
    input  wire       rd,
    input  wire [7:0] din,
    output reg  [7:0] dout,
    output wire       empty,
    output wire       full
);

    // 8-depth, 8-bit wide ring FIFO storage
    reg [7:0] mem [0:7];

    // 3-bit pointers for 8-entry circular buffer
    reg [2:0] wr_ptr;
    reg [2:0] rd_ptr;

    // Count tracks number of valid entries in FIFO: 0 to 8
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Synchronous FIFO operation
    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count  <= 4'd0;
            dout   <= 8'd0;
        end else begin
            case ({(wr && !full), (rd && !empty)})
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
                    wr_ptr <= wr_ptr;
                    rd_ptr <= rd_ptr;
                    count  <= count;
                    dout   <= dout;
                end
            endcase
        end
    end

endmodule