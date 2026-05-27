module dec_to_bcd (
    input  wire [3:0] d,
    output reg  [3:0] y
);

    // Combinational decimal-to-BCD encoder
    // Valid input range: 0 to 9
    // For invalid inputs (10 to 15), output is set to 4'b0000
    always @(*) begin
        case (d)
            4'd0: y = 4'b0000;
            4'd1: y = 4'b0001;
            4'd2: y = 4'b0010;
            4'd3: y = 4'b0011;
            4'd4: y = 4'b0100;
            4'd5: y = 4'b0101;
            4'd6: y = 4'b0110;
            4'd7: y = 4'b0111;
            4'd8: y = 4'b1000;
            4'd9: y = 4'b1001;
            default: y = 4'b0000;
        endcase
    end

endmodule