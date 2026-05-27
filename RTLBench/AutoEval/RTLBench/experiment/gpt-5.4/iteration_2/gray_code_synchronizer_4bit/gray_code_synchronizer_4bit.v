module gray_code_synchronizer_4bit (
    input  wire       sclk,   // Source clock
    input  wire       dclk,   // Destination clock
    input  wire       rst,    // Active-high reset
    input  wire [3:0] gin,    // 4-bit Gray code input
    output reg  [3:0] gout    // 4-bit synchronized Gray code output
);

    // Source-domain register to hold the Gray input before crossing domains
    reg [3:0] gin_src;

    // Two-stage synchronizer in destination clock domain
    reg [3:0] sync_stage1;
    reg [3:0] sync_stage2;

    // Capture Gray input in the source clock domain
    always @(posedge sclk or posedge rst) begin
        if (rst) begin
            gin_src <= 4'b0000;
        end else begin
            gin_src <= gin;
        end
    end

    // Synchronize Gray code into the destination clock domain
    always @(posedge dclk or posedge rst) begin
        if (rst) begin
            sync_stage1 <= 4'b0000;
            sync_stage2 <= 4'b0000;
            gout        <= 4'b0000;
        end else begin
            sync_stage1 <= gin_src;
            sync_stage2 <= sync_stage1;
            gout        <= sync_stage2;
        end
    end

endmodule