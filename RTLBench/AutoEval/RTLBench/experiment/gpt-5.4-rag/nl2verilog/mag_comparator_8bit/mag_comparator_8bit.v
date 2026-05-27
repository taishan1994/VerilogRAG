module mag_comparator_8bit (
    input  [7:0] a,
    input  [7:0] b,
    output       gt,
    output       eq,
    output       lt
);

    // Magnitude comparison outputs
    assign gt = (a > b);
    assign eq = (a == b);
    assign lt = (a < b);

endmodule