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
        for (i = 0; i < 32; i = i + 1) begin : gen_partial_products
            assign pp[i] = b[i] ? ({32'b0, a} << i) : 64'b0;
        end
    endgenerate

    // Stage 1: 32 operands -> 22 operands
    wire [63:0] s1_sum   [0:9];
    wire [63:0] s1_carry [0:9];

    csa64 u_s1_0 (.x(pp[0]),  .y(pp[1]),  .z(pp[2]),  .sum(s1_sum[0]), .carry(s1_carry[0]));
    csa64 u_s1_1 (.x(pp[3]),  .y(pp[4]),  .z(pp[5]),  .sum(s1_sum[1]), .carry(s1_carry[1]));
    csa64 u_s1_2 (.x(pp[6]),  .y(pp[7]),  .z(pp[8]),  .sum(s1_sum[2]), .carry(s1_carry[2]));
    csa64 u_s1_3 (.x(pp[9]),  .y(pp[10]), .z(pp[11]), .sum(s1_sum[3]), .carry(s1_carry[3]));
    csa64 u_s1_4 (.x(pp[12]), .y(pp[13]), .z(pp[14]), .sum(s1_sum[4]), .carry(s1_carry[4]));
    csa64 u_s1_5 (.x(pp[15]), .y(pp[16]), .z(pp[17]), .sum(s1_sum[5]), .carry(s1_carry[5]));
    csa64 u_s1_6 (.x(pp[18]), .y(pp[19]), .z(pp[20]), .sum(s1_sum[6]), .carry(s1_carry[6]));
    csa64 u_s1_7 (.x(pp[21]), .y(pp[22]), .z(pp[23]), .sum(s1_sum[7]), .carry(s1_carry[7]));
    csa64 u_s1_8 (.x(pp[24]), .y(pp[25]), .z(pp[26]), .sum(s1_sum[8]), .carry(s1_carry[8]));
    csa64 u_s1_9 (.x(pp[27]), .y(pp[28]), .z(pp[29]), .sum(s1_sum[9]), .carry(s1_carry[9]));

    // Operands after stage 1:
    // s1_sum[0..9], s1_carry[0..9], pp[30], pp[31]

    // Stage 2: 22 operands -> 15 operands
    wire [63:0] s2_sum   [0:6];
    wire [63:0] s2_carry [0:6];

    csa64 u_s2_0 (.x(s1_sum[0]),   .y(s1_carry[0]), .z(s1_sum[1]),   .sum(s2_sum[0]), .carry(s2_carry[0]));
    csa64 u_s2_1 (.x(s1_carry[1]), .y(s1_sum[2]),   .z(s1_carry[2]), .sum(s2_sum[1]), .carry(s2_carry[1]));
    csa64 u_s2_2 (.x(s1_sum[3]),   .y(s1_carry[3]), .z(s1_sum[4]),   .sum(s2_sum[2]), .carry(s2_carry[2]));
    csa64 u_s2_3 (.x(s1_carry[4]), .y(s1_sum[5]),   .z(s1_carry[5]), .sum(s2_sum[3]), .carry(s2_carry[3]));
    csa64 u_s2_4 (.x(s1_sum[6]),   .y(s1_carry[6]), .z(s1_sum[7]),   .sum(s2_sum[4]), .carry(s2_carry[4]));
    csa64 u_s2_5 (.x(s1_carry[7]), .y(s1_sum[8]),   .z(s1_carry[8]), .sum(s2_sum[5]), .carry(s2_carry[5]));
    csa64 u_s2_6 (.x(s1_sum[9]),   .y(s1_carry[9]), .z(pp[30]),      .sum(s2_sum[6]), .carry(s2_carry[6]));

    // Operands after stage 2:
    // s2_sum[0..6], s2_carry[0..6], pp[31]

    // Stage 3: 15 operands -> 10 operands
    wire [63:0] s3_sum   [0:4];
    wire [63:0] s3_carry [0:4];

    csa64 u_s3_0 (.x(s2_sum[0]),   .y(s2_carry[0]), .z(s2_sum[1]),   .sum(s3_sum[0]), .carry(s3_carry[0]));
    csa64 u_s3_1 (.x(s2_carry[1]), .y(s2_sum[2]),   .z(s2_carry[2]), .sum(s3_sum[1]), .carry(s3_carry[1]));
    csa64 u_s3_2 (.x(s2_sum[3]),   .y(s2_carry[3]), .z(s2_sum[4]),   .sum(s3_sum[2]), .carry(s3_carry[2]));
    csa64 u_s3_3 (.x(s2_carry[4]), .y(s2_sum[5]),   .z(s2_carry[5]), .sum(s3_sum[3]), .carry(s3_carry[3]));
    csa64 u_s3_4 (.x(s2_sum[6]),   .y(s2_carry[6]), .z(pp[31]),      .sum(s3_sum[4]), .carry(s3_carry[4]));

    // Operands after stage 3:
    // s3_sum[0..4], s3_carry[0..4]

    // Stage 4: 10 operands -> 7 operands
    wire [63:0] s4_sum   [0:2];
    wire [63:0] s4_carry [0:2];

    csa64 u_s4_0 (.x(s3_sum[0]),   .y(s3_carry[0]), .z(s3_sum[1]),   .sum(s4_sum[0]), .carry(s4_carry[0]));
    csa64 u_s4_1 (.x(s3_carry[1]), .y(s3_sum[2]),   .z(s3_carry[2]), .sum(s4_sum[1]), .carry(s4_carry[1]));
    csa64 u_s4_2 (.x(s3_sum[3]),   .y(s3_carry[3]), .z(s3_sum[4]),   .sum(s4_sum[2]), .carry(s4_carry[2]));

    // Operands after stage 4:
    // s4_sum[0..2], s4_carry[0..2], s3_carry[4]

    // Stage 5: 7 operands -> 5 operands
    wire [63:0] s5_sum   [0:1];
    wire [63:0] s5_carry [0:1];

    csa64 u_s5_0 (.x(s4_sum[0]),   .y(s4_carry[0]), .z(s4_sum[1]),   .sum(s5_sum[0]), .carry(s5_carry[0]));
    csa64 u_s5_1 (.x(s4_carry[1]), .y(s4_sum[2]),   .z(s4_carry[2]), .sum(s5_sum[1]), .carry(s5_carry[1]));

    // Operands after stage 5:
    // s5_sum[0], s5_carry[0], s5_sum[1], s5_carry[1], s3_carry[4]

    // Stage 6: 5 operands -> 4 operands
    wire [63:0] s6_sum;
    wire [63:0] s6_carry;

    csa64 u_s6_0 (.x(s5_sum[0]), .y(s5_carry[0]), .z(s5_sum[1]), .sum(s6_sum), .carry(s6_carry));

    // Operands after stage 6:
    // s6_sum, s6_carry, s5_carry[1], s3_carry[4]

    // Stage 7: 4 operands -> 3 operands
    wire [63:0] s7_sum;
    wire [63:0] s7_carry;

    csa64 u_s7_0 (.x(s6_sum), .y(s6_carry), .z(s5_carry[1]), .sum(s7_sum), .carry(s7_carry));

    // Operands after stage 7:
    // s7_sum, s7_carry, s3_carry[4]

    // Stage 8: 3 operands -> 2 operands
    wire [63:0] final_sum;
    wire [63:0] final_carry;

    csa64 u_s8_0 (.x(s7_sum), .y(s7_carry), .z(s3_carry[4]), .sum(final_sum), .carry(final_carry));

    // Final carry-propagate addition
    assign p = final_sum + final_carry;

endmodule

// 64-bit carry-save adder (3:2 compressor)
// carry output is left-shifted by 1 bit
module csa64 (
    input  [63:0] x,
    input  [63:0] y,
    input  [63:0] z,
    output [63:0] sum,
    output [63:0] carry
);
    assign sum   = x ^ y ^ z;
    assign carry = ((x & y) | (x & z) | (y & z)) << 1;
endmodule