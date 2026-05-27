module encoder_8to3 (
    input  wire [7:0] d,
    output reg  [2:0] y,
    output reg        v
);

    // 8:3 priority encoder
    // Highest priority: d[7], Lowest priority: d[0]
    always @(*) begin
        v = 1'b1;
        casex (d)
            8'b1xxxxxxx: y = 3'b111; // d[7]
            8'b01xxxxxx: y = 3'b110; // d[6]
            8'b001xxxxx: y = 3'b101; // d[5]
            8'b0001xxxx: y = 3'b100; // d[4]
            8'b00001xxx: y = 3'b011; // d[3]
            8'b000001xx: y = 3'b010; // d[2]
            8'b0000001x: y = 3'b001; // d[1]
            8'b00000001: y = 3'b000; // d[0]
            default: begin
                y = 3'b000;
                v = 1'b0;
            end
        endcase
    end

endmodule