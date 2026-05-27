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

    // 8-deep, 8-bit wide FIFO storage
    reg [7:0] mem [0:7];

    // Read/write pointers and occupancy count
    reg [2:0] w_ptr;
    reg [2:0] r_ptr;
    reg [3:0] count;

    integer i;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    // Synchronous FIFO operation
    always @(posedge clk) begin
        if (rst) begin
            w_ptr <= 3'd0;
            r_ptr <= 3'd0;
            count <= 4'd0;
            dout  <= 8'd0;

            // Optional memory reset
            for (i = 0; i < 8; i = i + 1) begin
                mem[i] <= 8'd0;
            end
        end else begin
            case ({wr && !full, rd && !empty})
                2'b10: begin
                    // Write only
                    mem[w_ptr] <= din;
                    w_ptr      <= w_ptr + 3'd1;
                    count      <= count + 4'd1;
                end

                2'b01: begin
                    // Read only
                    dout  <= mem[r_ptr];
                    r_ptr <= r_ptr + 3'd1;
                    count <= count - 4'd1;
                end

                2'b11: begin
                    // Simultaneous read and write
                    mem[w_ptr] <= din;
                    dout       <= mem[r_ptr];
                    w_ptr      <= w_ptr + 3'd1;
                    r_ptr      <= r_ptr + 3'd1;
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