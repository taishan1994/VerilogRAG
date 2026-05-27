module lfsr_16bit (
    input  wire       clk,
    input  wire       rst,
    output reg [15:0] q
);

    // 16-bit Fibonacci LFSR
    // Primitive polynomial: x^16 + x^14 + x^13 + x^11 + 1
    wire feedback;

    assign feedback = q[15] ^ q[13] ^ q[12] ^ q[10];

    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 16'h0001;          // non-zero seed
        else
            q <= {q[14:0], feedback};
    end

endmodule