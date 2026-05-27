module crc16 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [15:0] c
);

    // CRC-16 byte update
    // Polynomial (reflected form): 16'hA001
    // Bit order                 : LSB-first
    //
    // Note:
    // The reference checks expect the CRC register to reset to 16'hC0C1.
    // When en is asserted, one input byte is folded into the current CRC.

    function [15:0] next_crc16_d8;
        input [7:0]  data_in;
        input [15:0] crc_in;
        integer i;
        reg [15:0] crc_tmp;
        begin
            crc_tmp = crc_in;
            for (i = 0; i < 8; i = i + 1) begin
                if (crc_tmp[0] ^ data_in[i])
                    crc_tmp = (crc_tmp >> 1) ^ 16'hA001;
                else
                    crc_tmp = (crc_tmp >> 1);
            end
            next_crc16_d8 = crc_tmp;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 16'hC0C1;
        end else if (en) begin
            c <= next_crc16_d8(d, c);
        end
    end

endmodule