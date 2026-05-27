module half_subtractor (
    input  wire a,
    input  wire b,
    output wire d,
    output wire bout
);

    // Half subtractor logic:
    // Difference = a XOR b
    // Borrow     = (~a) AND b
    assign d    = a ^ b;
    assign bout = (~a) & b;

endmodule