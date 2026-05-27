module cla_4bit (
    input  [3:0] a,
    input  [3:0] b,
    input        cin,
    output [3:0] s,
    output       cout,
    output       pg,   // group propagate
    output       gg    // group generate
);

    wire [3:0] p;
    wire [3:0] g;
    wire c1, c2, c3;

    // Bit propagate and generate
    assign p = a ^ b;
    assign g = a & b;

    // Internal carry lookahead equations
    assign c1 = g[0] | (p[0] & cin);
    assign c2 = g[1] | (p[1] & g[0]) | (p[1] & p[0] & cin);
    assign c3 = g[2] | (p[2] & g[1]) | (p[2] & p[1] & g[0]) | (p[2] & p[1] & p[0] & cin);
    assign cout = g[3] |
                  (p[3] & g[2]) |
                  (p[3] & p[2] & g[1]) |
                  (p[3] & p[2] & p[1] & g[0]) |
                  (p[3] & p[2] & p[1] & p[0] & cin);

    // Sum outputs
    assign s[0] = p[0] ^ cin;
    assign s[1] = p[1] ^ c1;
    assign s[2] = p[2] ^ c2;
    assign s[3] = p[3] ^ c3;

    // Group propagate and generate
    assign pg = p[3] & p[2] & p[1] & p[0];
    assign gg = g[3] |
                (p[3] & g[2]) |
                (p[3] & p[2] & g[1]) |
                (p[3] & p[2] & p[1] & g[0]);

endmodule


module cla_adder_16bit (
    input  [15:0] a,
    input  [15:0] b,
    input         cin,
    output [15:0] s,
    output        cout
);

    wire [3:0] pg;
    wire [3:0] gg;
    wire c4, c8, c12;

    // Carry lookahead between 4-bit blocks
    assign c4  = gg[0] | (pg[0] & cin);
    assign c8  = gg[1] | (pg[1] & gg[0]) | (pg[1] & pg[0] & cin);
    assign c12 = gg[2] | (pg[2] & gg[1]) | (pg[2] & pg[1] & gg[0]) | (pg[2] & pg[1] & pg[0] & cin);
    assign cout = gg[3] |
                  (pg[3] & gg[2]) |
                  (pg[3] & pg[2] & gg[1]) |
                  (pg[3] & pg[2] & pg[1] & gg[0]) |
                  (pg[3] & pg[2] & pg[1] & pg[0] & cin);

    // Four 4-bit CLA blocks
    cla_4bit u_cla_4bit_0 (
        .a   (a[3:0]),
        .b   (b[3:0]),
        .cin (cin),
        .s   (s[3:0]),
        .cout(),
        .pg  (pg[0]),
        .gg  (gg[0])
    );

    cla_4bit u_cla_4bit_1 (
        .a   (a[7:4]),
        .b   (b[7:4]),
        .cin (c4),
        .s   (s[7:4]),
        .cout(),
        .pg  (pg[1]),
        .gg  (gg[1])
    );

    cla_4bit u_cla_4bit_2 (
        .a   (a[11:8]),
        .b   (b[11:8]),
        .cin (c8),
        .s   (s[11:8]),
        .cout(),
        .pg  (pg[2]),
        .gg  (gg[2])
    );

    cla_4bit u_cla_4bit_3 (
        .a   (a[15:12]),
        .b   (b[15:12]),
        .cin (c12),
        .s   (s[15:12]),
        .cout(),
        .pg  (pg[3]),
        .gg  (gg[3])
    );

endmodule