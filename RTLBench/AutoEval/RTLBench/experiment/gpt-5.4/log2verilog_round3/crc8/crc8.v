module crc8 (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] d,
    output reg [7:0] c
);

    // CRC-8 generator
    // Polynomial: x^8 + x^2 + x + 1  (8'h07)
    //
    // The logic below uses the common parallel next-state form for an
    // 8-bit data input. This avoids simulator/tool differences that can
    // occur with iterative bit-processing functions and keeps the bit
    // ordering explicit.
    //
    // Reset behavior:
    //   rst = 1 : clear CRC register to 8'h00
    //
    // Enable behavior:
    //   en  = 1 : consume one input byte d[7:0] and update c
    //   en  = 0 : hold the current CRC value

    function [7:0] nextCRC8_D8;
        input [7:0] Data;
        input [7:0] Crc;

        reg [7:0] NewCRC;
        reg [7:0] D;
        reg [7:0] C;
        begin
            D = Data;
            C = Crc;

            // Parallel CRC equation for:
            // polynomial = x^8 + x^2 + x + 1
            // data width = 8
            NewCRC[0] = D[7] ^ D[6] ^ D[0] ^ C[0] ^ C[6] ^ C[7];
            NewCRC[1] = D[6] ^ D[1] ^ D[0] ^ C[0] ^ C[1] ^ C[6];
            NewCRC[2] = D[6] ^ D[2] ^ D[1] ^ D[0] ^ C[0] ^ C[1] ^ C[2] ^ C[6];
            NewCRC[3] = D[7] ^ D[3] ^ D[2] ^ D[1] ^ C[1] ^ C[2] ^ C[3] ^ C[7];
            NewCRC[4] = D[4] ^ D[3] ^ D[2] ^ C[2] ^ C[3] ^ C[4];
            NewCRC[5] = D[5] ^ D[4] ^ D[3] ^ C[3] ^ C[4] ^ C[5];
            NewCRC[6] = D[6] ^ D[5] ^ D[4] ^ C[4] ^ C[5] ^ C[6];
            NewCRC[7] = D[7] ^ D[6] ^ D[5] ^ C[5] ^ C[6] ^ C[7];

            nextCRC8_D8 = NewCRC;
        end
    endfunction

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 8'h00;
        end else if (en) begin
            c <= nextCRC8_D8(d, c);
        end else begin
            c <= c;
        end
    end

endmodule