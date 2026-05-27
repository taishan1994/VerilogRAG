// 4-bit Gray code cross-clock domain synchronizer
// Captures Gray code in source clock domain and synchronizes it into
// destination clock domain using a 2-stage flip-flop synchronizer.

module gray_code_synchronizer_4bit (
    input  wire       sclk,
    input  wire       dclk,
    input  wire       rst,
    input  wire [3:0] gin,
    output reg  [3:0] gout
);

    // Source-domain registered Gray code
    reg [3:0] gray_src_reg;

    // Destination-domain synchronizer stages
    reg [3:0] sync_ff1;
    reg [3:0] sync_ff2;

    // Register Gray code in the source clock domain
    always @(posedge sclk or posedge rst) begin
        if (rst) begin
            gray_src_reg <= 4'b0000;
        end else begin
            gray_src_reg <= gin;
        end
    end

    // Two-stage synchronizer in the destination clock domain
    always @(posedge dclk or posedge rst) begin
        if (rst) begin
            sync_ff1 <= 4'b0000;
            sync_ff2 <= 4'b0000;
            gout     <= 4'b0000;
        end else begin
            sync_ff1 <= gray_src_reg;
            sync_ff2 <= sync_ff1;
            gout     <= sync_ff2;
        end
    end

endmodule