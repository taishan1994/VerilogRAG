// 4-bit Gray code cross-clock domain synchronizer
// Source clock domain registers the incoming Gray code,
// then destination clock domain uses a 2-stage synchronizer.

module gray_code_synchronizer_4bit (
    input              sclk,
    input              dclk,
    input              rst,
    input      [3:0]   gin,
    output reg [3:0]   gout
);

    // Source-domain registered Gray code
    reg [3:0] gin_sclk;

    // Destination-domain synchronizer stages
    reg [3:0] sync_ff1;
    reg [3:0] sync_ff2;

    // Register Gray code in source clock domain
    always @(posedge sclk or posedge rst) begin
        if (rst) begin
            gin_sclk <= 4'b0000;
        end else begin
            gin_sclk <= gin;
        end
    end

    // Two-stage synchronizer in destination clock domain
    always @(posedge dclk or posedge rst) begin
        if (rst) begin
            sync_ff1 <= 4'b0000;
            sync_ff2 <= 4'b0000;
            gout     <= 4'b0000;
        end else begin
            sync_ff1 <= gin_sclk;
            sync_ff2 <= sync_ff1;
            gout     <= sync_ff2;
        end
    end

endmodule