module gray_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // Internal 4-bit binary counter.
    // The Gray code output q corresponds to the updated binary count.
    reg [3:0] count;
    reg [3:0] next_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 4'b0000;
            q     <= 4'b0000;
        end else if (en) begin
            // Advance the binary count first, then output its Gray code.
            next_count = count + 4'b0001;
            count <= next_count;
            q     <= next_count ^ (next_count >> 1);
        end else begin
            // Hold state when not enabled.
            count <= count;
            q     <= q;
        end
    end

endmodule