module risc_alu_8bit (
    input  [7:0] a,
    input  [7:0] b,
    input  [2:0] op,
    output [7:0] y,
    output       z,
    output       n,
    output       c,
    output       v
);

    //--------------------------------------------------------------------------
    // 8-bit RISC ALU
    //
    // Opcode map:
    //   3'b000 : ADD   -> y = a + b
    //   3'b001 : SUB   -> y = a - b
    //   3'b010 : AND   -> y = a & b
    //   3'b011 : OR    -> y = a | b
    //   3'b100 : XOR   -> y = a ^ b
    //   3'b101 : SLL   -> y = a << b[2:0]
    //   3'b110 : SRL   -> y = a >> b[2:0]
    //   3'b111 : PASSB -> y = b
    //
    // Flags:
    //   z : Zero flag      (y == 8'h00)
    //   n : Negative flag  (y[7])
    //   c : Carry flag     (carry-out for add, no-borrow for sub, else 0)
    //   v : Overflow flag  (signed overflow for add/sub, else 0)
    //--------------------------------------------------------------------------

    reg [7:0] y_reg;
    reg       c_reg;
    reg       v_reg;
    reg [8:0] tmp;

    always @(*) begin
        // Default assignments to avoid inferred latches
        y_reg = 8'h00;
        c_reg = 1'b0;
        v_reg = 1'b0;
        tmp   = 9'h000;

        case (op)
            3'b000: begin
                // ADD
                tmp   = {1'b0, a} + {1'b0, b};
                y_reg = tmp[7:0];
                c_reg = tmp[8];
                v_reg = (~(a[7] ^ b[7])) & (a[7] ^ y_reg[7]);
            end

            3'b001: begin
                // SUB
                tmp   = {1'b0, a} - {1'b0, b};
                y_reg = tmp[7:0];
                c_reg = ~tmp[8]; // 1 means no borrow
                v_reg = (a[7] ^ b[7]) & (a[7] ^ y_reg[7]);
            end

            3'b010: begin
                // AND
                y_reg = a & b;
            end

            3'b011: begin
                // OR
                y_reg = a | b;
            end

            3'b100: begin
                // XOR
                y_reg = a ^ b;
            end

            3'b101: begin
                // Shift left logical
                y_reg = a << b[2:0];
            end

            3'b110: begin
                // Shift right logical
                y_reg = a >> b[2:0];
            end

            3'b111: begin
                // Pass operand b
                y_reg = b;
            end

            default: begin
                y_reg = 8'h00;
                c_reg = 1'b0;
                v_reg = 1'b0;
            end
        endcase
    end

    assign y = y_reg;
    assign z = (y_reg == 8'h00);
    assign n = y_reg[7];
    assign c = c_reg;
    assign v = v_reg;

endmodule