module crc8 (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    input  wire [7:0] d,
    output reg  [7:0] c
);

    // CRC-8
    // Polynomial: x^8 + x^2 + x + 1
    // Hex polynomial (without x^8 term): 8'h07
    //
    // Behavior:
    // - Updates the CRC by one byte on each rising clock edge when en=1
    // - Reset initializes the CRC register to 8'h00
    // - When en=0, the CRC register holds its current value

    function [7:0] crc8_next_byte;
        input [7:0] crc_in;
        input [7:0] data_in;
        integer i;
        reg [7:0] crc_tmp;
    begin
        // MSB-first CRC-8 update
        crc_tmp = crc_in ^ data_in;
        for (i = 0; i < 8; i = i + 1) begin
            if (crc_tmp[7])
                crc_tmp = (crc_tmp << 1) ^ 8'h07;
            else
                crc_tmp = (crc_tmp << 1);
        end
        crc8_next_byte = crc_tmp;
    end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst)
            c <= 8'h00;
        else if (en)
            c <= crc8_next_byte(c, d);
    end

endmodule