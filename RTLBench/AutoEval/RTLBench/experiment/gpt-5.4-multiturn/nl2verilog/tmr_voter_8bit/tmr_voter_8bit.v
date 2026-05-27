module tmr_voter_8bit (
    input  [7:0] a,
    input  [7:0] b,
    input  [7:0] c,
    output [7:0] y,
    output       err
);

    // Bitwise majority voter:
    // For each bit, the output is the value agreed upon by at least two inputs.
    assign y = (a & b) | (a & c) | (b & c);

    // Error flag:
    // Asserted when there is any inconsistency among the three 8-bit inputs.
    // If all three inputs are identical, err = 0.
    assign err = |((a ^ b) | (a ^ c) | (b ^ c));

endmodule