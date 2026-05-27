module parity_checker_8bit (
    input  [7:0] d,
    output       p
);

    // Odd parity bit:
    // p is driven such that the total number of 1's in {d, p} is odd.
    // Therefore, p is 1 when d contains an even number of 1's,
    // and p is 0 when d contains an odd number of 1's.
    assign p = ~^d;

endmodule