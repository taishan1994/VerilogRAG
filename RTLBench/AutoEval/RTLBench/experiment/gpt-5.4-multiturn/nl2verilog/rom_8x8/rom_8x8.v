module rom_8x8 (
    input  [2:0] addr,
    output reg [7:0] dout
);

    // 8x8 ROM contents
    always @(*) begin
        case (addr)
            3'b000: dout = 8'h00;
            3'b001: dout = 8'h01;
            3'b010: dout = 8'h02;
            3'b011: dout = 8'h03;
            3'b100: dout = 8'h04;
            3'b101: dout = 8'h05;
            3'b110: dout = 8'h06;
            3'b111: dout = 8'h07;
            default: dout = 8'h00;
        endcase
    end

endmodule