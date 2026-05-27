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

    // 9-bit temporary value used for add/sub carry or borrow capture
    reg [8:0] temp;

    always @(*) begin
        // Default outputs
        y    = 8'b00000000;
        z    = 1'b0;
        n    = 1'b0;
        c    = 1'b0;
        v    = 1'b0;
        temp = 9'b000000000;

        // Opcode map
        // 000 : ADD       -> y = a + b
        // 001 : SUB       -> y = a - b
        // 010 : AND       -> y = a & b
        // 011 : OR        -> y = a | b
        // 100 : XOR       -> y = a ^ b
        // 101 : SHL       -> y = a << 1
        // 110 : SHR       -> y = a >> 1
        // 111 : CMP       -> compare a and b, result forced to 0, flags updated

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
                // Carry flag follows borrow-out convention here:
                // c = 1 indicates borrow occurred, c = 0 indicates no borrow.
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
                // Logical shift left by 1
                y = a << 1;
                c = a[7];
                v = 1'b0;

                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b110: begin
                // Logical shift right by 1
                y = a >> 1;
                c = a[0];
                v = 1'b0;

                z = (y == 8'b00000000);
                n = y[7];
            end

            3'b111: begin
                // Compare
                // Result bus is cleared; flags indicate comparison status.
                // z = 1 when a == b
                // n = 1 when a < b (unsigned compare)
                // c, v cleared
                y = 8'b00000000;
                z = (a == b);
                n = (a < b);
                c = 1'b0;
                v = 1'b0;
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