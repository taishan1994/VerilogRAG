module crc8 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [7:0] c
);

    // CRC-8 polynomial: x^8 + x^2 + x + 1 (0x07)
    // This implementation updates the CRC with one input byte per enabled clock.
    function [7:0] crc8_next;
        input [7:0] data;
        input [7:0] crc_in;
        reg   [7:0] crc;
        integer i;
        begin
            crc = crc_in ^ data;
            for (i = 0; i < 8; i = i + 1) begin
                if (crc[7] == 1'b1)
                    crc = (crc << 1) ^ 8'h07;
                else
                    crc = (crc << 1);
            end
            crc8_next = crc;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 8'h00;
        end else if (en) begin
            c <= crc8_next(d, c);
        end
    end

endmodule