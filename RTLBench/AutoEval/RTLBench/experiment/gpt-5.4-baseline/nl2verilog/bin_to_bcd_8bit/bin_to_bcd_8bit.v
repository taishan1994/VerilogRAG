module bin_to_bcd_8bit (
    input  wire [7:0]  b,
    output reg  [11:0] d
);

    integer i;
    reg [19:0] shift_reg;

    // 8-bit binary to 3-digit BCD converter
    // d[11:8] = hundreds
    // d[7:4]  = tens
    // d[3:0]  = ones
    always @* begin
        // Initialize shift register:
        // [19:12] unused, [11:0] BCD digits, [7:0] binary input
        shift_reg = 20'd0;
        shift_reg[7:0] = b;

        // Double-dabble algorithm
        for (i = 0; i < 8; i = i + 1) begin
            if (shift_reg[11:8] >= 4'd5)
                shift_reg[11:8] = shift_reg[11:8] + 4'd3;

            if (shift_reg[15:12] >= 4'd5)
                shift_reg[15:12] = shift_reg[15:12] + 4'd3;

            if (shift_reg[19:16] >= 4'd5)
                shift_reg[19:16] = shift_reg[19:16] + 4'd3;

            shift_reg = shift_reg << 1;
        end

        d = shift_reg[19:8];
    end

endmodule