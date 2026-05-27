module bin_to_gray_4bit (
    input  [3:0] b,
    output [3:0] g
);

    // Gray code conversion:
    // g[3] = b[3]
    // g[2] = b[3] ^ b[2]
    // g[1] = b[2] ^ b[1]
    // g[0] = b[1] ^ b[0]
    assign g[3] = b[3];
    assign g[2] = b[3] ^ b[2];
    assign g[1] = b[2] ^ b[1];
    assign g[0] = b[1] ^ b[0];

endmodule