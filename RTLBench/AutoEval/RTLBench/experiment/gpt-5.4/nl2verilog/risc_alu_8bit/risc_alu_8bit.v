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

    reg [8:0] temp;

    always @(*) begin
        // Default assignments
        y = 8'b00000000;
        z = 1'b0;
        n = 1'b0;
        c = 1'b0;
        v = 1'b0;
        temp = 9'b000000000;

        // ALU operation decode
        case (op)
            3'b000: begin
                // ADD: y = a + b
                temp = {1'b0, a} + {1'b0, b};
                y = temp[7:0];
                c = temp[8];
                v = (~(a[7] ^ b[7])) & (a[7] ^ y[7]);
            end

            3'b001: begin
                // SUB: y = a - b
                temp = {1'b0, a} - {1'b0, b};
                y = temp[7:0];
                c = ~temp[8]; // carry = 1 means no borrow
                v = (a[7] ^ b[7]) & (a[7] ^ y[7]);
            end

            3'b010: begin
                // AND
                y = a & b;
                c = 1'b0;
                v = 1'b0;
            end

            3'b011: begin
                // OR
                y = a | b;
                c = 1'b0;
                v = 1'b0;
            end

            3'b100: begin
                // XOR
                y = a ^ b;
                c = 1'b0;
                v = 1'b0;
            end

            3'b101: begin
                // NOT A
                y = ~a;
                c = 1'b0;
                v = 1'b0;
            end

            3'b110: begin
                // Logical shift left A by 1
                y = a << 1;
                c = a[7];
                v = 1'b0;
            end

            3'b111: begin
                // Logical shift right A by 1
                y = a >> 1;
                c = a[0];
                v = 1'b0;
            end

            default: begin
                y = 8'b00000000;
                c = 1'b0;
                v = 1'b0;
            end
        endcase

        // Common flags
        z = (y == 8'b00000000);
        n = y[7];
    end

endmodule