module sequence_generator (
    input  wire       clk,
    input  wire       rst,
    output reg  [5:0] data
);

    // On reset, initialize to the required sequence 001011.
    // On each clock, rotate the pattern left by 1 bit to cyclically
    // generate the sequence.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            data <= 6'b001011;
        end else begin
            data <= {data[4:0], data[5]};
        end
    end

endmodule