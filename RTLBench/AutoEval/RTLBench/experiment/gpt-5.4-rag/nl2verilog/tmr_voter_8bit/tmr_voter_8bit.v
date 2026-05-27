module tmr_voter_8bit (
    input  [7:0] a,
    input  [7:0] b,
    input  [7:0] c,
    output [7:0] y,
    output       err
);

    // Bitwise majority voter:
    // y = (a & b) | (a & c) | (b & c)
    assign y = (a & b) | (a & c) | (b & c);

    // Error flag:
    // Asserted when any corresponding bit among a, b, and c is inconsistent.
    // If all three inputs are identical, err = 0.
    assign err = |((a ^ b) | (b ^ c) | (a ^ c));

endmodule