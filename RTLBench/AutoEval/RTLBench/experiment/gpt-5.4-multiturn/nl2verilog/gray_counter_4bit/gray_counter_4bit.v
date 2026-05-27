// 4-bit Gray code counter
// Module name: gray_counter_4bit

module gray_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    output wire [3:0] q
);

    // Internal 4-bit binary counter
    reg [3:0] bin_count;

    // Binary counter with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bin_count <= 4'b0000;
        end else if (en) begin
            bin_count <= bin_count + 4'b0001;
        end
    end

    // Convert binary count to Gray code
    assign q = bin_count ^ (bin_count >> 1);

endmodule