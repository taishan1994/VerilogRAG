module handshake (
    input             clk,
    input             rst,
    input             req,
    input      [7:0]  din,
    output reg        ack,
    output reg [7:0]  dout
);

    // Basic handshake behavior:
    // - On reset, clear ack and dout.
    // - When req is asserted, capture din into dout and assert ack.
    // - When req is deasserted, deassert ack and hold dout.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ack  <= 1'b0;
            dout <= 8'b0000_0000;
        end else begin
            if (req) begin
                ack  <= 1'b1;
                dout <= din;
            end else begin
                ack  <= 1'b0;
                dout <= dout;
            end
        end
    end

endmodule