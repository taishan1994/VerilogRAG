module pipelined_adder_16bit_4stage (
    input             clk,
    input             rst,
    input      [15:0] a,
    input      [15:0] b,
    output reg [15:0] s
);

    // Stage 1 pipeline registers
    reg [3:0]  sum0_r;
    reg        c1_r;
    reg [3:0]  a1_7_4,  b1_7_4;
    reg [3:0]  a1_11_8, b1_11_8;
    reg [3:0]  a1_15_12, b1_15_12;

    // Stage 2 pipeline registers
    reg [7:0]  sum1_r;
    reg        c2_r;
    reg [3:0]  a2_11_8, b2_11_8;
    reg [3:0]  a2_15_12, b2_15_12;

    // Stage 3 pipeline registers
    reg [11:0] sum2_r;
    reg        c3_r;
    reg [3:0]  a3_15_12, b3_15_12;

    // Combinational additions for each pipeline stage
    wire [4:0] add_stage1;
    wire [4:0] add_stage2;
    wire [4:0] add_stage3;
    wire [4:0] add_stage4;

    assign add_stage1 = {1'b0, a[3:0]}       + {1'b0, b[3:0]};
    assign add_stage2 = {1'b0, a1_7_4}       + {1'b0, b1_7_4}   + c1_r;
    assign add_stage3 = {1'b0, a2_11_8}      + {1'b0, b2_11_8}  + c2_r;
    assign add_stage4 = {1'b0, a3_15_12}     + {1'b0, b3_15_12} + c3_r;

    // 4-stage pipeline
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Clear output and all pipeline registers
            s         <= 16'b0;

            sum0_r    <= 4'b0;
            c1_r      <= 1'b0;
            a1_7_4    <= 4'b0;
            b1_7_4    <= 4'b0;
            a1_11_8   <= 4'b0;
            b1_11_8   <= 4'b0;
            a1_15_12  <= 4'b0;
            b1_15_12  <= 4'b0;

            sum1_r    <= 8'b0;
            c2_r      <= 1'b0;
            a2_11_8   <= 4'b0;
            b2_11_8   <= 4'b0;
            a2_15_12  <= 4'b0;
            b2_15_12  <= 4'b0;

            sum2_r    <= 12'b0;
            c3_r      <= 1'b0;
            a3_15_12  <= 4'b0;
            b3_15_12  <= 4'b0;
        end else begin
            // Stage 1: add bits [3:0], register carry and remaining operand slices
            sum0_r    <= add_stage1[3:0];
            c1_r      <= add_stage1[4];
            a1_7_4    <= a[7:4];
            b1_7_4    <= b[7:4];
            a1_11_8   <= a[11:8];
            b1_11_8   <= b[11:8];
            a1_15_12  <= a[15:12];
            b1_15_12  <= b[15:12];

            // Stage 2: add bits [7:4], pass lower sum and remaining upper slices
            sum1_r[3:0] <= sum0_r;
            sum1_r[7:4] <= add_stage2[3:0];
            c2_r        <= add_stage2[4];
            a2_11_8     <= a1_11_8;
            b2_11_8     <= b1_11_8;
            a2_15_12    <= a1_15_12;
            b2_15_12    <= b1_15_12;

            // Stage 3: add bits [11:8], pass accumulated lower sum and top slices
            sum2_r[7:0]   <= sum1_r;
            sum2_r[11:8]  <= add_stage3[3:0];
            c3_r          <= add_stage3[4];
            a3_15_12      <= a2_15_12;
            b3_15_12      <= b2_15_12;

            // Stage 4: add bits [15:12] and produce final 16-bit sum
            s <= {add_stage4[3:0], sum2_r};
        end
    end

endmodule