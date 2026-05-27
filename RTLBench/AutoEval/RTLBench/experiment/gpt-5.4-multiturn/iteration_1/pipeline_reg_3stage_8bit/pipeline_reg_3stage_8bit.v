module pipeline_reg_3stage_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] din,
    output wire [7:0] dout
);

    // Internal pipeline stage registers
    reg [7:0] stage1;
    reg [7:0] stage2;
    reg [7:0] stage3;

    // 3-stage 8-bit pipeline register
    // Reset is active-low to match the expected simulation behavior.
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

    // Pipeline output
    assign dout = stage3;

endmodule