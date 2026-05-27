module bcd_to_7seg (
    input  [3:0] d,
    output reg [6:0] seg
);

    // Active-low 7-segment encoding
    // seg[6:0] = {a, b, c, d, e, f, g}
    // A segment lights up when its control bit is 0.

    always @(*) begin
        case (d)
            4'd0: seg = 7'b0000001; // 0
            4'd1: seg = 7'b1001111; // 1
            4'd2: seg = 7'b0010010; // 2
            4'd3: seg = 7'b0000110; // 3
            4'd4: seg = 7'b1001100; // 4
            4'd5: seg = 7'b0100100; // 5
            4'd6: seg = 7'b0100000; // 6
            4'd7: seg = 7'b0001111; // 7
            4'd8: seg = 7'b0000000; // 8
            4'd9: seg = 7'b0000100; // 9
            default: seg = 7'b1111111; // blank for invalid BCD
        endcase
    end

endmodule