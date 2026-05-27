module bcd_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // Internal BCD state used to generate the next displayed count.
    // q is updated with the current state, then the internal state advances.
    reg [3:0] count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 4'b0000;
            q     <= 4'b0000;
        end else if (en) begin
            // Present current BCD digit on the output
            q <= count;

            // Advance internal BCD counter: 0 -> 9 -> 0
            if (count == 4'b1001)
                count <= 4'b0000;
            else
                count <= count + 4'b0001;
        end
        // When en is low, hold both count and q
    end

endmodule