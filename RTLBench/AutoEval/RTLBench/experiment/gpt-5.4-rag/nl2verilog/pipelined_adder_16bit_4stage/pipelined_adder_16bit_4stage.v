module pipelined_adder_16bit_4stage (
    input              clk,
    input              rst,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [15:0]  s
);

    // Stage 1 pipeline registers
    reg [3:0]  s0_r;       // Sum of bits [3:0]
    reg        c1_r;       // Carry from stage 1
    reg [11:0] a1_r;       // Delayed a[15:4]
    reg [11:0] b1_r;       // Delayed b[15:4]

    // Stage 2 pipeline registers
    reg [3:0]  s0_d1_r;    // Delayed stage 1 sum
    reg [3:0]  s1_r;       // Sum of bits [7:4]
    reg        c2_r;       // Carry from stage 2
    reg [7:0]  a2_r;       // Delayed a[15:8]
    reg [7:0]  b2_r;       // Delayed b[15:8]

    // Stage 3 pipeline registers
    reg [7:0]  s01_d_r;    // Delayed lower 8-bit sum
    reg [3:0]  s2_r;       // Sum of bits [11:8]
    reg        c3_r;       // Carry from stage 3
    reg [3:0]  a3_r;       // Delayed a[15:12]
    reg [3:0]  b3_r;       // Delayed b[15:12]

    // 4-stage pipelined 16-bit adder
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Reset all pipeline registers and output
            s       <= 16'b0;

            s0_r    <= 4'b0;
            c1_r    <= 1'b0;
            a1_r    <= 12'b0;
            b1_r    <= 12'b0;

            s0_d1_r <= 4'b0;
            s1_r    <= 4'b0;
            c2_r    <= 1'b0;
            a2_r    <= 8'b0;
            b2_r    <= 8'b0;

            s01_d_r <= 8'b0;
            s2_r    <= 4'b0;
            c3_r    <= 1'b0;
            a3_r    <= 4'b0;
            b3_r    <= 4'b0;
        end else begin
            // Stage 1:
            // Add lower 4 bits and register carry and upper input bits
            {c1_r, s0_r} <= a[3:0] + b[3:0];
            a1_r         <= a[15:4];
            b1_r         <= b[15:4];

            // Stage 2:
            // Add bits [7:4] using delayed inputs and carry from stage 1
            {c2_r, s1_r} <= a1_r[3:0] + b1_r[3:0] + c1_r;
            s0_d1_r      <= s0_r;
            a2_r         <= a1_r[11:4];
            b2_r         <= b1_r[11:4];

            // Stage 3:
            // Add bits [11:8] using delayed inputs and carry from stage 2
            {c3_r, s2_r} <= a2_r[3:0] + b2_r[3:0] + c2_r;
            s01_d_r      <= {s1_r, s0_d1_r};
            a3_r         <= a2_r[7:4];
            b3_r         <= b2_r[7:4];

            // Stage 4:
            // Add upper 4 bits and register final 16-bit sum
            s <= { (a3_r + b3_r + c3_r), s01_d_r };
        end
    end

endmodule