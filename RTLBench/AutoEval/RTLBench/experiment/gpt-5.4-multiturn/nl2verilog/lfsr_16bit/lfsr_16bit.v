module lfsr_16bit (
    input  wire        clk,
    input  wire        rst,
    output reg [15:0]  q
);

    // 16-bit maximal-length LFSR
    // Polynomial: x^16 + x^14 + x^13 + x^11 + 1
    wire feedback;

    assign feedback = q[15] ^ q[13] ^ q[12] ^ q[10];

    // Active-high asynchronous reset
    // Seed is initialized to a non-zero value to avoid lock-up at zero
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 16'h0001;
        end else begin
            q <= {q[14:0], feedback};
        end
    end

endmodule