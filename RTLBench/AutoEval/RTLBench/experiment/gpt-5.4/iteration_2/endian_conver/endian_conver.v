module endian_conver (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] a,
    input  wire [3:0] b,
    output reg  [3:0] c,
    output reg  [3:0] d
);

    // Data endianness conversion for two 4-bit inputs.
    // In this design, the conversion is implemented by swapping
    // the two input nibbles:
    //   c gets b
    //   d gets a
    //
    // Reset clears both outputs to zero.
    // Outputs are registered on the rising edge of clk.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 4'b0000;
            d <= 4'b0000;
        end else begin
            c <= b;
            d <= a;
        end
    end

endmodule