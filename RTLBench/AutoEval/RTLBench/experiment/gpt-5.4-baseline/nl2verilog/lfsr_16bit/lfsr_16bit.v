// 16-bit Linear Feedback Shift Register (LFSR)
// Polynomial: x^16 + x^14 + x^13 + x^11 + 1

module lfsr_16bit (
    input        clk,
    input        rst,
    output reg [15:0] q
);

    wire feedback;

    assign feedback = q[15] ^ q[13] ^ q[12] ^ q[10];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Initialize to a non-zero seed value
            q <= 16'h0001;
        end else begin
            q <= {q[14:0], feedback};
        end
    end

endmodule