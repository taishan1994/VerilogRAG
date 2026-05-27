module parity_checker_8bit (
    input  [7:0] d,
    output       p
);

    // Odd parity output: high when the number of 1's in d is odd
    assign p = ^d;

endmodule