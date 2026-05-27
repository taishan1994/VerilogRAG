module and_gate_32bit (
    a,
    b,
    y
);

    // Input ports
    input  [31:0] a;
    input  [31:0] b;

    // Output port
    output [31:0] y;

    // Bitwise AND operation
    assign y = a & b;

endmodule