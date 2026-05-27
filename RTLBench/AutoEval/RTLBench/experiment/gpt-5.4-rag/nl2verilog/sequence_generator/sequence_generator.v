module sequence_generator (
    input  clk,
    input  rst,
    output reg [5:0] data
);

    // On reset, initialize to the required sequence 001011.
    // On each clock, rotate the sequence left cyclically.
    always @(posedge clk or posedge rst) begin
        if (rst)
            data <= 6'b001011;
        else
            data <= {data[4:0], data[5]};
    end

endmodule