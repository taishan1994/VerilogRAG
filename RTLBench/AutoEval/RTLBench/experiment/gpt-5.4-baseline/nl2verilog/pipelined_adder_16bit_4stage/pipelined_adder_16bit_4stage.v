module pipelined_adder_16bit_4stage (
    input              clk,
    input              rst,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [15:0]  s
);

    // Stage 1 registers
    reg [3:0] sum_stage1_3_0;
    reg       carry_stage1;

    reg [3:0] a_stage1_7_4,  b_stage1_7_4;
    reg [3:0] a_stage1_11_8, b_stage1_11_8;
    reg [3:0] a_stage1_15_12, b_stage1_15_12;

    // Stage 2 registers
    reg [3:0] sum_stage2_3_0;
    reg [3:0] sum_stage2_7_4;
    reg       carry_stage2;

    reg [3:0] a_stage2_11_8, b_stage2_11_8;
    reg [3:0] a_stage2_15_12, b_stage2_15_12;

    // Stage 3 registers
    reg [3:0] sum_stage3_3_0;
    reg [3:0] sum_stage3_7_4;
    reg [3:0] sum_stage3_11_8;
    reg       carry_stage3;

    reg [3:0] a_stage3_15_12, b_stage3_15_12;

    // Stage 4 temporary register for final nibble addition
    reg [4:0] final_add;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Clear output
            s <= 16'b0;

            // Clear Stage 1
            sum_stage1_3_0  <= 4'b0;
            carry_stage1    <= 1'b0;
            a_stage1_7_4    <= 4'b0;
            b_stage1_7_4    <= 4'b0;
            a_stage1_11_8   <= 4'b0;
            b_stage1_11_8   <= 4'b0;
            a_stage1_15_12  <= 4'b0;
            b_stage1_15_12  <= 4'b0;

            // Clear Stage 2
            sum_stage2_3_0  <= 4'b0;
            sum_stage2_7_4  <= 4'b0;
            carry_stage2    <= 1'b0;
            a_stage2_11_8   <= 4'b0;
            b_stage2_11_8   <= 4'b0;
            a_stage2_15_12  <= 4'b0;
            b_stage2_15_12  <= 4'b0;

            // Clear Stage 3
            sum_stage3_3_0  <= 4'b0;
            sum_stage3_7_4  <= 4'b0;
            sum_stage3_11_8 <= 4'b0;
            carry_stage3    <= 1'b0;
            a_stage3_15_12  <= 4'b0;
            b_stage3_15_12  <= 4'b0;

            // Clear temporary
            final_add       <= 5'b0;
        end else begin
            // -----------------------------------------------------------------
            // Stage 4: Add bits [15:12] and register final 16-bit sum
            // -----------------------------------------------------------------
            final_add <= {1'b0, a_stage3_15_12} + {1'b0, b_stage3_15_12} + carry_stage3;
            s <= {final_add[3:0], sum_stage3_11_8, sum_stage3_7_4, sum_stage3_3_0};

            // -----------------------------------------------------------------
            // Stage 3: Add bits [11:8], propagate lower sums and upper operands
            // -----------------------------------------------------------------
            {carry_stage3, sum_stage3_11_8} <= {1'b0, a_stage2_11_8} + {1'b0, b_stage2_11_8} + carry_stage2;
            sum_stage3_7_4                  <= sum_stage2_7_4;
            sum_stage3_3_0                  <= sum_stage2_3_0;
            a_stage3_15_12                  <= a_stage2_15_12;
            b_stage3_15_12                  <= b_stage2_15_12;

            // -----------------------------------------------------------------
            // Stage 2: Add bits [7:4], propagate lower sums and upper operands
            // -----------------------------------------------------------------
            {carry_stage2, sum_stage2_7_4} <= {1'b0, a_stage1_7_4} + {1'b0, b_stage1_7_4} + carry_stage1;
            sum_stage2_3_0                 <= sum_stage1_3_0;
            a_stage2_11_8                  <= a_stage1_11_8;
            b_stage2_11_8                  <= b_stage1_11_8;
            a_stage2_15_12                 <= a_stage1_15_12;
            b_stage2_15_12                 <= b_stage1_15_12;

            // -----------------------------------------------------------------
            // Stage 1: Add bits [3:0] and capture remaining operand slices
            // -----------------------------------------------------------------
            {carry_stage1, sum_stage1_3_0} <= {1'b0, a[3:0]} + {1'b0, b[3:0]};
            a_stage1_7_4                   <= a[7:4];
            b_stage1_7_4                   <= b[7:4];
            a_stage1_11_8                  <= a[11:8];
            b_stage1_11_8                  <= b[11:8];
            a_stage1_15_12                 <= a[15:12];
            b_stage1_15_12                 <= b[15:12];
        end
    end

endmodule