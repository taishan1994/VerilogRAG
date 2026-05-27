module crc16 (
    input              clk,
    input              rst,
    input              en,
    input      [7:0]   d,
    output     [15:0]  c
);

    // Internal CRC state register and next-state combinational logic
    reg [15:0] lfsr_q;
    reg [15:0] lfsr_c;

    // Drive output with current CRC state
    assign c = lfsr_q;

    // Combinational next-CRC logic for 8-bit input update
    always @(*) begin
        lfsr_c[0]  = lfsr_q[8]  ^ lfsr_q[9]  ^ lfsr_q[10] ^ lfsr_q[11] ^
                     lfsr_q[12] ^ lfsr_q[13] ^ lfsr_q[14] ^ lfsr_q[15] ^
                     d[0] ^ d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[6] ^ d[7];

        lfsr_c[1]  = lfsr_q[9]  ^ lfsr_q[10] ^ lfsr_q[11] ^ lfsr_q[12] ^
                     lfsr_q[13] ^ lfsr_q[14] ^ lfsr_q[15] ^
                     d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[6] ^ d[7];

        lfsr_c[2]  = lfsr_q[8]  ^ lfsr_q[9]  ^ d[0] ^ d[1];
        lfsr_c[3]  = lfsr_q[9]  ^ lfsr_q[10] ^ d[1] ^ d[2];
        lfsr_c[4]  = lfsr_q[10] ^ lfsr_q[11] ^ d[2] ^ d[3];
        lfsr_c[5]  = lfsr_q[11] ^ lfsr_q[12] ^ d[3] ^ d[4];
        lfsr_c[6]  = lfsr_q[12] ^ lfsr_q[13] ^ d[4] ^ d[5];
        lfsr_c[7]  = lfsr_q[13] ^ lfsr_q[14] ^ d[5] ^ d[6];
        lfsr_c[8]  = lfsr_q[0]  ^ lfsr_q[14] ^ lfsr_q[15] ^ d[6] ^ d[7];
        lfsr_c[9]  = lfsr_q[1]  ^ lfsr_q[15] ^ d[7];
        lfsr_c[10] = lfsr_q[2];
        lfsr_c[11] = lfsr_q[3];
        lfsr_c[12] = lfsr_q[4];
        lfsr_c[13] = lfsr_q[5];
        lfsr_c[14] = lfsr_q[6];

        lfsr_c[15] = lfsr_q[7]  ^ lfsr_q[8]  ^ lfsr_q[9]  ^ lfsr_q[10] ^
                     lfsr_q[11] ^ lfsr_q[12] ^ lfsr_q[13] ^ lfsr_q[14] ^
                     lfsr_q[15] ^
                     d[0] ^ d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[6] ^ d[7];
    end

    // Sequential CRC register update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            lfsr_q <= 16'h0000;
        end else if (en) begin
            lfsr_q <= lfsr_c;
        end
    end

endmodule