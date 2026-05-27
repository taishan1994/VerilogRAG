module crc8 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [7:0] c
);

    // CRC-8 generator
    // Polynomial: x^8 + x^2 + x + 1
    // Polynomial value (without the x^8 term): 8'h07
    //
    // The CRC register is updated once per enabled clock using one input byte.
    // Reset clears the CRC register to 8'h00.
    //
    // This implementation uses a straightforward bit-serial calculation inside
    // a synthesizable function to avoid hand-written parallel equation errors.

    function [7:0] nextCRC8_D8;
        input [7:0] Data;
        input [7:0] Crc;

        reg [7:0] crc_next;
        integer i;
        begin
            crc_next = Crc;

            // Process one byte, MSB first.
            for (i = 0; i < 8; i = i + 1) begin
                if (Data[7 - i] ^ crc_next[7])
                    crc_next = {crc_next[6:0], 1'b0} ^ 8'h07;
                else
                    crc_next = {crc_next[6:0], 1'b0};
            end

            nextCRC8_D8 = crc_next;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 8'h00;
        end else if (en) begin
            c <= nextCRC8_D8(d, c);
        end
        // When en=0, hold the current CRC value.
    end

endmodule