module sram_8x8 (
    input             clk,   // Rising-edge clock
    input             we,    // Write enable
    input             re,    // Read enable
    input      [2:0]  addr,  // 3-bit address for 8 locations
    input      [7:0]  din,   // 8-bit write data
    output reg [7:0]  dout   // 8-bit synchronous read data
);

    // 8 words x 8 bits memory array
    reg [7:0] mem [0:7];

    // Synchronous SRAM behavior:
    // - Write occurs on rising edge when we is asserted.
    // - Read data updates on rising edge when re is asserted.
    // - When re is deasserted, dout is driven to 0.
    // - During simultaneous read and write to the same address,
    //   dout returns the newly written data (write-through behavior).
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= din;
        end

        if (re) begin
            if (we) begin
                dout <= din;
            end else begin
                dout <= mem[addr];
            end
        end else begin
            dout <= 8'b00000000;
        end
    end

endmodule