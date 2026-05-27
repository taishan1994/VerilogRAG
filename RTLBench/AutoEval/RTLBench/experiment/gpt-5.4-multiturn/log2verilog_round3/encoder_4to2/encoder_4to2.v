// 4:2 Priority Encoder
// Priority order: d[3] > d[2] > d[1] > d[0]

module encoder_4to2 (
    input  wire [3:0] d,
    output reg  [1:0] y,
    output reg        v
);

always @(*) begin
    // Default outputs
    y = 2'b00;
    v = 1'b0;

    // Priority encoding
    if (d[3]) begin
        y = 2'b11;
        v = 1'b1;
    end else if (d[2]) begin
        y = 2'b10;
        v = 1'b1;
    end else if (d[1]) begin
        y = 2'b01;
        v = 1'b1;
    end else if (d[0]) begin
        y = 2'b00;
        v = 1'b1;
    end
end

endmodule