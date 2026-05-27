module pipelined_adder_16bit_4stage (
    input              clk,
    input              rst,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [15:0]  s
);

    // Pipeline registers to delay operands so each 4-bit slice aligns with
    // the carry and partial sum from the previous stage.
    reg [15:0] a_r1, a_r2, a_r3;
    reg [15:0] b_r1, b_r2, b_r3;

    // Partial sum and carry registers for each pipeline stage.
    reg        c1_r, c2_r, c3_r;
    reg [3:0]  sum0_r;
    reg [7:0]  sum1_r;
    reg [11:0] sum2_r;

    // Combinational add results for each pipeline stage.
    wire [4:0] add_s1;
    wire [4:0] add_s2;
    wire [4:0] add_s3;
    wire [4:0] add_s4;

    // Stage 1: add bits [3:0]
    assign add_s1 = {1'b0, a[3:0]} + {1'b0, b[3:0]};

    // Stage 2: add bits [7:4] with carry from stage 1
    assign add_s2 = {1'b0, a_r1[7:4]} + {1'b0, b_r1[7:4]} + {4'b0000, c1_r};

    // Stage 3: add bits [11:8] with carry from stage 2
    assign add_s3 = {1'b0, a_r2[11:8]} + {1'b0, b_r2[11:8]} + {4'b0000, c2_r};

    // Stage 4: add bits [15:12] with carry from stage 3
    assign add_s4 = {1'b0, a_r3[15:12]} + {1'b0, b_r3[15:12]} + {4'b0000, c3_r};

    // Sequential pipeline registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_r1   <= 16'b0;
            a_r2   <= 16'b0;
            a_r3   <= 16'b0;
            b_r1   <= 16'b0;
            b_r2   <= 16'b0;
            b_r3   <= 16'b0;

            c1_r   <= 1'b0;
            c2_r   <= 1'b0;
            c3_r   <= 1'b0;

            sum0_r <= 4'b0;
            sum1_r <= 8'b0;
            sum2_r <= 12'b0;
            s      <= 16'b0;
        end else begin
            // Delay operands through the pipeline
            a_r1 <= a;
            a_r2 <= a_r1;
            a_r3 <= a_r2;

            b_r1 <= b;
            b_r2 <= b_r1;
            b_r3 <= b_r2;

            // Register stage 1 results
            sum0_r <= add_s1[3:0];
            c1_r   <= add_s1[4];

            // Register stage 2 results and carry forward lower bits
            sum1_r <= {add_s2[3:0], sum0_r};
            c2_r   <= add_s2[4];

            // Register stage 3 results and carry forward lower bits
            sum2_r <= {add_s3[3:0], sum1_r};
            c3_r   <= add_s3[4];

            // Final stage output
            s <= {add_s4[3:0], sum2_r};
        end
    end

endmodule