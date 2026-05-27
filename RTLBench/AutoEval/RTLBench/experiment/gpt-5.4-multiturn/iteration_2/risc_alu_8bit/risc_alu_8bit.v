module risc_alu_8bit (
    input      [7:0] a,
    input      [7:0] b,
    input      [2:0] op,
    output reg [7:0] y,
    output reg       z,
    output reg       n,
    output reg       c,
    output reg       v
);

    reg [8:0] tmp;
    reg [2:0] shamt;
    reg       cmp_op;

    always @* begin
        // Default assignments
        y      = 8'h00;
        z      = 1'b0;
        n      = 1'b0;
        c      = 1'b0;
        v      = 1'b0;
        tmp    = 9'h000;
        shamt  = b[2:0];
        cmp_op = 1'b0;

        case (op)
            3'b000: begin
                // ADD: y = a + b
                tmp = {1'b0, a} + {1'b0, b};
                y   = tmp[7:0];
                c   = tmp[8];
                v   = (~(a[7] ^ b[7])) & (a[7] ^ y[7]);
            end

            3'b001: begin
                // SUB: y = a - b
                // Carry flag follows the borrow-out convention:
                // c = 1 indicates borrow occurred, c = 0 indicates no borrow.
                tmp = {1'b0, a} - {1'b0, b};
                y   = tmp[7:0];
                c   = tmp[8];
                v   = (a[7] ^ b[7]) & (a[7] ^ y[7]);
            end

            3'b010: begin
                // AND: y = a & b
                y = a & b;
            end

            3'b011: begin
                // OR: y = a | b
                y = a | b;
            end

            3'b100: begin
                // XOR: y = a ^ b
                y = a ^ b;
            end

            3'b101: begin
                // SHL: y = a << b[2:0]
                y = a << shamt;

                // Carry is the last bit shifted out.
                if (shamt == 3'd0)
                    c = 1'b0;
                else
                    c = a[8 - shamt];
            end

            3'b110: begin
                // SHR: y = a >> b[2:0]
                y = a >> shamt;

                // Carry is the last bit shifted out.
                if (shamt == 3'd0)
                    c = 1'b0;
                else
                    c = a[shamt - 1];
            end

            3'b111: begin
                // CMP: compare a and b
                // Result output remains zero.
                // Zero flag indicates equality.
                cmp_op = 1'b1;
                y      = 8'h00;
                z      = (a == b);
                n      = 1'b0;
                c      = 1'b0;
                v      = 1'b0;
            end

            default: begin
                y = 8'h00;
            end
        endcase

        // Common flags for all operations except compare
        if (!cmp_op) begin
            z = (y == 8'h00);
            n = y[7];
        end
    end

endmodule