module booth_multiplier_16bit (
    a,
    b,
    p
);
    input  signed [15:0] a;
    input  signed [15:0] b;
    output reg signed [31:0] p;

    integer i;
    reg [1:0] booth_bits;
    reg prev_bit;
    reg signed [31:0] acc;
    reg signed [31:0] multiplicand;
    reg signed [31:0] multiplicand_neg;

    always @(*) begin
        // Initialize working values
        acc              = 32'sd0;
        prev_bit         = 1'b0;
        multiplicand     = {{16{b[15]}}, b};
        multiplicand_neg = -{{16{b[15]}}, b};

        // Booth multiplication loop
        for (i = 0; i < 16; i = i + 1) begin
            booth_bits = {a[i], prev_bit};

            case (booth_bits)
                2'b01: acc = acc + (multiplicand <<< i);
                2'b10: acc = acc + (multiplicand_neg <<< i);
                default: acc = acc;
            endcase

            prev_bit = a[i];
        end

        p = acc;
    end

endmodule