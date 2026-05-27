module lfsr_16bit (
    input        clk,
    input        rst,
    output reg [15:0] q
);

    // 16-bit Fibonacci LFSR
    // Polynomial: x^16 + x^14 + x^13 + x^11 + 1
    // Taps used: q[15], q[13], q[12], q[10]
    wire feedback;

    assign feedback = q[15] ^ q[13] ^ q[12] ^ q[10];

    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 16'hACE1;          // non-zero seed value
        else
            q <= {q[14:0], feedback};
    end

endmodule