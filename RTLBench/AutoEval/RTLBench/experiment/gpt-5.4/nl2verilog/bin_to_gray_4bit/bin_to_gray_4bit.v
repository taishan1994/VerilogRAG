module bin_to_gray_4bit (
    input  [3:0] b,
    output [3:0] g
);

    // 4-bit binary to Gray code conversion
    assign g[3] = b[3];
    assign g[2] = b[3] ^ b[2];
    assign g[1] = b[2] ^ b[1];
    assign g[0] = b[1] ^ b[0];

endmodule