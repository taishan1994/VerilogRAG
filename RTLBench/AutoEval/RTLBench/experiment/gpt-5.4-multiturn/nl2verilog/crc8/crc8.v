module crc8 (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    input  wire [7:0] d,
    output reg  [7:0] c
);

    // CRC-8 polynomial: x^8 + x^2 + x + 1 (0x07)
    // On each enabled clock, the input byte d is folded into the current CRC.
    reg [7:0] crc_next;
    integer i;
    reg feedback;

    always @* begin
        crc_next = c;
        for (i = 0; i < 8; i = i + 1) begin
            feedback = crc_next[7] ^ d[7 - i];
            crc_next = {crc_next[6:0], 1'b0};
            if (feedback)
                crc_next = crc_next ^ 8'h07;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            c <= 8'h00;
        else if (en)
            c <= crc_next;
    end

endmodule