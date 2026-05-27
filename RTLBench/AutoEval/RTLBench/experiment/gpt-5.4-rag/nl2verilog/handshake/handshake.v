module handshake (
    input              clk,
    input              rst,
    input              req,
    input      [7:0]   din,
    output reg         ack,
    output reg [7:0]   dout
);

    // Basic handshake behavior:
    // - On reset, clear acknowledgment and output data.
    // - When request is asserted, capture input data and assert acknowledgment.
    // - When request is deasserted, acknowledgment is cleared and data is held.

    always @(posedge clk) begin
        if (rst) begin
            ack  <= 1'b0;
            dout <= 8'b00000000;
        end else begin
            if (req) begin
                dout <= din;
                ack  <= 1'b1;
            end else begin
                ack  <= 1'b0;
                dout <= dout;
            end
        end
    end

endmodule