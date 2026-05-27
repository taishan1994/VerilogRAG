module lfsr_16bit (
    input  wire       clk,
    input  wire       rst,
    output reg [15:0] q
);

    // 16-bit Fibonacci LFSR
    // Characteristic polynomial:
    //   x^16 + x^14 + x^13 + x^11 + 1
    //
    // Implementation:
    //   - Shift left by one bit each clock
    //   - Insert feedback into q[0]
    //
    // Reset seed expected by the verification environment:
    //   16'hACE1

    wire feedback;

    // Tap positions for the polynomial above
    assign feedback = q[15] ^ q[13] ^ q[12] ^ q[10];

    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 16'hACE1;  // non-zero seed
        else
            q <= {q[14:0], feedback};
    end

endmodule