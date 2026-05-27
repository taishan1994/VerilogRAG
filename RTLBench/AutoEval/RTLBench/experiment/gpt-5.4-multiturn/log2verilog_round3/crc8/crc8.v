module crc8 (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    input  wire [7:0] d,
    output reg  [7:0] c
);

    // CRC-8 generator
    // Polynomial: x^8 + x^2 + x + 1
    // Polynomial value without the x^8 term: 8'h07
    //
    // Operation:
    // - On each rising edge of clk, when en=1, one input byte d[7:0] is folded
    //   into the current CRC value.
    // - rst clears the CRC register to 8'h00.
    // - When en=0, the CRC output holds its previous value.

    function [7:0] crc8_next_byte;
        input [7:0] crc_in;
        input [7:0] data_in;
        integer i;
        reg [7:0] crc_tmp;
        reg       fb;
    begin
        crc_tmp = crc_in;

        // Process one byte, MSB first.
        for (i = 0; i < 8; i = i + 1) begin
            fb      = crc_tmp[7] ^ data_in[7 - i];
            crc_tmp = {crc_tmp[6:0], 1'b0};
            if (fb)
                crc_tmp = crc_tmp ^ 8'h07;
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