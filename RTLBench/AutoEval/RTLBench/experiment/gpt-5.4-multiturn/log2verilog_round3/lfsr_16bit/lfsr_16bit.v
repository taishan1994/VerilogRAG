module lfsr_16bit (
    input  wire       clk,
    input  wire       rst,
    output reg [15:0] q
);

    // 16-bit maximal-length Fibonacci LFSR
    // Characteristic polynomial:
    //   x^16 + x^14 + x^13 + x^11 + 1
    //
    // With the implementation below:
    // - feedback is inserted into q[0] after a left shift
    // - taps are taken from q[15], q[13], q[12], and q[10]
    //
    // The required reset seed from the reference simulation is 16'hACE1.
    wire feedback;

    assign feedback = q[15] ^ q[13] ^ q[12] ^ q[10];

    // Active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Non-zero seed required for LFSR operation
            q <= 16'hACE1;
        end else begin
            q <= {q[14:0], feedback};
        end
    end

endmodule