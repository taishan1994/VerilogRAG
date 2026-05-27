module crc8 (
    input              clk,
    input              rst,
    input              en,
    input      [7:0]   d,
    output reg [7:0]   c
);

    // CRC-8 polynomial: x^8 + x^2 + x + 1
    // Polynomial representation: 0x07
    // Data width processed per enabled clock: 8 bits

    function [7:0] nextCRC8_D8;
        input [7:0] Data;
        input [7:0] Crc;

        reg [7:0] crc_next;
        reg [7:0] crc_work;
        integer i;
        begin
            crc_work = Crc;

            // Process data MSB-first
            for (i = 0; i < 8; i = i + 1) begin
                if (Data[7-i] ^ crc_work[7])
                    crc_work = {crc_work[6:0], 1'b0} ^ 8'h07;
                else
                    crc_work = {crc_work[6:0], 1'b0};
            end

            crc_next = crc_work;
            nextCRC8_D8 = crc_next;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst)
            c <= 8'h00;
        else if (en)
            c <= nextCRC8_D8(d, c);
    end

endmodule