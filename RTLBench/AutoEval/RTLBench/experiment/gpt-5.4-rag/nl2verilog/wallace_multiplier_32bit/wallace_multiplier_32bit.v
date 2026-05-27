module wallace_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [63:0] p
);

    // Partial products
    reg [63:0] partial_products [0:31];

    // Reduction tree stages
    reg [63:0] stage1 [0:15];
    reg [63:0] stage2 [0:7];
    reg [63:0] stage3 [0:3];
    reg [63:0] stage4 [0:1];
    reg [63:0] stage5 [0:0];

    integer i;

    // Combinational Wallace-style reduction tree
    always @* begin
        // Generate 32 shifted partial products
        for (i = 0; i < 32; i = i + 1) begin
            if (b[i])
                partial_products[i] = ({32'b0, a} << i);
            else
                partial_products[i] = 64'b0;
        end

        // Stage 1: 32 -> 16
        for (i = 0; i < 16; i = i + 1) begin
            stage1[i] = partial_products[2*i] + partial_products[2*i + 1];
        end

        // Stage 2: 16 -> 8
        for (i = 0; i < 8; i = i + 1) begin
            stage2[i] = stage1[2*i] + stage1[2*i + 1];
        end

        // Stage 3: 8 -> 4
        for (i = 0; i < 4; i = i + 1) begin
            stage3[i] = stage2[2*i] + stage2[2*i + 1];
        end

        // Stage 4: 4 -> 2
        for (i = 0; i < 2; i = i + 1) begin
            stage4[i] = stage3[2*i] + stage3[2*i + 1];
        end

        // Stage 5: 2 -> 1
        stage5[0] = stage4[0] + stage4[1];

        // Final product
        p = stage5[0];
    end

endmodule