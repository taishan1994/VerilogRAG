// sequence_generator
// Cyclically outputs the 6-bit sequence 001011 by rotating the pattern each clock.

module sequence_generator (
    input  wire       clk,
    input  wire       rst,
    output reg [5:0]  data
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            data <= 6'b001011;
        end else begin
            // Rotate left by 1 bit each clock to cyclically generate the sequence
            data <= {data[4:0], data[5]};
        end
    end

endmodule