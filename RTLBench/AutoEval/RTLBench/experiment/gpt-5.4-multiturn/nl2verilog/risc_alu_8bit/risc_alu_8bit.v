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

    always @* begin
        // Default assignments
        y   = 8'h00;
        z   = 1'b0;
        n   = 1'b0;
        c   = 1'b0;
        v   = 1'b0;
        tmp = 9'h000;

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
                tmp = {1'b0, a} - {1'b0, b};
                y   = tmp[7:0];
                c   = ~tmp[8]; // carry=1 indicates no borrow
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
                // NOT: y = ~a
                y = ~a;
            end

            3'b110: begin
                // SHL: y = a << 1
                y = a << 1;
                c = a[7];
            end

            3'b111: begin
                // SHR: y = a >> 1
                y = a >> 1;
                c = a[0];
            end

            default: begin
                y = 8'h00;
            end
        endcase

        // Common flags
        z = (y == 8'h00);
        n = y[7];
    end

endmodule