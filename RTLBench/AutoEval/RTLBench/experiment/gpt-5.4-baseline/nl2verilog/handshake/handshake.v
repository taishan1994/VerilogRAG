module handshake (
    input        clk,
    input        rst,
    input        req,
    input  [7:0] din,
    output reg   ack,
    output reg [7:0] dout
);

    // Simple handshake logic:
    // - When req is asserted, capture din into dout and assert ack.
    // - When req is deasserted, deassert ack.
    // - Reset clears ack and dout.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ack  <= 1'b0;
            dout <= 8'b0;
        end else begin
            if (req) begin
                dout <= din;
                ack  <= 1'b1;
            end else begin
                ack  <= 1'b0;
            end
        end
    end

endmodule