module full_subtractor (
    input  wire a,    // Minuend bit
    input  wire b,    // Subtrahend bit
    input  wire bin,  // Borrow input
    output wire d,    // Difference output
    output wire bout  // Borrow output
);

    // Difference: XOR of all three inputs
    assign d = a ^ b ^ bin;

    // Borrow out:
    // Occurs when b + bin is greater than a
    assign bout = (~a & b) | (~a & bin) | (b & bin);

endmodule