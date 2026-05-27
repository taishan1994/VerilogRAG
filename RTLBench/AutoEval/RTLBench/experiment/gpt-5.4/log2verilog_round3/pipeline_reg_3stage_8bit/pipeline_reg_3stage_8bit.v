module pipeline_reg_3stage_8bit (
    input        clk,
    input        rst,
    input  [7:0] din,
    output [7:0] dout
);

    // Internal registers for the three pipeline stages.
    reg [7:0] stage1;
    reg [7:0] stage2;
    reg [7:0] stage3;

    // Three-stage 8-bit pipeline register.
    // Active-low asynchronous reset clears all stages to 0.
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            stage1 <= 8'b00000000;
            stage2 <= 8'b00000000;
            stage3 <= 8'b00000000;
        end else begin
            stage1 <= din;
            stage2 <= stage1;
            stage3 <= stage2;
        end
    end

    // Output of the 3-stage pipeline is the third stage.
    assign dout = stage3;

endmodule