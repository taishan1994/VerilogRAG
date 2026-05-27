// 16-bit signed Booth multiplier
module booth_multiplier_16bit (
    input  signed [15:0] a,
    input  signed [15:0] b,
    output signed [31:0] p
);

    reg signed [31:0] acc;
    reg signed [31:0] multiplicand_ext;
    reg prev_bit;
    integer i;

    always @* begin
        // Sign-extend multiplicand to 32 bits
        multiplicand_ext = {{16{a[15]}}, a};

        // Initialize accumulator and Booth previous bit
        acc      = 32'sd0;
        prev_bit = 1'b0;

        // Radix-2 Booth multiplication
        for (i = 0; i < 16; i = i + 1) begin
            case ({b[i], prev_bit})
                2'b01: acc = acc + (multiplicand_ext <<< i); // Add shifted multiplicand
                2'b10: acc = acc - (multiplicand_ext <<< i); // Subtract shifted multiplicand
                default: acc = acc;                          // No operation
            endcase

            prev_bit = b[i];
        end
    end

    assign p = acc;

endmodule