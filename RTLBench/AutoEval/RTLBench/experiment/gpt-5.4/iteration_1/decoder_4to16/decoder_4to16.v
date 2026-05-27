module decoder_4to16(
    d,
    y
);

    // Input declarations
    input  [3:0] d;

    // Output declarations
    output reg [15:0] y;

    // 4-to-16 decoder combinational logic
    always @(*) begin
        y = 16'b0000_0000_0000_0000;
        y[d] = 1'b1;
    end

endmodule