module crc16 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [15:0] c
);

    // CRC-16-CCITT
    // Polynomial: x^16 + x^12 + x^5 + 1 (16'h1021)
    // Initial value on reset: 16'hFFFF

    function [15:0] crc16_next;
        input [15:0] crc_in;
        input [7:0]  data_in;
        integer i;
        reg [15:0] crc;
    begin
        crc = crc_in;
        for (i = 0; i < 8; i = i + 1) begin
            if (crc[15] ^ data_in[7 - i])
                crc = {crc[14:0], 1'b0} ^ 16'h1021;
            else
                crc = {crc[14:0], 1'b0};
        end
        crc16_next = crc;
    end
    endfunction

    always @(posedge clk) begin
        if (rst)
            c <= 16'hFFFF;
        else if (en)
            c <= crc16_next(c, d);
    end

endmodule