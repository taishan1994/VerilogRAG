module crc16 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [15:0] c
);

    // CRC-16 implementation
    // Polynomial : x^16 + x^15 + x^2 + 1
    // Hex (reflected form) : 16'hA001
    // Processing order      : LSB-first
    // Reset seed            : 16'hFFFF
    //
    // This implementation updates the 16-bit CRC register by one byte
    // whenever en is asserted.

    function [15:0] next_crc16_d8;
        input [7:0]  data_in;
        input [15:0] crc_in;
        integer i;
        reg [15:0] crc_tmp;
        begin
            crc_tmp = crc_in ^ {8'h00, data_in};

            for (i = 0; i < 8; i = i + 1) begin
                if (crc_tmp[0])
                    crc_tmp = (crc_tmp >> 1) ^ 16'hA001;
                else
                    crc_tmp = (crc_tmp >> 1);
            end

            next_crc16_d8 = crc_tmp;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 16'hFFFF;
        end else if (en) begin
            c <= next_crc16_d8(d, c);
        end
    end

endmodule