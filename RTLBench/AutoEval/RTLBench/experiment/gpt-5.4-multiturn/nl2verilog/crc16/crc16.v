module crc16 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [15:0] c
);

    // CRC-16 implementation using polynomial x^16 + x^12 + x^5 + 1
    // Polynomial value: 16'h1021
    // Data is processed MSB-first.
    // Reset initializes the CRC register to 16'hFFFF.

    function [15:0] next_crc16_d8;
        input [7:0]  data_in;
        input [15:0] crc_in;
        integer i;
        reg [15:0] crc_tmp;
        reg        feedback;
        begin
            crc_tmp = crc_in;

            for (i = 0; i < 8; i = i + 1) begin
                feedback = data_in[7 - i] ^ crc_tmp[15];
                crc_tmp  = {crc_tmp[14:0], 1'b0};

                if (feedback)
                    crc_tmp = crc_tmp ^ 16'h1021;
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