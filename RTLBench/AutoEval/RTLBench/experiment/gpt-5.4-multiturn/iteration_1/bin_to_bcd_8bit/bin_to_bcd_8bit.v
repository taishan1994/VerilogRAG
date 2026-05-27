// 8-bit binary to 12-bit BCD converter
// Module: bin_to_bcd_8bit
// Input : b[7:0]   - 8-bit binary value
// Output: d[11:0]  - 3-digit BCD output {hundreds, tens, ones}

module bin_to_bcd_8bit (
    input  [7:0]  b,
    output [11:0] d
);

    reg [19:0] shift_reg;
    integer i;

    always @* begin
        // Initialize shift register:
        // [19:8] = BCD digits, [7:0] = binary input
        shift_reg = 20'd0;
        shift_reg[7:0] = b;

        // Double dabble algorithm
        for (i = 0; i < 8; i = i + 1) begin
            if (shift_reg[11:8] >= 4'd5)
                shift_reg[11:8] = shift_reg[11:8] + 4'd3;

            if (shift_reg[15:12] >= 4'd5)
                shift_reg[15:12] = shift_reg[15:12] + 4'd3;

            if (shift_reg[19:16] >= 4'd5)
                shift_reg[19:16] = shift_reg[19:16] + 4'd3;

            shift_reg = shift_reg << 1;
        end
    end

    assign d = shift_reg[19:8];

endmodule