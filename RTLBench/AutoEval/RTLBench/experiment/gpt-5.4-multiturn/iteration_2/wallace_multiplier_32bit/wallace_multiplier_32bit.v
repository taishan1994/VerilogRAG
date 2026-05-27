// 32-bit unsigned Wallace tree multiplier
module wallace_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output [63:0] p
);

    // Partial products
    wire [63:0] pp [0:31];

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : GEN_PP
            assign pp[i] = b[i] ? ({32'b0, a} << i) : 64'b0;
        end
    endgenerate

    // Stage 1: 32 -> 22
    wire [63:0] s1_0,  c1_0,  s1_1,  c1_1,  s1_2,  c1_2,  s1_3,  c1_3,  s1_4,  c1_4;
    wire [63:0] s1_5,  c1_5,  s1_6,  c1_6,  s1_7,  c1_7,  s1_8,  c1_8,  s1_9,  c1_9;

    csa64 U1_0 (.x(pp[0]),  .y(pp[1]),  .z(pp[2]),  .sum(s1_0), .carry(c1_0));
    csa64 U1_1 (.x(pp[3]),  .y(pp[4]),  .z(pp[5]),  .sum(s1_1), .carry(c1_1));
    csa64 U1_2 (.x(pp[6]),  .y(pp[7]),  .z(pp[8]),  .sum(s1_2), .carry(c1_2));
    csa64 U1_3 (.x(pp[9]),  .y(pp[10]), .z(pp[11]), .sum(s1_3), .carry(c1_3));
    csa64 U1_4 (.x(pp[12]), .y(pp[13]), .z(pp[14]), .sum(s1_4), .carry(c1_4));
    csa64 U1_5 (.x(pp[15]), .y(pp[16]), .z(pp[17]), .sum(s1_5), .carry(c1_5));
    csa64 U1_6 (.x(pp[18]), .y(pp[19]), .z(pp[20]), .sum(s1_6), .carry(c1_6));
    csa64 U1_7 (.x(pp[21]), .y(pp[22]), .z(pp[23]), .sum(s1_7), .carry(c1_7));
    csa64 U1_8 (.x(pp[24]), .y(pp[25]), .z(pp[26]), .sum(s1_8), .carry(c1_8));
    csa64 U1_9 (.x(pp[27]), .y(pp[28]), .z(pp[29]), .sum(s1_9), .carry(c1_9));

    // Stage 2: 22 -> 15
    wire [63:0] s2_0, c2_0, s2_1, c2_1, s2_2, c2_2, s2_3, c2_3, s2_4, c2_4, s2_5, c2_5, s2_6, c2_6;

    csa64 U2_0 (.x(s1_0), .y(c1_0), .z(s1_1), .sum(s2_0), .carry(c2_0));
    csa64 U2_1 (.x(c1_1), .y(s1_2), .z(c1_2), .sum(s2_1), .carry(c2_1));
    csa64 U2_2 (.x(s1_3), .y(c1_3), .z(s1_4), .sum(s2_2), .carry(c2_2));
    csa64 U2_3 (.x(c1_4), .y(s1_5), .z(c1_5), .sum(s2_3), .carry(c2_3));
    csa64 U2_4 (.x(s1_6), .y(c1_6), .z(s1_7), .sum(s2_4), .carry(c2_4));
    csa64 U2_5 (.x(c1_7), .y(s1_8), .z(c1_8), .sum(s2_5), .carry(c2_5));
    csa64 U2_6 (.x(s1_9), .y(c1_9), .z(pp[30]), .sum(s2_6), .carry(c2_6));

    // Leftover from stage 2: pp[31]

    // Stage 3: 15 -> 10
    wire [63:0] s3_0, c3_0, s3_1, c3_1, s3_2, c3_2, s3_3, c3_3, s3_4, c3_4;

    csa64 U3_0 (.x(s2_0), .y(c2_0), .z(s2_1), .sum(s3_0), .carry(c3_0));
    csa64 U3_1 (.x(c2_1), .y(s2_2), .z(c2_2), .sum(s3_1), .carry(c3_1));
    csa64 U3_2 (.x(s2_3), .y(c2_3), .z(s2_4), .sum(s3_2), .carry(c3_2));
    csa64 U3_3 (.x(c2_4), .y(s2_5), .z(c2_5), .sum(s3_3), .carry(c3_3));
    csa64 U3_4 (.x(s2_6), .y(c2_6), .z(pp[31]), .sum(s3_4), .carry(c3_4));

    // Stage 4: 10 -> 7
    wire [63:0] s4_0, c4_0, s4_1, c4_1, s4_2, c4_2;

    csa64 U4_0 (.x(s3_0), .y(c3_0), .z(s3_1), .sum(s4_0), .carry(c4_0));
    csa64 U4_1 (.x(c3_1), .y(s3_2), .z(c3_2), .sum(s4_1), .carry(c4_1));
    csa64 U4_2 (.x(s3_3), .y(c3_3), .z(s3_4), .sum(s4_2), .carry(c4_2));

    // Leftover from stage 4: c3_4

    // Stage 5: 7 -> 5
    wire [63:0] s5_0, c5_0, s5_1, c5_1;

    csa64 U5_0 (.x(s4_0), .y(c4_0), .z(s4_1), .sum(s5_0), .carry(c5_0));
    csa64 U5_1 (.x(c4_1), .y(s4_2), .z(c4_2), .sum(s5_1), .carry(c5_1));

    // Leftover from stage 5: c3_4

    // Stage 6: 5 -> 4
    wire [63:0] s6_0, c6_0;

    csa64 U6_0 (.x(s5_0), .y(c5_0), .z(s5_1), .sum(s6_0), .carry(c6_0));

    // Leftovers from stage 6: c5_1, c3_4

    // Stage 7: 4 -> 3
    wire [63:0] s7_0, c7_0;

    csa64 U7_0 (.x(s6_0), .y(c6_0), .z(c5_1), .sum(s7_0), .carry(c7_0));

    // Leftover from stage 7: c3_4

    // Stage 8: 3 -> 2
    wire [63:0] final_sum, final_carry;

    csa64 U8_0 (.x(s7_0), .y(c7_0), .z(c3_4), .sum(final_sum), .carry(final_carry));

    // Final carry-propagate addition
    assign p = final_sum + final_carry;

endmodule

// 64-bit carry-save adder
// carry output is already left-shifted by 1 bit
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