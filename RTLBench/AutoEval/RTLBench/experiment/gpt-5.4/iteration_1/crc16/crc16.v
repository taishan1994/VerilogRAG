module crc16 (
    input         clk,
    input         rst,
    input         en,
    input  [7:0]  d,
    output [15:0] c
);

    // CRC-16 register.
    // Reset value is 16'hFFFF to match the required behavior.
    reg [15:0] crc_q;
    reg [15:0] crc_n;

    integer i;
    reg [15:0] crc_tmp;

    // Drive current CRC value to the output.
    assign c = crc_q;

    // Combinational next-state logic.
    // This implementation updates the CRC with one 8-bit input byte per enable.
    // Polynomial used: x^16 + x^15 + x^2 + 1 (reflected form 16'hA001),
    // which is a common CRC-16 byte-wise implementation.
    always @(*) begin
        crc_tmp = crc_q;

        // Process 8 bits of input data, LSB first.
        for (i = 0; i < 8; i = i + 1) begin
            if (crc_tmp[0] ^ d[i])
                crc_tmp = (crc_tmp >> 1) ^ 16'hA001;
            else
                crc_tmp = (crc_tmp >> 1);
        end

        crc_n = crc_tmp;
    end

    // Sequential CRC register update with asynchronous active-high reset.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            crc_q <= 16'hFFFF;
        end else if (en) begin
            crc_q <= crc_n;
        end
    end

endmodule