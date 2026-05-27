module gray_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // Internal 4-bit binary counter used to generate Gray code
    reg [3:0] bin_count;
    reg [3:0] bin_next;

    always @(posedge clk) begin
        if (rst) begin
            bin_count <= 4'b0000;
            q         <= 4'b0000;
        end else if (en) begin
            // Increment binary count, then convert to Gray code:
            // gray = binary ^ (binary >> 1)
            bin_next  = bin_count + 4'b0001;
            bin_count <= bin_next;
            q         <= bin_next ^ (bin_next >> 1);
        end else begin
            // Hold current state when enable is low
            bin_count <= bin_count;
            q         <= q;
        end
    end

endmodule