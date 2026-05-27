module encoder_4to2 (
    input  [3:0] d,
    output reg [1:0] y,
    output reg       v
);

    // 4-to-2 priority encoder
    // Priority: d[3] > d[2] > d[1] > d[0]
    //
    // d = 1xxx -> y = 2'b11, v = 1'b1
    // d = 01xx -> y = 2'b10, v = 1'b1
    // d = 001x -> y = 2'b01, v = 1'b1
    // d = 0001 -> y = 2'b00, v = 1'b1
    // d = 0000 -> y = 2'b00, v = 1'b0

    always @(*) begin
        // Default outputs
        y = 2'b00;
        v = 1'b0;

        // Priority encoding
        if (d[3]) begin
            y = 2'b11;
            v = 1'b1;
        end
        else if (d[2]) begin
            y = 2'b10;
            v = 1'b1;
        end
        else if (d[1]) begin
            y = 2'b01;
            v = 1'b1;
        end
        else if (d[0]) begin
            y = 2'b00;
            v = 1'b1;
        end
    end

endmodule