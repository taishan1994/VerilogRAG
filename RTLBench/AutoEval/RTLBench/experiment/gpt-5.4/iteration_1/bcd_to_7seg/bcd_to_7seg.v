module bcd_to_7seg (
    input  [3:0] d,
    output reg [6:0] seg
);

    // 7-segment encoding, active-low
    // Bit order used by the testbench:
    // seg[6:0] = {g, f, e, d, c, b, a}
    // A segment lights up when its control bit is 0.

    always @(*) begin
        case (d)
            4'd0: seg = 7'b1000000; // 0
            4'd1: seg = 7'b1111001; // 1
            4'd2: seg = 7'b0100100; // 2
            4'd3: seg = 7'b0110000; // 3
            4'd4: seg = 7'b0011001; // 4
            4'd5: seg = 7'b0010010; // 5
            4'd6: seg = 7'b0000010; // 6
            4'd7: seg = 7'b1111000; // 7
            4'd8: seg = 7'b0000000; // 8
            4'd9: seg = 7'b0010000; // 9
            default: seg = 7'b1111111; // blank for invalid BCD input
        endcase
    end

endmodule