module parity_checker_8bit (
    d,
    p
);

    input  [7:0] d;
    output       p;

    // Generate odd parity bit:
    // p is asserted such that the total number of 1's in {d, p} is odd.
    assign p = ~^d;

endmodule