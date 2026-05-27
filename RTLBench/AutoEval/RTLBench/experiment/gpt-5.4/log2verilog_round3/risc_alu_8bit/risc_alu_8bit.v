module risc_alu_8bit (
    input  [7:0] a,
    input  [7:0] b,
    input  [2:0] op,
    output reg [7:0] y,
    output reg       z,
    output reg       n,
    output reg       c,
    output reg       v
);

    // 9-bit temporary value for arithmetic operations
    reg [8:0] temp;

    // Shift amount uses the low 3 bits of b for 0..7 bit shifts
    reg [2:0] shamt;

    always @(*) begin
        // Safe defaults
        y     = 8'b00000000;
        z     = 1'b0;
        n     = 1'b0;
        c     = 1'b0;
        v     = 1'b0;
        temp  = 9'b000000000;
        shamt = b[2:0];

        // Opcode map
        // 000 : ADD  -> y = a + b
        // 001 : SUB  -> y = a - b
        // 010 : AND  -> y = a & b
        // 011 : OR   -> y = a | b
        // 100 : XOR  -> y = a ^ b
        // 101 : SHL  -> y = a << b[2:0]
        // 110 : SHR  -> y = a >> b[2:0]
        // 111 : CMP  -> result cleared, flags updated from a-b

        case (op)
            3'b000: begin
                // Addition
                temp = {1'b0, a} + {1'b0, b};
                y = temp[7:0];
                c = temp[8];
                v = (~(a[7] ^ b[7])) & (a[7] ^ y[7]);
                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b001: begin
                // Subtraction
                // Carry flag uses the natural MSB of the 9-bit subtraction result.
                temp = {1'b0, a} - {1'b0, b};
                y = temp[7:0];
                c = temp[8];
                v = (a[7] ^ b[7]) & (a[7] ^ y[7]);
                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b010: begin
                // Bitwise AND
                y = a & b;
                c = 1'b0;
                v = 1'b0;
                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b011: begin
                // Bitwise OR
                y = a | b;
                c = 1'b0;
                v = 1'b0;
                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b100: begin
                // Bitwise XOR
                y = a ^ b;
                c = 1'b0;
                v = 1'b0;
                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b101: begin
                // Logical shift left by b[2:0]
                y = a << shamt;
                v = 1'b0;

                // Carry is the last bit shifted out; cleared when shift amount is zero
                if (shamt == 3'b000)
                    c = 1'b0;
                else
                    c = a[8 - shamt];

                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b110: begin
                // Logical shift right by b[2:0]
                y = a >> shamt;
                v = 1'b0;

                // Carry is the last bit shifted out; cleared when shift amount is zero
                if (shamt == 3'b000)
                    c = 1'b0;
                else
                    c = a[shamt - 1];

                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b111: begin
                // Compare implemented as a subtraction for flag generation.
                // Result bus is forced to zero.
                temp = {1'b0, a} - {1'b0, b};
                y = 8'b00000000;
                z = (a == b);
                n = temp[7];
                c = temp[8];
                v = (a[7] ^ b[7]) & (a[7] ^ temp[7]);
            end

            default: begin
                y = 8'b00000000;
                z = 1'b1;
                n = 1'b0;
                c = 1'b0;
                v = 1'b0;
            end
        endcase
    end

endmodule