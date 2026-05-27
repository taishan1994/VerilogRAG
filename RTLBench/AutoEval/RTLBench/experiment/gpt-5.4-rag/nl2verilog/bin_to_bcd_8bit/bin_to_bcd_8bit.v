module bin_to_bcd_8bit (
    input  [7:0]  b,
    output reg [11:0] d
);

    // Internal BCD digit registers: hundreds, tens, ones
    reg [3:0] bcd2;
    reg [3:0] bcd1;
    reg [3:0] bcd0;
    integer i;

    // Combinational binary-to-BCD conversion using shift-add-3 algorithm
    always @(b) begin
        bcd2 = 4'd0;
        bcd1 = 4'd0;
        bcd0 = 4'd0;

        for (i = 0; i < 8; i = i + 1) begin
            if (bcd0 > 4)
                bcd0 = bcd0 + 4'd3;
            if (bcd1 > 4)
                bcd1 = bcd1 + 4'd3;
            if (bcd2 > 4)
                bcd2 = bcd2 + 4'd3;

            {bcd2, bcd1, bcd0} = {bcd2, bcd1, bcd0, b[7-i]};
        end

        d = {bcd2, bcd1, bcd0};
    end

endmodule