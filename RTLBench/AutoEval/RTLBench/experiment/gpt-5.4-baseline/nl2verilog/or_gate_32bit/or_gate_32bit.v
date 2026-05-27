module or_gate_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output [31:0] y
);

    // 32-bit bitwise OR operation
    assign y = a | b;

endmodule