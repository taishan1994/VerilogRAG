module cla_adder_16bit (
    input  [15:0] a,
    input  [15:0] b,
    input         cin,
    output [15:0] s,
    output        cout
);

    // Internal carry signals between 4-bit CLA blocks
    wire c1, c2, c3;

    // Instantiate four 4-bit carry lookahead adders
    cla_adder_4bit u0 (
        .a   (a[3:0]),
        .b   (b[3:0]),
        .cin (cin),
        .s   (s[3:0]),
        .cout(c1)
    );

    cla_adder_4bit u1 (
        .a   (a[7:4]),
        .b   (b[7:4]),
        .cin (c1),
        .s   (s[7:4]),
        .cout(c2)
    );

    cla_adder_4bit u2 (
        .a   (a[11:8]),
        .b   (b[11:8]),
        .cin (c2),
        .s   (s[11:8]),
        .cout(c3)
    );

    cla_adder_4bit u3 (
        .a   (a[15:12]),
        .b   (b[15:12]),
        .cin (c3),
        .s   (s[15:12]),
        .cout(cout)
    );

endmodule


// 4-bit Carry Lookahead Adder
module cla_adder_4bit (
    input  [3:0] a,
    input  [3:0] b,
    input        cin,
    output [3:0] s,
    output       cout
);

    wire [3:0] p;   // Propagate
    wire [3:0] g;   // Generate
    wire c1, c2, c3;

    assign p = a ^ b;
    assign g = a & b;

    // Carry lookahead logic
    assign c1 = g[0] | (p[0] & cin);
    assign c2 = g[1] | (p[1] & g[0]) | (p[1] & p[0] & cin);
    assign c3 = g[2] | (p[2] & g[1]) | (p[2] & p[1] & g[0]) | (p[2] & p[1] & p[0] & cin);
    assign cout = g[3] | (p[3] & g[2]) | (p[3] & p[2] & g[1]) |
                  (p[3] & p[2] & p[1] & g[0]) |
                  (p[3] & p[2] & p[1] & p[0] & cin);

    // Sum logic
    assign s[0] = p[0] ^ cin;
    assign s[1] = p[1] ^ c1;
    assign s[2] = p[2] ^ c2;
    assign s[3] = p[3] ^ c3;

endmodule