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
    //   dir[i] = 1'b0 : input mode,  io[i] is high-impedance from this module
    //   dir[i] = 1'b1 : output mode, drive io[i] with din[i]
    //
    // Reset behavior:
    //   - all GPIO pins are placed in high-impedance state
    //   - dout is forced to 8'h00
    //
    // Note:
    //   dout reflects the current pad level on io when not in reset, allowing
    //   both input pins and output pins to be read back.
    //--------------------------------------------------------------------------

    // Drive outputs only when the corresponding direction bit is 1 and reset is deasserted.
    assign io[0] = (!rst && dir[0]) ? din[0] : 1'bz;
    assign io[1] = (!rst && dir[1]) ? din[1] : 1'bz;
    assign io[2] = (!rst && dir[2]) ? din[2] : 1'bz;
    assign io[3] = (!rst && dir[3]) ? din[3] : 1'bz;
    assign io[4] = (!rst && dir[4]) ? din[4] : 1'bz;
    assign io[5] = (!rst && dir[5]) ? din[5] : 1'bz;
    assign io[6] = (!rst && dir[6]) ? din[6] : 1'bz;
    assign io[7] = (!rst && dir[7]) ? din[7] : 1'bz;

    // Read back the actual pad state. During reset, return 0.
    assign dout = rst ? 8'h00 : io;

    // clk is kept as a module port to match the required interface.

endmodule