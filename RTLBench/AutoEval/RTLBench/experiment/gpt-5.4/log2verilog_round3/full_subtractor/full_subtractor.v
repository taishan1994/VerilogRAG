module full_subtractor(
    input  a,
    input  b,
    input  bin,
    output d,
    output bout
);

    // Difference output
    assign d = a ^ b ^ bin;

    // Borrow output
    assign bout = (~a & b) | (~a & bin) | (b & bin);

endmodule