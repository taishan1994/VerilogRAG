// 4-bit unsigned combinational multiplier
module comb_multiplier_4bit (
    input  [3:0] a,
    input  [3:0] b,
    output [7:0] p
);

    // Combinational multiplication
    assign p = a * b;

endmodule