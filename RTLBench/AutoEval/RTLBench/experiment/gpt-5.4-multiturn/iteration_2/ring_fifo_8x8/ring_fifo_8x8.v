module ring_fifo_8x8 (
    input              clk,
    input              rst,
    input              wr,
    input              rd,
    input      [7:0]   din,
    output reg [7:0]   dout,
    output             empty,
    output             full
);

    // 8-depth x 8-bit storage
    reg [7:0] mem [0:7];

    // Read and write pointers
    reg [2:0] wptr;
    reg [2:0] rptr;

    // FIFO occupancy count: 0 to 8
    reg [3:0] count;

    // Status flags
    assign empty = (count == 4'd0);
    assign full  = (count == 4'd8);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wptr  <= 3'd0;
            rptr  <= 3'd0;
            count <= 4'd0;
            dout  <= 8'd0;
        end else begin
            case ({wr, rd})
                2'b10: begin
                    // Write only
                    if (!full) begin
                        mem[wptr] <= din;
                        wptr <= (wptr == 3'd7) ? 3'd0 : (wptr + 3'd1);
                        count <= count + 4'd1;
                    end
                end

                2'b01: begin
                    // Read only
                    if (!empty) begin
                        dout <= mem[rptr];
                        rptr <= (rptr == 3'd7) ? 3'd0 : (rptr + 3'd1);
                        count <= count - 4'd1;
                    end
                end

                2'b11: begin
                    // Simultaneous write and read
                    case ({full, empty})
                        2'b10: begin
                            // Full: allow one read and one write in same cycle
                            dout <= mem[rptr];
                            mem[wptr] <= din;
                            rptr <= (rptr == 3'd7) ? 3'd0 : (rptr + 3'd1);
                            wptr <= (wptr == 3'd7) ? 3'd0 : (wptr + 3'd1);
                            count <= count;
                        end

                        2'b01: begin
                            // Empty: read is ignored, write is accepted
                            mem[wptr] <= din;
                            wptr <= (wptr == 3'd7) ? 3'd0 : (wptr + 3'd1);
                            count <= count + 4'd1;
                        end

                        2'b00: begin
                            // Normal simultaneous read/write
                            dout <= mem[rptr];
                            mem[wptr] <= din;
                            rptr <= (rptr == 3'd7) ? 3'd0 : (rptr + 3'd1);
                            wptr <= (wptr == 3'd7) ? 3'd0 : (wptr + 3'd1);
                            count <= count;
                        end

                        default: begin
                            // Not possible for a valid FIFO state
                            count <= count;
                        end
                    endcase
                end

                default: begin
                    // No operation
                    count <= count;
                end
            endcase
        end
    end

endmodule