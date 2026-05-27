module gpio_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] dir,
    input  wire [7:0] din,
    output wire [7:0] dout,
    inout  wire [7:0] io
);

    //--------------------------------------------------------------------------
    // 8-bit GPIO
    //
    // Direction convention:
    //   dir[i] = 1'b0 : output mode, drive io[i] with din[i]
    //   dir[i] = 1'b1 : input mode,  io[i] is high-impedance from this module
    //
    // Reset behavior:
    //   - all GPIO pins are placed in high-impedance state
    //   - dout is forced to 8'h00
    //
    // Read behavior:
    //   dout reflects the current logic level observed on the io pads when
    //   reset is deasserted. This allows both input pins and output pins to
    //   be read back.
    //
    // Note:
    //   clk is included to match the required interface, although this GPIO
    //   implementation is purely combinational.
    //--------------------------------------------------------------------------

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : gpio_bit_gen
            assign io[i] = (rst) ? 1'bz :
                           (~dir[i]) ? din[i] : 1'bz;
        end
    endgenerate

    assign dout = (rst) ? 8'h00 : io;

endmodule