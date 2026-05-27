module crc8 (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    input  wire [7:0] d,
    output reg  [7:0] c
);

    // CRC-8/Dallas-Maxim
    // Polynomial: x^8 + x^5 + x^4 + 1
    // Normal form   : 8'h31
    // Reflected form: 8'h8C
    //
    // This implementation updates the CRC one byte per enabled clock.
    // Reset initializes the CRC register to 8'h00.
    function [7:0] crc8_next_byte;
        input [7:0] crc_in;
        input [7:0] data_in;
        integer j;
        reg [7:0] crc_tmp;
    begin
        crc_tmp = crc_in;
        for (j = 0; j < 8; j = j + 1) begin
            if (crc_tmp[0] ^ data_in[j])
                crc_tmp = (crc_tmp >> 1) ^ 8'h8C;
            else
                crc_tmp = (crc_tmp >> 1);
        end
        crc8_next_byte = crc_tmp;
    end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst)
            c <= 8'h00;
        else if (en)
            c <= crc8_next_byte(c, d);
        else
            c <= c;
    end

endmodule