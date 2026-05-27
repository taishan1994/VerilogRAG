module risc_alu_8bit (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire [2:0] op,
    output reg  [7:0] y,
    output reg        z,
    output reg        n,
    output reg        c,
    output reg        v
);

    // ALU opcode map:
    // 000 : ADD  -> y = a + b
    // 001 : SUB  -> y = a - b
    // 010 : AND  -> y = a & b
    // 011 : OR   -> y = a | b
    // 100 : XOR  -> y = a ^ b
    // 101 : NOT  -> y = ~a
    // 110 : SLL  -> y = a << 1
    // 111 : SRL  -> y = a >> 1

    reg [8:0] tmp;

    always @* begin
        // Default outputs
        y = 8'h00;
        z = 1'b0;
        n = 1'b0;
        c = 1'b0;
        v = 1'b0;
        tmp = 9'h000;

        case (op)
            3'b000: begin
                // ADD
                tmp = {1'b0, a} + {1'b0, b};
                y   = tmp[7:0];
                c   = tmp[8];
                v   = (~(a[7] ^ b[7])) & (a[7] ^ y[7]);
            end

            3'b001: begin
                // SUB
                tmp = {1'b0, a} - {1'b0, b};
                y   = tmp[7:0];
                c   = ~tmp[8]; // Carry = 1 means no borrow
                v   = (a[7] ^ b[7]) & (a[7] ^ y[7]);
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
                // NOT
                y = ~a;
                c = 1'b0;
                v = 1'b0;
            end

            3'b110: begin
                // Shift Left Logical
                y = a << 1;
                c = a[7];
                v = 1'b0;
            end

            3'b111: begin
                // Shift Right Logical
                y = a >> 1;
                c = a[0];
                v = 1'b0;
            end

            default: begin
                y = 8'h00;
                c = 1'b0;
                v = 1'b0;
            end
        endcase

        // Common flags
        z = (y == 8'h00);
        n = y[7];
    end

endmodule