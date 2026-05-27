module wallace_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output [63:0] p
);

    // Zero-extended version of multiplicand
    wire [63:0] a_ext;

    // Partial products
    wire [63:0] pp0;
    wire [63:0] pp1;
    wire [63:0] pp2;
    wire [63:0] pp3;
    wire [63:0] pp4;
    wire [63:0] pp5;
    wire [63:0] pp6;
    wire [63:0] pp7;
    wire [63:0] pp8;
    wire [63:0] pp9;
    wire [63:0] pp10;
    wire [63:0] pp11;
    wire [63:0] pp12;
    wire [63:0] pp13;
    wire [63:0] pp14;
    wire [63:0] pp15;
    wire [63:0] pp16;
    wire [63:0] pp17;
    wire [63:0] pp18;
    wire [63:0] pp19;
    wire [63:0] pp20;
    wire [63:0] pp21;
    wire [63:0] pp22;
    wire [63:0] pp23;
    wire [63:0] pp24;
    wire [63:0] pp25;
    wire [63:0] pp26;
    wire [63:0] pp27;
    wire [63:0] pp28;
    wire [63:0] pp29;
    wire [63:0] pp30;
    wire [63:0] pp31;

    // Stage 1 wires: 32 -> 22 operands
    wire [63:0] s1_0, c1_0;
    wire [63:0] s1_1, c1_1;
    wire [63:0] s1_2, c1_2;
    wire [63:0] s1_3, c1_3;
    wire [63:0] s1_4, c1_4;
    wire [63:0] s1_5, c1_5;
    wire [63:0] s1_6, c1_6;
    wire [63:0] s1_7, c1_7;
    wire [63:0] s1_8, c1_8;
    wire [63:0] s1_9, c1_9;

    // Stage 2 wires: 22 -> 15 operands
    wire [63:0] s2_0, c2_0;
    wire [63:0] s2_1, c2_1;
    wire [63:0] s2_2, c2_2;
    wire [63:0] s2_3, c2_3;
    wire [63:0] s2_4, c2_4;
    wire [63:0] s2_5, c2_5;
    wire [63:0] s2_6, c2_6;

    // Stage 3 wires: 15 -> 10 operands
    wire [63:0] s3_0, c3_0;
    wire [63:0] s3_1, c3_1;
    wire [63:0] s3_2, c3_2;
    wire [63:0] s3_3, c3_3;
    wire [63:0] s3_4, c3_4;

    // Stage 4 wires: 10 -> 7 operands
    wire [63:0] s4_0, c4_0;
    wire [63:0] s4_1, c4_1;
    wire [63:0] s4_2, c4_2;

    // Stage 5 wires: 7 -> 5 operands
    wire [63:0] s5_0, c5_0;
    wire [63:0] s5_1, c5_1;

    // Stage 6 wires: 5 -> 4 operands
    wire [63:0] s6_0, c6_0;

    // Stage 7 wires: 4 -> 3 operands
    wire [63:0] s7_0, c7_0;

    // Stage 8 wires: 3 -> 2 operands
    wire [63:0] s8_0, c8_0;

    assign a_ext = {32'b0, a};

    // Partial product generation
    assign pp0  = b[0]  ? (a_ext << 0)  : 64'b0;
    assign pp1  = b[1]  ? (a_ext << 1)  : 64'b0;
    assign pp2  = b[2]  ? (a_ext << 2)  : 64'b0;
    assign pp3  = b[3]  ? (a_ext << 3)  : 64'b0;
    assign pp4  = b[4]  ? (a_ext << 4)  : 64'b0;
    assign pp5  = b[5]  ? (a_ext << 5)  : 64'b0;
    assign pp6  = b[6]  ? (a_ext << 6)  : 64'b0;
    assign pp7  = b[7]  ? (a_ext << 7)  : 64'b0;
    assign pp8  = b[8]  ? (a_ext << 8)  : 64'b0;
    assign pp9  = b[9]  ? (a_ext << 9)  : 64'b0;
    assign pp10 = b[10] ? (a_ext << 10) : 64'b0;
    assign pp11 = b[11] ? (a_ext << 11) : 64'b0;
    assign pp12 = b[12] ? (a_ext << 12) : 64'b0;
    assign pp13 = b[13] ? (a_ext << 13) : 64'b0;
    assign pp14 = b[14] ? (a_ext << 14) : 64'b0;
    assign pp15 = b[15] ? (a_ext << 15) : 64'b0;
    assign pp16 = b[16] ? (a_ext << 16) : 64'b0;
    assign pp17 = b[17] ? (a_ext << 17) : 64'b0;
    assign pp18 = b[18] ? (a_ext << 18) : 64'b0;
    assign pp19 = b[19] ? (a_ext << 19) : 64'b0;
    assign pp20 = b[20] ? (a_ext << 20) : 64'b0;
    assign pp21 = b[21] ? (a_ext << 21) : 64'b0;
    assign pp22 = b[22] ? (a_ext << 22) : 64'b0;
    assign pp23 = b[23] ? (a_ext << 23) : 64'b0;
    assign pp24 = b[24] ? (a_ext << 24) : 64'b0;
    assign pp25 = b[25] ? (a_ext << 25) : 64'b0;
    assign pp26 = b[26] ? (a_ext << 26) : 64'b0;
    assign pp27 = b[27] ? (a_ext << 27) : 64'b0;
    assign pp28 = b[28] ? (a_ext << 28) : 64'b0;
    assign pp29 = b[29] ? (a_ext << 29) : 64'b0;
    assign pp30 = b[30] ? (a_ext << 30) : 64'b0;
    assign pp31 = b[31] ? (a_ext << 31) : 64'b0;

    //-------------------------------------------------------------------------
    // Wallace tree reduction using 64-bit carry-save adders
    //-------------------------------------------------------------------------

    // Stage 1: 32 operands -> 22 operands
    csa64 u_s1_0 (.x(pp0),  .y(pp1),  .z(pp2),  .sum(s1_0), .carry(c1_0));
    csa64 u_s1_1 (.x(pp3),  .y(pp4),  .z(pp5),  .sum(s1_1), .carry(c1_1));
    csa64 u_s1_2 (.x(pp6),  .y(pp7),  .z(pp8),  .sum(s1_2), .carry(c1_2));
    csa64 u_s1_3 (.x(pp9),  .y(pp10), .z(pp11), .sum(s1_3), .carry(c1_3));
    csa64 u_s1_4 (.x(pp12), .y(pp13), .z(pp14), .sum(s1_4), .carry(c1_4));
    csa64 u_s1_5 (.x(pp15), .y(pp16), .z(pp17), .sum(s1_5), .carry(c1_5));
    csa64 u_s1_6 (.x(pp18), .y(pp19), .z(pp20), .sum(s1_6), .carry(c1_6));
    csa64 u_s1_7 (.x(pp21), .y(pp22), .z(pp23), .sum(s1_7), .carry(c1_7));
    csa64 u_s1_8 (.x(pp24), .y(pp25), .z(pp26), .sum(s1_8), .carry(c1_8));
    csa64 u_s1_9 (.x(pp27), .y(pp28), .z(pp29), .sum(s1_9), .carry(c1_9));
    // Leftover operands: pp30, pp31

    // Stage 2: 22 operands -> 15 operands
    csa64 u_s2_0 (.x(s1_0), .y(c1_0), .z(s1_1), .sum(s2_0), .carry(c2_0));
    csa64 u_s2_1 (.x(c1_1), .y(s1_2), .z(c1_2), .sum(s2_1), .carry(c2_1));
    csa64 u_s2_2 (.x(s1_3), .y(c1_3), .z(s1_4), .sum(s2_2), .carry(c2_2));
    csa64 u_s2_3 (.x(c1_4), .y(s1_5), .z(c1_5), .sum(s2_3), .carry(c2_3));
    csa64 u_s2_4 (.x(s1_6), .y(c1_6), .z(s1_7), .sum(s2_4), .carry(c2_4));
    csa64 u_s2_5 (.x(c1_7), .y(s1_8), .z(c1_8), .sum(s2_5), .carry(c2_5));
    csa64 u_s2_6 (.x(s1_9), .y(c1_9), .z(pp30), .sum(s2_6), .carry(c2_6));
    // Leftover operand: pp31

    // Stage 3: 15 operands -> 10 operands
    csa64 u_s3_0 (.x(s2_0), .y(c2_0), .z(s2_1), .sum(s3_0), .carry(c3_0));
    csa64 u_s3_1 (.x(c2_1), .y(s2_2), .z(c2_2), .sum(s3_1), .carry(c3_1));
    csa64 u_s3_2 (.x(s2_3), .y(c2_3), .z(s2_4), .sum(s3_2), .carry(c3_2));
    csa64 u_s3_3 (.x(c2_4), .y(s2_5), .z(c2_5), .sum(s3_3), .carry(c3_3));
    csa64 u_s3_4 (.x(s2_6), .y(c2_6), .z(pp31), .sum(s3_4), .carry(c3_4));

    // Stage 4: 10 operands -> 7 operands
    csa64 u_s4_0 (.x(s3_0), .y(c3_0), .z(s3_1), .sum(s4_0), .carry(c4_0));
    csa64 u_s4_1 (.x(c3_1), .y(s3_2), .z(c3_2), .sum(s4_1), .carry(c4_1));
    csa64 u_s4_2 (.x(s3_3), .y(c3_3), .z(s3_4), .sum(s4_2), .carry(c4_2));
    // Leftover operand: c3_4

    // Stage 5: 7 operands -> 5 operands
    csa64 u_s5_0 (.x(s4_0), .y(c4_0), .z(s4_1), .sum(s5_0), .carry(c5_0));
    csa64 u_s5_1 (.x(c4_1), .y(s4_2), .z(c4_2), .sum(s5_1), .carry(c5_1));
    // Leftover operand: c3_4

    // Stage 6: 5 operands -> 4 operands
    csa64 u_s6_0 (.x(s5_0), .y(c5_0), .z(s5_1), .sum(s6_0), .carry(c6_0));
    // Leftover operands: c5_1, c3_4

    // Stage 7: 4 operands -> 3 operands
    csa64 u_s7_0 (.x(s6_0), .y(c6_0), .z(c5_1), .sum(s7_0), .carry(c7_0));
    // Leftover operand: c3_4

    // Stage 8: 3 operands -> 2 operands
    csa64 u_s8_0 (.x(s7_0), .y(c7_0), .z(c3_4), .sum(s8_0), .carry(c8_0));

    // Final carry-propagate addition
    assign p = s8_0 + c8_0;

endmodule


// 64-bit carry-save adder
// Produces:
//   sum   = x ^ y ^ z
//   carry = ((x&y) | (y&z) | (x&z)) << 1
module csa64 (
    input  [63:0] x,
    input  [63:0] y,
    input  [63:0] z,
    output [63:0] sum,
    output [63:0] carry
);
    assign sum   = x ^ y ^ z;
    assign carry = ((x & y) | (y & z) | (x & z)) << 1;
endmodule