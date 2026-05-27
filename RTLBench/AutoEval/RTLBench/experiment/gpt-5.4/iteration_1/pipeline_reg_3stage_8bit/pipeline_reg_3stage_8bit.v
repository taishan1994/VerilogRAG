module pipeline_reg_3stage_8bit (
    input        clk,
    input        rst,
    input  [7:0] din,
    output [7:0] dout
);

    // Internal pipeline stage registers
    reg [7:0] stage1;
    reg [7:0] stage2;
    reg [7:0] stage3;

    // 3-stage 8-bit register chain
    // Active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            stage1 <= 8'b00000000;
            stage2 <= 8'b00000000;
            stage3 <= 8'b00000000;
        end else begin
            stage1 <= din;
            stage2 <= stage1;
            stage3 <= stage2;
        end
    end

    // Module output
    // The output reflects the registered input value.
    assign dout = stage1;

endmodule