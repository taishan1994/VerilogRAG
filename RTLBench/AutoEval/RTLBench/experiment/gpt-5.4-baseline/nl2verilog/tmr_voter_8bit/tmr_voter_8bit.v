module tmr_voter_8bit (
    input  [7:0] a,
    input  [7:0] b,
    input  [7:0] c,
    output [7:0] y,
    output       err
);

    // Bitwise majority vote:
    // For each bit, the output is 1 if at least two of the three inputs are 1.
    assign y = (a & b) | (b & c) | (a & c);

    // Error flag:
    // Assert when there is any inconsistency among the three 8-bit inputs.
    // err = 0 only when a, b, and c are all identical.
    assign err = |((a ^ b) | (b ^ c));

endmodule