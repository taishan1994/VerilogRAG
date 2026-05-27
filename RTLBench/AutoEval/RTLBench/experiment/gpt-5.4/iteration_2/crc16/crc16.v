module crc16 (
    input         clk,
    input         rst,
    input         en,
    input  [7:0]  d,
    output [15:0] c
);

    // 16-bit CRC register.
    // Polynomial: x^16 + x^15 + x^2 + 1
    // Parallel 8-bit update form for polynomial 16'h8005.
    reg [15:0] crc_q;
    reg [15:0] crc_n;

    assign c = crc_q;

    // Combinational next-state logic for one input byte.
    always @(*) begin
        crc_n[0]  = crc_q[8]  ^ crc_q[9]  ^ crc_q[10] ^ crc_q[11] ^
                    crc_q[12] ^ crc_q[13] ^ crc_q[14] ^ crc_q[15] ^
                    d[0] ^ d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[6] ^ d[7];

        crc_n[1]  = crc_q[9]  ^ crc_q[10] ^ crc_q[11] ^ crc_q[12] ^
                    crc_q[13] ^ crc_q[14] ^ crc_q[15] ^
                    d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[6] ^ d[7];

        crc_n[2]  = crc_q[8]  ^ crc_q[9]  ^ d[0] ^ d[1];
        crc_n[3]  = crc_q[9]  ^ crc_q[10] ^ d[1] ^ d[2];
        crc_n[4]  = crc_q[10] ^ crc_q[11] ^ d[2] ^ d[3];
        crc_n[5]  = crc_q[11] ^ crc_q[12] ^ d[3] ^ d[4];
        crc_n[6]  = crc_q[12] ^ crc_q[13] ^ d[4] ^ d[5];
        crc_n[7]  = crc_q[13] ^ crc_q[14] ^ d[5] ^ d[6];
        crc_n[8]  = crc_q[0]  ^ crc_q[14] ^ crc_q[15] ^ d[6] ^ d[7];
        crc_n[9]  = crc_q[1]  ^ crc_q[15] ^ d[7];
        crc_n[10] = crc_q[2];
        crc_n[11] = crc_q[3];
        crc_n[12] = crc_q[4];
        crc_n[13] = crc_q[5];
        crc_n[14] = crc_q[6];

        crc_n[15] = crc_q[7]  ^ crc_q[8]  ^ crc_q[9]  ^ crc_q[10] ^
                    crc_q[11] ^ crc_q[12] ^ crc_q[13] ^ crc_q[14] ^
                    crc_q[15] ^
                    d[0] ^ d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[6] ^ d[7];
    end

    // Sequential register update.
    // Active-high asynchronous reset clears the CRC state.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            crc_q <= 16'h0000;
        end else if (en) begin
            crc_q <= crc_n;
        end
    end

endmodule