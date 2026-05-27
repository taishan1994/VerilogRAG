module sequence_generator (
    input  clk,
    input  rst,
    output reg [5:0] data
);

    // Cyclic sequence generator for pattern 001011.
    // On reset, initialize to 6'b001011.
    // On each clock, rotate the pattern left by 1 bit.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            data <= 6'b001011;
        end else begin
            data <= {data[4:0], data[5]};
        end
    end

endmodule