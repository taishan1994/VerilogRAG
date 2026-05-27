module gray_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // Internal 4-bit binary counter.
    // q outputs the Gray code corresponding to the current binary count value.
    // When enabled, the module first presents the current count in Gray code,
    // then advances the internal binary count for the next enabled clock.
    reg [3:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 4'b0000;
            q     <= 4'b0000;
        end else if (en) begin
            // Output Gray code of the present count, then increment.
            q     <= count ^ (count >> 1);
            count <= count + 4'b0001;
        end
        // When en is low, both count and q hold their previous values.
    end

endmodule