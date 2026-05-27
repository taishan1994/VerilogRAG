module half_subtractor (
    input  a,
    input  b,
    output d,
    output bout
);

    // Difference output
    assign d    = a ^ b;

    // Borrow output
    assign bout = (~a) & b;

endmodule