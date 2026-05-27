module crc8 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [7:0] c
);

    // CRC-8 polynomial: x^8 + x^2 + x + 1
    // Polynomial value used in logic: 8'h07
    // Data is processed MSB-first.

    function [7:0] next_crc8_d8;
        input [7:0] data;
        input [7:0] crc;
        reg   [7:0] crc_next;
        reg         feedback;
        integer     i;
        begin
            crc_next = crc;

            for (i = 0; i < 8; i = i + 1) begin
                feedback = data[7-i] ^ crc_next[7];
                crc_next = {crc_next[6:0], 1'b0};
                if (feedback)
                    crc_next = crc_next ^ 8'h07;
            end

            next_crc8_d8 = crc_next;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst)
            c <= 8'h00;
        else if (en)
            c <= next_crc8_d8(d, c);
    end

endmodule