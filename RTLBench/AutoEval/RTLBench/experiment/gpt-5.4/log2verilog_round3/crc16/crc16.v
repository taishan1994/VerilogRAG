module crc16 (
    input         clk,
    input         rst,
    input         en,
    input  [7:0]  d,
    output [15:0] c
);

    // CRC-16 register
    // Polynomial (reflected form): 16'hA001
    // Equivalent normal form       : x^16 + x^15 + x^2 + 1 (16'h8005)
    // Initialization value         : 16'hFFFF
    reg [15:0] crc_q;

    // Combinational next-state value
    reg [15:0] crc_n;

    integer i;
    reg [15:0] crc_tmp;

    assign c = crc_q;

    // Calculate next CRC for one 8-bit input byte.
    // This implementation uses the common CRC-16/IBM / MODBUS style
    // reflected update: LSB-first processing with polynomial 16'hA001.
    always @(*) begin
        crc_tmp = crc_q ^ {8'h00, d};
        for (i = 0; i < 8; i = i + 1) begin
            if (crc_tmp[0])
                crc_tmp = (crc_tmp >> 1) ^ 16'hA001;
            else
                crc_tmp = (crc_tmp >> 1);
        end
        crc_n = crc_tmp;
    end

    // Sequential CRC register
    // Active-high asynchronous reset initializes CRC to 16'hFFFF.
    always @(posedge clk or posedge rst) begin
        if (rst)
            crc_q <= 16'hFFFF;
        else if (en)
            crc_q <= crc_n;
    end

endmodule