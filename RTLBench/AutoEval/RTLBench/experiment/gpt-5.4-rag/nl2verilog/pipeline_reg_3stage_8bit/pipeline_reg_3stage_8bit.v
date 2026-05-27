module pipeline_reg_3stage_8bit (
    input              clk,
    input              rst,
    input      [7:0]   din,
    output     [7:0]   dout
);

    // Internal pipeline registers
    reg [7:0] stage0;
    reg [7:0] stage1;
    reg [7:0] stage2;

    // 3-stage synchronous pipeline with synchronous reset
    always @(posedge clk) begin
        if (rst) begin
            stage0 <= 8'b0;
            stage1 <= 8'b0;
            stage2 <= 8'b0;
        end else begin
            stage0 <= din;
            stage1 <= stage0;
            stage2 <= stage1;
        end
    end

    // Pipeline output
    assign dout = stage2;

endmodule