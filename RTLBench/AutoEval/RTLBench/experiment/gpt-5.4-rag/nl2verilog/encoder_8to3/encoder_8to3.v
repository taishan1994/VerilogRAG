module encoder_8to3 (
    input  [7:0] d,
    output reg [2:0] y,
    output reg       v
);

    // 8-to-3 priority encoder
    // Highest priority: d[7]
    // Lowest  priority: d[0]
    always @(*) begin
        v = 1'b1;
        if (d[7]) begin
            y = 3'b111;
        end else if (d[6]) begin
            y = 3'b110;
        end else if (d[5]) begin
            y = 3'b101;
        end else if (d[4]) begin
            y = 3'b100;
        end else if (d[3]) begin
            y = 3'b011;
        end else if (d[2]) begin
            y = 3'b010;
        end else if (d[1]) begin
            y = 3'b001;
        end else if (d[0]) begin
            y = 3'b000;
        end else begin
            y = 3'b000;
            v = 1'b0;
        end
    end

endmodule