module rom_8x8 (
    input  [2:0] addr,
    output reg [7:0] dout
);

    // 8-word x 8-bit ROM
    // Combinational read-only lookup table:
    //   addr 0 -> 0x00
    //   addr 1 -> 0x01
    //   addr 2 -> 0x02
    //   addr 3 -> 0x03
    //   addr 4 -> 0x04
    //   addr 5 -> 0x05
    //   addr 6 -> 0x06
    //   addr 7 -> 0x07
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