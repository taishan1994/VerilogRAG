module booth_multiplier_16bit (
    input  signed [15:0] a,
    input  signed [15:0] b,
    output reg signed [31:0] p
);

    // Internal registers for Booth multiplication
    reg signed [16:0] acc;      // 17-bit accumulator for sign preservation
    reg        [15:0] q;        // Multiplier register
    reg               q_1;      // Previous LSB of multiplier
    reg signed [16:0] m;        // Sign-extended multiplicand
    reg signed [16:0] m_neg;    // Two's complement of multiplicand
    integer i;

    always @(*) begin
        // Initialize Booth algorithm state
        acc   = 17'sd0;
        q     = a;
        q_1   = 1'b0;
        m     = {b[15], b};
        m_neg = -m;

        // Perform 16 Booth iterations
        for (i = 0; i < 16; i = i + 1) begin
            case ({q[0], q_1})
                2'b01: acc = acc + m;      // Add multiplicand
                2'b10: acc = acc + m_neg;  // Subtract multiplicand
                default: acc = acc;        // No operation
            endcase

            // Arithmetic right shift of {acc, q, q_1}
            q_1 = q[0];
            q   = {acc[0], q[15:1]};
            acc = {acc[16], acc[16:1]};
        end

        // Final 32-bit signed product
        p = {acc[15:0], q};
    end

endmodule