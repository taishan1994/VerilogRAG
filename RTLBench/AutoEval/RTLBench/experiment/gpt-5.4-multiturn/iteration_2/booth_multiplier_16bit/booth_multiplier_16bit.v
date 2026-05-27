// 16-bit signed Booth multiplier
module booth_multiplier_16bit (
    input  [15:0] a,
    input  [15:0] b,
    output reg [31:0] p
);

    integer i;
    reg        prev_bit;
    reg signed [31:0] acc;
    reg signed [31:0] multiplicand_ext;

    always @* begin
        // Sign-extend the 16-bit multiplicand to 32 bits
        multiplicand_ext = {{16{a[15]}}, a};

        // Initialize accumulator and Booth previous bit
        acc      = 32'sd0;
        prev_bit = 1'b0;

        // Radix-2 Booth recoding over 16 multiplier bits
        for (i = 0; i < 16; i = i + 1) begin
            case ({b[i], prev_bit})
                2'b01: acc = acc + (multiplicand_ext <<< i); // Add shifted multiplicand
                2'b10: acc = acc - (multiplicand_ext <<< i); // Subtract shifted multiplicand
                default: acc = acc;                          // No operation
            endcase
            prev_bit = b[i];
        end

        // Final 32-bit signed product
        p = acc;
    end

endmodule