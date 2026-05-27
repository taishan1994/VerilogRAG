module ring_counter_16bit(
    clk,
    rst,
    q
);

    // Port declarations
    input clk;
    input rst;
    output [15:0] q;

    // Internal register to hold the ring counter state
    reg [15:0] tmp;

    // Sequential logic:
    // On reset, initialize to 16'b0000_0000_0000_0001
    // Otherwise, rotate the single '1' bit through the register
    always @(posedge clk) begin
        if (rst)
            tmp <= 16'b0000_0000_0000_0001;
        else
            tmp <= {tmp[14:0], tmp[15]};
    end

    // Drive output
    assign q = tmp;

endmodule