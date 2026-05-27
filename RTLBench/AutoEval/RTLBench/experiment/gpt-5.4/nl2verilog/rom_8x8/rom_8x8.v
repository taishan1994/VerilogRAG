module rom_8x8 (
    input  [2:0] addr,
    output reg [7:0] dout
);

    // 8x8-bit ROM
    // Combinational read: dout updates based on addr
    always @(*) begin
        case (addr)
            3'b000: dout = 8'h00;
            3'b001: dout = 8'h11;
            3'b010: dout = 8'h22;
            3'b011: dout = 8'h33;
            3'b100: dout = 8'h44;
            3'b101: dout = 8'h55;
            3'b110: dout = 8'h66;
            3'b111: dout = 8'h77;
            default: dout = 8'h00;
        endcase
    end

endmodule